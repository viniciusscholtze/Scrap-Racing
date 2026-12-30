--[[
	Monta por código o ferro-velho de teste livre: impulsos, rampas de salto, pilhas, barris, martelos,
	prensas e o muro do fim. A corrida acontece em outro lugar (ScrapRaceBuilder).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local ScrapyardConfig = require(ReplicatedStorage.Shared.Config.ScrapyardConfig)
local PropService = require(script.Parent.PropService)
local ScrapMachines = require(script.Parent.ScrapMachines)
local WorldParts = require(script.Parent.WorldParts)

local ScrapyardBuilder = {}

local block, spread = WorldParts.block, ScrapMachines.spread
local rgb = Color3.fromRGB
local RUST = rgb(134, 86, 58)
local JUNK = { rgb(134, 86, 58), rgb(66, 116, 122), rgb(180, 48, 40), rgb(125, 130, 134), rgb(52, 98, 160), rgb(200, 160, 60) }
local WALL = 6

local surfaceY = BuildConfig.Field.Y + ScrapyardConfig.Height
local start = CFrame.new(ScrapyardConfig.Center.X, surfaceY, ScrapyardConfig.Center.StartZ)

-- Um ponto do chão: distância da largada e deslocamento para a direita.
local function at(distance: number, x: number): CFrame
	return start * CFrame.new(x, 0, -distance)
end

local function buildGround(parent: Instance)
	local config = ScrapyardConfig
	local middle = at(config.Length / 2, 0)
	block("Ground", Vector3.new(config.Width, 2, config.Length), middle * CFrame.new(0, -1, 0), rgb(116, 98, 80), Enum.Material.Ground, parent)
	local height = config.WallHeight
	for _, side in { -1, 1 } do
		local offset = CFrame.new(side * (config.Width + WALL) / 2, height / 2, 0)
		block("Wall", Vector3.new(WALL, height, config.Length + WALL * 2), middle * offset, RUST, Enum.Material.CorrodedMetal, parent)
	end
	for _, distance in { -WALL / 2, config.Length + WALL / 2 } do
		block("Wall", Vector3.new(config.Width, height, WALL), at(distance, 0) * CFrame.new(0, height / 2, 0), RUST, Enum.Material.CorrodedMetal, parent)
	end
	-- Fardos de sucata empilhados por fora dos muros, só de enfeite.
	local random = Random.new(7) -- sempre os mesmos
	for index = 1, 60 do
		local side = if index % 2 == 0 then 1 else -1
		local size = Vector3.new(random:NextInteger(18, 34), random:NextInteger(30, 78), random:NextInteger(18, 36))
		local place = at(random:NextNumber(20, config.Length - 20), side * (config.Width / 2 + WALL + 22))
		local bale = block("Bale", size, place * CFrame.new(0, size.Y / 2, 0) * CFrame.Angles(0, random:NextNumber(-0.3, 0.3), 0), JUNK[random:NextInteger(1, #JUNK)], Enum.Material.CorrodedMetal, parent)
		bale.CastShadow = false
	end
end

local function buildBoosts(parent: Instance)
	local config = ScrapyardConfig.Boosts
	for _, x in spread(config.Count, config.Spacing) do
		ScrapMachines.boost(at(config.At + config.Length / 2, x), config.Width, config.Length, parent)
	end
end

local function buildPiles()
	local config = ScrapyardConfig.Piles
	for index = 1, config.Count do
		ScrapMachines.pile(at(config.At, config.FirstX + (index - 1) * config.Spacing), config.Rows)
	end
end

local function buildKickers(parent: Instance)
	local config = ScrapyardConfig.Kickers
	for index = 1, config.Count do
		ScrapMachines.kicker(at(config.At, config.FirstX + (index - 1) * config.Spacing), config.Width, config.Length, config.Angle, parent)
	end
end

local function buildBarrels()
	local config = ScrapyardConfig.Barrels
	for row = 1, config.Rows do
		-- Fileiras alternadas, para não haver um corredor livre.
		local shift = if row % 2 == 0 then config.ColumnSpacing / 2 else 0
		for column, x in spread(config.Columns, config.ColumnSpacing) do
			if column < config.Columns or shift == 0 then
				PropService.addBarrel(at(config.At + (row - 1) * config.RowSpacing, x + shift))
			end
		end
	end
	local last = ScrapyardConfig.WallBarrels
	for _, x in spread(last.Count, last.Spacing) do
		PropService.addBarrel(at(ScrapyardConfig.Length - last.FromEnd, x))
	end
end

local function buildHammers(parent: Instance)
	local config = ScrapyardConfig.Hammers
	for index, x in spread(config.Count, config.Spacing) do
		ScrapMachines.hammer(at(config.At, x), config.Reach, config.Speed * (if index % 2 == 0 then -1 else 1), parent)
	end
end

local function buildPresses(parent: Instance)
	local config = ScrapyardConfig.Presses
	for index, x in spread(config.Count, config.Spacing) do
		ScrapMachines.press(at(config.At, x), config, index * 1.1, parent)
	end
end

function ScrapyardBuilder.build()
	local folder = Instance.new("Folder")
	folder.Name = "Scrapyard"
	folder.Parent = workspace
	buildGround(folder)
	buildBoosts(folder)
	buildPiles()
	buildKickers(folder)
	buildBarrels()
	buildHammers(folder)
	buildPresses(folder)
end

-- Onde fica o centro do chão da vaga quando o veículo larga aqui.
function ScrapyardBuilder.startPoint(plotX: number, lowest: number): CFrame
	return at(ScrapyardConfig.SpawnAt, plotX) * CFrame.new(0, ScrapyardConfig.SpawnClearance - lowest, 0)
end

return ScrapyardBuilder
