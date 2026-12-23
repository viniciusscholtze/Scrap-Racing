-- Onde há água no mundo: qualquer Part com a etiqueta "Water", sem inclinação.
local CollectionService = game:GetService("CollectionService")

local WaterVolumes = {}

WaterVolumes.Tag = "Water"

-- Altura da superfície acima ou abaixo de um ponto, ou nil se ali não há água.
function WaterVolumes.surfaceAt(point: Vector3): number?
	for _, volume in CollectionService:GetTagged(WaterVolumes.Tag) do
		if volume:IsA("BasePart") then
			local offset = volume.CFrame:PointToObjectSpace(point)
			local half = volume.Size / 2
			if math.abs(offset.X) <= half.X and math.abs(offset.Z) <= half.Z and offset.Y >= -half.Y - 5 then
				return volume.Position.Y + half.Y
			end
		end
	end
	return nil
end

function WaterVolumes.isUnderwater(point: Vector3): boolean
	local surface = WaterVolumes.surfaceAt(point)
	return surface ~= nil and point.Y < surface
end

return WaterVolumes
