--[[
	Sorteia os obstáculos da descida do ferro-velho. Módulo puro: o mesmo seed dá sempre o mesmo resultado.
	Todos largam lado a lado e veem as fileiras do alto do morro.
]]
local BuildConfig = require(script.Parent.Parent.Config.BuildConfig)
local MatchConfig = require(script.Parent.Parent.Config.MatchConfig)
local ScrapHillConfig = require(script.Parent.Parent.Config.ScrapHillConfig)
local Dice = require(script.Parent.Parent.Util.Dice)
local TrackPath = require(script.Parent.TrackPath)

export type Kind = "Barrels" | "Pile" | "Wreck" | "Kicker" | "Hammer"
-- At: distância do alto, vista de cima. Side: deslocamento para a direita.
export type Obstacle = { Kind: Kind, At: number, Side: number }
export type Layout = { Obstacles: { Obstacle } }

local hill, rules = BuildConfig.TestHill, MatchConfig.ScrapCart
local angle = math.rad(hill.Angle)

local ScrapHillLayout = {}

ScrapHillLayout.Kinds = { "Barrels", "Pile", "Wreck", "Kicker", "Hammer" } :: { Kind }
ScrapHillLayout.CellWidth = ScrapHillConfig.Width / ScrapHillConfig.Rows.Cells
-- Embaixo da borda de cima, na altura zero, com -Z para onde se desce.
ScrapHillLayout.Base = CFrame.new(ScrapHillConfig.Top.X, 0, ScrapHillConfig.Top.Z) * CFrame.Angles(0, math.rad(-90), 0)
ScrapHillLayout.StartLine = hill.SpawnDistance * math.cos(angle)
ScrapHillLayout.Finish = ScrapHillLayout.StartLine + rules.FinishDistance

local far = ScrapHillLayout.Base * CFrame.new(0, 0, -ScrapHillLayout.Finish - 300)
ScrapHillLayout.Path = TrackPath.new({
	{ X = ScrapHillConfig.Top.X, Z = ScrapHillConfig.Top.Z, Surface = "Ground" },
	{ X = far.X, Z = far.Z, Surface = "Ground" },
}, 0, 1)

-- O ponto do campo a essa distância do alto, com -Z para onde se desce.
function ScrapHillLayout.frameAt(distance: number): CFrame
	return CFrame.new(0, BuildConfig.Field.Y, 0) * ScrapHillLayout.Path:frameAt(distance)
end

-- Lado a lado, do meio para as pontas: todos na mesma altura e na mesma inclinação.
function ScrapHillLayout.gridSlot(index: number): CFrame
	local offset = (index // 2) * (if index % 2 == 0 then 1 else -1)
	return ScrapHillLayout.Base
		* CFrame.new((offset - 0.5) * BuildConfig.PlotSpacing, hill.TopY, 0)
		* CFrame.Angles(-angle, 0, 0)
		* CFrame.new(0, 0, -hill.SpawnDistance)
end

-- As fileiras de uma faixa: nenhuma seguida da outra, e nenhuma em que a faixa vizinha já tenha obstáculo.
local function pickRows(dice: Dice.Dice, neighbour: { [number]: boolean }): { [number]: boolean }
	local rule = ScrapHillConfig.Rows
	while true do
		local rows: { [number]: boolean } = {}
		local count = 0
		for _ = 1, rule.Count * 3 do
			local row = dice:pick(rule.Count)
			if count < rule.PerCell and not neighbour[row] and not rows[row] and not rows[row - 1] and not rows[row + 1] then
				rows[row] = true
				count += 1
			end
		end
		if count == rule.PerCell then
			return rows
		end
	end
end

function ScrapHillLayout.generate(seed: number): Layout
	local dice = Dice.new(seed)
	local rule = ScrapHillConfig.Rows
	local places = {}
	for row = 1, rule.Count do
		places[row] = rule.First + (row - 1) * rule.Spacing + dice:number(-rule.Jitter, rule.Jitter)
	end
	local obstacles: { Obstacle } = {}
	local bag: { Kind } = {}
	local rows: { [number]: boolean } = {}
	for cell = 1, rule.Cells do
		rows = pickRows(dice, rows)
		for row in rows do
			-- Cada tipo sai uma vez antes de algum se repetir.
			if #bag == 0 then
				bag = table.clone(ScrapHillLayout.Kinds)
				dice:shuffle(bag)
			end
			local side = (cell - 0.5) * ScrapHillLayout.CellWidth - ScrapHillConfig.Width / 2
			table.insert(obstacles, { Kind = table.remove(bag) :: Kind, At = places[row], Side = side })
		end
	end
	return { Obstacles = obstacles }
end

return ScrapHillLayout
