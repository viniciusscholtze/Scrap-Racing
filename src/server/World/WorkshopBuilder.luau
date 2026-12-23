--[[
	Monta por código a oficina provisória: chão, vagas, rampa, lago, descida e campo.
	Os mapas definitivos (Fase 7) serão modelados no Studio e não passam por aqui.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local WaterVolumes = require(ReplicatedStorage.Shared.Vehicle.WaterVolumes)
local WorldParts = require(script.Parent.WorldParts)

local SEAM_OVERLAP = 12

local WorkshopBuilder = {}

local block = WorldParts.block

local function buildPlot(index: number, parent: Instance): Model
	local size = BuildConfig.PlotSize
	local x = (index - (BuildConfig.PlotCount + 1) / 2) * BuildConfig.PlotSpacing
	local plot = Instance.new("Model")
	plot.Name = `Plot{index}`

	local floor = block(
		"Floor",
		Vector3.new(size.X, 0.4, size.Z),
		CFrame.new(x, 0, 0),
		Color3.fromRGB(95, 100, 108),
		Enum.Material.Concrete,
		plot
	)
	plot.PrimaryPart = floor

	-- Faixa que mostra para onde o veículo vai andar.
	block(
		"FrontLine",
		Vector3.new(size.X, 0.5, 1),
		CFrame.new(x, 0, -size.Z / 2 - 0.5),
		Color3.fromRGB(255, 170, 40),
		Enum.Material.Neon,
		plot
	)

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "Spawn"
	spawnPad.Anchored = true
	spawnPad.Size = Vector3.new(6, 0.4, 6)
	spawnPad.CFrame = CFrame.new(x, 0, size.Z / 2 + 6)
	spawnPad.Color = Color3.fromRGB(70, 75, 82)
	spawnPad.Duration = 0
	spawnPad.Parent = plot

	for _, name in { "Pieces", "Connections" } do
		local folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = plot
	end
	plot.Parent = parent
	return plot
end

-- Um trecho de ladeira; surface fica na borda de cima, com -Z apontando para baixo. Em uma curva que vai
-- ficando plana, as pontas esticadas ficam enterradas no trecho vizinho. Sem isso, as rodas tropeçam
-- na quina de cada emenda quando passam muito rápido.
local function slope(name: string, width: number, length: number, surface: CFrame, isFirst: boolean, color: Color3, material: Enum.Material, parent: Instance)
	local back = if isFirst then 0 else SEAM_OVERLAP
	local size = Vector3.new(width, 2, length + back + SEAM_OVERLAP)
	block(name, size, surface * CFrame.new(0, -1, back - size.Z / 2), color, material, parent)
end

-- Devolve o topo da rampa.
local function buildRamp(width: number, parent: Instance): CFrame
	local ramp = BuildConfig.TestRamp
	local color = Color3.fromRGB(120, 95, 75)
	-- point é a borda de baixo do último trecho. Cada trecho começa onde o anterior termina.
	local point = Vector3.new(0, 0, ramp.StartZ)
	local function addSlope(degrees: number, length: number): CFrame
		-- -Z local aponta ladeira abaixo; Y local sai da superfície.
		local surface = CFrame.new(point) * CFrame.Angles(-math.rad(degrees), 0, 0)
		slope("Ramp", width, length, surface, degrees == ramp.Angle, color, Enum.Material.Concrete, parent)
		point = (surface * CFrame.new(0, 0, -length)).Position
		return surface
	end
	local top = addSlope(ramp.Angle, ramp.Length)
	for step = 1, ramp.CurveSteps - 1 do
		local progress = step / ramp.CurveSteps
		local length = ramp.CurveFirstLength + (ramp.CurveLastLength - ramp.CurveFirstLength) * progress
		addSlope(ramp.Angle * (1 - progress), length)
	end
	local bottom = point
	local drop = -bottom.Y
	assert(-drop > BuildConfig.Field.Y, `a rampa desce {drop} e atravessa o campo`)
	block(
		"Flat",
		Vector3.new(width, 2, ramp.FlatLength),
		CFrame.new(0, -drop - 1, bottom.Z - ramp.FlatLength / 2),
		Color3.fromRGB(105, 90, 75),
		Enum.Material.Ground,
		parent
	)
	-- Muros: sem eles, os veículos caem para fora do mundo.
	local wallColor = Color3.fromRGB(150, 90, 60)
	local endZ = bottom.Z - ramp.FlatLength
	local sideHeight = drop + ramp.WallHeight
	local wallY = -drop + sideHeight / 2
	block(
		"EndWall",
		Vector3.new(width, sideHeight, 4),
		CFrame.new(0, wallY, endZ + 2),
		wallColor,
		Enum.Material.CorrodedMetal,
		parent
	)
	local sideLength = ramp.StartZ - endZ
	for _, side in { -1, 1 } do
		block(
			"SideWall",
			Vector3.new(4, sideHeight, sideLength),
			CFrame.new(side * (width / 2 - 2), wallY, endZ + sideLength / 2),
			wallColor,
			Enum.Material.CorrodedMetal,
			parent
		)
	end
	for index = 1, BuildConfig.PlotCount - 1 do
		local size = ramp.BarrierSize
		block(
			"Barrier",
			size,
			CFrame.new(
				(index - BuildConfig.PlotCount / 2) * BuildConfig.PlotSpacing,
				-drop + size.Y / 2,
				bottom.Z - ramp.BarrierDistance
			),
			Color3.fromRGB(230, 190, 60),
			Enum.Material.Concrete,
			parent
		)
	end
	return top
end

local function buildLake(width: number, parent: Instance)
	local lake = BuildConfig.TestLake
	local sand, stone = Color3.fromRGB(205, 185, 135), Color3.fromRGB(110, 115, 120)
	local farZ = lake.NearZ + lake.Length
	local middleZ = lake.NearZ + lake.Length / 2
	local floorY = lake.WaterY - lake.Depth
	local beachY = lake.WaterY + lake.BeachHeight
	local slopeZ = lake.NearZ + lake.BeachLength
	block("LakeFloor", Vector3.new(width, 2, lake.Length), CFrame.new(0, floorY - 1, middleZ), sand, Enum.Material.Sand, parent)
	block(
		"Beach",
		Vector3.new(width, 2, lake.BeachLength),
		CFrame.new(0, beachY - 1, lake.NearZ + lake.BeachLength / 2),
		sand,
		Enum.Material.Sand,
		parent
	)
	local top, bottom = Vector3.new(0, beachY, slopeZ), Vector3.new(0, floorY, slopeZ + lake.SlopeRun)
	local length = (bottom - top).Magnitude
	block(
		"Slope",
		Vector3.new(width, 2, length),
		CFrame.lookAt(top, bottom) * CFrame.new(0, -1, -length / 2),
		sand,
		Enum.Material.Sand,
		parent
	)
	local wallSize = lake.Depth + lake.WallHeight
	local wallY = floorY + wallSize / 2
	for _, z in { lake.NearZ, farZ } do
		block("LakeWall", Vector3.new(width, wallSize, 4), CFrame.new(0, wallY, z), stone, Enum.Material.Concrete, parent)
	end
	for _, side in { -1, 1 } do
		local cframe = CFrame.new(side * (width / 2 - 2), wallY, middleZ)
		block("LakeWall", Vector3.new(4, wallSize, lake.Length), cframe, stone, Enum.Material.Concrete, parent)
	end

	local water = block(
		"Water",
		Vector3.new(width, lake.Depth, lake.Length),
		CFrame.new(0, lake.WaterY - lake.Depth / 2, middleZ),
		Color3.fromRGB(45, 125, 175),
		Enum.Material.SmoothPlastic,
		parent
	)
	water.Transparency = 0.4
	water.CanCollide = false
	water.CanTouch = false
	water.CanQuery = false
	water.CastShadow = false
	CollectionService:AddTag(water, WaterVolumes.Tag)
end

-- O mapa ao lado: um morro com uma descida muito inclinada, que fica plana aos poucos e termina no
-- campo. Devolve o topo dela.
local function buildHill(width: number, parent: Instance): CFrame
	local hill = BuildConfig.TestHill
	local fieldY = BuildConfig.Field.Y
	local grass, rock = Color3.fromRGB(104, 142, 78), Color3.fromRGB(112, 104, 96)
	-- Primeiro a curva, para saber quanto ela desce; a parte reta desce o que falta.
	local step = math.rad(hill.Angle) / hill.CurveSteps
	local curve = {}
	local curveDrop = 0
	for index = 1, hill.CurveSteps - 1 do
		local progress = index / hill.CurveSteps
		local radius = hill.CurveFirstRadius + (hill.CurveLastRadius - hill.CurveFirstRadius) * progress
		curve[index] = { Angle = math.rad(hill.Angle) * (1 - progress), Length = radius * step }
		curveDrop += curve[index].Length * math.sin(curve[index].Angle)
	end
	local straight = (hill.TopY - fieldY - curveDrop) / math.sin(math.rad(hill.Angle))
	assert(straight > hill.SpawnDistance * 2, `a parte reta da descida ficou com {straight}`)
	table.insert(curve, 1, { Angle = math.rad(hill.Angle), Length = straight })

	local point = Vector3.new(hill.OffsetX, hill.TopY, hill.StartZ)
	local travelled = 0
	local nextLine = 1
	local function line(cframe: CFrame)
		local isMain = nextLine % 5 == 0
		local color = if isMain then Color3.fromRGB(255, 170, 40) else Color3.fromRGB(235, 235, 225)
		WorldParts.paint("Line", Vector3.new(width, 0.1, if isMain then 4 else 1.5), cframe, color, parent)
		nextLine += 1
	end
	local top: CFrame? = nil
	for _, part in curve do
		local surface = CFrame.new(point) * CFrame.Angles(-part.Angle, 0, 0)
		top = top or surface
		slope("Hill", width, part.Length, surface, surface == top, grass, Enum.Material.Grass, parent)
		while nextLine * hill.LineEvery < travelled + part.Length do
			line(surface * CFrame.new(0, 0, -(nextLine * hill.LineEvery - travelled)))
		end
		travelled += part.Length
		point = (surface * CFrame.new(0, 0, -part.Length)).Position
	end
	while nextLine <= hill.Lines do
		line(CFrame.new(hill.OffsetX, fieldY, point.Z - (nextLine * hill.LineEvery - travelled)))
	end

	-- O corpo do morro: colunas de pedra embaixo da descida, sem encostar nela.
	local angle = math.rad(hill.Angle)
	local columns = 8
	local depth = straight * math.cos(angle) / columns
	for column = 0, columns do
		-- A primeira coluna é a plataforma do alto, atrás da largada.
		local front = hill.StartZ - column * depth
		local height = hill.TopY - column * depth * math.tan(angle) - (if column == 0 then 0 else 3) - fieldY
		local size = if column == 0 then hill.PlatformDepth else depth
		block("HillRock", Vector3.new(width, height, size), CFrame.new(hill.OffsetX, fieldY + height / 2, front + size / 2), rock, Enum.Material.Slate, parent)
	end
	return assert(top)
end

local function buildField(parent: Instance)
	local field = BuildConfig.Field
	local first = -(field.Plates - 1) / 2 * field.PlateSize
	for column = 0, field.Plates - 1 do
		for row = 0, field.Plates - 1 do
			local x, z = first + column * field.PlateSize, first + row * field.PlateSize
			block(
				"Field",
				Vector3.new(field.PlateSize, 4, field.PlateSize),
				CFrame.new(x, field.Y - 2, z),
				Color3.fromRGB(96, 132, 74),
				Enum.Material.Grass,
				parent
			)
		end
	end
end

-- Devolve as vagas, em ordem, o topo da rampa e o topo da descida.
function WorkshopBuilder.build(): ({ Model }, CFrame, CFrame)
	local workshop = Instance.new("Folder")
	workshop.Name = "Workshop"

	local width = BuildConfig.PlotCount * BuildConfig.PlotSpacing + 20
	block(
		"Ground",
		Vector3.new(width, 2, 120),
		CFrame.new(0, -1, 0),
		Color3.fromRGB(80, 84, 78),
		Enum.Material.Asphalt,
		workshop
	)
	local plots = {}
	for index = 1, BuildConfig.PlotCount do
		plots[index] = buildPlot(index, workshop)
	end
	local rampTop = buildRamp(width, workshop)
	buildLake(width, workshop)
	local hillTop = buildHill(width + BuildConfig.TestHill.Margin * 2, workshop)
	buildField(workshop)
	workshop.Parent = workspace
	return plots, rampTop, hillTop
end

return WorkshopBuilder
