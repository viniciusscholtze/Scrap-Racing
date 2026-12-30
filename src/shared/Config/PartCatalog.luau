--[[
	Catálogo PROVISÓRIO de peças do protótipo. Nomes, tamanhos e atributos aguardam aprovação.

	Behavior:
	  Structure  peça comum, presa por solda
	  Wheel      gira em volta do próprio eixo X
	  Seat       banco do motorista: o centro do veículo; só anda o que está ligado a ele
	  Motor      dá força às rodas ligadas a ele
	Shape: Block, Cylinder (eixo no X) ou Ball.
	Strength é quanto dano de batida a peça aguenta (ver VehicleConfig.Damage).
	Mass está na unidade de massa do Roblox. A densidade é calculada em PieceFactory.
]]
export type Shape = "Block" | "Cylinder" | "Ball"
export type Behavior = "Structure" | "Wheel" | "Seat" | "Motor"
-- Torque: força somada em todas as rodas. MaxSpeed: giro máximo da roda, em rad/s.
-- Thrust: força somada em todas as hélices.
export type Motor = { Torque: number, MaxSpeed: number, Thrust: number }
export type Medium = "Any" | "Air" | "Water"
-- Empurra para o -Z da peça. IsRocket: propulsor, que funciona sem motor.
export type Thrust = { Force: number, Medium: Medium, IsRocket: boolean? }
-- Luz sempre acesa. Face: de que lado da peça ela sai (Front é o -Z).
export type Light = { Color: Color3, Face: "Front" | "Back" | "Top", Range: number, Brightness: number }
-- MaxLoad: peso que a roda carrega sem perder aderência. Tread: em que chão ela gruda melhor.
export type Wheel = { MaxLoad: number, Tread: "Street" | "OffRoad" | "Narrow" }
-- A peça explode depois de muito danificada. Radius: até onde alcança, em studs. Power: dano no centro.
-- Fuse: quantos segundos pega fogo antes. IsFirework: explode em várias cores.
-- IsTriggered: também explode quando o piloto manda (dinamite).
export type Blast = { Radius: number, Power: number, Fuse: number, IsFirework: boolean?, IsTriggered: boolean? }
-- Lift: peso que um balão sustenta no ar.
type Special = { Motor: Motor?, Thrust: Thrust?, Light: Light?, Wheel: Wheel?, Lift: number? }
export type Entry = {
	Id: string,
	Category: string,
	Shape: Shape,
	Behavior: Behavior,
	Size: Vector3,
	Color: Color3,
	Material: Enum.Material,
	Mass: number,
	Friction: number,
	Elasticity: number,
	Strength: number,
	-- Peso que a peça sustenta na água, toda submersa. Flutua sozinha se for maior que Mass.
	Float: number,
	Motor: Motor?,
	Thrust: Thrust?,
	Light: Light?,
	Wheel: Wheel?,
	Lift: number?,
	Blast: Blast?,
}

local PartCatalog = {}

-- Abas do catálogo, na ordem em que aparecem. Móveis e partes de veículos foram pedidos pelo
-- usuário. Construction (placas e tubos) e Fun (engraçadas) seguem o menu do Garry's Mod.
PartCatalog.Categories = { "Furniture", "Vehicle", "Construction", "Materials", "Fun" }
-- Divisões da aba de partes de veículos, na ordem em que aparecem. Ver PartCatalog.section.
PartCatalog.Sections = { "Seat", "Wheels", "Motors", "Thrusters", "Lights", "Body" }

local function entry(
	id: string,
	category: string,
	shape: Shape,
	behavior: Behavior,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	mass: number,
	friction: number,
	elasticity: number,
	strength: number,
	float: number,
	special: Special?
): Entry
	local extra: Special = special or {}
	return {
		Id = id,
		Category = category,
		Shape = shape,
		Behavior = behavior,
		Size = size,
		Color = color,
		Material = material,
		Mass = mass,
		Friction = friction,
		Elasticity = elasticity,
		Strength = strength,
		Float = float,
		Motor = extra.Motor,
		Thrust = extra.Thrust,
		Light = extra.Light,
		Wheel = extra.Wheel,
		Lift = extra.Lift,
		Blast = nil,
	}
end

local rgb = Color3.fromRGB
local M = Enum.Material

PartCatalog.List = {
	entry("Bathtub", "Furniture", "Block", "Structure", Vector3.new(4, 2, 7), rgb(235, 238, 240), M.SmoothPlastic, 140, 0.3, 0.1, 90, 850),
	entry("OldChair", "Furniture", "Block", "Structure", Vector3.new(2, 3, 2), rgb(170, 74, 60), M.Fabric, 15, 0.6, 0.2, 50, 10),
	entry("Fridge", "Furniture", "Block", "Structure", Vector3.new(3, 6, 3), rgb(190, 205, 205), M.Metal, 180, 0.3, 0.1, 100, 350),
	entry("WasherMotor", "Vehicle", "Block", "Motor", Vector3.new(2, 2, 2), rgb(225, 225, 215), M.Metal, 50, 0.4, 0.1, 60, 0, { Motor = { Torque = 11000, MaxSpeed = 45, Thrust = 7000 } }),
	entry("TableTop", "Furniture", "Block", "Structure", Vector3.new(5, 0.5, 3), rgb(150, 100, 60), M.Wood, 30, 0.5, 0.2, 35, 90),

	entry("MetalBeam", "Materials", "Block", "Structure", Vector3.new(1, 1, 8), rgb(120, 125, 130), M.DiamondPlate, 120, 0.4, 0.1, 160, 0),
	entry("MetalSheet", "Materials", "Block", "Structure", Vector3.new(6, 0.4, 6), rgb(140, 110, 90), M.CorrodedMetal, 110, 0.4, 0.1, 90, 0),
	entry("Barrel", "Materials", "Cylinder", "Structure", Vector3.new(4, 3, 3), rgb(60, 110, 170), M.Metal, 60, 0.35, 0.2, 70, 300),

	entry("DriverSeat", "Vehicle", "Block", "Seat", Vector3.new(3, 1, 3), rgb(200, 45, 40), M.Fabric, 40, 0.6, 0.1, 140, 30),
	entry("ShopFan", "Vehicle", "Block", "Structure", Vector3.new(4, 4, 1), rgb(120, 140, 150), M.Metal, 40, 0.4, 0.1, 50, 0, { Thrust = { Force = 12000, Medium = "Air" } }),
	entry("BoatPropeller", "Vehicle", "Block", "Structure", Vector3.new(1.5, 1.5, 1), rgb(190, 150, 60), M.Metal, 20, 0.4, 0.1, 70, 0, { Thrust = { Force = 16000, Medium = "Water" } }),
	entry("Rocket", "Vehicle", "Block", "Structure", Vector3.new(1.5, 1.5, 4), rgb(200, 50, 45), M.Metal, 50, 0.4, 0.1, 70, 0, { Thrust = { Force = 14000, Medium = "Any", IsRocket = true } }),

	entry("CarWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(1, 3, 3), rgb(45, 45, 48), M.Rubber, 40, 1, 0.3, 80, 30, { Wheel = { MaxLoad = 300, Tread = "Street" } }),
	entry("CartWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(0.8, 2, 2), rgb(90, 90, 95), M.Rubber, 12, 0.7, 0.3, 40, 5, { Wheel = { MaxLoad = 140, Tread = "Street" } }),
	entry("TractorWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(1.6, 5, 5), rgb(40, 38, 36), M.Rubber, 120, 1.2, 0.3, 140, 200, { Wheel = { MaxLoad = 900, Tread = "OffRoad" } }),
	entry("CarEngine", "Vehicle", "Block", "Motor", Vector3.new(2.5, 2, 2), rgb(95, 60, 55), M.DiamondPlate, 130, 0.4, 0.1, 110, 0, { Motor = { Torque = 30000, MaxSpeed = 65, Thrust = 16000 } }),
	entry("Headlight", "Vehicle", "Block", "Structure", Vector3.new(1.5, 1, 0.5), rgb(255, 250, 225), M.Neon, 5, 0.4, 0.1, 30, 5, { Light = { Color = rgb(255, 244, 214), Face = "Front", Range = 50, Brightness = 4 } }),
	entry("TailLight", "Vehicle", "Block", "Structure", Vector3.new(1.5, 0.5, 0.5), rgb(255, 40, 30), M.Neon, 3, 0.4, 0.1, 25, 3, { Light = { Color = rgb(255, 50, 40), Face = "Back", Range = 16, Brightness = 3 } }),

	entry("Plank", "Materials", "Block", "Structure", Vector3.new(2, 0.4, 8), rgb(196, 154, 100), M.WoodPlanks, 25, 0.5, 0.2, 35, 120),
	entry("Crate", "Materials", "Block", "Structure", Vector3.new(3, 3, 3), rgb(175, 130, 80), M.WoodPlanks, 40, 0.5, 0.2, 40, 150),

	entry("BeachBall", "Materials", "Ball", "Structure", Vector3.new(3, 3, 3), rgb(250, 190, 60), M.SmoothPlastic, 2, 0.6, 0.9, 15, 120),
	-- Peças novas da 1.6.
	entry("Sofa", "Furniture", "Block", "Structure", Vector3.new(7, 3, 3), rgb(148, 52, 46), M.Fabric, 70, 0.6, 0.2, 60, 150),
	entry("Armchair", "Furniture", "Block", "Structure", Vector3.new(4, 3, 3), rgb(196, 152, 78), M.Fabric, 40, 0.6, 0.2, 50, 90),
	entry("WoodChair", "Furniture", "Block", "Structure", Vector3.new(2, 4, 2), rgb(158, 108, 62), M.Wood, 10, 0.5, 0.2, 25, 30),
	entry("Stool", "Furniture", "Block", "Structure", Vector3.new(2, 3, 2), rgb(98, 62, 38), M.Wood, 8, 0.5, 0.2, 25, 25),
	entry("RoundTable", "Furniture", "Block", "Structure", Vector3.new(4, 3, 4), rgb(158, 108, 62), M.Wood, 35, 0.5, 0.2, 45, 100),
	entry("Desk", "Furniture", "Block", "Structure", Vector3.new(5, 3, 3), rgb(158, 108, 62), M.Wood, 60, 0.5, 0.2, 60, 160),
	entry("Dresser", "Furniture", "Block", "Structure", Vector3.new(4, 4, 2), rgb(98, 62, 38), M.Wood, 70, 0.5, 0.2, 60, 170),
	entry("Bookshelf", "Furniture", "Block", "Structure", Vector3.new(4, 6, 1.5), rgb(98, 62, 38), M.Wood, 60, 0.5, 0.2, 50, 140),
	entry("BedFrame", "Furniture", "Block", "Structure", Vector3.new(4, 3, 7), rgb(190, 195, 200), M.Metal, 60, 0.5, 0.3, 70, 110),
	entry("Stove", "Furniture", "Block", "Structure", Vector3.new(3, 3.5, 3), rgb(236, 238, 238), M.Metal, 120, 0.4, 0.1, 100, 80),
	entry("WashingMachine", "Furniture", "Block", "Structure", Vector3.new(3, 3.5, 3), rgb(236, 238, 238), M.Metal, 110, 0.4, 0.1, 90, 150),
	entry("Sink", "Furniture", "Block", "Structure", Vector3.new(3, 3, 2), rgb(236, 238, 238), M.SmoothPlastic, 45, 0.4, 0.1, 45, 20),
	entry("Toilet", "Furniture", "Block", "Structure", Vector3.new(2, 3, 3), rgb(236, 238, 238), M.SmoothPlastic, 50, 0.4, 0.1, 45, 20),
	entry("Radiator", "Furniture", "Block", "Structure", Vector3.new(4, 3, 1), rgb(222, 212, 184), M.Metal, 90, 0.4, 0.1, 120, 0),
	entry("Door", "Furniture", "Block", "Structure", Vector3.new(3, 6.5, 0.4), rgb(158, 108, 62), M.Wood, 35, 0.5, 0.2, 40, 110),
	entry("VendingMachine", "Furniture", "Block", "Structure", Vector3.new(4, 7, 3), rgb(40, 84, 150), M.Metal, 260, 0.4, 0.1, 140, 300),
	entry("Locker", "Furniture", "Block", "Structure", Vector3.new(2, 6, 2), rgb(96, 118, 122), M.Metal, 80, 0.4, 0.1, 90, 110),
	entry("Bench", "Furniture", "Block", "Structure", Vector3.new(6, 1.5, 2), rgb(205, 165, 110), M.Wood, 40, 0.5, 0.2, 55, 90),

	entry("MotorcycleWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(0.7, 2.6, 2.6), rgb(28, 28, 30), M.Rubber, 18, 0.9, 0.3, 55, 12, { Wheel = { MaxLoad = 180, Tread = "Street" } }),
	entry("WagonWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(0.5, 4, 4), rgb(98, 62, 38), M.Wood, 35, 0.6, 0.2, 50, 60, { Wheel = { MaxLoad = 250, Tread = "Narrow" } }),
	entry("MowerEngine", "Vehicle", "Block", "Motor", Vector3.new(1.5, 1.5, 1.5), rgb(180, 48, 40), M.Metal, 30, 0.4, 0.1, 50, 0, { Motor = { Torque = 8000, MaxSpeed = 40, Thrust = 5000 } }),
	entry("TruckEngine", "Vehicle", "Block", "Motor", Vector3.new(3.5, 2.5, 2.5), rgb(235, 185, 45), M.DiamondPlate, 260, 0.4, 0.1, 170, 0, { Motor = { Torque = 50000, MaxSpeed = 60, Thrust = 24000 } }),
	entry("PlanePropeller", "Vehicle", "Block", "Structure", Vector3.new(7, 7, 1), rgb(150, 104, 62), M.Wood, 60, 0.4, 0.1, 50, 40, { Thrust = { Force = 20000, Medium = "Air" } }),
	entry("Beacon", "Vehicle", "Block", "Structure", Vector3.new(1, 1, 1), rgb(255, 180, 40), M.Neon, 4, 0.4, 0.1, 25, 4, { Light = { Color = rgb(255, 180, 40), Face = "Top", Range = 20, Brightness = 3 } }),
	entry("Bumper", "Vehicle", "Block", "Structure", Vector3.new(5, 1, 1), rgb(190, 195, 200), M.Metal, 35, 0.4, 0.1, 180, 0),
	entry("CarDoor", "Vehicle", "Block", "Structure", Vector3.new(0.4, 3, 4), rgb(66, 116, 122), M.Metal, 40, 0.4, 0.1, 80, 0),

	entry("WoodBeam", "Materials", "Block", "Structure", Vector3.new(1, 1, 8), rgb(205, 165, 110), M.Wood, 45, 0.5, 0.2, 60, 130),
	entry("Pallet", "Materials", "Block", "Structure", Vector3.new(5, 0.75, 4), rgb(205, 165, 110), M.WoodPlanks, 25, 0.5, 0.2, 35, 150),
	entry("CardboardBox", "Materials", "Block", "Structure", Vector3.new(2.5, 2.5, 2.5), rgb(188, 144, 94), M.Cardboard, 4, 0.5, 0.1, 12, 25),
	entry("TrafficCone", "Materials", "Block", "Structure", Vector3.new(1.5, 2.5, 1.5), rgb(240, 105, 35), M.SmoothPlastic, 4, 0.7, 0.3, 20, 8),
	entry("TrashCan", "Materials", "Block", "Structure", Vector3.new(2, 3, 2), rgb(58, 104, 66), M.Metal, 15, 0.4, 0.2, 40, 60),
	entry("Dumpster", "Materials", "Block", "Structure", Vector3.new(6, 4, 4), rgb(48, 96, 74), M.Metal, 200, 0.4, 0.1, 160, 500),
	entry("GasCylinder", "Materials", "Block", "Structure", Vector3.new(1.5, 4.5, 1.5), rgb(150, 62, 52), M.Metal, 45, 0.4, 0.1, 90, 60),
	entry("WoodBarrel", "Materials", "Block", "Structure", Vector3.new(3, 4, 3), rgb(158, 108, 62), M.WoodPlanks, 50, 0.5, 0.2, 60, 260),
	entry("Pipe", "Materials", "Cylinder", "Structure", Vector3.new(8, 1, 1), rgb(138, 84, 54), M.CorrodedMetal, 55, 0.4, 0.1, 100, 0),
	entry("Fence", "Materials", "Block", "Structure", Vector3.new(6, 4, 0.4), rgb(125, 130, 134), M.Metal, 30, 0.4, 0.2, 50, 0),
	entry("RoadSign", "Materials", "Block", "Structure", Vector3.new(2.5, 6, 0.4), rgb(235, 185, 45), M.Metal, 20, 0.4, 0.2, 50, 0),
	entry("ConcreteBarrier", "Materials", "Block", "Structure", Vector3.new(6, 3, 2), rgb(168, 166, 158), M.Concrete, 400, 0.7, 0, 300, 0),
	entry("Bucket", "Materials", "Block", "Structure", Vector3.new(1.5, 1.5, 1.5), rgb(190, 195, 200), M.Metal, 4, 0.4, 0.2, 20, 12),
	entry("CableReel", "Materials", "Cylinder", "Structure", Vector3.new(2, 4, 4), rgb(205, 165, 110), M.WoodPlanks, 60, 0.5, 0.1, 80, 120),
	entry("OldTV", "Materials", "Block", "Structure", Vector3.new(3, 2.5, 2.5), rgb(98, 62, 38), M.Wood, 35, 0.4, 0.1, 30, 50),

	-- Peças novas da 1.7.
	entry("CoffeeTable", "Furniture", "Block", "Structure", Vector3.new(5, 1.5, 3), rgb(98, 62, 38), M.Wood, 25, 0.5, 0.2, 40, 90),
	entry("Wardrobe", "Furniture", "Block", "Structure", Vector3.new(5, 7, 2.5), rgb(98, 62, 38), M.Wood, 110, 0.5, 0.2, 70, 260),
	entry("Nightstand", "Furniture", "Block", "Structure", Vector3.new(2, 2, 2), rgb(158, 108, 62), M.Wood, 18, 0.5, 0.2, 35, 60),
	entry("OfficeChair", "Furniture", "Block", "Structure", Vector3.new(2.5, 5, 2.5), rgb(62, 64, 68), M.SmoothPlastic, 18, 0.4, 0.2, 35, 15),
	entry("BunkBed", "Furniture", "Block", "Structure", Vector3.new(4, 7, 7), rgb(158, 108, 62), M.Wood, 100, 0.5, 0.2, 60, 220),
	entry("Piano", "Furniture", "Block", "Structure", Vector3.new(5, 5, 3), rgb(28, 28, 30), M.Wood, 240, 0.4, 0.1, 110, 260),
	entry("FloorLamp", "Furniture", "Block", "Structure", Vector3.new(2, 6, 2), rgb(222, 212, 184), M.Metal, 12, 0.4, 0.2, 20, 5, { Light = { Color = rgb(255, 235, 180), Face = "Top", Range = 24, Brightness = 2 } }),
	entry("Microwave", "Furniture", "Block", "Structure", Vector3.new(2.5, 1.5, 1.8), rgb(190, 195, 200), M.Metal, 25, 0.4, 0.1, 45, 20),
	entry("AirConditioner", "Furniture", "Block", "Structure", Vector3.new(3, 2, 2), rgb(222, 212, 184), M.Metal, 60, 0.4, 0.1, 70, 30),
	entry("Aquarium", "Furniture", "Block", "Structure", Vector3.new(4, 2, 2), rgb(70, 150, 200), M.Glass, 90, 0.3, 0.1, 15, 40),
	entry("Mirror", "Furniture", "Block", "Structure", Vector3.new(3, 5, 0.4), rgb(190, 150, 65), M.Metal, 25, 0.4, 0.1, 12, 0),
	entry("PoolTable", "Furniture", "Block", "Structure", Vector3.new(5, 3, 8), rgb(98, 62, 38), M.Wood, 220, 0.5, 0.2, 120, 400),
	entry("Treadmill", "Furniture", "Block", "Structure", Vector3.new(3, 4, 6), rgb(62, 64, 68), M.Metal, 110, 0.6, 0.1, 90, 40),
	entry("Chest", "Furniture", "Block", "Structure", Vector3.new(4, 2, 2.4), rgb(158, 108, 62), M.WoodPlanks, 45, 0.5, 0.2, 70, 150),
	entry("BicycleWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(0.4, 3.2, 3.2), rgb(28, 28, 30), M.Rubber, 6, 0.9, 0.3, 30, 4, { Wheel = { MaxLoad = 90, Tread = "Narrow" } }),
	entry("MonsterWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(2.8, 7, 7), rgb(28, 28, 30), M.Rubber, 220, 1.3, 0.4, 200, 420, { Wheel = { MaxLoad = 1200, Tread = "OffRoad" } }),
	entry("TrainWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(1, 3, 3), rgb(62, 64, 68), M.Metal, 150, 0.4, 0.1, 250, 0, { Wheel = { MaxLoad = 1500, Tread = "Narrow" } }),
	entry("ScooterWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(0.6, 1.2, 1.2), rgb(28, 28, 30), M.Rubber, 4, 0.8, 0.3, 30, 2, { Wheel = { MaxLoad = 70, Tread = "Street" } }),
	entry("ElectricMotor", "Vehicle", "Block", "Motor", Vector3.new(2, 2, 2), rgb(52, 98, 160), M.Metal, 45, 0.4, 0.1, 70, 0, { Motor = { Torque = 18000, MaxSpeed = 55, Thrust = 11000 } }),
	entry("V8Engine", "Vehicle", "Block", "Motor", Vector3.new(3, 2.5, 3), rgb(125, 130, 134), M.Metal, 200, 0.4, 0.1, 140, 0, { Motor = { Torque = 42000, MaxSpeed = 80, Thrust = 22000 } }),
	entry("JetEngine", "Vehicle", "Block", "Structure", Vector3.new(2.5, 2.5, 5), rgb(205, 210, 214), M.Metal, 120, 0.4, 0.1, 90, 0, { Thrust = { Force = 30000, Medium = "Air", IsRocket = true } }),
	entry("Hood", "Vehicle", "Block", "Structure", Vector3.new(5, 0.6, 4), rgb(180, 48, 40), M.Metal, 40, 0.4, 0.1, 90, 0),
	entry("Windshield", "Vehicle", "Block", "Structure", Vector3.new(5, 2.5, 0.4), rgb(150, 190, 205), M.Glass, 25, 0.4, 0.1, 20, 0),
	entry("Spoiler", "Vehicle", "Block", "Structure", Vector3.new(5, 2, 1.5), rgb(28, 28, 30), M.SmoothPlastic, 12, 0.4, 0.1, 50, 10),
	entry("CarRoof", "Vehicle", "Block", "Structure", Vector3.new(5, 0.5, 5), rgb(52, 98, 160), M.Metal, 45, 0.4, 0.1, 90, 0),
	entry("ExhaustPipe", "Vehicle", "Block", "Structure", Vector3.new(1, 1, 5), rgb(138, 84, 54), M.CorrodedMetal, 18, 0.4, 0.1, 50, 0),
	entry("FrontGrille", "Vehicle", "Block", "Structure", Vector3.new(4, 1.5, 0.4), rgb(190, 195, 200), M.Metal, 15, 0.4, 0.1, 70, 0),
	entry("RollCage", "Vehicle", "Block", "Structure", Vector3.new(4, 4, 4), rgb(235, 185, 45), M.Metal, 50, 0.4, 0.1, 220, 0),
	entry("LightBar", "Vehicle", "Block", "Structure", Vector3.new(4, 0.75, 0.5), rgb(28, 28, 30), M.Metal, 10, 0.4, 0.1, 30, 0, { Light = { Color = rgb(255, 244, 214), Face = "Front", Range = 60, Brightness = 5 } }),

	-- Peças novas da 1.13.
	entry("FuelBarrel", "Materials", "Block", "Structure", Vector3.new(2, 3, 2), rgb(200, 45, 35), M.Metal, 40, 0.4, 0.1, 45, 60),
	entry("FireworkBox", "Materials", "Block", "Structure", Vector3.new(2.5, 1.5, 2), rgb(120, 60, 160), M.Cardboard, 12, 0.5, 0.1, 25, 20),

	-- Peças novas da 1.14, escolhidas a partir do menu do Garry's Mod (docs/ESTUDO_GARRYS_MOD.md).
	entry("RacingWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(1.5, 3, 3), rgb(28, 28, 30), M.Rubber, 45, 1.3, 0.2, 90, 35, { Wheel = { MaxLoad = 320, Tread = "Street" } }),
	entry("LogWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(2, 3, 3), rgb(98, 62, 38), M.Wood, 90, 0.7, 0.1, 90, 140, { Wheel = { MaxLoad = 500, Tread = "OffRoad" } }),
	entry("PizzaWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(0.6, 4, 4), rgb(196, 132, 66), M.SmoothPlastic, 20, 0.8, 0.1, 35, 40, { Wheel = { MaxLoad = 180, Tread = "Narrow" } }),
	entry("DonutWheel", "Vehicle", "Cylinder", "Wheel", Vector3.new(1, 3, 3), rgb(245, 130, 180), M.SmoothPlastic, 16, 0.8, 0.6, 40, 40, { Wheel = { MaxLoad = 180, Tread = "Street" } }),
	entry("HamsterMotor", "Vehicle", "Block", "Motor", Vector3.new(2, 2.4, 2.4), rgb(190, 195, 200), M.Metal, 14, 0.5, 0.1, 35, 5, { Motor = { Torque = 5000, MaxSpeed = 38, Thrust = 3000 } }),
	entry("BlenderMotor", "Vehicle", "Block", "Motor", Vector3.new(1.5, 2.5, 1.5), rgb(180, 48, 40), M.SmoothPlastic, 18, 0.5, 0.1, 35, 5, { Motor = { Torque = 6500, MaxSpeed = 55, Thrust = 4000 } }),
	entry("TrainEngine", "Vehicle", "Block", "Motor", Vector3.new(3.5, 4, 6), rgb(44, 62, 54), M.Metal, 480, 0.5, 0.1, 240, 0, { Motor = { Torque = 80000, MaxSpeed = 55, Thrust = 34000 } }),
	entry("FireExtinguisher", "Vehicle", "Block", "Structure", Vector3.new(1.2, 1.2, 4), rgb(180, 48, 40), M.Metal, 20, 0.5, 0.1, 55, 10, { Thrust = { Force = 7000, Medium = "Any", IsRocket = true } }),
	entry("LeafBlower", "Vehicle", "Block", "Structure", Vector3.new(1.5, 2, 4), rgb(236, 110, 30), M.SmoothPlastic, 22, 0.5, 0.1, 45, 10, { Thrust = { Force = 8000, Medium = "Air" } }),
	entry("PoliceLight", "Vehicle", "Block", "Structure", Vector3.new(4, 1, 1), rgb(28, 28, 30), M.SmoothPlastic, 8, 0.5, 0.1, 30, 5, { Light = { Color = rgb(90, 110, 255), Face = "Top", Range = 30, Brightness = 4 } }),
	entry("SpotLamp", "Vehicle", "Block", "Structure", Vector3.new(2, 2.4, 2), rgb(62, 64, 68), M.Metal, 18, 0.5, 0.1, 40, 0, { Light = { Color = rgb(255, 248, 215), Face = "Front", Range = 60, Brightness = 6 } }),
	entry("Fender", "Vehicle", "Block", "Structure", Vector3.new(1.5, 2, 4), rgb(196, 60, 44), M.Metal, 18, 0.5, 0.1, 70, 0),
	entry("CarTrunk", "Vehicle", "Block", "Structure", Vector3.new(5, 1.6, 3), rgb(52, 98, 160), M.Metal, 40, 0.5, 0.1, 90, 0),
	entry("SteeringWheel", "Vehicle", "Block", "Structure", Vector3.new(2.4, 2.4, 0.5), rgb(28, 28, 30), M.Rubber, 6, 0.5, 0.1, 35, 3),
	entry("RoofRack", "Vehicle", "Block", "Structure", Vector3.new(4, 1, 5), rgb(28, 28, 30), M.Metal, 20, 0.5, 0.1, 70, 0),
	entry("FuelTank", "Vehicle", "Block", "Structure", Vector3.new(4, 2, 2), rgb(190, 195, 200), M.Metal, 55, 0.5, 0.1, 60, 40),
	entry("PassengerSeat", "Vehicle", "Block", "Structure", Vector3.new(3, 4, 3), rgb(58, 88, 140), M.Fabric, 35, 0.5, 0.1, 80, 30),
	entry("TruckBed", "Vehicle", "Block", "Structure", Vector3.new(6, 2, 8), rgb(60, 110, 80), M.Metal, 190, 0.5, 0.1, 170, 300),
	entry("PlateSmall", "Construction", "Block", "Structure", Vector3.new(2, 0.4, 2), rgb(125, 130, 134), M.DiamondPlate, 15, 0.5, 0.1, 80, 0),
	entry("PlateMedium", "Construction", "Block", "Structure", Vector3.new(4, 0.4, 4), rgb(125, 130, 134), M.DiamondPlate, 50, 0.5, 0.1, 100, 0),
	entry("PlateLong", "Construction", "Block", "Structure", Vector3.new(2, 0.4, 8), rgb(125, 130, 134), M.DiamondPlate, 55, 0.5, 0.1, 100, 0),
	entry("PlateLarge", "Construction", "Block", "Structure", Vector3.new(8, 0.4, 8), rgb(125, 130, 134), M.DiamondPlate, 170, 0.5, 0.1, 130, 0),
	entry("GlassPanel", "Construction", "Block", "Structure", Vector3.new(4, 0.4, 4), rgb(150, 190, 205), M.Glass, 30, 0.5, 0.1, 14, 0),
	entry("PlasticPanel", "Construction", "Block", "Structure", Vector3.new(4, 0.4, 4), rgb(235, 120, 40), M.SmoothPlastic, 12, 0.5, 0.1, 40, 40),
	entry("WoodPanel", "Construction", "Block", "Structure", Vector3.new(6, 0.4, 6), rgb(205, 165, 110), M.WoodPlanks, 45, 0.5, 0.1, 45, 160),
	entry("GratePanel", "Construction", "Block", "Structure", Vector3.new(6, 0.4, 6), rgb(190, 195, 200), M.Metal, 45, 0.5, 0.1, 75, 0),
	entry("BeamShort", "Construction", "Block", "Structure", Vector3.new(1, 1, 4), rgb(138, 84, 54), M.CorrodedMetal, 60, 0.5, 0.1, 150, 0),
	entry("BeamLong", "Construction", "Block", "Structure", Vector3.new(1, 1, 14), rgb(138, 84, 54), M.CorrodedMetal, 200, 0.5, 0.1, 170, 0),
	entry("WoodPole", "Construction", "Block", "Structure", Vector3.new(1, 10, 1), rgb(98, 62, 38), M.Wood, 50, 0.5, 0.1, 60, 130),
	entry("BigPipe", "Construction", "Block", "Structure", Vector3.new(4, 4, 7), rgb(125, 130, 134), M.Concrete, 260, 0.5, 0.1, 190, 0),
	entry("PlasticPipe", "Construction", "Cylinder", "Structure", Vector3.new(8, 1, 1), rgb(230, 232, 228), M.SmoothPlastic, 14, 0.5, 0.1, 40, 50),
	entry("MetalFrame", "Construction", "Block", "Structure", Vector3.new(4, 4, 4), rgb(190, 195, 200), M.Metal, 45, 0.5, 0.1, 160, 0),
	entry("Ladder", "Construction", "Block", "Structure", Vector3.new(2, 8, 0.5), rgb(235, 185, 45), M.Metal, 30, 0.5, 0.1, 80, 0),
	entry("SawBlade", "Materials", "Block", "Structure", Vector3.new(4, 0.4, 4), rgb(190, 195, 200), M.Metal, 45, 0.5, 0.1, 130, 0),
	entry("CinderBlock", "Materials", "Block", "Structure", Vector3.new(3, 1.5, 1.5), rgb(125, 130, 134), M.Concrete, 70, 0.5, 0.1, 110, 0),
	entry("GasCan", "Materials", "Block", "Structure", Vector3.new(2, 2.5, 1), rgb(180, 48, 40), M.Metal, 18, 0.5, 0.1, 35, 25),
	entry("PropaneTank", "Materials", "Block", "Structure", Vector3.new(2, 3, 2), rgb(236, 238, 238), M.Metal, 35, 0.5, 0.1, 55, 40),
	entry("PlasticCrate", "Materials", "Block", "Structure", Vector3.new(2.5, 1.5, 2.5), rgb(46, 110, 190), M.SmoothPlastic, 8, 0.5, 0.1, 35, 50),
	entry("TireStack", "Materials", "Block", "Structure", Vector3.new(3, 4, 3), rgb(28, 28, 30), M.Rubber, 90, 1, 0.7, 170, 140),
	entry("SatelliteDish", "Materials", "Block", "Structure", Vector3.new(4, 4, 2), rgb(236, 238, 238), M.Metal, 22, 0.5, 0.1, 35, 0),
	entry("PhoneBooth", "Materials", "Block", "Structure", Vector3.new(3, 7, 3), rgb(190, 36, 34), M.Metal, 150, 0.5, 0.1, 90, 100),
	entry("Mailbox", "Materials", "Block", "Structure", Vector3.new(2, 4, 2), rgb(52, 98, 160), M.Metal, 55, 0.5, 0.1, 90, 40),
	entry("TrafficLight", "Materials", "Block", "Structure", Vector3.new(1.5, 4, 1.5), rgb(44, 46, 44), M.Metal, 40, 0.5, 0.1, 55, 0, { Light = { Color = rgb(255, 190, 40), Face = "Front", Range = 24, Brightness = 3 } }),
	entry("StopSign", "Materials", "Block", "Structure", Vector3.new(2.6, 7, 0.4), rgb(180, 48, 40), M.Metal, 22, 0.5, 0.1, 55, 0),
	entry("OldBomb", "Materials", "Block", "Structure", Vector3.new(2.4, 2.4, 6), rgb(72, 84, 58), M.Metal, 140, 0.5, 0.1, 70, 0),
	entry("Boiler", "Materials", "Block", "Structure", Vector3.new(3, 6, 3), rgb(150, 96, 60), M.CorrodedMetal, 180, 0.5, 0.1, 130, 220),
	entry("Wheelbarrow", "Materials", "Block", "Structure", Vector3.new(3, 2.6, 5), rgb(60, 130, 80), M.Metal, 35, 0.5, 0.1, 60, 60),
	entry("ShoppingCart", "Materials", "Block", "Structure", Vector3.new(2.6, 4, 4.3), rgb(190, 195, 200), M.Metal, 30, 0.5, 0.1, 60, 0),
	entry("Suitcase", "Materials", "Block", "Structure", Vector3.new(3, 2.4, 1), rgb(134, 82, 48), M.Fabric, 12, 0.5, 0.1, 35, 30),
	entry("HayBale", "Materials", "Block", "Structure", Vector3.new(4, 2, 2.5), rgb(222, 184, 88), M.Grass, 40, 0.8, 0.1, 70, 110),
	entry("Dynamite", "Materials", "Block", "Structure", Vector3.new(1.5, 1, 2), rgb(214, 42, 34), M.SmoothPlastic, 10, 0.5, 0.1, 30, 10),
	entry("Mattress", "Furniture", "Block", "Structure", Vector3.new(4, 1, 7), rgb(236, 238, 238), M.Fabric, 25, 0.7, 0.9, 120, 150),
	entry("Fireplace", "Furniture", "Block", "Structure", Vector3.new(5, 5, 2), rgb(150, 72, 56), M.Brick, 300, 0.5, 0.1, 170, 0, { Light = { Color = rgb(255, 150, 50), Face = "Front", Range = 20, Brightness = 2 } }),
	entry("ComputerMonitor", "Furniture", "Block", "Structure", Vector3.new(2.5, 2.8, 2.2), rgb(222, 212, 184), M.SmoothPlastic, 22, 0.5, 0.1, 25, 20),
	entry("GrandfatherClock", "Furniture", "Block", "Structure", Vector3.new(2, 7, 1.6), rgb(98, 62, 38), M.Wood, 70, 0.5, 0.1, 50, 130),
	entry("Jukebox", "Furniture", "Block", "Structure", Vector3.new(3, 5, 2), rgb(130, 50, 34), M.Wood, 130, 0.5, 0.1, 80, 150, { Light = { Color = rgb(255, 190, 60), Face = "Front", Range = 18, Brightness = 2 } }),
	entry("ArcadeMachine", "Furniture", "Block", "Structure", Vector3.new(2.8, 6.2, 3), rgb(40, 40, 60), M.SmoothPlastic, 120, 0.5, 0.1, 75, 150, { Light = { Color = rgb(60, 220, 160), Face = "Front", Range = 18, Brightness = 2 } }),
	entry("Grill", "Furniture", "Block", "Structure", Vector3.new(3, 3.5, 2), rgb(28, 28, 30), M.Metal, 45, 0.5, 0.1, 65, 20),
	entry("Watermelon", "Fun", "Ball", "Structure", Vector3.new(2.5, 2.5, 2.5), rgb(52, 120, 50), M.SmoothPlastic, 15, 0.5, 0.3, 14, 30),
	entry("GardenGnome", "Fun", "Block", "Structure", Vector3.new(1.6, 3, 1.6), rgb(52, 98, 160), M.SmoothPlastic, 20, 0.5, 0.1, 35, 15),
	entry("RubberDuck", "Fun", "Block", "Structure", Vector3.new(2.4, 3, 3.6), rgb(255, 214, 40), M.SmoothPlastic, 10, 0.5, 0.8, 60, 260),
	entry("GiantHotdog", "Fun", "Block", "Structure", Vector3.new(2.6, 1.8, 6), rgb(214, 156, 84), M.SmoothPlastic, 30, 0.5, 0.4, 45, 110),
	entry("GiantBurger", "Fun", "Block", "Structure", Vector3.new(4, 3, 4), rgb(206, 144, 74), M.SmoothPlastic, 45, 0.5, 0.4, 55, 150),
	entry("Cactus", "Fun", "Block", "Structure", Vector3.new(3, 6, 1.8), rgb(70, 140, 70), M.Grass, 35, 0.5, 0.1, 35, 60),
	entry("ToyHorse", "Fun", "Block", "Structure", Vector3.new(1.8, 4.6, 5), rgb(236, 226, 206), M.Wood, 40, 0.5, 0.1, 55, 110),
	entry("RedBalloon", "Fun", "Block", "Structure", Vector3.new(2.4, 3.8, 2.4), rgb(230, 44, 44), M.SmoothPlastic, 1, 0.5, 0.8, 6, 60, { Lift = 60 }),
	entry("HeartBalloon", "Fun", "Block", "Structure", Vector3.new(2.8, 3.8, 1.6), rgb(255, 90, 160), M.SmoothPlastic, 1, 0.5, 0.8, 6, 60, { Lift = 60 }),
	entry("BalloonBunch", "Fun", "Block", "Structure", Vector3.new(4, 6, 3.8), rgb(255, 214, 60), M.SmoothPlastic, 4, 0.5, 0.8, 10, 200, { Lift = 240 }),
	entry("DiscoBall", "Fun", "Block", "Structure", Vector3.new(2.6, 3, 2.6), rgb(200, 210, 225), M.Metal, 20, 0.5, 0.1, 25, 0, { Light = { Color = rgb(255, 110, 220), Face = "Top", Range = 26, Brightness = 3 } }),
	entry("GiantEgg", "Fun", "Block", "Structure", Vector3.new(2.6, 3.2, 2.6), rgb(250, 236, 214), M.SmoothPlastic, 12, 0.5, 0.1, 8, 40),
	entry("Flamingo", "Fun", "Block", "Structure", Vector3.new(1.3, 5, 3.2), rgb(255, 110, 160), M.SmoothPlastic, 8, 0.5, 0.1, 30, 30),
	entry("Pumpkin", "Fun", "Block", "Structure", Vector3.new(2.8, 2.6, 2.8), rgb(238, 122, 30), M.SmoothPlastic, 18, 0.5, 0.1, 16, 40),
	entry("Coffin", "Fun", "Block", "Structure", Vector3.new(3, 2, 8), rgb(98, 62, 38), M.Wood, 80, 0.5, 0.1, 65, 260),
	entry("ChickenStatue", "Fun", "Block", "Structure", Vector3.new(2.2, 4.2, 3.6), rgb(236, 238, 238), M.SmoothPlastic, 25, 0.5, 0.1, 40, 60),
	entry("TeddyBear", "Fun", "Block", "Structure", Vector3.new(3, 3.6, 2.2), rgb(160, 104, 60), M.Fabric, 12, 0.5, 0.6, 90, 50),
	entry("TopHat", "Fun", "Block", "Structure", Vector3.new(3, 2, 3), rgb(28, 28, 30), M.Fabric, 6, 0.5, 0.1, 40, 20),
	entry("SoccerBall", "Fun", "Ball", "Structure", Vector3.new(2.6, 2.6, 2.6), rgb(236, 238, 238), M.SmoothPlastic, 4, 0.5, 0.9, 60, 90),
	entry("GiantMug", "Fun", "Block", "Structure", Vector3.new(3.2, 3, 2.6), rgb(236, 238, 238), M.SmoothPlastic, 35, 0.5, 0.1, 22, 40),
	entry("GiantBanana", "Fun", "Block", "Structure", Vector3.new(1, 2.3, 6), rgb(255, 220, 60), M.SmoothPlastic, 18, 0.15, 0.1, 40, 60),
	entry("Skull", "Fun", "Block", "Structure", Vector3.new(2.4, 3, 2.6), rgb(232, 224, 200), M.SmoothPlastic, 22, 0.5, 0.1, 50, 20),
} :: { Entry }

-- PROVISÓRIO: o que explode, e com que força. Todo motor pega fogo antes; o resto estoura quase na hora.
local BLASTS: { [string]: Blast } = {
	WasherMotor = { Radius = 9, Power = 55, Fuse = 3 },
	MowerEngine = { Radius = 9, Power = 50, Fuse = 3 },
	ElectricMotor = { Radius = 10, Power = 60, Fuse = 3 },
	CarEngine = { Radius = 14, Power = 100, Fuse = 3 },
	V8Engine = { Radius = 17, Power = 130, Fuse = 3 },
	TruckEngine = { Radius = 18, Power = 140, Fuse = 3 },
	Rocket = { Radius = 14, Power = 100, Fuse = 1 },
	JetEngine = { Radius = 20, Power = 150, Fuse = 1.5 },
	GasCylinder = { Radius = 22, Power = 160, Fuse = 0.8 },
	FuelBarrel = { Radius = 24, Power = 180, Fuse = 0.6 },
	FireworkBox = { Radius = 18, Power = 80, Fuse = 0.6, IsFirework = true },
	HamsterMotor = { Radius = 7, Power = 40, Fuse = 3 },
	BlenderMotor = { Radius = 8, Power = 45, Fuse = 3 },
	TrainEngine = { Radius = 26, Power = 200, Fuse = 3 },
	FireExtinguisher = { Radius = 9, Power = 45, Fuse = 1 },
	FuelTank = { Radius = 22, Power = 160, Fuse = 1.5 },
	GasCan = { Radius = 15, Power = 95, Fuse = 0.8 },
	PropaneTank = { Radius = 20, Power = 140, Fuse = 0.8 },
	OldBomb = { Radius = 32, Power = 260, Fuse = 0.5 },
	Dynamite = { Radius = 18, Power = 140, Fuse = 0.4, IsTriggered = true },
}

local byId: { [string]: Entry } = {}
for _, item in PartCatalog.List do
	assert(byId[item.Id] == nil, `peça repetida no catálogo: {item.Id}`)
	byId[item.Id] = item
	item.Blast = BLASTS[item.Id]
end

-- Em que divisão da aba de partes de veículos a peça aparece, ou nil nas outras abas.
function PartCatalog.section(item: Entry): string?
	if item.Category ~= "Vehicle" then
		return nil
	elseif item.Behavior == "Seat" then
		return "Seat"
	elseif item.Behavior == "Wheel" then
		return "Wheels"
	elseif item.Motor then
		return "Motors"
	elseif item.Thrust then
		return "Thrusters"
	end
	return if item.Light then "Lights" else "Body"
end

-- O que não vale no modo sem motor.
function PartCatalog.isPropulsion(item: Entry): boolean
	return item.Motor ~= nil or item.Thrust ~= nil
end

-- Peça que só serve para explodir. Tem limite próprio.
function PartCatalog.isExplosive(item: Entry): boolean
	return item.Blast ~= nil and not PartCatalog.isPropulsion(item)
end

function PartCatalog.get(id: string): Entry?
	return byId[id]
end

return PartCatalog
