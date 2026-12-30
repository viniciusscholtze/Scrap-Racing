-- Carros que já vêm salvos para todos os jogadores. Não ocupam espaço e não podem ser apagados.
local BuildProject = require(script.Parent.BuildProject)

export type ReadyCar = { Id: string, NameKey: string, Project: BuildProject.Project }

local function piece(catalog: string, x: number, y: number, z: number): BuildProject.SavedPiece
	return { Catalog = catalog, At = { x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1 } }
end

-- A frente é o -Z. Sem Links: as peças que se encostam são unidas ao carregar.
local ReadyCars: { ReadyCar } = {
	{
		Id = "ready1",
		NameKey = "car.ready1",
		Project = {
			Pieces = {
				piece("DriverSeat", 0, 2.75, 0.75),
				piece("MetalBeam", -1.5, 1.75, 0),
				piece("MetalBeam", 1.5, 1.75, 0),
				piece("CarEngine", 0, 3.25, -2.75),
				piece("Hood", 0, 4.55, -2.5),
				piece("Windshield", 0, 6.1, -0.7),
				piece("CarDoor", -1.8, 3.75, 1.5),
				piece("CarDoor", 1.8, 3.75, 1.5),
				piece("FrontGrille", 0, 3, -3.95),
				piece("Bumper", 0, 1.75, -4.5),
				piece("Bumper", 0, 1.75, 4.5),
				piece("Headlight", -1.4, 2.75, -4.4),
				piece("Headlight", 1.4, 2.75, -4.4),
				piece("AirConditioner", 0, 3.25, 3.25),
				piece("TailLight", -1.5, 2.5, 4.5),
				piece("TailLight", 1.5, 2.5, 4.5),
				piece("Spoiler", 0, 5.25, 4.25),
				piece("CarWheel", -2.5, 1.5, -2.4),
				piece("CarWheel", 2.5, 1.5, -2.4),
				piece("CarWheel", -2.5, 1.5, 2.4),
				piece("CarWheel", 2.5, 1.5, 2.4),
			},
		},
	},
	{
		Id = "ready2",
		NameKey = "car.ready2",
		Project = {
			Pieces = {
				piece("DriverSeat", 0, 4, 0.5),
				piece("Bathtub", 0, 2.5, 0),
				piece("CarWheel", -2.5, 1.5, -2.5),
				piece("CarWheel", 2.5, 1.5, -2.5),
				piece("CarWheel", -2.5, 1.5, 2.5),
				piece("CarWheel", 2.5, 1.5, 2.5),
			},
		},
	},
	{
		Id = "ready3",
		NameKey = "car.ready3",
		Project = {
			Pieces = {
				piece("DriverSeat", 0, 2.75, 0.75),
				piece("MetalBeam", -1.5, 1.75, 0),
				piece("MetalBeam", 1.5, 1.75, 0),
				piece("CarEngine", 0, 3.25, -2.75),
				piece("Hood", 0, 4.55, -2.5),
				piece("CarDoor", -1.8, 3.75, 1.5),
				piece("CarDoor", 1.8, 3.75, 1.5),
				piece("Bumper", 0, 1.75, -4.5),
				piece("Bumper", 0, 1.75, 4.5),
				piece("FuelBarrel", 0, 3.75, 3.3),
				piece("FireworkBox", 0, 6, 3.3),
				piece("Dynamite", 0, 7.25, 3.3),
				piece("FireworkBox", 0, 5.6, -2.5),
				piece("CarWheel", -2.5, 1.5, -2.4),
				piece("CarWheel", 2.5, 1.5, -2.4),
				piece("CarWheel", -2.5, 1.5, 2.4),
				piece("CarWheel", 2.5, 1.5, 2.4),
			},
		},
	},
}

return ReadyCars
