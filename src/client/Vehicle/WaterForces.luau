-- Aplica a força da água em cada peça do próprio veículo, inclusive nas que se soltaram.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Build.BuildGeometry)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local WaterModel = require(ReplicatedStorage.Shared.Vehicle.WaterModel)
local WaterVolumes = require(ReplicatedStorage.Shared.Vehicle.WaterVolumes)

local WaterForces = {}

local CORNERS = #WaterModel.Corners

function WaterForces.apply(vehicle: Model, forward: Vector3, dt: number)
	for _, part in vehicle:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		local surface = WaterVolumes.surfaceAt(part.Position)
		local entry = PartCatalog.get(part.Name)
		if not surface or not entry then
			continue
		end
		local halfHeight = BuildGeometry.extentAlong(part.CFrame, part.Size, Vector3.yAxis)
		for _, corner in WaterModel.Corners do
			local point = part.CFrame:PointToWorldSpace(corner * part.Size)
			local force = WaterModel.force({
				Point = point,
				Velocity = part:GetVelocityAtPosition(point),
				Surface = surface,
				HalfHeight = halfHeight,
				Float = entry.Float / CORNERS,
				Mass = entry.Mass / CORNERS,
				Forward = forward,
				Gravity = workspace.Gravity,
			})
			if force ~= Vector3.zero then
				part:ApplyImpulseAtPosition(force * dt, point)
			end
		end
	end
end

return WaterForces
