-- Formas simples e cores com que as peças são desenhadas (PieceShapes, MorePieceShapes). Módulo puro.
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

local ShapeKit = {}

ShapeKit.Colors = { BLACK = BLACK, DARK = DARK, GRAY = GRAY, SILVER = SILVER, WHITE = WHITE, CREAM = CREAM, OAK = OAK, WALNUT = WALNUT, PINE = PINE, RUST = RUST, RED = RED, YELLOW = YELLOW, BLUE = BLUE, GREEN = GREEN, BRASS = BRASS, GLASS = GLASS, FLAME = FLAME }
ShapeKit.add = add
ShapeKit.box = box
ShapeKit.wedge = wedge
ShapeKit.tube = tube
ShapeKit.ball = ball
ShapeKit.legs = legs
ShapeKit.spokes = spokes
ShapeKit.ring = ring
ShapeKit.tire = tire
ShapeKit.drawers = drawers
ShapeKit.propeller = propeller

-- Desenha uma peça: tudo o que builder chamar vai para a lista devolvida.
function ShapeKit.draw(builder: () -> ()): { Shape }
	list = {}
	builder()
	return list
end

return ShapeKit
