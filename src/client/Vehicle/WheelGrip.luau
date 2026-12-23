-- Ajusta a aderência das rodas do próprio veículo ao chão em que cada uma está.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local WheelModel = require(ReplicatedStorage.Shared.Vehicle.WheelModel)

local INTERVAL = 0.1
local REACH = 1 -- até que distância abaixo da roda o chão conta

local WheelGrip = {}

local nextUpdate = 0

function WheelGrip.update(vehicle: Model)
	if os.clock() < nextUpdate then
		return
	end
	nextUpdate = os.clock() + INTERVAL
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { vehicle, Players.LocalPlayer.Character :: any }
	for _, part in vehicle:GetChildren() do
		local entry = PartCatalog.get(part.Name)
		if not part:IsA("BasePart") or not entry or not entry.Wheel then
			continue
		end
		local hit = workspace:Raycast(part.Position, Vector3.new(0, -part.Size.Y / 2 - REACH, 0), params)
		local grip = part:GetAttribute("Grip") :: number?
		if hit and grip then
			local friction = WheelModel.friction(entry, WheelModel.surface(hit.Material), grip)
			local current = part.CurrentPhysicalProperties
			if math.abs(current.Friction - friction) > 0.01 then
				part.CustomPhysicalProperties = PhysicalProperties.new(current.Density, friction, entry.Elasticity)
			end
		end
	end
end

return WheelGrip
