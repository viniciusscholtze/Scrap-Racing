--[[
	Monta no mundo o circuito sorteado por ScrapRaceLayout, e o desmonta quando a próxima corrida sorteia
	outro. O que foi destruído em uma corrida continua destruído até ela acabar.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ScrapRaceConfig = require(ReplicatedStorage.Shared.Config.ScrapRaceConfig)
local ScrapRaceLayout = require(ReplicatedStorage.Shared.Race.ScrapRaceLayout)
local PropService = require(script.Parent.PropService)
local ScrapMachines = require(script.Parent.ScrapMachines)
local TrackPieces = require(script.Parent.TrackPieces)
local WorldParts = require(script.Parent.WorldParts)

local ScrapRaceBuilder = {}

local GROUP = "ScrapRace" -- dos barris e das pilhas, no PropService
local WALL = 5
local WALL_STEP = 30
local HALF = ScrapRaceConfig.Width / 2
local ARCH_HEIGHT = 44
local YARD = Vector3.new(1950, 1, 1500)
local HEAP_CLEARANCE = 60 -- dos enfeites até o muro
local rgb = Color3.fromRGB
local block = WorldParts.block
local RUST, DARK, CHECK, YELLOW = rgb(134, 86, 58), rgb(70, 66, 62), rgb(255, 170, 40), rgb(235, 185, 45)
local JUNK = { rgb(134, 86, 58), rgb(66, 116, 122), rgb(180, 48, 40), rgb(125, 130, 134), rgb(52, 98, 160), rgb(200, 160, 60) }

type Layout = ScrapRaceLayout.Layout

local folder: Folder? = nil

local function flat(position: Vector3): Vector3
	return Vector3.new(position.X, 0, position.Z)
end

-- Distância de um ponto até a linha do meio do atalho, vista de cima, e quanto dela já passou (0 a 1).
local function fromShortcut(shortcut: ScrapRaceLayout.Shortcut, position: Vector3): (number, number)
	local way = shortcut.B - shortcut.A
	local share = (flat(position) - shortcut.A):Dot(way) / way:Dot(way)
	return (shortcut.A + way * math.clamp(share, 0, 1) - flat(position)).Magnitude, share
end

local function fromMain(layout: Layout, position: Vector3): number
	return select(2, layout.Path:locate(position, layout.LapLength / 2, layout.LapLength)) :: number
end

-- O chão de terra em volta e no meio do circuito. Uma Part não passa de 2048 studs, por isso são duas.
local function buildYard(parent: Instance)
	local center = ScrapRaceConfig.Center
	for _, side in { -1, 1 } do
		local place = CFrame.new(center.X, ScrapRaceLayout.SurfaceY - 1.3, center.Z + side * YARD.Z / 2)
		block("Yard", YARD, place, rgb(104, 84, 64), Enum.Material.Ground, parent)
	end
end

local function buildRoad(layout: Layout, parent: Instance)
	local path = layout.Path
	for index, section in path.sections do
		-- Só uma volta. O primeiro trecho é um pedaço do último: a reta da largada, inteira.
		if index > 1 and section.Start < layout.LapLength then
			TrackPieces.floor(path, index, ScrapRaceLayout.SurfaceY, ScrapRaceConfig.Width, ScrapRaceConfig.CornerStep, parent)
		end
	end
	local shortcut = layout.Shortcuts[1]
	for distance = WALL_STEP / 2, layout.LapLength, WALL_STEP do
		for _, side in { -1, 1 } do
			local place = ScrapRaceLayout.frameAt(layout, distance) * CFrame.new(side * (HALF + WALL / 2), 0, 0)
			-- As bocas do atalho ficam abertas.
			if fromShortcut(shortcut, place.Position) > shortcut.HalfWidth + 12 then
				local height = ScrapRaceConfig.WallHeight + (if (distance // WALL_STEP) % 3 == 0 then 6 else 0)
				block("ScrapWall", Vector3.new(WALL, height, 43), place * CFrame.new(0, height / 2 - 1, 0), JUNK[(distance // WALL_STEP) % #JUNK + 1], Enum.Material.CorrodedMetal, parent)
			end
		end
	end
	local line = ScrapRaceLayout.frameAt(layout, ScrapRaceConfig.StartLine)
	WorldParts.checkers("LapLine", ScrapRaceConfig.Width, 10, line, parent)
	WorldParts.arch("LapArch", ScrapRaceConfig.Width, ARCH_HEIGHT, line, CHECK, parent)
end

local function buildShortcut(layout: Layout, parent: Instance)
	local shortcut = layout.Shortcuts[1]
	local lift = Vector3.new(0, ScrapRaceLayout.SurfaceY, 0)
	local start = CFrame.lookAt(shortcut.A + lift, shortcut.B + lift)
	local length = (shortcut.B - shortcut.A).Magnitude
	local width = shortcut.HalfWidth * 2
	-- Um pouco abaixo da pista, para os dois chãos não piscarem onde se cruzam.
	block("ShortcutFloor", Vector3.new(width + 24, 2, length), start * CFrame.new(0, -1.06, -length / 2), DARK, Enum.Material.DiamondPlate, parent)
	for distance = 10, length, 20 do
		for _, side in { -1, 1 } do
			local place = start * CFrame.new(side * (shortcut.HalfWidth + 2), 0, -distance)
			if fromMain(layout, place.Position) > HALF + WALL then
				block("ShortcutWall", Vector3.new(4, 20, 21), place * CFrame.new(0, 9, 0), RUST, Enum.Material.CorrodedMetal, parent)
			end
		end
	end
	ScrapMachines.boost(start * CFrame.new(0, 0, -length * 0.3), 20, 60, parent)
	ScrapMachines.press(start * CFrame.new(0, 0, -length / 2), ScrapRaceConfig.ShortcutPress, 0, parent)
	-- Dois barris de cada lado: dá para passar pelo meio.
	for _, share in { 0.4, 0.64 } do
		for _, side in { -1, 1 } do
			PropService.addBarrel(start * CFrame.new(side * 24, 0, -length * share), GROUP)
		end
	end
	-- Placa na entrada, para o atalho ser visto de longe.
	for _, side in { -1, 1 } do
		local arrow = start * CFrame.new(side * 9, 34, -110) * CFrame.Angles(0, 0, side * math.rad(-40))
		block("ShortcutSign", Vector3.new(26, 5, 3), arrow, YELLOW, Enum.Material.Neon, parent).CanCollide = false
	end
end

-- Um carro velho amassado, sobre o qual não dá para passar.
local function wreck(ground: CFrame, color: Color3, parent: Instance)
	block("Wreck", Vector3.new(44, 7, 17), ground * CFrame.new(0, 3.5, 0), color, Enum.Material.CorrodedMetal, parent)
	block("Wreck", Vector3.new(22, 7, 15), ground * CFrame.new(-2, 10, 0) * CFrame.Angles(0, 0, math.rad(4)), color, Enum.Material.CorrodedMetal, parent)
	for _, x in { -14, 14 } do
		local wheel = block("Wreck", Vector3.new(19, 8, 8), ground * CFrame.new(x, 3.4, 0) * CFrame.Angles(0, math.rad(90), 0), rgb(30, 30, 32), Enum.Material.Rubber, parent)
		wheel.Shape = Enum.PartType.Cylinder
	end
end

-- As posições seguem as faixas ocupadas que ScrapRaceLayout confere: mude os dois juntos.
local builders: { [string]: (at: (x: number, ahead: number) -> CFrame, side: number, parent: Instance) -> () } = {
	Wrecks = function(at, side, parent)
		wreck(at(side * 63, 0), JUNK[2], parent)
		wreck(at(side * -63, 85), JUNK[3], parent)
	end,
	Barrels = function(at, side)
		for index = -1, 1 do
			PropService.addBarrel(at(side * 27 + index * 7, math.abs(index) * 6), GROUP)
			PropService.addBarrel(at(side * -68 + index * 7, math.abs(index) * 6), GROUP)
		end
	end,
	Boost = function(at, _, parent)
		local config = ScrapRaceConfig.Boost
		for _, x in { -45, 45 } do
			ScrapMachines.boost(at(x, 0), config.Width, config.Length, parent)
		end
	end,
	Kicker = function(at, side, parent)
		local config = ScrapRaceConfig.Kicker
		ScrapMachines.kicker(at(side * 45, 0), config.Width, config.Length, config.Angle, parent)
		for index = -1, 1 do
			PropService.addBarrel(at(side * 45 + index * 8, 95), GROUP)
		end
	end,
	Hammer = function(at, side, parent)
		local config = ScrapRaceConfig.Hammer
		ScrapMachines.hammer(at(side * 50, 0), config.Reach, config.Speed * side, parent)
	end,
	Press = function(at, side, parent)
		ScrapMachines.press(at(side * 47, 0), ScrapRaceConfig.Press, if side > 0 then 0 else 1.2, parent)
	end,
	Pile = function(at, side)
		ScrapMachines.pile(at(side * 34, 0), 4, GROUP)
		ScrapMachines.pile(at(side * 48, 30), 3, GROUP)
	end,
	-- Dois caminhos separados por um muro: impulso com barris de um lado, livre do outro.
	Fork = function(at, side, parent)
		for ahead = -70, 70, 20 do
			block("ForkWall", Vector3.new(6, 12, 21), at(0, ahead) * CFrame.new(0, 5, 0), RUST, Enum.Material.CorrodedMetal, parent)
		end
		block("ForkSign", Vector3.new(8, 24, 4), at(0, -82) * CFrame.new(0, 12, 0), YELLOW, Enum.Material.Neon, parent)
		-- Um bico na frente do muro: quem bate nele escorrega para um dos lados, em vez de parar de frente.
		for _, x in { -1, 1 } do
			block("ForkNose", Vector3.new(3, 8, 30), at(x * 7, -93) * CFrame.Angles(0, -x * math.rad(28), 0) * CFrame.new(0, 3, 0), YELLOW, Enum.Material.DiamondPlate, parent)
		end
		ScrapMachines.boost(at(side * 46, -30), 24, 70, parent)
		for index = -1, 1 do
			PropService.addBarrel(at(side * 45 + index * 8, 70), GROUP)
		end
	end,
}

-- Montes de sucata e guindastes por fora dos muros, só de enfeite.
local function buildScenery(layout: Layout, parent: Instance)
	local random = Random.new(math.floor(layout.LapLength * 100))
	local shortcut = layout.Shortcuts[1]
	for distance = 40, layout.LapLength, 95 do
		local side = if (distance // 95) % 2 == 0 then 1 else -1
		local place = ScrapRaceLayout.frameAt(layout, distance) * CFrame.new(side * (HALF + HEAP_CLEARANCE), 0, 0)
		if fromMain(layout, place.Position) < HALF + HEAP_CLEARANCE - 5 or fromShortcut(shortcut, place.Position) < shortcut.HalfWidth + 40 then
			continue
		end
		if (distance // 95) % 7 == 0 then
			block("Crane", Vector3.new(8, 120, 8), place * CFrame.new(0, 60, 0), YELLOW, Enum.Material.Metal, parent)
			block("Crane", Vector3.new(90, 6, 6), place * CFrame.new(-side * 30, 116, 0), YELLOW, Enum.Material.Metal, parent)
			block("Crane", Vector3.new(1, 46, 1), place * CFrame.new(-side * 66, 90, 0), DARK, Enum.Material.Metal, parent)
			block("Crane", Vector3.new(20, 8, 10), place * CFrame.new(-side * 66, 64, 0), JUNK[random:NextInteger(1, #JUNK)], Enum.Material.CorrodedMetal, parent)
		else
			for _ = 1, 2 do
				local size = Vector3.new(random:NextInteger(18, 34), random:NextInteger(18, 60), random:NextInteger(18, 34))
				local spot = place * CFrame.new(random:NextNumber(-8, 8), size.Y / 2, random:NextNumber(-20, 20)) * CFrame.Angles(0, random:NextNumber(-0.4, 0.4), 0)
				block("Heap", size, spot, JUNK[random:NextInteger(1, #JUNK)], Enum.Material.CorrodedMetal, parent).CastShadow = false
			end
		end
	end
end

function ScrapRaceBuilder.clear()
	PropService.clear(GROUP)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

function ScrapRaceBuilder.build(layout: Layout): Folder
	ScrapRaceBuilder.clear()
	local created = Instance.new("Folder")
	created.Name = "ScrapRace"
	-- Já no mundo: o martelo e as caixas são simulados desde o começo.
	created.Parent = workspace
	folder = created
	buildYard(created)
	buildRoad(layout, created)
	buildShortcut(layout, created)
	for _, obstacle in layout.Obstacles do
		local function at(x: number, ahead: number): CFrame
			return ScrapRaceLayout.frameAt(layout, obstacle.At + ahead) * CFrame.new(x, 0, 0)
		end
		builders[obstacle.Kind](at, obstacle.Side, created)
	end
	buildScenery(layout, created)
	return created
end

return ScrapRaceBuilder
