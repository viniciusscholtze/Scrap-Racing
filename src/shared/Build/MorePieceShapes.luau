-- Aparência das peças da 1.14, escolhidas a partir do menu de objetos do Garry's Mod. Ver PieceShapes.
local ShapeKit = require(script.Parent.ShapeKit)

local box, tube, ball, wedge, legs, ring, spokes, tire, propeller = ShapeKit.box, ShapeKit.tube, ShapeKit.ball, ShapeKit.wedge, ShapeKit.legs, ShapeKit.ring, ShapeKit.spokes, ShapeKit.tire, ShapeKit.propeller
local C = ShapeKit.Colors
local rgb = Color3.fromRGB
local M = Enum.Material

local function tilt(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- Chapa com moldura e reforço, para dar para ver o tamanho dela.
local function plate(x: number, z: number, thick: number, color: Color3, edge: Color3, material: Enum.Material)
	box(0, 0, 0, x - 0.2, thick * 0.7, z - 0.2, color, material)
	for _, side in { -1, 1 } do
		box(side * (x / 2 - 0.1), 0, 0, 0.2, thick, z, edge, M.Metal)
		box(0, 0, side * (z / 2 - 0.1), x, thick, 0.2, edge, M.Metal)
	end
end

local function balloon(y: number, x: number, size: number, color: Color3)
	ball(x, y, 0, size, color)
	ball(x - size * 0.2, y + size * 0.2, -size * 0.32, size * 0.25, C.WHITE)
	box(x, y - size * 0.53, 0, 0.25, 0.2, 0.25, color)
end

local builders: { [string]: () -> () } = {
	-- Rodas
	RacingWheel = function()
		tire(1.5, 3, 1.6, C.YELLOW, 5)
		tube("x", 0, 0, 0, 1.44, 2.2, rgb(200, 40, 36))
		tube("x", 0, 0, 0, 1.46, 1.7, C.DARK, M.Metal)
	end,
	LogWheel = function()
		tube("x", 0, 0, 0, 1.9, 3, C.WALNUT, M.Wood)
		tube("x", 0, 0, 0, 1.94, 2.6, C.PINE, M.Wood)
		tube("x", 0, 0, 0, 1.96, 1.8, C.OAK, M.Wood)
		tube("x", 0, 0, 0, 1.98, 1.6, C.PINE, M.Wood)
		tube("x", 0, 0, 0, 2, 0.7, C.OAK, M.Wood)
	end,
	PizzaWheel = function()
		tube("x", 0, 0, 0, 0.5, 4, rgb(196, 132, 66))
		tube("x", 0, 0, 0, 0.56, 3.5, rgb(244, 200, 88))
		for index = 0, 6 do
			local angle = math.pi * 2 * index / 7
			tube("x", 0, math.sin(angle) * 1.15, math.cos(angle) * 1.15, 0.6, 0.65, rgb(188, 44, 36))
		end
		tube("x", 0, 0, 0, 0.6, 0.6, rgb(188, 44, 36))
	end,
	DonutWheel = function()
		ring(11, 1.5, 1, 0.95, rgb(206, 150, 84))
		ring(11, 1.42, 1.06, 0.75, rgb(245, 130, 180))
		tube("x", 0, 0, 0, 0.5, 0.5, C.SILVER, M.Metal)
	end,
	-- Motores e propulsores
	HamsterMotor = function()
		ring(10, 1.2, 1.4, 0.12, C.SILVER, M.Metal)
		spokes(2, 0.1, 2.2, 0.1, C.SILVER, M.Metal)
		ball(0, -0.6, 0, 0.95, rgb(210, 150, 84))
		ball(0, -0.35, -0.5, 0.6, rgb(236, 206, 166))
		ball(-0.18, -0.05, -0.45, 0.22, rgb(210, 150, 84))
		ball(0.18, -0.05, -0.45, 0.22, rgb(210, 150, 84))
		ball(0, -0.35, -0.8, 0.13, C.BLACK)
		box(-0.9, -0.55, 0, 0.2, 1.4, 1.2, C.RED)
		box(0.9, -0.55, 0, 0.2, 1.4, 1.2, C.RED)
	end,
	BlenderMotor = function()
		tube("y", 0, -0.95, 0, 0.6, 1.5, C.RED)
		tube("y", 0, -0.55, 0, 0.2, 1.2, C.SILVER, M.Metal)
		tube("y", 0, 0.35, 0, 1.6, 1.3, rgb(180, 214, 226), M.Glass)
		tube("y", 0, 0, 0, 0.8, 1.1, rgb(130, 200, 80))
		tube("y", 0, 1.18, 0, 0.14, 1.4, C.BLACK)
		box(0.68, 0.4, 0, 0.14, 1, 0.3, C.BLACK)
	end,
	TrainEngine = function()
		tube("z", 0, 0.2, 0, 5.6, 2.8, rgb(44, 62, 54), M.Metal)
		for index = -2, 2 do
			tube("z", 0, 0.2, index * 1.2, 0.2, 3, C.BRASS, M.Metal)
		end
		box(0, -1.35, 0, 3.4, 0.7, 6, C.DARK, M.DiamondPlate)
		tube("y", 0, 1.65, -1.8, 0.7, 0.9, C.BLACK, M.Metal)
		ball(0, 1.4, 1, 1.1, C.BRASS, M.Metal)
		tube("z", 0, 0.2, -2.85, 0.3, 2.2, C.BLACK, M.Metal)
	end,
	FireExtinguisher = function()
		tube("z", 0, 0, -0.2, 2.4, 1.1, C.RED, M.Metal)
		ball(0, 0, -1.35, 1.1, C.RED, M.Metal)
		tube("z", 0, 0, 1.2, 0.4, 0.5, C.SILVER, M.Metal)
		tube("z", 0, 0, 1.65, 0.6, 0.8, C.BLACK)
		box(0, 0, -0.2, 0.7, 1.16, 1, C.WHITE)
		box(0, 0.45, 1.2, 0.2, 0.3, 0.9, C.BLACK, M.Metal)
	end,
	LeafBlower = function()
		box(0, 0, -0.4, 1.4, 1.5, 1.7, rgb(236, 110, 30))
		tube("z", 0, -0.1, 1.1, 1.8, 0.8, C.BLACK)
		tube("z", 0, 0, -1.4, 0.4, 1.3, C.DARK, M.Metal)
		propeller(4, 0.65, 0.3, C.SILVER)
		box(0, 0.85, -0.2, 0.3, 0.25, 1.4, C.BLACK)
	end,
	-- Luzes
	PoliceLight = function()
		box(0, -0.35, 0, 4, 0.3, 1, C.BLACK, M.Metal)
		box(-1.2, 0.1, 0, 1.5, 0.7, 0.9, rgb(255, 40, 40), M.Neon)
		box(1.2, 0.1, 0, 1.5, 0.7, 0.9, rgb(50, 90, 255), M.Neon)
		box(0, 0.1, 0, 0.8, 0.6, 0.9, C.WHITE)
	end,
	SpotLamp = function()
		tube("z", 0, 0.2, 0.15, 1.5, 1.5, C.DARK, M.Metal)
		tube("z", 0, 0.2, -0.7, 0.3, 2, C.BLACK, M.Metal)
		tube("z", 0, 0.2, -0.88, 0.2, 1.7, rgb(255, 248, 215), M.Neon)
		box(0, -0.9, 0.1, 1.2, 0.4, 0.9, C.DARK, M.Metal)
	end,
	TrafficLight = function()
		box(0, 0, 0.1, 1.5, 4, 1, rgb(44, 46, 44), M.Metal)
		for index, color in { rgb(255, 50, 40), rgb(255, 190, 40), rgb(60, 230, 100) } do
			tube("z", 0, 2.55 - index * 1.27, -0.45, 0.2, 1, color, M.Neon)
			box(0, 3.1 - index * 1.27, -0.5, 1.1, 0.1, 0.4, C.BLACK, M.Metal)
		end
	end,
	DiscoBall = function()
		ball(0, -0.15, 0, 2.6, rgb(200, 210, 225), M.Metal)
		tube("y", 0, 1.3, 0, 0.4, 0.4, C.DARK, M.Metal)
		for index, color in { rgb(255, 80, 180), rgb(80, 200, 255), rgb(255, 230, 80), rgb(120, 255, 120), rgb(190, 110, 255), rgb(255, 140, 60) } do
			local turn = CFrame.Angles(0, math.pi * index / 3, 0) * CFrame.new(0, 0.1 + (index % 2) * 0.5 - 0.5, -1.17)
			box(turn.X, turn.Y, turn.Z, 0.45, 0.45, 0.2, color, M.Neon, turn.Rotation)
		end
	end,
	-- Lataria
	Fender = function()
		for index = 0, 5 do
			local turn = CFrame.Angles(math.rad(-75 + index * 30), 0, 0) * CFrame.new(0, 1.75, 0)
			box(turn.X, turn.Y - 0.9, turn.Z, 1.5, 0.2, 1, rgb(196, 60, 44), M.Metal, turn.Rotation)
		end
	end,
	CarTrunk = function()
		box(0, 0.55, 0, 5, 0.3, 3, C.BLUE, M.Metal)
		box(0, -0.2, 1.35, 5, 1.2, 0.3, C.BLUE, M.Metal)
		box(0, -0.1, 1.5, 1.2, 0.5, 0.1, C.WHITE)
		box(0, 0.4, 1.5, 0.8, 0.12, 0.1, C.SILVER, M.Metal)
		box(-2.4, -0.2, 0, 0.2, 1.2, 3, rgb(42, 80, 134), M.Metal)
		box(2.4, -0.2, 0, 0.2, 1.2, 3, rgb(42, 80, 134), M.Metal)
	end,
	SteeringWheel = function()
		for index = 0, 9 do
			local turn = CFrame.Angles(0, 0, math.pi * index / 5) * CFrame.new(0, 0.9, 0)
			box(turn.X, turn.Y, turn.Z - 0.1, 0.62, 0.2, 0.25, C.BLACK, M.Rubber, turn.Rotation)
		end
		box(0, 0, -0.1, 1.7, 0.25, 0.15, C.SILVER, M.Metal)
		box(0, -0.4, -0.1, 0.25, 0.8, 0.15, C.SILVER, M.Metal)
		tube("z", 0, 0, 0.05, 0.5, 0.5, C.RED)
	end,
	RoofRack = function()
		for _, x in { -1.9, 1.9 } do
			box(x, 0, 0, 0.2, 0.25, 5, C.BLACK, M.Metal)
			box(x, -0.3, -1.8, 0.2, 0.4, 0.3, C.DARK, M.Metal)
			box(x, -0.3, 1.8, 0.2, 0.4, 0.3, C.DARK, M.Metal)
		end
		for index = -2, 2 do
			box(0, 0, index * 1.1, 4, 0.15, 0.25, C.SILVER, M.Metal)
		end
		box(0, 0.3, -2.4, 4, 0.4, 0.15, C.BLACK, M.Metal)
	end,
	FuelTank = function()
		tube("x", 0, 0, 0, 3.6, 1.9, C.SILVER, M.Metal)
		tube("x", -1.2, 0, 0, 0.3, 2, C.DARK, M.Metal)
		tube("x", 1.2, 0, 0, 0.3, 2, C.DARK, M.Metal)
		tube("x", 0, 0, 0, 4, 1, C.DARK, M.Metal)
		box(0, 0, -0.95, 1, 0.9, 0.1, C.YELLOW)
		tube("y", 0.5, 0.9, 0, 0.3, 0.5, C.RED, M.Metal)
	end,
	PassengerSeat = function()
		local leather = rgb(58, 88, 140)
		box(0, -1.6, 0, 2.6, 0.4, 2.8, C.DARK, M.Metal)
		box(0, -1.1, -0.1, 2.4, 0.7, 2.7, leather)
		box(0, 0.4, 1.2, 2.4, 2.6, 0.5, leather)
		box(0, 1.75, 1.2, 1.2, 0.6, 0.45, C.BLACK)
		box(-1.35, -0.4, 0, 0.3, 0.4, 2, C.BLACK)
		box(1.35, -0.4, 0, 0.3, 0.4, 2, C.BLACK)
	end,
	TruckBed = function()
		box(0, -0.85, 0, 6, 0.3, 8, C.DARK, M.DiamondPlate)
		box(-2.85, 0.1, 0, 0.3, 1.8, 8, rgb(60, 110, 80), M.Metal)
		box(2.85, 0.1, 0, 0.3, 1.8, 8, rgb(60, 110, 80), M.Metal)
		box(0, 0.1, -3.85, 6, 1.8, 0.3, rgb(60, 110, 80), M.Metal)
		box(0, 0.1, 3.85, 6, 1.8, 0.3, rgb(50, 94, 68), M.Metal)
		for index = -1, 1 do
			box(-2.95, 0.1, index * 2.6, 0.12, 1.8, 0.3, C.SILVER, M.Metal)
			box(2.95, 0.1, index * 2.6, 0.12, 1.8, 0.3, C.SILVER, M.Metal)
		end
	end,

	-- Placas e tubos
	PlateSmall = function()
		plate(2, 2, 0.4, C.GRAY, C.DARK, M.DiamondPlate)
	end,
	PlateMedium = function()
		plate(4, 4, 0.4, C.GRAY, C.DARK, M.DiamondPlate)
	end,
	PlateLong = function()
		plate(2, 8, 0.4, C.GRAY, C.DARK, M.DiamondPlate)
	end,
	PlateLarge = function()
		plate(8, 8, 0.4, C.GRAY, C.DARK, M.DiamondPlate)
		box(0, 0, 0, 8, 0.36, 0.3, C.DARK, M.Metal)
		box(0, 0, 0, 0.3, 0.36, 8, C.DARK, M.Metal)
	end,
	GlassPanel = function()
		plate(4, 4, 0.4, C.GLASS, C.SILVER, M.Glass)
	end,
	PlasticPanel = function()
		plate(4, 4, 0.4, rgb(235, 120, 40), rgb(200, 96, 28), M.SmoothPlastic)
	end,
	WoodPanel = function()
		for index = -2, 2 do
			box(index * 1.2, 0, 0, 1.12, 0.3, 6, if index % 2 == 0 then C.PINE else C.OAK, M.Wood)
		end
		box(0, 0, -2.2, 6, 0.4, 0.5, C.WALNUT, M.Wood)
		box(0, 0, 2.2, 6, 0.4, 0.5, C.WALNUT, M.Wood)
	end,
	GratePanel = function()
		for index = -4, 4 do
			box(index * 0.7, 0, 0, 0.12, 0.2, 5.8, C.SILVER, M.Metal)
			box(0, 0, index * 0.7, 5.8, 0.2, 0.12, C.SILVER, M.Metal)
		end
		for _, side in { -1, 1 } do
			box(side * 2.9, 0, 0, 0.2, 0.4, 6, C.DARK, M.Metal)
			box(0, 0, side * 2.9, 6, 0.4, 0.2, C.DARK, M.Metal)
		end
	end,
	BeamShort = function()
		box(0, 0.4, 0, 1, 0.2, 4, C.RUST, M.CorrodedMetal)
		box(0, -0.4, 0, 1, 0.2, 4, C.RUST, M.CorrodedMetal)
		box(0, 0, 0, 0.25, 0.7, 4, rgb(120, 72, 46), M.CorrodedMetal)
	end,
	BeamLong = function()
		box(0, 0.4, 0, 1, 0.2, 14, C.RUST, M.CorrodedMetal)
		box(0, -0.4, 0, 1, 0.2, 14, C.RUST, M.CorrodedMetal)
		box(0, 0, 0, 0.25, 0.7, 14, rgb(120, 72, 46), M.CorrodedMetal)
	end,
	WoodPole = function()
		tube("y", 0, 0, 0, 10, 1, C.WALNUT, M.Wood)
		tube("y", 0, 4.6, 0, 0.3, 1.1, C.SILVER, M.Metal)
		tube("y", 0, -4.6, 0, 0.3, 1.1, C.SILVER, M.Metal)
	end,
	BigPipe = function()
		for index = 0, 9 do
			local turn = CFrame.Angles(0, 0, math.pi * index / 5) * CFrame.new(0, 1.85, 0)
			box(turn.X, turn.Y, 0, 1.25, 0.3, 7, C.GRAY, M.Concrete, turn.Rotation)
		end
	end,
	PlasticPipe = function()
		tube("x", 0, 0, 0, 8, 0.8, rgb(230, 232, 228))
		tube("x", -3.6, 0, 0, 0.8, 1, rgb(210, 214, 210))
		tube("x", 3.6, 0, 0, 0.8, 1, rgb(210, 214, 210))
	end,
	MetalFrame = function()
		for _, a in { -1.85, 1.85 } do
			for _, b in { -1.85, 1.85 } do
				box(a, 0, b, 0.3, 4, 0.3, C.SILVER, M.Metal)
				box(0, a, b, 4, 0.3, 0.3, C.SILVER, M.Metal)
				box(a, b, 0, 0.3, 0.3, 4, C.SILVER, M.Metal)
			end
		end
	end,
	Ladder = function()
		box(-0.9, 0, 0, 0.25, 8, 0.4, C.YELLOW, M.Metal)
		box(0.9, 0, 0, 0.25, 8, 0.4, C.YELLOW, M.Metal)
		for index = -4, 4 do
			box(0, index * 0.88, 0, 1.7, 0.2, 0.25, C.SILVER, M.Metal)
		end
	end,

	-- Sucata
	SawBlade = function()
		tube("y", 0, 0, 0, 0.3, 3.4, C.SILVER, M.Metal)
		tube("y", 0, 0, 0, 0.4, 0.8, C.DARK, M.Metal)
		for index = 0, 11 do
			local turn = CFrame.Angles(0, math.pi * index / 6, 0)
			local at = turn * CFrame.new(0, 0, -1.75)
			box(at.X, 0, at.Z, 0.5, 0.2, 0.45, C.GRAY, M.Metal, turn * tilt(0, 25, 0))
		end
	end,
	CinderBlock = function()
		box(0, 0, -0.6, 3, 1.5, 0.3, C.GRAY, M.Concrete)
		box(0, 0, 0.6, 3, 1.5, 0.3, C.GRAY, M.Concrete)
		for _, x in { -1.35, 0, 1.35 } do
			box(x, 0, 0, 0.3, 1.5, 1, C.GRAY, M.Concrete)
		end
	end,
	GasCan = function()
		box(0, -0.2, 0, 2, 2, 1, C.RED, M.Metal)
		box(0, 1.05, 0.1, 1, 0.25, 0.3, C.RED, M.Metal)
		tube("y", -0.7, 1, 0, 0.5, 0.4, C.YELLOW)
		box(0, -0.2, -0.5, 1.6, 0.25, 0.08, rgb(140, 30, 26), M.Metal, tilt(0, 0, 45))
		box(0, -0.2, -0.5, 1.6, 0.25, 0.08, rgb(140, 30, 26), M.Metal, tilt(0, 0, -45))
	end,
	PropaneTank = function()
		tube("y", 0, -0.3, 0, 1.8, 2, C.WHITE, M.Metal)
		ball(0, 0.45, 0, 1.9, C.WHITE, M.Metal)
		tube("y", 0, 1.3, 0, 0.4, 1.1, C.BLUE, M.Metal)
		tube("y", 0, -1.3, 0, 0.4, 1.6, C.DARK, M.Metal)
		box(0, 0, -0.98, 0.9, 0.7, 0.08, C.RED)
	end,
	PlasticCrate = function()
		local paint = rgb(46, 110, 190)
		box(0, -0.65, 0, 2.5, 0.2, 2.5, paint)
		for _, side in { -1, 1 } do
			for _, y in { -0.35, 0.15, 0.65 } do
				box(side * 1.15, y, 0, 0.2, 0.25, 2.5, paint)
				box(0, y, side * 1.15, 2.5, 0.25, 0.2, paint)
			end
		end
		legs(1.15, 1.15, 0.75, -0.75, 0.2, rgb(36, 90, 160))
	end,
	TireStack = function()
		for index = 0, 3 do
			local x, y = (index % 2) * 0.16 - 0.08, -1.5 + index
			tube("y", x, y, 0, 0.92, 2.8, C.BLACK, M.Rubber)
			tube("y", x, y, 0, 0.98, 1.4, C.DARK, M.Rubber)
		end
	end,
	SatelliteDish = function()
		for index = 0, 7 do
			local turn = CFrame.Angles(0, 0, math.pi * index / 4)
			local at = turn * CFrame.new(0, 1.35, -0.25)
			box(at.X, at.Y, at.Z, 1.35, 1.2, 0.12, C.WHITE, M.Metal, turn * tilt(25, 0, 0))
		end
		tube("z", 0, 0, 0.1, 0.15, 1.8, C.WHITE, M.Metal)
		box(0, 0, -0.4, 0.12, 0.12, 0.9, C.DARK, M.Metal)
		ball(0, 0, -0.75, 0.4, C.RED)
		box(0, 0, 0.6, 0.4, 0.4, 0.8, C.DARK, M.Metal)
	end,
	PhoneBooth = function()
		local paint = rgb(190, 36, 34)
		legs(1.35, 1.35, 3.2, -3.5, 0.3, paint, M.Metal)
		box(0, 3.3, 0, 3, 0.4, 3, paint, M.Metal)
		box(0, -3.35, 0, 3, 0.3, 3, paint, M.Metal)
		box(0, 0, 1.4, 2.5, 6.4, 0.1, C.GLASS, M.Glass)
		box(-1.4, 0, 0, 0.1, 6.4, 2.5, C.GLASS, M.Glass)
		box(1.4, 0, 0, 0.1, 6.4, 2.5, C.GLASS, M.Glass)
		box(0, 3.3, -1.5, 2.2, 0.3, 0.1, C.WHITE)
		box(0, 0.6, 1, 1, 1.6, 0.6, C.BLACK, M.Metal)
		box(-0.35, 0.6, 0.65, 0.25, 1, 0.2, C.DARK)
	end,
	Mailbox = function()
		box(0, -0.6, 0, 2, 2.8, 2, C.BLUE, M.Metal)
		tube("z", 0, 0.85, 0, 2, 1.95, C.BLUE, M.Metal)
		box(0, 0.7, -1, 1.3, 0.25, 0.1, C.BLACK)
		box(0, -0.4, -1.02, 1, 0.7, 0.06, C.WHITE)
		legs(0.8, 0.8, -1.8, -2, 0.3, C.DARK, M.Metal)
	end,
	StopSign = function()
		tube("y", 0, -1, 0.1, 5, 0.25, C.SILVER, M.Metal)
		for index = 0, 3 do
			box(0, 2.2, 0, 1.05, 2.5, 0.15, C.RED, M.Metal, tilt(0, 0, index * 45))
		end
		box(0, 2.2, -0.12, 1.8, 0.45, 0.08, C.WHITE)
	end,
	OldBomb = function()
		local paint = rgb(72, 84, 58)
		tube("z", 0, 0, 0, 4, 2, paint, M.Metal)
		ball(0, 0, -2, 2, paint, M.Metal)
		tube("z", 0, 0, -1.4, 0.3, 2.06, C.YELLOW, M.Metal)
		tube("z", 0, 0, 2.2, 1, 1.3, paint, M.Metal)
		box(0, 0, 2.5, 2.4, 0.15, 1, C.DARK, M.Metal)
		box(0, 0, 2.5, 0.15, 2.4, 1, C.DARK, M.Metal)
	end,
	Boiler = function()
		tube("y", 0, 0, 0, 5, 2.6, rgb(150, 96, 60), M.CorrodedMetal)
		tube("y", 0, 2.6, 0, 0.8, 1.2, C.DARK, M.Metal)
		for _, y in { -1.8, 0, 1.8 } do
			tube("y", 0, y, 0, 0.2, 2.8, C.DARK, M.Metal)
		end
		tube("z", 0, 0.9, -1.35, 0.3, 0.9, C.WHITE)
		box(0, -0.9, -1.35, 1.2, 1, 0.3, C.BLACK, M.Metal)
		legs(0.8, 0.8, -2.5, -3, 0.35, C.DARK, M.Metal)
	end,
	Wheelbarrow = function()
		box(0, 0.2, 0.2, 2.6, 0.25, 3, rgb(60, 130, 80), M.Metal)
		box(-1.3, 0.7, 0.2, 0.2, 1, 3, rgb(60, 130, 80), M.Metal)
		box(1.3, 0.7, 0.2, 0.2, 1, 3, rgb(60, 130, 80), M.Metal)
		box(0, 0.7, -1.3, 2.6, 1, 0.2, rgb(60, 130, 80), M.Metal, tilt(-20, 0, 0))
		box(0, 0.7, 1.7, 2.6, 1, 0.2, rgb(60, 130, 80), M.Metal)
		tube("x", 0, -0.65, -1.7, 0.4, 1.3, C.BLACK, M.Rubber)
		box(-0.9, 0, 0.6, 0.2, 0.2, 4, C.WALNUT, M.Wood)
		box(0.9, 0, 0.6, 0.2, 0.2, 4, C.WALNUT, M.Wood)
		box(-0.9, -0.7, 1.2, 0.2, 1.2, 0.2, C.DARK, M.Metal)
		box(0.9, -0.7, 1.2, 0.2, 1.2, 0.2, C.DARK, M.Metal)
	end,
	ShoppingCart = function()
		box(0, 0, 0, 2.4, 0.12, 3.6, C.SILVER, M.Metal)
		for _, side in { -1, 1 } do
			for _, y in { 0.5, 1, 1.5 } do
				box(side * 1.2, y, 0, 0.1, 0.1, 3.6, C.SILVER, M.Metal)
				box(0, y, side * 1.8, 2.4, 0.1, 0.1, C.SILVER, M.Metal)
			end
			tube("x", side * 0.95, -1.7, -1.4, 0.25, 0.6, C.BLACK, M.Rubber)
			tube("x", side * 0.95, -1.7, 1.4, 0.25, 0.6, C.BLACK, M.Rubber)
		end
		legs(1.15, 1.75, 1.6, -1.4, 0.12, C.SILVER, M.Metal)
		tube("x", 0, 1.85, 2, 2.5, 0.3, C.RED)
	end,
	Suitcase = function()
		box(0, -0.15, 0, 3, 2, 1, rgb(134, 82, 48), M.Fabric)
		box(-1, -0.15, 0, 0.3, 2.06, 1.06, rgb(90, 54, 32), M.Fabric)
		box(1, -0.15, 0, 0.3, 2.06, 1.06, rgb(90, 54, 32), M.Fabric)
		box(0, 1.1, 0, 1, 0.16, 0.3, C.BLACK)
		box(-0.45, 0.95, 0, 0.14, 0.3, 0.3, C.BLACK)
		box(0.45, 0.95, 0, 0.14, 0.3, 0.3, C.BLACK)
		box(0, 0.4, -0.52, 0.4, 0.3, 0.08, C.BRASS, M.Metal)
	end,
	HayBale = function()
		box(0, 0, 0, 3.9, 2, 2.4, rgb(222, 184, 88), M.Grass)
		box(-1.1, 0, 0, 0.12, 2.1, 2.5, C.WALNUT)
		box(1.1, 0, 0, 0.12, 2.1, 2.5, C.WALNUT)
		box(1.9, 0.3, 0.4, 0.3, 0.8, 0.9, rgb(236, 204, 112), M.Grass, tilt(15, 0, 10))
		box(-1.9, -0.3, -0.4, 0.3, 0.8, 0.9, rgb(236, 204, 112), M.Grass, tilt(-15, 0, 10))
	end,
	Dynamite = function()
		for _, x in { -0.5, 0, 0.5 } do
			tube("z", x, -0.2, 0, 2, 0.5, rgb(214, 42, 34))
		end
		tube("z", -0.25, 0.2, 0, 2, 0.5, rgb(214, 42, 34))
		tube("z", 0.25, 0.2, 0, 2, 0.5, rgb(214, 42, 34))
		box(0, 0, -0.5, 1.5, 0.95, 0.2, C.BLACK)
		box(0, 0, 0.5, 1.5, 0.95, 0.2, C.BLACK)
		box(0, 0.45, 0, 0.7, 0.15, 0.7, C.DARK)
		box(0, 0.5, 0, 0.35, 0.1, 0.3, rgb(255, 70, 50), M.Neon)
	end,

	-- Móveis
	Mattress = function()
		box(0, 0, 0, 3.9, 0.9, 6.9, C.WHITE, M.Fabric)
		for index = -3, 3 do
			box(index * 0.55, 0, 0, 0.2, 0.94, 6.94, rgb(120, 160, 205), M.Fabric)
		end
		box(0, 0.45, 0, 4, 0.1, 7, rgb(224, 224, 218), M.Fabric)
	end,
	Fireplace = function()
		local brick = rgb(150, 72, 56)
		box(-2, -0.3, 0, 1, 4.4, 2, brick, M.Brick)
		box(2, -0.3, 0, 1, 4.4, 2, brick, M.Brick)
		box(0, 1.3, 0, 3, 1.2, 2, brick, M.Brick)
		box(0, -0.5, 0.85, 3, 4, 0.3, C.BLACK, M.Brick)
		box(0, 2.2, 0, 5, 0.6, 2, C.WALNUT, M.Wood)
		tube("x", 0, -2.2, 0, 2.4, 0.5, C.OAK, M.Wood)
		tube("x", 0, -1.85, 0.3, 2, 0.45, C.OAK, M.Wood)
		box(0, -1.4, 0, 1.2, 1, 0.5, C.FLAME, M.Neon, tilt(0, 0, 45))
		box(0, -2.4, 0, 3, 0.2, 2, C.GRAY, M.Concrete)
	end,
	ComputerMonitor = function()
		box(0, 0.3, 0.3, 2.4, 1.9, 1.6, C.CREAM)
		box(0, 0.35, -0.7, 2.5, 2.2, 0.5, C.CREAM)
		box(0, 0.4, -0.96, 2, 1.5, 0.08, rgb(40, 110, 200), M.Neon)
		box(0, -1.05, 0, 1.6, 0.4, 1.5, rgb(200, 190, 164))
		box(0.9, -0.55, -0.98, 0.2, 0.15, 0.06, rgb(80, 220, 110), M.Neon)
	end,
	GrandfatherClock = function()
		box(0, 0, 0.1, 1.7, 5.6, 1.3, C.WALNUT, M.Wood)
		box(0, 2.4, 0, 2, 1.8, 1.5, C.WALNUT, M.Wood)
		box(0, -3.05, 0, 2, 0.9, 1.5, C.WALNUT, M.Wood)
		box(0, 3.4, 0, 1.4, 0.3, 1.3, C.OAK, M.Wood)
		tube("z", 0, 2.4, -0.74, 0.1, 1.4, C.WHITE)
		box(0, 2.6, -0.8, 0.1, 0.5, 0.06, C.BLACK)
		box(0.2, 2.4, -0.8, 0.4, 0.1, 0.06, C.BLACK)
		box(0, -0.6, -0.56, 1.1, 3.2, 0.06, C.GLASS, M.Glass)
		box(0, 0, -0.6, 0.1, 1.8, 0.06, C.BRASS, M.Metal)
		tube("z", 0, -1.1, -0.6, 0.1, 0.7, C.BRASS, M.Metal)
	end,
	Jukebox = function()
		box(0, -0.8, 0.1, 3, 3.4, 1.8, rgb(130, 50, 34), M.Wood)
		tube("z", 0, 0.9, 0.1, 1.8, 3, rgb(130, 50, 34), M.Wood)
		tube("z", 0, 0.9, -0.85, 0.1, 2.4, rgb(255, 190, 60), M.Neon)
		tube("z", 0, 0.9, -0.92, 0.1, 1.9, rgb(50, 30, 30))
		box(-1.3, -0.8, -0.85, 0.25, 3.2, 0.12, rgb(255, 80, 120), M.Neon)
		box(1.3, -0.8, -0.85, 0.25, 3.2, 0.12, rgb(80, 210, 255), M.Neon)
		for index = -2, 2 do
			box(index * 0.4, -1.2, -0.85, 0.16, 1.8, 0.1, C.BRASS, M.Metal)
		end
	end,
	ArcadeMachine = function()
		box(0, -1.6, 0, 2.6, 2.8, 3, rgb(40, 40, 60))
		box(0, 1.3, 0.7, 2.6, 3.4, 1.6, rgb(40, 40, 60))
		box(0, 2.7, 0, 2.6, 0.7, 2.6, rgb(230, 50, 120), M.Neon)
		box(0, 1.2, -0.2, 2.2, 1.8, 0.2, rgb(60, 220, 160), M.Neon, tilt(-12, 0, 0))
		box(0, -0.1, -0.75, 2.6, 0.3, 1.5, C.BLACK, M.Metal, tilt(-8, 0, 0))
		ball(-0.6, 0.35, -0.9, 0.4, C.RED)
		tube("y", 0.3, 0.12, -0.9, 0.2, 0.3, C.YELLOW)
		tube("y", 0.8, 0.12, -0.9, 0.2, 0.3, C.BLUE)
		box(-1.35, 0, 0.1, 0.12, 6, 2.6, rgb(120, 60, 200))
		box(1.35, 0, 0.1, 0.12, 6, 2.6, rgb(120, 60, 200))
	end,
	Grill = function()
		tube("x", 0, 0.4, 0, 3, 2, C.BLACK, M.Metal)
		box(0, 0.45, 0, 3, 0.1, 2, C.SILVER, M.Metal)
		box(0, 0.7, -1, 1.2, 0.15, 0.2, C.SILVER, M.Metal)
		legs(1.2, 0.7, 0, -1.75, 0.2, C.DARK, M.Metal)
		box(0, -1, 0, 2.6, 0.12, 1.4, C.OAK, M.Wood)
		tube("y", 1, 1.55, 0.2, 0.4, 0.4, C.DARK, M.Metal)
	end,

	-- Engraçadas
	Watermelon = function()
		ball(0, 0, 0, 2.5, rgb(52, 120, 50))
		ring(10, 1.27, 0.2, 0.1, rgb(28, 74, 34))
		tube("x", 0.65, 0, 0, 0.18, 2.2, rgb(28, 74, 34))
		tube("x", -0.65, 0, 0, 0.18, 2.2, rgb(28, 74, 34))
		tube("y", 0, 1.25, 0, 0.2, 0.2, C.OAK, M.Wood)
	end,
	GardenGnome = function()
		tube("y", 0, -1.3, 0, 0.4, 1.6, C.GREEN)
		tube("y", 0, -0.6, 0, 1.2, 1.4, C.BLUE)
		ball(0, 0.3, 0, 1.1, rgb(236, 180, 150))
		box(0, -0.1, -0.45, 0.9, 0.9, 0.3, C.WHITE)
		ball(0, 0.35, -0.58, 0.28, rgb(220, 130, 110))
		ball(-0.22, 0.5, -0.45, 0.16, C.BLACK)
		ball(0.22, 0.5, -0.45, 0.16, C.BLACK)
		tube("y", 0, 0.75, 0, 0.3, 1.2, C.RED)
		tube("y", 0, 1.05, 0, 0.4, 0.8, C.RED)
		tube("y", 0, 1.35, 0, 0.35, 0.4, C.RED)
	end,
	RubberDuck = function()
		local yellow = rgb(255, 214, 40)
		ball(0, -0.5, 0.4, 2, yellow)
		box(0, -0.55, 0.3, 2.3, 1.2, 2.2, yellow)
		box(0, 0, 1.3, 1.2, 0.5, 0.9, yellow, nil, tilt(25, 0, 0))
		ball(0, 0.75, -0.55, 1.5, yellow)
		box(0, 0.65, -1.4, 0.8, 0.25, 0.7, rgb(255, 130, 30))
		ball(-0.45, 1, -1.1, 0.3, C.BLACK)
		ball(0.45, 1, -1.1, 0.3, C.BLACK)
	end,
	GiantHotdog = function()
		tube("z", -0.6, -0.2, 0, 5.4, 1.4, rgb(214, 156, 84))
		tube("z", 0.6, -0.2, 0, 5.4, 1.4, rgb(214, 156, 84))
		tube("z", 0, 0.25, 0, 6, 1.1, rgb(178, 66, 44))
		for index = -4, 4 do
			box((index % 2) * 0.5 - 0.25, 0.8, index * 0.6, 0.7, 0.14, 0.22, C.YELLOW, nil, tilt(0, (index % 2) * 90 - 45, 0))
		end
	end,
	GiantBurger = function()
		tube("y", 0, -1.1, 0, 0.8, 3.8, rgb(206, 144, 74))
		tube("y", 0, -0.5, 0, 0.5, 3.9, rgb(104, 58, 36))
		box(0, -0.18, 0, 2.7, 0.14, 2.7, rgb(255, 196, 50), nil, tilt(0, 45, 0))
		tube("y", 0, 0, 0, 0.3, 3.7, rgb(200, 50, 40))
		tube("y", 0, 0.25, 0, 0.2, 4, rgb(110, 190, 70))
		tube("y", 0, 0.65, 0, 0.7, 3.8, rgb(214, 152, 80))
		tube("y", 0, 1.15, 0, 0.6, 3, rgb(214, 152, 80))
		for index = 0, 5 do
			local angle = math.pi * index / 3
			box(math.cos(angle) * 0.9, 1.45, math.sin(angle) * 0.9, 0.25, 0.1, 0.14, C.CREAM)
		end
	end,
	Cactus = function()
		local green = rgb(70, 140, 70)
		tube("y", 0, 0.4, 0, 4, 1.1, green)
		ball(0, 2.35, 0, 1.1, green)
		tube("x", -0.8, 0.4, 0, 1, 0.7, green)
		tube("y", -1.1, 1, 0, 1.4, 0.7, green)
		tube("x", 0.8, 1, 0, 1, 0.7, green)
		tube("y", 1.1, 1.6, 0, 1.4, 0.7, green)
		tube("y", 0, -2.2, 0, 1.6, 1.7, rgb(190, 100, 62))
		ball(0, 2.8, 0, 0.4, rgb(255, 120, 170))
	end,
	ToyHorse = function()
		local coat = rgb(236, 226, 206)
		box(0, 0.1, 0.1, 1.3, 1.3, 3, coat)
		box(0, 1.2, -1.3, 0.8, 1.7, 0.8, coat, nil, tilt(20, 0, 0))
		box(0, 1.9, -1.85, 0.7, 0.7, 1.2, coat)
		box(0, 1.4, -0.95, 0.3, 1.6, 0.4, C.WALNUT, nil, tilt(20, 0, 0))
		box(0, 0.8, 0.1, 1.5, 0.2, 1.1, C.RED)
		legs(0.45, 1.2, -0.4, -2, 0.4, coat)
		box(0, 0.2, 1.8, 0.3, 1.2, 0.4, C.WALNUT, nil, tilt(-20, 0, 0))
		box(-0.7, -2.15, 0, 0.3, 0.3, 4.4, C.RED, M.Wood)
		box(0.7, -2.15, 0, 0.3, 0.3, 4.4, C.RED, M.Wood)
	end,
	RedBalloon = function()
		balloon(0.7, 0, 2.4, rgb(230, 44, 44))
		box(0, -1.15, 0, 0.08, 1.5, 0.08, C.WHITE)
		box(0, -1.85, 0, 0.5, 0.15, 0.5, C.DARK, M.Metal)
	end,
	HeartBalloon = function()
		local pink = rgb(255, 90, 160)
		ball(-0.6, 1.1, 0, 1.6, pink)
		ball(0.6, 1.1, 0, 1.6, pink)
		box(0, 0.6, 0, 1.55, 1.55, 1.3, pink, nil, tilt(0, 0, 45))
		box(0, -1.15, 0, 0.08, 1.5, 0.08, C.WHITE)
		box(0, -1.85, 0, 0.5, 0.15, 0.5, C.DARK, M.Metal)
	end,
	BalloonBunch = function()
		balloon(1.9, 0, 2, rgb(255, 214, 60))
		balloon(1, -1, 1.9, rgb(80, 160, 255))
		balloon(1, 1, 1.9, rgb(90, 210, 110))
		ball(0, 0.9, -0.95, 1.9, rgb(240, 70, 80))
		ball(0, 0.9, 0.95, 1.9, rgb(200, 110, 255))
		box(0, -1.4, 0, 0.1, 2.8, 0.1, C.WHITE)
		box(-0.35, -1, 0, 0.08, 2, 0.08, C.WHITE, nil, tilt(0, 0, 18))
		box(0.35, -1, 0, 0.08, 2, 0.08, C.WHITE, nil, tilt(0, 0, -18))
		box(0, -2.85, 0, 0.7, 0.2, 0.7, C.DARK, M.Metal)
	end,
	GiantEgg = function()
		ball(0, -0.35, 0, 2.5, rgb(250, 236, 214))
		ball(0, 0.25, 0, 2.2, rgb(250, 236, 214))
		ball(0, 0.75, 0, 1.6, rgb(250, 236, 214))
		for index = 0, 5 do
			local angle = math.pi * index / 3
			ball(math.cos(angle) * 1.02, -0.3 + (index % 3) * 0.35, math.sin(angle) * 1.02, 0.45, rgb(214, 176, 132))
		end
	end,
	Flamingo = function()
		local pink = rgb(255, 110, 160)
		box(0, 0.4, 0.3, 1.2, 1.1, 2, pink, nil, tilt(-12, 0, 0))
		box(0, 1.3, -0.7, 0.35, 1.7, 0.35, pink)
		box(0, 2.1, -0.95, 0.5, 0.5, 0.8, pink)
		box(0, 2, -1.4, 0.3, 0.3, 0.4, C.BLACK)
		box(0, 0.6, 1.3, 0.7, 0.4, 0.7, rgb(240, 80, 130), nil, tilt(-25, 0, 0))
		box(-0.25, -1.2, 0.2, 0.14, 2.4, 0.14, C.SILVER, M.Metal)
		box(0.25, -1.2, 0.2, 0.14, 2.4, 0.14, C.SILVER, M.Metal)
		box(0, -2.4, 0.2, 1.2, 0.2, 1, C.GREEN)
	end,
	Pumpkin = function()
		local orange = rgb(238, 122, 30)
		ball(0, -0.15, 0, 2.2, orange)
		for index = 0, 5 do
			local angle = math.pi * index / 3
			ball(math.cos(angle) * 0.45, -0.2, math.sin(angle) * 0.45, 1.95, if index % 2 == 0 then orange else rgb(222, 106, 22))
		end
		tube("y", 0, 1.1, 0, 0.5, 0.35, C.GREEN)
		wedge(-0.45, 0.2, -1.25, 0.4, 0.4, 0.3, rgb(255, 214, 80), M.Neon)
		wedge(0.45, 0.2, -1.25, 0.4, 0.4, 0.3, rgb(255, 214, 80), M.Neon)
		box(0, -0.5, -1.28, 1.1, 0.25, 0.25, rgb(255, 214, 80), M.Neon)
	end,
	Coffin = function()
		box(0, -0.15, 0, 2.4, 1.6, 7.6, C.WALNUT, M.Wood)
		box(0, -0.15, 1.5, 3, 1.5, 3, C.WALNUT, M.Wood)
		box(0, 0.75, 0, 2.6, 0.3, 7.8, rgb(80, 48, 30), M.Wood)
		box(0, 0.75, 1.5, 3, 0.28, 3, rgb(80, 48, 30), M.Wood)
		box(0, 0.93, 1.2, 0.3, 0.1, 2.8, C.BRASS, M.Metal)
		box(0, 0.93, 1.7, 1.4, 0.1, 0.3, C.BRASS, M.Metal)
	end,
	ChickenStatue = function()
		box(0, -0.3, 0.2, 1.7, 1.7, 2.3, C.WHITE)
		box(0, 0.95, -0.75, 0.9, 1.6, 0.9, C.WHITE)
		box(0, 1.85, -0.75, 0.25, 0.4, 0.9, C.RED)
		wedge(0, 1.25, -1.4, 0.4, 0.4, 0.5, C.YELLOW)
		box(0, 0.8, -1.25, 0.25, 0.5, 0.2, C.RED)
		box(-0.47, 1.35, -0.9, 0.08, 0.2, 0.2, C.BLACK)
		box(0.47, 1.35, -0.9, 0.08, 0.2, 0.2, C.BLACK)
		box(0, 0.5, 1.3, 0.9, 1.3, 0.6, C.WHITE, nil, tilt(20, 0, 0))
		box(-0.95, -0.2, 0.3, 0.2, 1, 1.5, C.CREAM)
		box(0.95, -0.2, 0.3, 0.2, 1, 1.5, C.CREAM)
		box(-0.4, -1.6, 0, 0.2, 0.9, 0.4, C.YELLOW)
		box(0.4, -1.6, 0, 0.2, 0.9, 0.4, C.YELLOW)
	end,
	TeddyBear = function()
		local fur = rgb(160, 104, 60)
		ball(0, -0.7, 0, 2, fur)
		ball(0, 0.85, 0, 1.6, fur)
		ball(-0.65, 1.5, 0, 0.6, fur)
		ball(0.65, 1.5, 0, 0.6, fur)
		ball(0, -0.7, -0.35, 1.5, rgb(208, 164, 116))
		ball(0, 0.7, -0.6, 0.7, rgb(208, 164, 116))
		ball(0, 0.85, -0.92, 0.2, C.BLACK)
		ball(-0.35, 1.1, -0.68, 0.2, C.BLACK)
		ball(0.35, 1.1, -0.68, 0.2, C.BLACK)
		ball(-1.1, -0.3, -0.2, 0.8, fur)
		ball(1.1, -0.3, -0.2, 0.8, fur)
		ball(-0.65, -1.35, -0.6, 0.9, fur)
		ball(0.65, -1.35, -0.6, 0.9, fur)
	end,
	TopHat = function()
		tube("y", 0, -0.9, 0, 0.2, 3, C.BLACK)
		tube("y", 0, 0.1, 0, 1.8, 2, C.BLACK)
		tube("y", 0, -0.55, 0, 0.5, 2.06, C.RED)
	end,
	SoccerBall = function()
		ball(0, 0, 0, 2.5, C.WHITE)
		for _, spot in { Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(0.87, 0.45, -0.2), Vector3.new(-0.87, 0.45, -0.2), Vector3.new(0.6, -0.75, 0.3), Vector3.new(-0.6, -0.75, 0.3), Vector3.new(0, 1, 0), Vector3.new(0, -0.3, -0.95) } do
			local at = spot.Unit * 0.95
			ball(at.X, at.Y, at.Z, 0.72, C.BLACK)
		end
	end,
	GiantMug = function()
		tube("y", -0.3, 0, 0, 3, 2.4, C.WHITE)
		tube("y", -0.3, 1.45, 0, 0.14, 2.1, rgb(84, 50, 30))
		tube("y", -0.3, 0, 0, 0.6, 2.46, C.RED)
		box(1.2, 0.7, 0, 0.8, 0.35, 0.4, C.WHITE)
		box(1.2, -0.7, 0, 0.8, 0.35, 0.4, C.WHITE)
		box(1.42, 0, 0, 0.35, 1.7, 0.4, C.WHITE)
	end,
	GiantBanana = function()
		local yellow = rgb(255, 220, 60)
		for index = -2, 2 do
			box(0, index * index * 0.22 - 0.45, index * 1.1, 1 - math.abs(index) * 0.12, 1 - math.abs(index) * 0.1, 1.35, yellow, nil, tilt(-index * 18, 0, 0))
		end
		box(0, 0.75, -2.75, 0.35, 0.4, 0.4, C.WALNUT)
		box(0, 0.75, 2.75, 0.35, 0.4, 0.4, C.WALNUT)
	end,
	Skull = function()
		local bone = rgb(232, 224, 200)
		ball(0, 0.35, 0.15, 2.3, bone)
		box(0, -0.6, -0.5, 1.4, 0.9, 1.2, bone)
		box(0, -1.2, -0.45, 1.2, 0.5, 1.1, rgb(214, 204, 178))
		ball(-0.45, 0.2, -0.85, 0.7, C.BLACK)
		ball(0.45, 0.2, -0.85, 0.7, C.BLACK)
		box(0, -0.3, -1.08, 0.25, 0.35, 0.12, C.BLACK)
		for index = -1, 1 do
			box(index * 0.35, -0.95, -1.1, 0.08, 0.5, 0.08, C.BLACK)
		end
	end,
}

return builders
