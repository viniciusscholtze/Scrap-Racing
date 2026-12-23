--[[
	Aplica o dano das batidas nos veículos em movimento: a peça escurece, perde função aos poucos,
	se solta e, por fim, some. Tudo é decidido no servidor.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConnectionGraph = require(ReplicatedStorage.Shared.Build.ConnectionGraph)
local WaterVolumes = require(ReplicatedStorage.Shared.Vehicle.WaterVolumes)
local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)
local ImpactModel = require(script.Parent.ImpactModel)
local VehicleAssembler = require(script.Parent.VehicleAssembler)

type Vehicle = VehicleAssembler.Vehicle

local MAX_DARKENING = 0.7

local DamageService = {}

local watched: { [Vehicle]: ImpactModel.Detector } = {}

local function breakConnections(vehicle: Vehicle, id: string)
	for key, connection in table.clone(vehicle.Connections) do
		if connection.A == id or connection.B == id then
			for _, joint in vehicle.Joints[key] do
				joint:Destroy()
			end
			vehicle.Connections[key] = nil
			vehicle.Joints[key] = nil
			vehicle.Hinges[key] = nil
		end
	end
end

local function showDamage(vehicle: Vehicle, id: string)
	local part, health = vehicle.Parts[id], vehicle.Health[id]
	part:SetAttribute("Darkening", (1 - health) * MAX_DARKENING) -- quem escurece é o PieceVisuals
end

-- Quanto do veículo original continua inteiro e preso, por peso.
local function updateCondition(vehicle: Vehicle)
	local linked = ConnectionGraph.linkedTo(vehicle.CoreId, vehicle.Connections)
	local total, remaining = 0, 0
	for id, piece in vehicle.Pieces do
		total += piece.Entry.Mass
		if linked[id] then
			remaining += piece.Entry.Mass * vehicle.Health[id]
		end
	end
	vehicle.Model:SetAttribute("Condition", remaining / total)
end

local function applyImpact(vehicle: Vehicle, change: Vector3)
	-- Peças que já se soltaram não participam mais.
	local bodies: { [string]: ImpactModel.Body } = {}
	for id in ConnectionGraph.linkedTo(vehicle.CoreId, vehicle.Connections) do
		local part = vehicle.Parts[id]
		if part.Parent then
			bodies[id] = { CFrame = part.CFrame, Size = part.Size }
		end
	end
	for id, amount in ImpactModel.damage(bodies, change) do
		local health = math.max(0, vehicle.Health[id] - amount / vehicle.Pieces[id].Entry.Strength)
		vehicle.Health[id] = health
		if health <= VehicleConfig.Damage.DetachHealth then
			breakConnections(vehicle, id)
		end
		if health <= 0 then
			vehicle.Parts[id]:Destroy()
		else
			showDamage(vehicle, id)
		end
	end
	VehicleAssembler.updateDrivetrain(vehicle)
	updateCondition(vehicle)
end

function DamageService.watch(vehicle: Vehicle)
	watched[vehicle] = ImpactModel.newDetector(workspace.Gravity)
end

function DamageService.unwatch(vehicle: Vehicle)
	watched[vehicle] = nil
end

function DamageService.start()
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for vehicle, detector in watched do
			local core = vehicle.Parts[vehicle.CoreId]
			if not core.Parent then
				continue
			end
			local change = detector:sample(now, core.AssemblyLinearVelocity, vehicle.ThrustAcceleration)
			if change and WaterVolumes.surfaceAt(core.Position) then
				-- Balançar nas ondas ou cair na água não é batida; bater de lado ou de frente é.
				change = Vector3.new(change.X, 0, change.Z)
			end
			if change then
				applyImpact(vehicle, change)
			end
		end
	end)
end

return DamageService
