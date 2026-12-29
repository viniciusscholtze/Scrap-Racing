--[[
	Monta por código o ferro-velho provisório: impulsos, rampas de salto, pilhas, barris, martelos,
	prensas e o muro do fim. É a primeira versão do mapa 8.1 do documento mestre, sem corrida ainda.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local ScrapyardConfig = require(ReplicatedStorage.Shared.Config.ScrapyardConfig)
local EffectNet = require(script.Parent.Parent.Net.EffectNet)
local DamageService = require(script.Parent.Parent.Vehicle.DamageService)
local PropService = require(script.Parent.PropService)
local WorldParts = require(script.Parent.WorldParts)

local ScrapyardBuilder = {}

local block, paint = WorldParts.block, WorldParts.paint
local rgb = Color3.fromRGB
local RUST, YELLOW, BLACK, RED = rgb(134, 86, 58), rgb(235, 185, 45), rgb(35, 35, 38), rgb(200, 60, 50)
local JUNK = { rgb(134, 86, 58), rgb(66, 116, 122), rgb(180, 48, 40), rgb(125, 130, 134), rgb(52, 98, 160), rgb(200, 160, 60) }
local WALL = 6
local PRESS_FALL = 0.18 -- segundos

local surfaceY = BuildConfig.Field.Y + ScrapyardConfig.Height
local start = CFrame.new(ScrapyardConfig.Center.X, surfaceY, ScrapyardConfig.Center.StartZ)

-- Um ponto do chão: distância da largada e deslocamento para a direita.
local function at(distance: number, x: number): CFrame
	return start * CFrame.new(x, 0, -distance)
end

-- Posições em fila, centradas, de count em count.
local function spread(count: number, spacing: number): { number }
	local result = {}
	for index = 1, count do
		result[index] = (index - (count + 1) / 2) * spacing
	end
	return result
end

-- Listras amarelas e pretas em volta de um perigo.
local function hazardStripes(center: CFrame, width: number, depth: number, parent: Instance)
	local count = width // 10
	for index, x in spread(count, 10) do
		for _, side in { -1, 1 } do
			paint("Stripe", Vector3.new(10, 0.1, 5), center * CFrame.new(x, 0, side * (depth / 2 + 2.5)), if index % 2 == 0 then YELLOW else BLACK, parent)
		end
	end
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
		local center = at(config.At + config.Length / 2, x)
		local pad = paint("Boost", Vector3.new(config.Width, 0.1, config.Length), center, rgb(40, 170, 220), parent)
		pad.Material = Enum.Material.Neon
		pad.Transparency = 0.35
		CollectionService:AddTag(pad, "BoostPad")
		for step = 1, 4 do
			for _, side in { -1, 1 } do
				local arrow = center * CFrame.new(side * 3.2, 0.06, config.Length / 2 - step * 18) * CFrame.Angles(0, side * math.rad(40), 0)
				paint("BoostArrow", Vector3.new(9, 0.1, 2), arrow, rgb(240, 250, 255), parent)
			end
		end
	end
end

local function buildPiles()
	local config = ScrapyardConfig.Piles
	local size = 3 -- lado do Crate; as de papelão são um pouco menores
	for index = 1, config.Count do
		local boxes = {}
		for row = 1, config.Rows do
			local count = config.Rows - row + 2
			for _, x in spread(count, size + 0.3) do
				local catalog = if (row + #boxes) % 3 == 0 then "CardboardBox" else "Crate"
				local half = if catalog == "Crate" then 1.5 else 1.25
				-- Caixas de papelão só no alto, para a pilha ficar de pé.
				if catalog == "CardboardBox" and row < config.Rows then
					catalog, half = "Crate", 1.5
				end
				local ground = at(config.At, config.FirstX + (index - 1) * config.Spacing)
				table.insert(boxes, { Catalog = catalog, Home = ground * CFrame.new(x, (row - 1) * size + half + 0.02, 0) })
			end
		end
		PropService.addPile(boxes)
	end
end

local function buildKickers(parent: Instance)
	local config = ScrapyardConfig.Kickers
	local angle = math.rad(config.Angle)
	local height, run = config.Length * math.sin(angle), config.Length * math.cos(angle)
	for index = 1, config.Count do
		local x = config.FirstX + (index - 1) * config.Spacing
		local wedge = Instance.new("WedgePart")
		wedge.Name = "Kicker"
		wedge.Anchored = true
		wedge.Size = Vector3.new(config.Width, height, run)
		-- A parte alta da cunha fica em +Z; virada, ela fica para onde os carros vão.
		wedge.CFrame = at(config.At, x) * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, math.pi, 0)
		wedge.Color = YELLOW
		wedge.Material = Enum.Material.DiamondPlate
		wedge.Parent = parent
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

-- Um motor de física gira o martelo: assim ele empurra de verdade o que encontra.
local function buildHammers(parent: Instance)
	local config = ScrapyardConfig.Hammers
	for index, x in spread(config.Count, config.Spacing) do
		local center = at(config.At, x)
		local post = block("HammerPost", Vector3.new(8, 14, 8), center * CFrame.new(0, 7, 0), BLACK, Enum.Material.Metal, parent)
		local arm = block("HammerArm", Vector3.new(config.Reach * 2, 3, 4), center * CFrame.new(0, 3, 0), YELLOW, Enum.Material.DiamondPlate, parent)
		for _, side in { -1, 1 } do
			local head = block("HammerHead", Vector3.new(9, 7, 10), arm.CFrame * CFrame.new(side * config.Reach, 1, 0), RED, Enum.Material.Metal, parent)
			head.CustomPhysicalProperties = PhysicalProperties.new(8, 0.3, 0.2)
			head.Anchored = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = arm, head
			weld.Parent = head
			CollectionService:AddTag(head, "ReplayProp")
		end
		arm.CustomPhysicalProperties = PhysicalProperties.new(8, 0.3, 0.2)
		CollectionService:AddTag(arm, "ReplayProp")
		local onPost, onArm = Instance.new("Attachment"), Instance.new("Attachment")
		-- O eixo da dobradiça é o X do Attachment: aqui ele aponta para cima.
		local upright = CFrame.Angles(0, 0, math.rad(90))
		onPost.CFrame = CFrame.new(0, -4, 0) * upright
		onArm.CFrame = upright
		onPost.Parent, onArm.Parent = post, arm
		local hinge = Instance.new("HingeConstraint")
		hinge.Attachment0, hinge.Attachment1 = onPost, onArm
		hinge.ActuatorType = Enum.ActuatorType.Motor
		hinge.MotorMaxTorque = math.huge
		hinge.AngularVelocity = config.Speed * (if index % 2 == 0 then -1 else 1)
		hinge.Parent = post
		local ignore = Instance.new("NoCollisionConstraint")
		ignore.Part0, ignore.Part1 = post, arm
		ignore.Parent = post
		arm.Anchored = false
		for distance = 0, 7 do
			local ringAt = center * CFrame.Angles(0, distance * math.pi / 4, 0) * CFrame.new(0, 0, config.Reach + 8)
			paint("Stripe", Vector3.new(24, 0.1, 3), ringAt, YELLOW, parent)
		end
	end
end

local function runPress(plate: Part, ground: CFrame, delaySeconds: number)
	local config = ScrapyardConfig.Presses
	local thickness = config.Size.Y
	local up = ground * CFrame.new(0, config.Height + thickness / 2, 0)
	local down = ground * CFrame.new(0, thickness / 2 + 1, 0)
	task.wait(delaySeconds)
	while plate.Parent do
		plate.CFrame = up
		task.wait(config.OpenSeconds - 0.8)
		-- Aviso: treme antes de cair.
		for tick = 1, 8 do
			plate.CFrame = up * CFrame.new(0, if tick % 2 == 0 then 0.8 else -0.8, 0)
			task.wait(0.1)
		end
		local startedAt = os.clock()
		while os.clock() - startedAt < PRESS_FALL do
			plate.CFrame = up:Lerp(down, ((os.clock() - startedAt) / PRESS_FALL) ^ 2)
			task.wait()
		end
		plate.CFrame = down
		local zone = Vector3.new(config.Size.X, 16, config.Size.Z)
		EffectNet.slam({ Position = ground.Position, Size = zone })
		DamageService.crush(ground * CFrame.new(0, zone.Y / 2, 0), zone, config.Power)
		task.wait(config.ClosedSeconds)
		for step = 1, 20 do
			plate.CFrame = down:Lerp(up, step / 20)
			task.wait(0.05)
		end
	end
end

local function buildPresses(parent: Instance)
	local config = ScrapyardConfig.Presses
	for index, x in spread(config.Count, config.Spacing) do
		local ground = at(config.At, x)
		local size = config.Size
		local plate = block("PressPlate", size, ground * CFrame.new(0, config.Height, 0), RED, Enum.Material.DiamondPlate, parent)
		plate.CanCollide = false -- quem está embaixo é danificado pelo servidor, não empurrado
		CollectionService:AddTag(plate, "ReplayProp")
		for _, side in { -1, 1 } do
			block("PressPost", Vector3.new(6, config.Height + 24, 10), ground * CFrame.new(side * (size.X / 2 + 4), (config.Height + 24) / 2, 0), BLACK, Enum.Material.Metal, parent)
		end
		block("PressBeam", Vector3.new(size.X + 14, 8, 14), ground * CFrame.new(0, config.Height + 24, 0), YELLOW, Enum.Material.Metal, parent)
		paint("PressFloor", Vector3.new(size.X, 0.1, size.Z), ground, rgb(70, 60, 55), parent)
		hazardStripes(ground, size.X, size.Z, parent)
		task.spawn(runPress, plate, ground, index * 1.1)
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
