-- Pedaços de pista que as corridas têm em comum.
local TrackPath = require(game:GetService("ReplicatedStorage").Shared.Race.TrackPath)
local WorldParts = require(script.Parent.WorldParts)

local OVERLAP_MARGIN = 5
local COLORS: { [string]: Color3 } = {
	Asphalt = Color3.fromRGB(72, 75, 80),
	Ground = Color3.fromRGB(120, 88, 60),
	Sand = Color3.fromRGB(214, 192, 138),
	Grass = Color3.fromRGB(104, 150, 78),
}

local TrackPieces = {}

-- O meio do trecho e o comprimento com que ele deve ser montado. Nas curvas, cada trecho avança um pouco
-- sobre o vizinho para não sobrar buraco do lado de fora.
function TrackPieces.span(path: TrackPath.TrackPath, index: number, surfaceY: number, width: number, cornerStep: number): (CFrame, number)
	local section = path.sections[index]
	local middle = CFrame.new(0, surfaceY, 0) * path:frameAt(section.Start + section.Length / 2)
	return middle, section.Length + math.tan(math.rad(cornerStep)) * (width / 2 + OVERLAP_MARGIN)
end

function TrackPieces.floor(path: TrackPath.TrackPath, index: number, surfaceY: number, width: number, cornerStep: number, parent: Instance)
	local middle, length = TrackPieces.span(path, index, surfaceY, width, cornerStep)
	local surface = path.sections[index].Surface
	-- Um pouco de diferença na altura evita que dois trechos sobrepostos fiquem piscando.
	local lower = CFrame.new(0, -1 - (index % 2) * 0.02, 0)
	WorldParts.block("Track", Vector3.new(width, 2, length), middle * lower, COLORS[surface], (Enum.Material :: any)[surface], parent)
end

return TrackPieces
