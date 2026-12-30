--[[
	Dirige o veículo do próprio jogador durante o teste: lê os comandos e liga eixos, hélices e
	propulsores. Os comandos são os mesmos na terra e na água.
	A força, o freio e a direção máximos de cada eixo são decididos no servidor e chegam por atributos.
]]
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local DriveModel = require(ReplicatedStorage.Shared.Vehicle.DriveModel)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local Texts = require(ReplicatedStorage.Shared.Config.Texts)
local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)
local Balloons = require(script.Parent.Balloons)
local ChaseCamera = require(script.Parent.ChaseCamera)
local ClientNet = require(script.Parent.Parent.Net.ClientNet)
local DriveUI = require(script.Parent.Parent.UI.DriveUI)
local OwnPlot = require(script.Parent.Parent.Build.OwnPlot)
local Pointer = require(script.Parent.Parent.Build.Pointer)
local ReplayState = require(script.Parent.Parent.Replay.ReplayState)
local Thrusters = require(script.Parent.Thrusters)
local WaterForces = require(script.Parent.WaterForces)
local WheelGrip = require(script.Parent.WheelGrip)

local DETONATE_KEY = Enum.KeyCode.G
local HOLD_SEAT = "HoldSeat"
local MAX_STEP = 1 / 20 -- numa travada, evita um empurrão gigante de uma vez
local HOLD_SEAT_PRIORITY = Enum.ContextActionPriority.High.Value + 100

-- Straight: posição do eixo com o volante no centro.
type Axle = { Hinge: HingeConstraint, Support: Attachment, Wheel: BasePart, Straight: CFrame }

local DriveController = {}

local player = Players.LocalPlayer
local ui: DriveUI.DriveUI
local plot: Model
local stopCurrent: (() -> ())? = nil

local function isKeyDown(...: Enum.KeyCode): boolean
	for _, code in { ... } do
		if UserInputService:IsKeyDown(code) then
			return true
		end
	end
	return false
end

local function readInput(): DriveModel.Input
	if ReplayState.isPlaying then
		return { Forward = 0, Turn = 0, Brake = false }
	end
	local isTyping = UserInputService:GetFocusedTextBox() ~= nil
	local function active(id: string, ...: Enum.KeyCode): number
		return if ui:isPressed(id) or (not isTyping and isKeyDown(...)) then 1 else 0
	end
	local K = Enum.KeyCode
	return {
		Forward = active("forward", K.W, K.Up) - active("backward", K.S, K.Down),
		Turn = active("right", K.D, K.Right) - active("left", K.A, K.Left),
		Brake = active("brake", K.Space) == 1,
	}
end

local function getAxles(vehicle: Model): { Axle }
	local axles = {}
	for _, descendant in vehicle:GetDescendants() do
		if not descendant:IsA("HingeConstraint") then
			continue
		end
		local support, onWheel = descendant.Attachment0, descendant.Attachment1
		if support and onWheel then
			table.insert(axles, {
				Hinge = descendant,
				Support = support,
				Wheel = onWheel.Parent :: BasePart,
				Straight = support.CFrame,
			})
		end
	end
	return axles
end

local function driveAxle(axle: Axle, controls: DriveModel.Controls)
	local hinge = axle.Hinge
	local function value(name: string): number
		return (hinge:GetAttribute(name) :: number?) or 0
	end
	if hinge:GetAttribute("Steers") then
		-- Visto de cima, virar à direita é girar no sentido negativo.
		local angle = -controls.Steer * math.rad(VehicleConfig.Drive.SteerAngle)
		local turn = CFrame.fromAxisAngle(hinge:GetAttribute("SteerAxis") :: Vector3, angle)
		axle.Support.CFrame = CFrame.new(axle.Straight.Position) * turn * axle.Straight.Rotation
	end

	if controls.Brake > 0 then
		hinge.AngularVelocity = 0
		hinge.MotorMaxTorque = value("BrakeTorque") * controls.Brake
		return
	end
	local isReverse = controls.Throttle < 0
	local top = value("MaxSpeed") * (if isReverse then VehicleConfig.Drive.ReverseSpeed else 1)
	local target = top * value("Direction") * math.sign(controls.Throttle)
	local spin = axle.Wheel.AssemblyAngularVelocity:Dot(axle.Support.WorldAxis)
	-- Na descida a roda pode passar do giro máximo; o motor não deve segurá-la.
	local isTooFast = target ~= 0 and spin * math.sign(target) > top
	hinge.AngularVelocity = target
	hinge.MotorMaxTorque = if isTooFast then 0 else value("Torque") * math.abs(controls.Throttle)
end

-- O ar da descida sem motor. Vale para tudo o que ainda está preso ao banco.
local function applyHillDrag(vehicle: Model, dt: number)
	local core = vehicle.PrimaryPart
	if core and vehicle:GetAttribute("Unpowered") and not core.Anchored then
		local change = -core.AssemblyLinearVelocity * VehicleConfig.HillDrag * dt
		core:ApplyImpulseAtPosition(change * core.AssemblyMass, core.AssemblyCenterOfMass)
	end
end

-- Faixas de impulso: aceleram o veículo inteiro para onde as setas apontam, enquanto ele está em cima.
local function applyBoost(vehicle: Model, dt: number)
	local core = vehicle.PrimaryPart
	if not core or core.Anchored then
		return
	end
	for _, pad in CollectionService:GetTagged("BoostPad") do
		if pad:IsA("BasePart") then
			local offset = pad.CFrame:PointToObjectSpace(core.Position)
			if math.abs(offset.X) < pad.Size.X / 2 and math.abs(offset.Z) < pad.Size.Z / 2 and offset.Y > 0 and offset.Y < 15 then
				local change = pad.CFrame.LookVector * VehicleConfig.BoostAcceleration * dt
				core:ApplyImpulseAtPosition(change * core.AssemblyMass, core.AssemblyCenterOfMass)
				return
			end
		end
	end
end

local function findWarning(vehicle: Model, isSeated: boolean, axles: { Axle }): string?
	local core = vehicle.PrimaryPart
	if not core or not core:IsA("Seat") then
		return "drive.noSeat"
	elseif not isSeated then
		return "drive.notSeated"
	elseif vehicle:GetAttribute("Unpowered") then
		return nil
	end
	for _, axle in axles do
		if axle.Hinge.Parent and ((axle.Hinge:GetAttribute("Torque") :: number?) or 0) > 0 then
			return nil
		end
	end
	return if Thrusters.arePowered(vehicle) then nil else "drive.noMotor"
end

-- Quanto o veículo já andou, na descida sem motor; nil nos outros testes.
local function distanceRun(vehicle: Model): number?
	local core = vehicle.PrimaryPart
	if not core or not vehicle:GetAttribute("Unpowered") then
		return nil
	end
	local offset = core.Position - (vehicle:GetAttribute("StartPosition") :: Vector3)
	return Vector3.new(offset.X, 0, offset.Z).Magnitude
end

-- Enquanto dirige, Espaço é freio: sem isto, ele faria o personagem pular do banco.
local function holdSeat(isDriving: boolean)
	GuiService.TouchControlsEnabled = not isDriving
	if isDriving then
		ContextActionService:BindActionAtPriority(HOLD_SEAT, function()
			return Enum.ContextActionResult.Sink
		end, false, HOLD_SEAT_PRIORITY, Enum.KeyCode.Space)
	else
		ContextActionService:UnbindAction(HOLD_SEAT)
	end
end

local function hasDynamite(vehicle: Model): boolean
	for _, part in vehicle:GetChildren() do
		local entry = PartCatalog.get(part.Name)
		if entry and entry.Blast and entry.Blast.IsTriggered then
			return true
		end
	end
	return false
end

local function drive(vehicle: Model): () -> ()
	local axles = getAxles(vehicle)
	local localForward = vehicle:GetAttribute("Forward") :: Vector3
	local controls = DriveModel.neutral()
	local wasDriving = false
	local wasDetonating = false

	local function getForward(): Vector3
		local core = vehicle.PrimaryPart
		return if core then core.CFrame:VectorToWorldSpace(localForward) else Vector3.new(0, 0, -1)
	end
	local function setDriving(isDriving: boolean)
		if isDriving == wasDriving then
			return
		end
		wasDriving = isDriving
		holdSeat(isDriving)
		if isDriving then
			ChaseCamera.start(getForward, plot:GetAttribute("TestPlace") == "Race", vehicle:GetAttribute("Unpowered") == true)
		else
			ChaseCamera.stop()
		end
	end

	ui:setVisible(true)
	local connection = RunService.PreSimulation:Connect(function(dt)
		local core = vehicle.PrimaryPart
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local isSeated = core ~= nil and humanoid ~= nil and humanoid.SeatPart == core
		setDriving(isSeated)

		local speed = if core then core.AssemblyLinearVelocity:Dot(getForward()) else 0
		controls = if isSeated then DriveModel.step(controls, readInput(), speed, dt) else DriveModel.neutral()
		for _, axle in axles do
			if axle.Hinge.Parent then
				driveAxle(axle, controls)
			end
		end
		local step = math.min(dt, MAX_STEP)
		Thrusters.apply(vehicle, controls, speed, step)
		WaterForces.apply(vehicle, getForward(), step)
		applyHillDrag(vehicle, step)
		applyBoost(vehicle, step)
		Balloons.apply(vehicle, step)
		-- Vale até com o piloto no ar: a dinamite não depende do banco.
		local dynamite = hasDynamite(vehicle)
		local isTyping = UserInputService:GetFocusedTextBox() ~= nil
		local isDetonating = not ReplayState.isPlaying and (ui:isPressed("detonate") or (not isTyping and isKeyDown(DETONATE_KEY)))
		if isDetonating and not wasDetonating and dynamite then
			task.spawn(ClientNet.request, "Detonate")
		end
		wasDetonating = isDetonating
		WheelGrip.update(vehicle)
		ui:render(
			speed,
			(vehicle:GetAttribute("Condition") :: number?) or 0,
			findWarning(vehicle, isSeated, axles),
			Pointer.isTouch(),
			distanceRun(vehicle),
			dynamite
		)
	end)
	return function()
		connection:Disconnect()
		setDriving(false)
		ui:setVisible(false)
	end
end

local function onTestingChanged()
	if stopCurrent then
		stopCurrent()
		stopCurrent = nil
	end
	if plot:GetAttribute("Testing") then
		local vehicles = workspace:WaitForChild("TestVehicles")
		local vehicle = vehicles:WaitForChild(`Vehicle_{player.UserId}`, 10)
		if vehicle and plot:GetAttribute("Testing") and not stopCurrent then
			stopCurrent = drive(vehicle :: Model)
		end
	end
end

function DriveController.start()
	ui = DriveUI.new(Texts.translator(LocalizationService.RobloxLocaleId))
	plot = OwnPlot.wait()
	plot:GetAttributeChangedSignal("Testing"):Connect(onTestingChanged)
end

return DriveController
