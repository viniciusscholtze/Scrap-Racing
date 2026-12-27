-- A descida do Scrap Cart: o morro ao lado da oficina, em linha reta, com uma chegada no campo.
local BuildConfig = require(script.Parent.Parent.Config.BuildConfig)
local MatchConfig = require(script.Parent.Parent.Config.MatchConfig)
local TrackPath = require(script.Parent.TrackPath)

local hill, rules = BuildConfig.TestHill, MatchConfig.ScrapCart
local angle = math.rad(hill.Angle)
local startLine = hill.SpawnDistance * math.cos(angle)
-- A borda de cima do morro, com -Z apontando ladeira abaixo.
local top = CFrame.new(hill.OffsetX, hill.TopY, hill.StartZ) * CFrame.Angles(-angle, 0, 0)

local CartTrack = {}

CartTrack.StartLine = startLine
CartTrack.RaceLength = rules.FinishDistance
CartTrack.Finish = startLine + rules.FinishDistance
-- Visto de cima, sempre na mesma direção. As distâncias não contam o quanto se desce.
CartTrack.Path = TrackPath.new({
	{ X = hill.OffsetX, Z = hill.StartZ, Surface = "Grass" },
	{ X = hill.OffsetX, Z = hill.StartZ - CartTrack.Finish - 300, Surface = "Grass" },
}, 0, 1)

-- Lado a lado, do meio para as pontas: todos na mesma altura e na mesma inclinação.
function CartTrack.gridSlot(index: number): CFrame
	local offset = (index // 2) * (if index % 2 == 0 then 1 else -1)
	return CFrame.new((offset - 0.5) * BuildConfig.PlotSpacing, 0, 0) * top * CFrame.new(0, 0, -hill.SpawnDistance)
end

return CartTrack
