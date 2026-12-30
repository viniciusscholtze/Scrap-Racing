--[[
	Sorteia o circuito do ferro-velho: traçado, obstáculos, atalho e lugares dos eventos. Módulo puro: o mesmo
	seed dá sempre o mesmo circuito. O que não passa nas regras de validate é sorteado de novo.
]]
local BuildConfig = require(script.Parent.Parent.Config.BuildConfig)
local MatchConfig = require(script.Parent.Parent.Config.MatchConfig)
local ScrapRaceConfig = require(script.Parent.Parent.Config.ScrapRaceConfig)
local TrackPath = require(script.Parent.TrackPath)

export type Kind = "Wrecks" | "Barrels" | "Boost" | "Kicker" | "Hammer" | "Press" | "Pile" | "Fork"
-- Side: 1 ou -1, o lado em que fica o perigo.
export type Obstacle = { Kind: Kind, At: number, Side: number }
-- From e To: distâncias no caminho; A e B: as pontas, vistas de cima.
export type Shortcut = { From: number, To: number, A: Vector3, B: Vector3, HalfWidth: number }
export type Layout = {
	Path: TrackPath.TrackPath,
	LapLength: number,
	Finish: number,
	Obstacles: { Obstacle },
	Shortcuts: { Shortcut }, -- o mesmo atalho, uma vez por volta
	Zones: { number }, -- distâncias em que um evento pode acontecer
}
type Dice = { number: (min: number, max: number) -> number, pick: (count: number) -> number }

local ScrapRaceLayout = {}

ScrapRaceLayout.Kinds = { "Wrecks", "Barrels", "Boost", "Kicker", "Hammer", "Press", "Pile", "Fork" } :: { Kind }
ScrapRaceLayout.SurfaceY = BuildConfig.Field.Y + ScrapRaceConfig.Height

local HALF = ScrapRaceConfig.Width / 2
local MAX_TRIES = 40
local ZONES = 2
local FORK_REACH = 170 -- a bifurcação precisa de reta antes e depois dela, para ser vista a tempo

-- O que cada obstáculo ocupa da largura, do meio para a direita, com o perigo em Side. Cada linha é uma
-- fileira atravessada na pista: os intervalos de uma mesma fileira precisam deixar passagem.
local OCCUPIED: { [string]: { { { number } } } } = {
	Wrecks = { { { 38, 88 } }, { { -88, -38 } } },
	Barrels = { { { 12, 42 }, { -80, -56 } } },
	Boost = {},
	Kicker = { { { 27, 63 } }, { { 33, 57 } } },
	Hammer = { { { 2, 95 } } },
	Press = { { { 2, 95 } } },
	Pile = { { { 20, 60 } } },
	Fork = { { { -4, 4 }, { 30, 60 } } },
}

-- A passagem mais larga que sobra em uma fileira.
local function widestLane(row: { { number } }): number
	local spans = table.clone(row)
	table.sort(spans, function(a: { number }, b: { number })
		return a[1] < b[1]
	end)
	local widest, edge = 0, -HALF
	for _, span in spans do
		widest = math.max(widest, span[1] - edge)
		edge = math.max(edge, span[2])
	end
	return math.max(widest, HALF - edge)
end

function ScrapRaceLayout.freeLane(kind: Kind): number
	local least = ScrapRaceConfig.Width
	for _, row in OCCUPIED[kind] do
		least = math.min(least, widestLane(row))
	end
	return least
end

-- Gerador próprio, para o resultado ser igual em qualquer lugar.
local function newDice(seed: number): Dice
	local state = seed % 2147483646 + 1
	local function roll(): number
		state = state * 48271 % 2147483647
		return state / 2147483647
	end
	for _ = 1, 5 do
		roll()
	end
	return {
		number = function(min: number, max: number): number
			return min + (max - min) * roll()
		end,
		pick = function(count: number): number
			return math.min(count, 1 + math.floor(roll() * count))
		end,
	}
end

local function shuffle(list: { any }, dice: Dice)
	for index = #list, 2, -1 do
		local other = dice.pick(index)
		list[index], list[other] = list[other], list[index]
	end
end

local function tracePath(dice: Dice?): (TrackPath.TrackPath, number, { Vector3 })
	local config = ScrapRaceConfig
	local lap: { TrackPath.Point } = {}
	local corners: { Vector3 } = {}
	for index, corner in config.Corners do
		local function moved(value: number): number
			return value + (if dice then dice.number(-corner.Jitter, corner.Jitter) else 0)
		end
		local point = { X = config.Center.X + moved(corner.X), Z = config.Center.Z + moved(corner.Z), Surface = corner.Surface }
		lap[index] = point
		corners[index] = Vector3.new(point.X, 0, point.Z)
	end
	local x = config.Center.X + config.StartX
	local function trace(laps: number, lastZ: number): TrackPath.TrackPath
		local points: { TrackPath.Point } = { { X = x, Z = config.Center.Z + config.StartZ, Surface = "Asphalt" } }
		for _ = 1, laps do
			for _, point in lap do
				table.insert(points, point)
			end
		end
		table.insert(points, { X = x, Z = lastZ, Surface = "Asphalt" })
		return TrackPath.new(points, config.CornerRadius, config.CornerStep)
	end
	local startZ = config.Center.Z + config.StartZ
	local lapLength = trace(1, startZ).length
	return trace(config.Laps, startZ - config.StartLine - config.EndMargin), lapLength, corners
end

-- Cada curva precisa caber entre as vizinhas, e o caminho não pode passar perto dele mesmo.
local function isSound(path: TrackPath.TrackPath, lapLength: number, corners: { Vector3 }): boolean
	local config = ScrapRaceConfig
	local count = #corners
	local tangents = {}
	for index, corner in corners do
		local before, after = corners[(index - 2) % count + 1], corners[index % count + 1]
		local turn = math.acos(math.clamp((corner - before).Unit:Dot((after - corner).Unit), -1, 1))
		tangents[index] = config.CornerRadius * math.tan(turn / 2)
	end
	for index, corner in corners do
		local nextOne = index % count + 1
		if tangents[index] + tangents[nextOne] > (corners[nextOne] - corner).Magnitude - 10 then
			return false
		end
	end
	local samples = {}
	for distance = 0, lapLength - 60, 60 do
		table.insert(samples, path:frameAt(distance).Position)
	end
	local clear = config.Width + 40
	for a = 1, #samples do
		for b = a + 10, #samples - math.max(0, 10 - a) do
			if (samples[a] - samples[b]).Magnitude < clear then
				return false
			end
		end
	end
	return true
end

local function findShortcut(path: TrackPath.TrackPath, lapLength: number, corners: { Vector3 }): Shortcut?
	local rule = ScrapRaceConfig.Shortcut
	local a, b = corners[rule.FromCorner], corners[rule.ToCorner]
	local from, fromOffset = path:locate(a, lapLength / 2, lapLength / 2)
	local to, toOffset = path:locate(b, lapLength / 2, lapLength / 2)
	if not from or not to or fromOffset > HALF - 10 or toOffset > HALF - 10 then
		return nil
	end
	return { From = from, To = to, A = a, B = b, HalfWidth = rule.HalfWidth }
end

local function isStraight(path: TrackPath.TrackPath, at: number): boolean
	local before, after = path:frameAt(at - FORK_REACH).LookVector, path:frameAt(at + FORK_REACH).LookVector
	return before:Dot(after) > 0.9999
end

-- Leva cada bifurcação para uma reta, trocando de lugar com outro obstáculo. Sem reta livre, vira impulso.
local function straightenForks(path: TrackPath.TrackPath, obstacles: { Obstacle })
	for index, fork in obstacles do
		if fork.Kind ~= "Fork" or isStraight(path, fork.At) then
			continue
		end
		fork.Kind = "Boost"
		for otherIndex, other in obstacles do
			if other.Kind ~= "Fork" and otherIndex ~= index and isStraight(path, other.At) then
				fork.Kind, other.Kind = other.Kind, "Fork"
				break
			end
		end
	end
end

local function placeObstacles(path: TrackPath.TrackPath, lapLength: number, shortcut: Shortcut, dice: Dice): ({ Obstacle }, { number })
	local rule = ScrapRaceConfig.Slots
	local places = {}
	local start = ScrapRaceConfig.StartLine
	for distance = start + rule.First, start + lapLength - rule.Last, rule.Spacing do
		local at = distance + dice.number(-rule.Jitter, rule.Jitter)
		if math.abs(at - shortcut.From) > rule.JunctionClear and math.abs(at - shortcut.To) > rule.JunctionClear then
			table.insert(places, at)
		end
	end
	shuffle(places, dice)
	local zones = {}
	for _ = 1, ZONES do
		table.insert(zones, table.remove(places) :: number)
	end
	table.sort(zones)
	-- Todos os tipos aparecem; depois, repete em outra ordem.
	local kinds: { Kind } = {}
	while #kinds < #places do
		local round = table.clone(ScrapRaceLayout.Kinds)
		shuffle(round, dice)
		table.move(round, 1, #round, #kinds + 1, kinds)
	end
	local obstacles: { Obstacle } = {}
	for index, at in places do
		obstacles[index] = { Kind = kinds[index], At = at, Side = if dice.pick(2) == 1 then 1 else -1 }
	end
	straightenForks(path, obstacles)
	table.sort(obstacles, function(a: Obstacle, b: Obstacle)
		return a.At < b.At
	end)
	return obstacles, zones
end

function ScrapRaceLayout.generate(seed: number): Layout
	local dice = newDice(seed)
	for try = 1, MAX_TRIES do
		-- A última tentativa usa os cantos sem mudança, que sempre servem.
		local path, lapLength, corners = tracePath(if try < MAX_TRIES then dice else nil)
		local shortcut = if isSound(path, lapLength, corners) then findShortcut(path, lapLength, corners) else nil
		if shortcut then
			local obstacles, zones = placeObstacles(path, lapLength, shortcut, dice)
			local shortcuts = {}
			for lap = 0, ScrapRaceConfig.Laps - 1 do
				local copy = table.clone(shortcut)
				copy.From += lap * lapLength
				copy.To += lap * lapLength
				shortcuts[lap + 1] = copy
			end
			return {
				Path = path,
				LapLength = lapLength,
				Finish = ScrapRaceConfig.StartLine + ScrapRaceConfig.Laps * lapLength,
				Obstacles = obstacles,
				Shortcuts = shortcuts,
				Zones = zones,
			}
		end
	end
	error("nenhum circuito serve")
end

-- O ponto do chão a essa distância, com -Z para onde se corre.
function ScrapRaceLayout.frameAt(layout: Layout, distance: number): CFrame
	return CFrame.new(0, ScrapRaceLayout.SurfaceY, 0) * layout.Path:frameAt(distance)
end

function ScrapRaceLayout.gridSlot(layout: Layout, index: number): CFrame
	local track = MatchConfig.Track
	local column = (index - 1) % track.GridColumns
	local row = (index - 1) // track.GridColumns
	local side = (column - (track.GridColumns - 1) / 2) * track.GridColumnSpacing
	return ScrapRaceLayout.frameAt(layout, ScrapRaceConfig.StartLine - track.GridFirstRow - row * track.GridRowSpacing) * CFrame.new(side, 0, 0)
end

return ScrapRaceLayout
