--[[
	Empurra o próprio veículo com as hélices e os propulsores. A força máxima de cada um é decidida
	no servidor e chega por atributos. A peça empurra para o lado da seta amarela.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Build.BuildGeometry)
local DriveModel = require(ReplicatedStorage.Shared.Vehicle.DriveModel)
local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)
local WaterVolumes = require(ReplicatedStorage.Shared.Vehicle.WaterVolumes)

-- Que fração da metade de baixo da hélice precisa alcançar a água.
local PROPELLER_DEPTH = 0.9

local Thrusters = {}

local function number(part: BasePart, name: string): number
	return (part:GetAttribute(name) :: number?) or 0
end

local function worksHere(part: BasePart): boolean
	local medium = part:GetAttribute("Medium")
	if medium == "Water" then
		-- Basta uma parte da hélice estar na água: um barco leve levanta a popa.
		local half = BuildGeometry.extentAlong(part.CFrame, part.Size, Vector3.yAxis)
		return WaterVolumes.isUnderwater(part.Position - Vector3.new(0, half * PROPELLER_DEPTH, 0))
	end
	return medium == "Any" or not WaterVolumes.isUnderwater(part.Position)
end

function Thrusters.apply(vehicle: Model, controls: DriveModel.Controls, speed: number, dt: number)
	local command = DriveModel.thrust(controls, speed)
	if command == 0 then
		return
	end
	for _, part in vehicle:GetChildren() do
		if not part:IsA("BasePart") or number(part, "Thrust") <= 0 or not worksHere(part) then
			continue
		end
		local amount = command
		if command < 0 then
			amount = if part:GetAttribute("Reverses") then command * VehicleConfig.Thrust.ReverseForce else 0
		end
		-- Virar à direita é empurrar a traseira para a esquerda.
		local angle = controls.Steer * number(part, "SteerSign") * math.rad(VehicleConfig.Thrust.SteerAngle)
		local core = vehicle.PrimaryPart
		local up = if core then core.CFrame.YVector else Vector3.yAxis
		local direction = CFrame.fromAxisAngle(up, angle):VectorToWorldSpace(part.CFrame.LookVector)
		part:ApplyImpulseAtPosition(direction * number(part, "Thrust") * amount * dt, part.Position)
	end
end

-- Verdadeiro se alguma hélice ou propulsor tem força.
function Thrusters.arePowered(vehicle: Model): boolean
	for _, part in vehicle:GetChildren() do
		if part:IsA("BasePart") and number(part, "Thrust") > 0 then
			return true
		end
	end
	return false
end

return Thrusters
