--[[
	A aparência de cada peça do catálogo, montada com formas simples. Módulo puro: só dados.
	É só visual: colisão, peso e encaixe continuam sendo os da caixa da peça (PartCatalog).
	Medidas em studs, a partir do centro da peça. A frente é o -Z.
]]
export type Shape = { Kind: "Block" | "Cylinder" | "Ball" | "Wedge", CFrame: CFrame, Size: Vector3, Color: Color3, Material: Enum.Material }

local rgb = Color3.fromRGB
local M = Enum.Material

local BLACK, DARK, GRAY, SILVER = rgb(28, 28, 30), rgb(62, 64, 68), rgb(125, 130, 134), rgb(190, 195, 200)
local WHITE, CREAM = rgb(236, 238, 238), rgb(222, 212, 184)
local OAK, WALNUT, PINE = rgb(158, 108, 62), rgb(98, 62, 38), rgb(205, 165, 110)
local RUST, RED, YELLOW, BLUE, GREEN = rgb(138, 84, 54), rgb(180, 48, 40), rgb(235, 185, 45), rgb(52, 98, 160), rgb(58, 104, 66)
local BRASS, GLASS, FLAME = rgb(190, 150, 65), rgb(150, 190, 205), rgb(255, 170, 50)

local list: { Shape } = {}

local function add(kind: any, cframe: CFrame, size: Vector3, color: Color3, material: Enum.Material?)
	table.insert(list, { Kind = kind, CFrame = cframe, Size = size, Color = color, Material = material or M.SmoothPlastic })
end

local function box(x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, material: Enum.Material?, tilt: CFrame?)
	add("Block", CFrame.new(x, y, z) * (tilt or CFrame.new()), Vector3.new(sx, sy, sz), color, material)
end

-- A parte alta da rampa fica em +Z; turn gira em volta do eixo Y, em graus.
local function wedge(x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, material: Enum.Material?, turn: number?)
	add("Wedge", CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(turn or 0), 0), Vector3.new(sx, sy, sz), color, material)
end

local AXES = { x = CFrame.new(), y = CFrame.Angles(0, 0, math.rad(90)), z = CFrame.Angles(0, math.rad(90), 0) }
local function tube(axis: string, x: number, y: number, z: number, length: number, diameter: number, color: Color3, material: Enum.Material?)
	add("Cylinder", CFrame.new(x, y, z) * (AXES :: any)[axis], Vector3.new(length, diameter, diameter), color, material)
end

local function ball(x: number, y: number, z: number, diameter: number, color: Color3, material: Enum.Material?)
	add("Ball", CFrame.new(x, y, z), Vector3.new(diameter, diameter, diameter), color, material)
end

local function legs(x: number, z: number, top: number, bottom: number, thick: number, color: Color3, material: Enum.Material?)
	for _, side in { -1, 1 } do
		for _, front in { -1, 1 } do
			box(x * side, (top + bottom) / 2, z * front, thick, top - bottom, thick, color, material)
		end
	end
end

-- Barras que atravessam o centro, no plano da roda.
local function spokes(count: number, thick: number, length: number, width: number, color: Color3, material: Enum.Material?)
	for index = 0, count - 1 do
		box(0, 0, 0, thick, length, width, color, material, CFrame.Angles(math.pi * index / count, 0, 0))
	end
end

local function ring(count: number, radius: number, thick: number, height: number, color: Color3, material: Enum.Material?)
	local side = 2 * radius * math.tan(math.pi / count)
	for index = 0, count - 1 do
		local turn = CFrame.Angles(2 * math.pi * index / count, 0, 0)
		add("Block", turn * CFrame.new(0, radius - height / 2, 0), Vector3.new(thick, height, side), color, material)
	end
end

local function tire(thick: number, diameter: number, rim: number, rimColor: Color3, bars: number)
	tube("x", 0, 0, 0, thick * 0.94, diameter, BLACK, M.Rubber)
	tube("x", 0, 0, 0, thick * 0.96, rim, DARK, M.Metal)
	spokes(bars, thick * 0.99, rim * 0.96, rim * 0.16, rimColor, M.Metal)
	tube("x", 0, 0, 0, thick, rim * 0.34, rimColor, M.Metal)
end

local function drawers(columns: number, rows: number, width: number, height: number, y: number, z: number, color: Color3, knob: Color3)
	local cellX, cellY = width / columns, height / rows
	for column = 1, columns do
		for row = 1, rows do
			local x, cy = -width / 2 + cellX * (column - 0.5), y - height / 2 + cellY * (row - 0.5)
			box(x, cy, z, cellX - 0.15, cellY - 0.15, 0.1, color, M.Wood)
			box(x, cy, z - 0.07, 0.35, 0.1, 0.08, knob, M.Metal)
		end
	end
end

local function propeller(blades: number, length: number, width: number, color: Color3)
	for index = 0, blades - 1 do
		local turn = CFrame.Angles(0, 0, 2 * math.pi * index / blades)
		add("Block", turn * CFrame.new(0, length / 2, 0) * CFrame.Angles(0, math.rad(28), 0), Vector3.new(width, length, 0.1), color, M.Metal)
	end
end

local builders: { [string]: () -> () } = {
	-- Móveis
	Bathtub = function()
		box(0, -0.55, 0, 3.4, 0.7, 6.4, WHITE)
		box(-1.8, 0.1, 0, 0.4, 1.5, 6.6, WHITE)
		box(1.8, 0.1, 0, 0.4, 1.5, 6.6, WHITE)
		box(0, 0.1, -3.2, 3.6, 1.5, 0.4, WHITE)
		box(0, 0.1, 3.2, 3.6, 1.5, 0.4, WHITE)
		box(-1.8, 0.92, 0, 0.4, 0.16, 7, WHITE)
		box(1.8, 0.92, 0, 0.4, 0.16, 7, WHITE)
		box(0, 0.92, -3.3, 4, 0.16, 0.4, WHITE)
		box(0, 0.92, 3.3, 4, 0.16, 0.4, WHITE)
		box(0, 0.35, 0, 3.2, 0.1, 6, rgb(205, 212, 216))
		legs(1.4, 2.6, -0.8, -1, 0.4, BRASS, M.Metal)
	end,
	OldChair = function()
		box(0, -0.25, 0, 2, 0.35, 2, rgb(170, 74, 60))
		box(0, 0.75, 0.85, 2, 1.5, 0.3, rgb(170, 74, 60))
		legs(0.85, 0.85, -0.4, -1.5, 0.2, DARK, M.Metal)
	end,
	Fridge = function()
		box(0, 0, 0.1, 3, 6, 2.8, rgb(190, 205, 205))
		box(0, 1.9, -1.38, 2.9, 2, 0.2, rgb(208, 220, 220))
		box(0, -1.05, -1.38, 2.9, 3.7, 0.2, rgb(208, 220, 220))
		box(-1.15, 1.5, -1.47, 0.15, 0.9, 0.06, SILVER, M.Metal)
		box(-1.15, 0, -1.47, 0.15, 1.2, 0.06, SILVER, M.Metal)
	end,
	TableTop = function()
		for index = -2, 2 do
			box(index, 0.05, 0, 0.96, 0.4, 3, if index % 2 == 0 then OAK else rgb(146, 98, 56), M.Wood)
		end
		box(0, -0.2, -1.1, 4.8, 0.1, 0.4, WALNUT, M.Wood)
		box(0, -0.2, 1.1, 4.8, 0.1, 0.4, WALNUT, M.Wood)
	end,
	Sofa = function()
		local cloth, cushion = rgb(148, 52, 46), rgb(168, 66, 58)
		box(0, -0.75, 0, 7, 1, 3, cloth)
		box(0, 0.5, 1.1, 7, 2, 0.8, cloth)
		box(-3.1, 0, -0.1, 0.8, 1.6, 2.8, cloth)
		box(3.1, 0, -0.1, 0.8, 1.6, 2.8, cloth)
		box(-1.35, -0.05, -0.3, 2.6, 0.5, 2.2, cushion)
		box(1.35, -0.05, -0.3, 2.6, 0.5, 2.2, cushion)
		legs(3.2, 1.2, -1.25, -1.5, 0.3, WALNUT, M.Wood)
	end,
	Armchair = function()
		local cloth, cushion = rgb(196, 152, 78), rgb(212, 172, 100)
		box(0, -0.75, 0, 4, 1, 3, cloth)
		box(0, 0.5, 1.1, 3.4, 2, 0.8, cloth)
		box(-1.65, 0, -0.1, 0.7, 1.4, 2.8, cloth)
		box(1.65, 0, -0.1, 0.7, 1.4, 2.8, cloth)
		box(0, -0.05, -0.3, 2.5, 0.5, 2.2, cushion)
		legs(1.7, 1.2, -1.25, -1.5, 0.3, WALNUT, M.Wood)
	end,
	WoodChair = function()
		box(0, -0.1, 0, 2, 0.2, 2, OAK, M.Wood)
		legs(0.85, 0.85, -0.2, -2, 0.2, WALNUT, M.Wood)
		box(-0.85, 1, 0.88, 0.2, 2, 0.2, WALNUT, M.Wood)
		box(0.85, 1, 0.88, 0.2, 2, 0.2, WALNUT, M.Wood)
		for _, y in { 0.6, 1.2, 1.8 } do
			box(0, y, 0.88, 1.6, 0.3, 0.12, OAK, M.Wood)
		end
	end,
	Stool = function()
		tube("y", 0, 1.35, 0, 0.3, 1.9, WALNUT, M.Wood)
		legs(0.6, 0.6, 1.2, -1.5, 0.2, OAK, M.Wood)
		box(0, -0.4, -0.6, 1.2, 0.12, 0.12, OAK, M.Wood)
		box(0, -0.4, 0.6, 1.2, 0.12, 0.12, OAK, M.Wood)
	end,
	RoundTable = function()
		tube("y", 0, 1.35, 0, 0.3, 4, OAK, M.Wood)
		tube("y", 0, 0, 0, 2.6, 0.6, WALNUT, M.Wood)
		box(0, -1.35, 0, 3, 0.3, 0.4, WALNUT, M.Wood)
		box(0, -1.35, 0, 0.4, 0.3, 3, WALNUT, M.Wood)
	end,
	Desk = function()
		box(0, 1.38, 0, 5, 0.24, 3, OAK, M.Wood)
		box(-1.7, -0.12, 0.05, 1.4, 2.76, 2.7, WALNUT, M.Wood)
		box(1.7, -0.12, 0.05, 1.4, 2.76, 2.7, WALNUT, M.Wood)
		box(0, 0.4, 1.3, 2, 1.7, 0.15, WALNUT, M.Wood)
		for _, x in { -1.7, 1.7 } do
			for _, y in { -0.9, 0, 0.85 } do
				box(x, y, -1.35, 1.2, 0.7, 0.1, OAK, M.Wood)
				box(x, y, -1.43, 0.4, 0.1, 0.08, BRASS, M.Metal)
			end
		end
	end,
	Dresser = function()
		box(0, 0.05, 0.08, 4, 3.9, 1.8, WALNUT, M.Wood)
		drawers(2, 3, 3.8, 3.4, 0, -0.86, OAK, BRASS)
	end,
	Bookshelf = function()
		box(-1.9, 0, 0, 0.2, 6, 1.5, WALNUT, M.Wood)
		box(1.9, 0, 0, 0.2, 6, 1.5, WALNUT, M.Wood)
		box(0, 0, 0.68, 3.8, 6, 0.14, WALNUT, M.Wood)
		for _, y in { -2.9, -1, 0.95, 2.9 } do
			box(0, y, -0.05, 3.7, 0.2, 1.35, OAK, M.Wood)
		end
		local books = { RED, BLUE, GREEN, CREAM, YELLOW, rgb(110, 60, 120) }
		for index = 1, 6 do
			box(-1.6 + index * 0.36, -2.05 + (index % 2) * 0.1, 0, 0.32, 1.4 + (index % 2) * 0.2, 0.9, books[index])
			box(1.6 - index * 0.36, -0.15 + (index % 2) * 0.1, 0, 0.32, 1.3 + (index % 2) * 0.2, 0.9, books[7 - index])
		end
	end,
	BedFrame = function()
		box(0, 0, 3.35, 4, 3, 0.3, SILVER, M.Metal)
		box(0, -0.4, -3.35, 4, 2.2, 0.3, SILVER, M.Metal)
		box(0, -0.65, 0, 3.8, 0.3, 6.5, DARK, M.Metal)
		box(0, -0.2, 0, 3.7, 0.7, 6.3, CREAM)
		box(0, 0.25, 2.3, 2.8, 0.4, 1.3, WHITE)
		box(0, -0.1, -1.1, 3.85, 0.7, 4, BLUE)
	end,
	Stove = function()
		box(0, -0.15, 0.1, 3, 3.2, 2.8, WHITE)
		box(0, 1.47, 0.05, 3, 0.1, 2.9, DARK, M.Metal)
		for _, x in { -0.7, 0.7 } do
			for _, z in { -0.6, 0.7 } do
				tube("y", x, 1.6, z, 0.2, 1, BLACK, M.Metal)
			end
		end
		box(0, -0.5, -1.35, 2.5, 1.6, 0.15, DARK, M.Glass)
		box(0, 0.5, -1.42, 2.3, 0.12, 0.12, SILVER, M.Metal)
		for index = -2, 2 do
			tube("z", index * 0.5, 1.05, -1.38, 0.2, 0.3, BLACK)
		end
	end,
	WashingMachine = function()
		box(0, 0, 0.1, 3, 3.5, 2.8, WHITE)
		tube("z", 0, -0.3, -1.35, 0.2, 2.1, SILVER, M.Metal)
		tube("z", 0, -0.3, -1.4, 0.2, 1.6, rgb(60, 80, 95), M.Glass)
		box(0, 1.35, -1.32, 2.8, 0.5, 0.1, rgb(200, 206, 210))
		tube("z", 1, 1.35, -1.4, 0.18, 0.35, DARK)
		box(-0.9, 1.35, -1.39, 0.8, 0.2, 0.06, BLUE)
	end,
	Sink = function()
		box(0, 0.75, 0, 3, 0.3, 2, WHITE)
		box(0, 1.05, -0.9, 3, 0.4, 0.2, WHITE)
		box(-1.4, 1.05, 0, 0.2, 0.4, 2, WHITE)
		box(1.4, 1.05, 0, 0.2, 0.4, 2, WHITE)
		box(0, 1.1, 0.85, 3, 0.5, 0.3, WHITE)
		tube("y", 0, -0.45, 0.2, 2.1, 0.8, WHITE)
		tube("y", 0, 1.3, 0.6, 0.4, 0.2, SILVER, M.Metal)
		box(0, 1.42, 0.35, 0.16, 0.14, 0.7, SILVER, M.Metal)
	end,
	Toilet = function()
		box(0, 0.65, 1.05, 1.9, 1.5, 0.8, WHITE)
		box(0, 1.43, 1.05, 2, 0.14, 0.9, WHITE)
		tube("y", 0, -0.2, -0.45, 0.6, 2, WHITE)
		tube("y", 0, 0.15, -0.45, 0.12, 1.95, rgb(212, 218, 220))
		tube("y", 0, -1, -0.2, 1, 1.2, WHITE)
		box(-0.6, 1, 0.62, 0.4, 0.12, 0.1, SILVER, M.Metal)
	end,
	Radiator = function()
		for index = -3, 3 do
			box(index * 0.57, 0, 0, 0.42, 2.8, 0.9, CREAM, M.Metal)
		end
		tube("x", 0, 1.1, 0, 4, 0.35, CREAM, M.Metal)
		tube("x", 0, -1.1, 0, 4, 0.35, CREAM, M.Metal)
		legs(1.7, 0.3, -1.3, -1.5, 0.25, DARK, M.Metal)
	end,
	Door = function()
		box(0, 0, 0, 3, 6.5, 0.24, OAK, M.Wood)
		for _, x in { -0.7, 0.7 } do
			box(x, 1.5, 0, 1, 2.4, 0.34, WALNUT, M.Wood)
			box(x, -1.6, 0, 1, 2.4, 0.34, WALNUT, M.Wood)
		end
		box(1.25, 0, 0, 0.22, 0.22, 0.4, BRASS, M.Metal)
	end,
	VendingMachine = function()
		box(0, 0, 0.1, 4, 7, 2.8, rgb(40, 84, 150), M.Metal)
		box(-0.5, 0.7, -1.32, 2.6, 4.4, 0.12, rgb(30, 40, 52), M.Glass)
		local cans = { RED, YELLOW, GREEN, WHITE }
		for row = 0, 3 do
			for column = 0, 3 do
				box(-1.4 + column * 0.6, -0.8 + row, -1.38, 0.34, 0.6, 0.14, cans[(row + column) % 4 + 1])
			end
		end
		box(1.4, 0.9, -1.34, 0.7, 2, 0.14, DARK)
		box(1.4, 1.5, -1.42, 0.45, 0.35, 0.08, rgb(110, 220, 140), M.Neon)
		box(-0.5, -2.5, -1.34, 2.4, 0.8, 0.14, BLACK)
	end,
	Locker = function()
		local paint = rgb(96, 118, 122)
		box(0, 0, 0.05, 2, 6, 1.9, paint, M.Metal)
		box(0, 0, -0.93, 1.8, 5.7, 0.1, rgb(112, 136, 140), M.Metal)
		for _, y in { 2, 2.25, 2.5, -2, -2.25 } do
			box(0, y, -0.98, 1.1, 0.08, 0.04, BLACK)
		end
		box(0.65, 0, -0.97, 0.15, 0.7, 0.06, SILVER, M.Metal)
	end,
	Bench = function()
		for _, z in { -0.7, 0, 0.7 } do
			box(0, 0.63, z, 6, 0.24, 0.6, PINE, M.Wood)
		end
		for _, x in { -2.3, 2.3 } do
			box(x, 0.4, 0, 0.3, 0.24, 1.9, DARK, M.Metal)
			box(x, -0.2, -0.7, 0.3, 1.1, 0.3, DARK, M.Metal)
			box(x, -0.2, 0.7, 0.3, 1.1, 0.3, DARK, M.Metal)
		end
	end,

	-- Partes de veículos
	DriverSeat = function()
		local leather, trim = rgb(200, 45, 40), rgb(40, 40, 44)
		box(0, -0.35, 0, 2.6, 0.3, 2.8, trim, M.Metal)
		box(0, 0.1, -0.1, 2.2, 0.7, 2.6, leather)
		box(-1.25, 0.15, -0.1, 0.45, 0.7, 2.6, trim)
		box(1.25, 0.15, -0.1, 0.45, 0.7, 2.6, trim)
		box(0, 1.5, 1.3, 2.2, 2.4, 0.4, leather)
		box(-1.2, 1.4, 1.25, 0.35, 2, 0.5, trim)
		box(1.2, 1.4, 1.25, 0.35, 2, 0.5, trim)
		box(0, 2.95, 1.3, 1.1, 0.6, 0.4, trim)
	end,
	CarWheel = function()
		tire(1, 3, 1.8, SILVER, 3)
	end,
	CartWheel = function()
		tire(0.8, 2, 1.1, RED, 2)
	end,
	TractorWheel = function()
		tire(1.5, 4.8, 2.5, YELLOW, 2)
		for index = 0, 11 do
			local turn = CFrame.Angles(math.pi * index / 6, 0, 0)
			add("Block", turn * CFrame.new(0, 2.35, 0), Vector3.new(1.6, 0.3, 0.4), BLACK, M.Rubber)
		end
	end,
	MotorcycleWheel = function()
		tire(0.7, 2.6, 1.9, SILVER, 6)
	end,
	WagonWheel = function()
		ring(12, 1.93, 0.45, 0.3, WALNUT, M.Wood)
		spokes(4, 0.25, 3.5, 0.2, OAK, M.Wood)
		tube("x", 0, 0, 0, 0.5, 0.8, WALNUT, M.Wood)
	end,
	WasherMotor = function()
		tube("z", 0, 0.1, 0.1, 1.7, 1.7, rgb(214, 214, 204), M.Metal)
		tube("z", 0, 0.1, -0.85, 0.3, 0.4, SILVER, M.Metal)
		for index = -1, 1 do
			tube("z", 0, 0.1, 0.1 + index * 0.5, 0.14, 1.8, GRAY, M.Metal)
		end
		box(0, -0.88, 0.1, 1.9, 0.24, 1.5, DARK, M.Metal)
		box(0.6, 0.7, 0.1, 0.6, 0.5, 0.8, BLUE)
	end,
	MowerEngine = function()
		box(0, -0.45, 0, 1.3, 0.6, 1.5, GRAY, M.Metal)
		tube("y", 0, 0.2, 0, 0.8, 1.3, RED, M.Metal)
		tube("y", 0, 0.65, 0, 0.18, 0.8, BLACK, M.Metal)
		tube("x", 0.45, -0.1, 0.5, 0.6, 0.35, DARK, M.Metal)
	end,
	CarEngine = function()
		box(0, -0.3, 0, 1.5, 1.3, 2, GRAY, M.Metal)
		box(-0.7, 0.4, 0.05, 0.75, 0.5, 1.8, RED, M.Metal)
		box(0.7, 0.4, 0.05, 0.75, 0.5, 1.8, RED, M.Metal)
		tube("y", 0, 0.7, 0.1, 0.5, 1.1, SILVER, M.Metal)
		tube("z", 0, -0.45, -0.92, 0.16, 0.9, BLACK, M.Rubber)
		tube("z", 0.5, 0.05, -0.92, 0.16, 0.5, BLACK, M.Rubber)
		for index = -1, 1 do
			tube("x", -1, -0.1, index * 0.6, 0.45, 0.28, RUST, M.CorrodedMetal)
			tube("x", 1, -0.1, index * 0.6, 0.45, 0.28, RUST, M.CorrodedMetal)
		end
	end,
	TruckEngine = function()
		box(0, -0.3, 0, 2, 1.7, 2.5, DARK, M.DiamondPlate)
		box(0, 0.75, 0.05, 1.5, 0.6, 2.3, YELLOW, M.Metal)
		for index = -1, 1 do
			box(0, 1.1, index * 0.75, 1.1, 0.25, 0.5, GRAY, M.Metal)
		end
		tube("z", -1.35, 0.2, 0, 2, 0.8, SILVER, M.Metal)
		tube("y", 1.4, 0.35, 0.6, 1.8, 0.5, RUST, M.CorrodedMetal)
		box(1.3, -0.6, -0.3, 0.7, 0.8, 1.4, GRAY, M.Metal)
		tube("z", 0, -0.4, -1.17, 0.16, 1.4, BLACK, M.Rubber)
	end,
	ShopFan = function()
		for index = 0, 9 do
			local turn = CFrame.Angles(0, 0, 2 * math.pi * index / 10)
			add("Block", turn * CFrame.new(0, 1.8, 0), Vector3.new(1.25, 0.2, 0.9), rgb(96, 116, 126), M.Metal)
		end
		propeller(4, 1.6, 0.7, SILVER)
		tube("z", 0, 0, 0.1, 0.7, 0.8, DARK, M.Metal)
		box(0, 0, -0.42, 3.6, 0.08, 0.08, DARK, M.Metal)
		box(0, 0, -0.42, 0.08, 3.6, 0.08, DARK, M.Metal)
		box(0, -1.9, 0, 2.6, 0.2, 1, DARK, M.Metal)
	end,
	BoatPropeller = function()
		propeller(3, 0.72, 0.5, BRASS)
		tube("z", 0, 0, 0, 0.9, 0.35, BRASS, M.Metal)
		box(0, 0.45, 0.35, 0.2, 0.6, 0.25, DARK, M.Metal)
	end,
	PlanePropeller = function()
		propeller(4, 3.45, 0.7, rgb(150, 104, 62))
		tube("z", 0, 0, 0, 0.9, 1, SILVER, M.Metal)
		ball(0, 0, -0.1, 0.8, RED, M.Metal)
	end,
	Rocket = function()
		tube("z", 0, 0, 0, 2.6, 1.2, RED, M.Metal)
		tube("z", 0, 0, -0.9, 0.3, 1.26, WHITE, M.Metal)
		ball(0, 0, -1.35, 1.2, WHITE, M.Metal)
		tube("z", 0, 0, 1.45, 0.5, 0.8, DARK, M.Metal)
		tube("z", 0, 0, 1.75, 0.4, 1.1, BLACK, M.Metal)
		tube("z", 0, 0, 1.94, 0.08, 0.8, FLAME, M.Neon)
		box(0, 0, 1, 1.5, 0.12, 0.8, WHITE, M.Metal)
		box(0, 0, 1, 0.12, 1.5, 0.8, WHITE, M.Metal)
	end,
	Headlight = function()
		box(0, 0, 0.1, 1.5, 1, 0.3, DARK, M.Metal)
		tube("z", 0, 0, -0.05, 0.3, 0.95, SILVER, M.Metal)
		tube("z", 0, 0, -0.17, 0.14, 0.75, rgb(255, 248, 215), M.Neon)
	end,
	TailLight = function()
		box(0, 0, -0.05, 1.5, 0.5, 0.35, DARK)
		box(-0.35, 0, 0.18, 0.7, 0.36, 0.14, rgb(255, 40, 30), M.Neon)
		box(0.4, 0, 0.18, 0.6, 0.36, 0.14, rgb(255, 150, 40), M.Neon)
	end,
	Beacon = function()
		tube("y", 0, -0.38, 0, 0.24, 1, BLACK)
		tube("y", 0, 0, 0, 0.6, 0.8, rgb(255, 180, 40), M.Neon)
		tube("y", 0, 0.38, 0, 0.2, 0.6, rgb(255, 180, 40), M.Neon)
	end,
	Bumper = function()
		box(0, 0, 0, 4.4, 0.9, 0.5, SILVER, M.Metal)
		box(-2.25, 0, 0.15, 0.5, 0.9, 0.7, SILVER, M.Metal)
		box(2.25, 0, 0.15, 0.5, 0.9, 0.7, SILVER, M.Metal)
		box(0, 0, -0.3, 4.2, 0.2, 0.12, BLACK, M.Rubber)
		box(-1.2, 0, 0.35, 0.3, 0.4, 0.3, DARK, M.Metal)
		box(1.2, 0, 0.35, 0.3, 0.4, 0.3, DARK, M.Metal)
	end,
	CarDoor = function()
		local paint = rgb(66, 116, 122)
		box(0, -0.6, 0, 0.36, 1.8, 4, paint, M.Metal)
		box(0, 1.4, 0.2, 0.2, 0.2, 3.4, paint, M.Metal)
		box(0, 0.85, 1.85, 0.2, 1.1, 0.25, paint, M.Metal)
		box(0, 0.85, -1.4, 0.2, 1.1, 0.25, paint, M.Metal)
		box(0, 0.8, 0.2, 0.06, 1.1, 3.1, GLASS, M.Glass)
		box(0, -0.2, 1.4, 0.4, 0.15, 0.6, SILVER, M.Metal)
	end,

	-- Sucata e materiais
	MetalBeam = function()
		box(0, 0.42, 0, 1, 0.16, 8, GRAY, M.DiamondPlate)
		box(0, -0.42, 0, 1, 0.16, 8, GRAY, M.DiamondPlate)
		box(0, 0, 0, 0.2, 0.7, 8, DARK, M.Metal)
	end,
	MetalSheet = function()
		box(0, 0, 0, 6, 0.16, 6, rgb(140, 110, 90), M.CorrodedMetal)
		for index = -4, 4 do
			box(index * 0.66, 0, 0, 0.26, 0.4, 6, RUST, M.CorrodedMetal)
		end
	end,
	Barrel = function()
		tube("x", 0, 0, 0, 3.9, 2.8, BLUE, M.Metal)
		for _, x in { -1.9, -0.65, 0.65, 1.9 } do
			tube("x", x, 0, 0, 0.18, 3, rgb(42, 80, 134), M.Metal)
		end
	end,
	Plank = function()
		box(-0.51, 0, 0, 0.96, 0.4, 8, PINE, M.WoodPlanks)
		box(0.51, 0, 0, 0.96, 0.36, 8, rgb(190, 150, 98), M.WoodPlanks)
	end,
	WoodBeam = function()
		box(0, 0, 0, 1, 1, 7.9, OAK, M.Wood)
		box(0, 0, 0, 0.8, 0.8, 8, PINE, M.Wood)
	end,
	Crate = function()
		box(0, 0, 0, 2.8, 2.8, 2.8, PINE, M.WoodPlanks)
		for _, a in { -1.35, 1.35 } do
			for _, b in { -1.35, 1.35 } do
				box(a, b, 0, 0.3, 0.3, 3, OAK, M.Wood)
				box(a, 0, b, 0.3, 3, 0.3, OAK, M.Wood)
				box(0, a, b, 3, 0.3, 0.3, OAK, M.Wood)
			end
		end
	end,
	BeachBall = function()
		ball(0, 0, 0, 2.96, WHITE)
		tube("x", 0, 0, 0, 0.7, 2.98, RED)
		tube("z", 0, 0, 0, 0.7, 2.98, BLUE)
		tube("y", 0, 0, 0, 0.7, 2.98, YELLOW)
	end,
	Pallet = function()
		for index = -2, 2 do
			box(index, 0.3, 0, 0.8, 0.15, 4, PINE, M.WoodPlanks)
		end
		for _, z in { -1.8, 0, 1.8 } do
			box(0, 0, z, 5, 0.45, 0.4, OAK, M.Wood)
		end
		for _, x in { -2, 0, 2 } do
			box(x, -0.3, 0, 0.8, 0.15, 4, PINE, M.WoodPlanks)
		end
	end,
	CardboardBox = function()
		box(0, 0, 0, 2.5, 2.44, 2.5, rgb(188, 144, 94), M.Cardboard)
		box(0, 1.22, 0, 0.5, 0.06, 2.5, rgb(214, 190, 140))
		box(0, 0.7, -1.23, 0.5, 1, 0.06, rgb(214, 190, 140))
	end,
	TrafficCone = function()
		local orange = rgb(240, 105, 35)
		box(0, -1.15, 0, 1.5, 0.2, 1.5, BLACK, M.Rubber)
		for index, diameter in { 1.15, 0.98, 0.8, 0.62, 0.42 } do
			tube("y", 0, -1.28 + index * 0.45, 0, 0.46, diameter, if index % 2 == 0 then WHITE else orange)
		end
	end,
	TrashCan = function()
		tube("y", 0, -0.2, 0, 2.6, 1.8, GREEN, M.Metal)
		tube("y", 0, 1.15, 0, 0.25, 2, rgb(44, 82, 52), M.Metal)
		tube("y", 0, 1.35, 0, 0.3, 1, rgb(44, 82, 52), M.Metal)
		tube("y", 0, -0.2, 0, 0.2, 1.9, rgb(44, 82, 52), M.Metal)
	end,
	Dumpster = function()
		local paint = rgb(48, 96, 74)
		box(0, -0.3, 0.1, 5.6, 2.8, 3.6, paint, M.Metal)
		box(0, 1.25, 0.1, 6, 0.3, 3.9, rgb(38, 78, 60), M.Metal)
		box(-1.45, 1.6, 0.1, 2.8, 0.3, 3.8, BLACK)
		box(1.45, 1.6, 0.1, 2.8, 0.3, 3.8, BLACK)
		for _, x in { -2, -0.7, 0.7, 2 } do
			box(x, -0.3, -1.8, 0.25, 2.7, 0.3, rgb(38, 78, 60), M.Metal)
		end
		legs(2.4, 1.4, -1.6, -2, 0.5, BLACK, M.Rubber)
	end,
	GasCylinder = function()
		tube("y", 0, -0.35, 0, 3.5, 1.5, rgb(150, 62, 52), M.Metal)
		ball(0, 1.4, 0, 1.5, rgb(150, 62, 52), M.Metal)
		tube("y", 0, 2.1, 0, 0.3, 0.5, BRASS, M.Metal)
		box(0, -2.15, 0, 1.4, 0.2, 1.4, DARK, M.Metal)
	end,
	FuelBarrel = function()
		tube("y", 0, 0, 0, 2.94, 1.86, rgb(200, 45, 35), M.Metal)
		for _, y in { -1.4, -0.5, 0.5, 1.4 } do
			tube("y", 0, y, 0, 0.16, 2, rgb(150, 32, 26), M.Metal)
		end
		tube("y", 0, 0, 0, 0.7, 1.9, YELLOW)
		tube("y", 0.5, 1.47, 0, 0.06, 0.4, BLACK, M.Metal)
	end,
	FireworkBox = function()
		box(0, -0.3, 0, 2.5, 0.9, 2, rgb(120, 60, 160), M.Cardboard)
		box(0, -0.3, 0, 2.52, 0.3, 2.02, YELLOW)
		for index, color in { RED, YELLOW, GREEN, BLUE } do
			local x = -1.5 + index * 0.6
			tube("y", x, 0.35, 0.35, 0.8, 0.4, color)
			tube("y", x, 0.35, -0.35, 0.8, 0.4, color)
		end
	end,
	WoodBarrel = function()
		tube("y", 0, 0, 0, 3.96, 2.6, OAK, M.WoodPlanks)
		tube("y", 0, 0, 0, 2.4, 2.9, OAK, M.WoodPlanks)
		for _, y in { -1.6, -0.7, 0.7, 1.6 } do
			tube("y", 0, y, 0, 0.22, if math.abs(y) < 1 then 3 else 2.7, DARK, M.Metal)
		end
	end,
	Pipe = function()
		tube("x", 0, 0, 0, 7.9, 0.8, RUST, M.CorrodedMetal)
		tube("x", -3.8, 0, 0, 0.4, 1, GRAY, M.Metal)
		tube("x", 3.8, 0, 0, 0.4, 1, GRAY, M.Metal)
		tube("x", 0, 0, 0, 8, 0.55, BLACK)
	end,
	Fence = function()
		box(-2.9, 0, 0, 0.2, 4, 0.4, GRAY, M.Metal)
		box(2.9, 0, 0, 0.2, 4, 0.4, GRAY, M.Metal)
		box(0, 1.9, 0, 6, 0.2, 0.2, GRAY, M.Metal)
		box(0, -1.9, 0, 6, 0.2, 0.2, GRAY, M.Metal)
		for index = -4, 4 do
			box(index * 0.58, 0, 0, 0.08, 3.8, 0.08, SILVER, M.Metal)
		end
		box(0, 0, 0, 5.8, 0.08, 0.1, SILVER, M.Metal)
	end,
	RoadSign = function()
		box(0, -0.6, 0.08, 0.25, 4.8, 0.2, GRAY, M.Metal)
		box(0, 1.7, -0.08, 2.5, 2.5, 0.14, YELLOW, M.Metal)
		box(-0.2, 1.7, -0.17, 1.2, 0.35, 0.05, BLACK)
		box(0.4, 1.7, -0.17, 0.65, 0.65, 0.05, BLACK, nil, CFrame.Angles(0, 0, math.rad(45)))
	end,
	ConcreteBarrier = function()
		local concrete = rgb(168, 166, 158)
		box(0, -1.2, 0, 6, 0.6, 2, concrete, M.Concrete)
		box(0, 0.3, 0, 6, 2.4, 0.8, concrete, M.Concrete)
		wedge(0, -0.5, -0.7, 6, 0.8, 0.6, concrete, M.Concrete)
		wedge(0, -0.5, 0.7, 6, 0.8, 0.6, concrete, M.Concrete, 180)
		for _, x in { -2, 0, 2 } do
			box(x, 0.9, 0, 0.9, 0.5, 0.84, YELLOW, M.Concrete)
		end
	end,
	Bucket = function()
		tube("y", 0, -0.35, 0, 0.8, 1.1, SILVER, M.Metal)
		tube("y", 0, 0.2, 0, 0.6, 1.3, SILVER, M.Metal)
		tube("y", 0, 0.52, 0, 0.1, 1.45, GRAY, M.Metal)
		tube("y", 0, 0.56, 0, 0.06, 1.2, DARK)
		box(0, 0.68, 0, 1.4, 0.1, 0.1, DARK, M.Metal)
	end,
	CableReel = function()
		tube("x", -0.85, 0, 0, 0.3, 4, PINE, M.WoodPlanks)
		tube("x", 0.85, 0, 0, 0.3, 4, PINE, M.WoodPlanks)
		tube("x", 0, 0, 0, 1.4, 2.8, BLACK, M.Rubber)
		tube("x", 0, 0, 0, 2, 0.7, DARK, M.Metal)
	end,
	OldTV = function()
		box(0, 0, -0.3, 3, 2.4, 1.6, WALNUT, M.Wood)
		box(0, 0, 0.8, 2.2, 1.8, 0.8, DARK)
		box(-0.4, 0.05, -1.1, 1.9, 1.7, 0.12, rgb(70, 92, 88), M.Glass)
		box(1.05, 0.05, -1.1, 0.6, 1.8, 0.1, SILVER, M.Metal)
		tube("z", 1.05, 0.6, -1.15, 0.16, 0.36, BLACK)
		tube("z", 1.05, 0.1, -1.15, 0.16, 0.36, BLACK)
		legs(1.2, 0.7, -1.1, -1.25, 0.25, BLACK)
	end,
	-- Peças da 1.7: móveis
	CoffeeTable = function()
		box(0, 0.65, 0, 5, 0.2, 3, WALNUT, M.Wood)
		box(0, -0.3, 0, 4.4, 0.15, 2.4, OAK, M.Wood)
		legs(2.2, 1.2, 0.6, -0.75, 0.3, WALNUT, M.Wood)
	end,
	Wardrobe = function()
		box(0, 0.1, 0.1, 5, 6.8, 2.3, WALNUT, M.Wood)
		box(0, 3.4, 0, 5, 0.2, 2.5, OAK, M.Wood)
		box(-1.2, 0.1, -1.1, 2.3, 6.2, 0.15, OAK, M.Wood)
		box(1.2, 0.1, -1.1, 2.3, 6.2, 0.15, OAK, M.Wood)
		box(-0.25, 0, -1.2, 0.12, 0.8, 0.1, BRASS, M.Metal)
		box(0.25, 0, -1.2, 0.12, 0.8, 0.1, BRASS, M.Metal)
		legs(2.2, 0.9, -3.3, -3.5, 0.4, WALNUT, M.Wood)
	end,
	Nightstand = function()
		box(0, 0.1, 0.05, 2, 1.8, 1.8, OAK, M.Wood)
		drawers(1, 2, 1.8, 1.6, 0.1, -0.88, WALNUT, BRASS)
		legs(0.8, 0.7, -0.8, -1, 0.25, WALNUT, M.Wood)
	end,
	OfficeChair = function()
		box(0, 0, 0, 2.2, 0.4, 2.2, DARK)
		box(0, 1.35, 0.95, 2, 2.2, 0.35, DARK)
		box(-1.1, 0.6, 0.1, 0.2, 0.9, 1.4, BLACK)
		box(1.1, 0.6, 0.1, 0.2, 0.9, 1.4, BLACK)
		tube("y", 0, -1, 0, 1.6, 0.35, SILVER, M.Metal)
		box(0, -1.95, 0, 2.3, 0.2, 0.3, SILVER, M.Metal)
		box(0, -1.95, 0, 0.3, 0.2, 2.3, SILVER, M.Metal)
		for _, a in { -1.05, 1.05 } do
			ball(a, -2.25, 0, 0.4, BLACK)
			ball(0, -2.25, a, 0.4, BLACK)
		end
	end,
	BunkBed = function()
		legs(1.8, 3.3, 3.5, -3.5, 0.35, OAK, M.Wood)
		for _, y in { -2, 1.6 } do
			box(0, y, 0, 3.8, 0.3, 6.8, OAK, M.Wood)
			box(0, y + 0.4, 0, 3.5, 0.5, 6.4, if y < 0 then BLUE else RED)
			box(0, y + 0.8, 2.4, 2.6, 0.35, 1.2, WHITE)
		end
		box(1.8, 2.7, 0, 0.2, 0.3, 6.4, OAK, M.Wood)
		for _, y in { -1.1, -0.1, 0.9 } do
			box(-1.85, y, -2.4, 0.2, 0.2, 1.4, WALNUT, M.Wood)
		end
	end,
	Piano = function()
		box(0, 0.3, 0.6, 5, 4.4, 1.6, BLACK)
		box(0, -0.2, -0.6, 5, 0.4, 1.6, BLACK)
		box(0, 0.05, -0.75, 4.6, 0.14, 1, WHITE)
		for index = -4, 4 do
			box(index * 0.5, 0.17, -0.5, 0.2, 0.12, 0.55, BLACK)
		end
		box(0, 2.45, 0.5, 5, 0.12, 1.8, DARK)
		box(-2.3, -1.4, -1.15, 0.35, 2.2, 0.35, BLACK)
		box(2.3, -1.4, -1.15, 0.35, 2.2, 0.35, BLACK)
		box(0, -2.2, 0.6, 5, 0.6, 1.7, BLACK)
	end,
	FloorLamp = function()
		tube("y", 0, -2.9, 0, 0.2, 1.8, DARK, M.Metal)
		tube("y", 0, -0.4, 0, 5, 0.2, DARK, M.Metal)
		tube("y", 0, 2.2, 0, 1.4, 1.6, CREAM)
		tube("y", 0, 1.8, 0, 0.8, 1.95, CREAM)
		tube("y", 0, 2.93, 0, 0.14, 1.2, rgb(255, 235, 180), M.Neon)
	end,
	Microwave = function()
		box(0, 0, 0.05, 2.5, 1.5, 1.6, SILVER, M.Metal)
		box(-0.35, 0, -0.8, 1.6, 1.1, 0.1, BLACK, M.Glass)
		box(0.5, 0, -0.83, 0.1, 1, 0.08, WHITE, M.Metal)
		box(0.9, 0.4, -0.8, 0.45, 0.25, 0.08, rgb(110, 220, 140), M.Neon)
		for _, y in { 0, -0.25, -0.5 } do
			box(0.9, y, -0.8, 0.45, 0.14, 0.08, DARK)
		end
	end,
	AirConditioner = function()
		box(0, 0, 0.1, 3, 2, 1.8, CREAM, M.Metal)
		for index = -3, 3 do
			box(-0.4, index * 0.24, -0.85, 2, 0.1, 0.14, GRAY, M.Metal)
		end
		box(1.05, 0, -0.85, 0.6, 1.6, 0.1, DARK)
		tube("z", 1.05, 0.4, -0.93, 0.12, 0.35, SILVER)
		tube("z", 1.05, -0.2, -0.93, 0.12, 0.35, SILVER)
	end,
	Aquarium = function()
		box(0, -0.9, 0, 4, 0.2, 2, BLACK)
		box(0, -0.65, 0, 3.8, 0.3, 1.8, rgb(214, 190, 140), M.Sand)
		box(0, 0.05, 0, 3.8, 1.5, 1.8, rgb(70, 150, 200), M.Glass)
		box(0, 0.9, 0, 4, 0.2, 2, BLACK)
		legs(1.9, 0.9, 0.8, -0.8, 0.15, BLACK)
		box(-0.8, 0.2, -0.92, 0.5, 0.25, 0.06, rgb(255, 140, 40))
		box(0.7, -0.1, -0.92, 0.5, 0.25, 0.06, YELLOW)
		box(1.3, -0.3, -0.92, 0.15, 0.7, 0.06, GREEN)
	end,
	Mirror = function()
		box(0, 0, 0.05, 3, 5, 0.3, BRASS, M.Metal)
		box(0, 0, -0.12, 2.5, 4.5, 0.12, rgb(190, 215, 225), M.Glass)
	end,
	PoolTable = function()
		box(0, 0.9, 0, 4.6, 0.6, 7.6, WALNUT, M.Wood)
		box(0, 1.25, 0, 4.2, 0.12, 7.2, rgb(30, 120, 70))
		box(-2.3, 1.35, 0, 0.4, 0.3, 8, OAK, M.Wood)
		box(2.3, 1.35, 0, 0.4, 0.3, 8, OAK, M.Wood)
		box(0, 1.35, -3.8, 5, 0.3, 0.4, OAK, M.Wood)
		box(0, 1.35, 3.8, 5, 0.3, 0.4, OAK, M.Wood)
		legs(1.9, 3.2, 0.7, -1.5, 0.6, WALNUT, M.Wood)
		for index, color in { RED, YELLOW, BLUE, WHITE } do
			ball(-0.6 + index * 0.35, 1.42, 1.5 - (index % 3) * 0.6, 0.3, color)
		end
	end,
	Treadmill = function()
		box(0, -1.75, 0, 3, 0.5, 6, DARK, M.Metal)
		box(0, -1.47, 0.2, 2.2, 0.1, 5.4, BLACK, M.Rubber)
		box(-1.35, -0.1, -2.5, 0.25, 3.2, 0.3, SILVER, M.Metal)
		box(1.35, -0.1, -2.5, 0.25, 3.2, 0.3, SILVER, M.Metal)
		box(0, 1.6, -2.5, 3, 0.8, 0.5, DARK)
		box(0, 1.7, -2.23, 1.4, 0.4, 0.06, rgb(110, 220, 140), M.Neon)
		box(-1.35, 0.8, -1.7, 0.2, 0.2, 1.6, BLACK, M.Rubber)
		box(1.35, 0.8, -1.7, 0.2, 0.2, 1.6, BLACK, M.Rubber)
	end,
	Chest = function()
		box(0, -0.3, 0, 4, 1.4, 2.2, OAK, M.WoodPlanks)
		box(0, 0.65, 0, 4, 0.5, 2.2, WALNUT, M.WoodPlanks)
		box(0, 0.9, 0, 3.9, 0.2, 1.6, WALNUT, M.WoodPlanks)
		for _, x in { -1.5, 1.5 } do
			box(x, 0, 0, 0.3, 1.9, 2.3, DARK, M.Metal)
		end
		box(0, 0.35, -1.12, 0.5, 0.6, 0.14, BRASS, M.Metal)
	end,

	-- Peças da 1.7: partes de veículos
	BicycleWheel = function()
		ring(16, 1.6, 0.3, 0.18, BLACK, M.Rubber)
		spokes(6, 0.05, 3, 0.05, SILVER, M.Metal)
		tube("x", 0, 0, 0, 0.4, 0.35, SILVER, M.Metal)
	end,
	MonsterWheel = function()
		tire(2.7, 6.7, 3.2, RED, 3)
		for index = 0, 11 do
			local turn = CFrame.Angles(math.pi * index / 6, 0, 0)
			add("Block", turn * CFrame.new(0, 3.3, 0), Vector3.new(2.8, 0.4, 0.7), BLACK, M.Rubber)
		end
	end,
	TrainWheel = function()
		tube("x", 0.1, 0, 0, 0.8, 2.8, DARK, M.Metal)
		tube("x", -0.4, 0, 0, 0.2, 3, GRAY, M.Metal)
		spokes(4, 0.94, 2.3, 0.3, RUST, M.CorrodedMetal)
		tube("x", 0, 0, 0, 1, 0.8, GRAY, M.Metal)
	end,
	ScooterWheel = function()
		tire(0.6, 1.2, 0.7, YELLOW, 2)
	end,
	V8Engine = function()
		box(0, -0.4, 0, 1.6, 1.4, 3, GRAY, M.Metal)
		box(-0.85, 0.45, 0, 0.8, 0.6, 2.8, RED, M.Metal, CFrame.Angles(0, 0, math.rad(25)))
		box(0.85, 0.45, 0, 0.8, 0.6, 2.8, RED, M.Metal, CFrame.Angles(0, 0, math.rad(-25)))
		box(0, 0.75, 0.1, 0.9, 0.5, 1.8, SILVER, M.Metal)
		for _, z in { -0.4, 0.6 } do
			tube("y", 0, 1.1, z, 0.3, 0.7, BLACK, M.Metal)
		end
		for index = 0, 3 do
			tube("x", -1.15, -0.2, -1.05 + index * 0.7, 0.6, 0.3, SILVER, M.Metal)
			tube("x", 1.15, -0.2, -1.05 + index * 0.7, 0.6, 0.3, SILVER, M.Metal)
		end
		tube("z", 0, -0.5, -1.45, 0.16, 1.3, BLACK, M.Rubber)
	end,
	ElectricMotor = function()
		tube("z", 0, 0, 0.1, 1.7, 1.7, BLUE, M.Metal)
		for index = 0, 3 do
			box(0, 0, 0.1, 1.95, 0.12, 1.4, rgb(42, 80, 134), M.Metal, CFrame.Angles(0, 0, math.pi * index / 4))
		end
		tube("z", 0, 0, -0.85, 0.3, 0.4, SILVER, M.Metal)
		box(0, -0.88, 0.1, 1.8, 0.24, 1.6, DARK, M.Metal)
		box(0, 0.85, 0.2, 0.8, 0.3, 0.8, YELLOW, M.Metal)
	end,
	JetEngine = function()
		tube("z", 0, 0, 0, 4, 2.2, rgb(205, 210, 214), M.Metal)
		tube("z", 0, 0, -2.2, 0.6, 2.5, SILVER, M.Metal)
		tube("z", 0, 0, -2.45, 0.1, 2.1, BLACK)
		ball(0, 0, -2.2, 0.6, GRAY, M.Metal)
		for index = 0, 3 do
			box(0, 0, -2.44, 2, 0.16, 0.12, GRAY, M.Metal, CFrame.Angles(0, 0, math.pi * index / 4))
		end
		tube("z", 0, 0, 2.2, 0.6, 1.6, DARK, M.Metal)
		tube("z", 0, 0, 2.48, 0.05, 1.2, FLAME, M.Neon)
		tube("z", 0, 0, 0.5, 0.2, 2.35, RED, M.Metal)
	end,
	Hood = function()
		box(0, 0, 0.1, 5, 0.3, 3.8, RED, M.Metal)
		box(0, 0.2, 0.1, 1.4, 0.2, 3, rgb(150, 38, 32), M.Metal)
		box(0, 0.25, -0.9, 1, 0.1, 0.4, BLACK)
		box(0, -0.1, -1.9, 5, 0.4, 0.2, SILVER, M.Metal)
	end,
	Windshield = function()
		box(0, 0, 0, 4.6, 2, 0.12, GLASS, M.Glass)
		box(0, 1.1, 0, 5, 0.3, 0.4, BLACK, M.Metal)
		box(0, -1.1, 0, 5, 0.3, 0.4, BLACK, M.Metal)
		box(-2.4, 0, 0, 0.2, 2.2, 0.4, BLACK, M.Metal)
		box(2.4, 0, 0, 0.2, 2.2, 0.4, BLACK, M.Metal)
		box(0.8, -0.6, -0.12, 1.6, 0.1, 0.1, BLACK, M.Rubber, CFrame.Angles(0, 0, math.rad(20)))
	end,
	Spoiler = function()
		box(0, 0.6, 0, 5, 0.2, 1.4, BLACK)
		box(-2.4, 0.65, 0, 0.2, 0.7, 1.5, RED)
		box(2.4, 0.65, 0, 0.2, 0.7, 1.5, RED)
		box(-1.4, -0.25, 0.1, 0.2, 1.5, 0.6, DARK, M.Metal)
		box(1.4, -0.25, 0.1, 0.2, 1.5, 0.6, DARK, M.Metal)
	end,
	CarRoof = function()
		box(0, 0.05, 0, 4.6, 0.3, 5, BLUE, M.Metal)
		box(-2.3, -0.1, 0, 0.4, 0.3, 5, rgb(42, 80, 134), M.Metal)
		box(2.3, -0.1, 0, 0.4, 0.3, 5, rgb(42, 80, 134), M.Metal)
		box(0, 0.2, -0.4, 2.2, 0.1, 2, GLASS, M.Glass)
	end,
	ExhaustPipe = function()
		tube("z", 0, 0, -0.6, 3.8, 0.45, RUST, M.CorrodedMetal)
		tube("z", 0, 0, 0.3, 1.8, 1, GRAY, M.Metal)
		tube("z", 0, 0, 2.1, 0.8, 0.55, SILVER, M.Metal)
		tube("z", 0, 0, 2.48, 0.06, 0.4, BLACK)
	end,
	FrontGrille = function()
		box(0, 0, 0.1, 4, 1.5, 0.2, BLACK)
		box(0, 0.7, 0, 4, 0.15, 0.4, SILVER, M.Metal)
		box(0, -0.7, 0, 4, 0.15, 0.4, SILVER, M.Metal)
		for index = -5, 5 do
			box(index * 0.38, 0, -0.05, 0.12, 1.4, 0.2, SILVER, M.Metal)
		end
	end,
	RollCage = function()
		for _, z in { -1.85, 1.85 } do
			box(-1.85, 0, z, 0.3, 4, 0.3, YELLOW, M.Metal)
			box(1.85, 0, z, 0.3, 4, 0.3, YELLOW, M.Metal)
			box(0, 1.85, z, 3.7, 0.3, 0.3, YELLOW, M.Metal)
		end
		for _, x in { -1.85, 1.85 } do
			box(x, 1.85, 0, 0.3, 0.3, 3.7, YELLOW, M.Metal)
			box(x, -1.85, 0, 0.3, 0.3, 3.7, YELLOW, M.Metal)
		end
		box(0, 0, 1.85, 5, 0.25, 0.25, YELLOW, M.Metal, CFrame.Angles(0, 0, math.rad(45)))
	end,
	LightBar = function()
		box(0, -0.2, 0.05, 4, 0.2, 0.4, BLACK, M.Metal)
		for index = -2, 2 do
			tube("z", index * 0.78, 0, 0.05, 0.4, 0.7, DARK, M.Metal)
			tube("z", index * 0.78, 0, -0.2, 0.1, 0.55, rgb(255, 248, 215), M.Neon)
		end
	end,
}

local PieceShapes = {}

-- Peças em que a aparência passa da caixa de propósito, como o encosto do banco.
PieceShapes.Overflow = { DriverSeat = true } :: { [string]: boolean }

local cache: { [string]: { Shape } } = {}

function PieceShapes.get(id: string): { Shape }?
	local builder = builders[id]
	if not builder then
		return nil
	end
	if not cache[id] then
		list = {}
		builder()
		cache[id] = list
	end
	return cache[id]
end

return PieceShapes
