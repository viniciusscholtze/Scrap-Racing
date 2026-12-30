-- Monta a descida do ferro-velho, com as fileiras sorteadas por ScrapHillLayout, e a desmonta na próxima.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local ScrapHillConfig = require(ReplicatedStorage.Shared.Config.ScrapHillConfig)
local ScrapHillLayout = require(ReplicatedStorage.Shared.Race.ScrapHillLayout)
local ScrapRaceConfig = require(ReplicatedStorage.Shared.Config.ScrapRaceConfig)
local PropService = require(script.Parent.PropService)
local ScrapMachines = require(script.Parent.ScrapMachines)
local SlopeBuilder = require(script.Parent.SlopeBuilder)
local WorldParts = require(script.Parent.WorldParts)

local ScrapHillBuilder = {}

local GROUP = "ScrapHill" -- dos barris e das pilhas, no PropService
local GROUND_STEP = 1000
local YARD_LIFT, ENTRY = 0.05, 200 -- quanto a terra fica acima do campo, e em que distância sobe até lá
local WALL, WALL_STEP = 6, 60
local ARCH_HEIGHT = 50
local rgb = Color3.fromRGB
local block = WorldParts.block
local EARTH = rgb(104, 84, 64)
local JUNK = { rgb(134, 86, 58), rgb(66, 116, 122), rgb(180, 48, 40), rgb(125, 130, 134), rgb(52, 98, 160), rgb(200, 160, 60) }

local folder: Folder? = nil

local builders: { [string]: (ground: CFrame, parent: Instance) -> () } = {
	Barrels = function(ground)
		for index = -1, 1 do
			PropService.addBarrel(ground * CFrame.new(index * 9, 0, math.abs(index) * -6), GROUP)
		end
	end,
	Pile = function(ground)
		ScrapMachines.pile(ground, 4, GROUP)
	end,
	Wreck = function(ground, parent)
		ScrapMachines.wreck(ground, JUNK[math.floor(math.abs(ground.X)) % #JUNK + 1], parent)
	end,
	Kicker = function(ground, parent)
		local config = ScrapRaceConfig.Kicker
		ScrapMachines.kicker(ground, config.Width, config.Length, config.Angle, parent)
	end,
	Hammer = function(ground, parent)
		ScrapMachines.hammer(ground, ScrapHillConfig.Hammer.Reach, ScrapHillConfig.Hammer.Speed, parent)
	end,
}

-- O chão de terra depois da descida, um fio acima do campo, e os muros de sucata dos dois lados.
local function buildFlat(parent: Instance)
	local config = ScrapHillConfig
	local last = ScrapHillLayout.Path.length
	-- A entrada sobe YARD_LIFT aos poucos: um degrau, mesmo desse tamanho, derruba um carrinho a 250 studs/s.
	local rise = YARD_LIFT * 3
	local entry = ScrapHillLayout.frameAt(config.WallFrom - ENTRY) * CFrame.new(0, YARD_LIFT - rise, 0) * CFrame.Angles(math.atan(rise / ENTRY), 0, 0)
	block("Yard", Vector3.new(config.Width, 1, ENTRY), entry * CFrame.new(0, -0.5, -ENTRY / 2), EARTH, Enum.Material.Ground, parent)
	for from = config.WallFrom, last, GROUND_STEP do
		local length = math.min(GROUND_STEP, last - from)
		block("Yard", Vector3.new(config.Width, 1, length), ScrapHillLayout.frameAt(from + length / 2) * CFrame.new(0, YARD_LIFT - 0.5, 0), EARTH, Enum.Material.Ground, parent)
	end
	for distance = config.WallFrom, last, WALL_STEP do
		for _, side in { -1, 1 } do
			local index = distance // WALL_STEP + side
			local height = config.WallHeight + (index % 3) * 8
			block("ScrapWall", Vector3.new(WALL + (index % 2) * 6, height, WALL_STEP + 1), ScrapHillLayout.frameAt(distance) * CFrame.new(side * (config.Width / 2 + 6), height / 2, 0), JUNK[index % #JUNK + 1], Enum.Material.CorrodedMetal, parent)
		end
	end
end

function ScrapHillBuilder.clear()
	PropService.clear(GROUP)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

function ScrapHillBuilder.build(layout: ScrapHillLayout.Layout)
	ScrapHillBuilder.clear()
	local created = Instance.new("Folder")
	created.Name = "ScrapHill"
	created.Parent = workspace
	folder = created
	SlopeBuilder.build(ScrapHillLayout.Base, ScrapHillConfig.Width, {
		Name = "ScrapSlope",
		Color = rgb(122, 98, 76),
		Material = Enum.Material.Ground,
		RockColor = rgb(134, 86, 58),
		RockMaterial = Enum.Material.CorrodedMetal,
	}, created)
	buildFlat(created)
	for _, obstacle in layout.Obstacles do
		local ground = ScrapHillLayout.frameAt(obstacle.At) * CFrame.new(obstacle.Side, 0.05, 0)
		builders[obstacle.Kind](ground, created)
	end
	local finish = ScrapHillLayout.frameAt(ScrapHillLayout.Finish)
	WorldParts.checkers("ScrapHillFinish", ScrapHillConfig.Width, 20, finish * CFrame.new(0, 0.08, 0), created)
	WorldParts.arch("ScrapHillArch", ScrapHillConfig.Width, ARCH_HEIGHT, finish, rgb(255, 170, 40), created)
	assert(BuildConfig.PlotCount * BuildConfig.PlotSpacing < ScrapHillConfig.Width, "a descida não comporta a largada")
end

return ScrapHillBuilder
