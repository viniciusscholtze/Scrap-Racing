--[[
	Testes automáticos dos módulos puros. No Studio, com o jogo parado, cole na Command Bar:
	require(game.ServerScriptService.Server.Tests.UnitTests).run()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local BuildGeometry = require(ReplicatedStorage.Shared.Build.BuildGeometry)
local NetDefinitions = require(ReplicatedStorage.Shared.Net.NetDefinitions)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local Placement = require(ReplicatedStorage.Shared.Build.Placement)
local RateLimiter = require(ReplicatedStorage.Shared.Util.RateLimiter)
local Texts = require(ReplicatedStorage.Shared.Config.Texts)
local Version = require(ReplicatedStorage.Shared.Config.Version)
local AutoJoin = require(script.Parent.Parent.Build.AutoJoin)
local BuildHistory = require(script.Parent.Parent.Build.BuildHistory)
local BuildState = require(script.Parent.Parent.Build.BuildState)
local BuildProject = require(script.Parent.Parent.Build.BuildProject)
local ReadyCars = require(script.Parent.Parent.Build.ReadyCars)
local SavedCars = require(script.Parent.Parent.Save.SavedCars)
local DriveModel = require(ReplicatedStorage.Shared.Vehicle.DriveModel)
local PieceShapes = require(ReplicatedStorage.Shared.Build.PieceShapes)
local Turning = require(ReplicatedStorage.Shared.Build.Turning)
local WheelModel = require(ReplicatedStorage.Shared.Vehicle.WheelModel)
local WaterModel = require(ReplicatedStorage.Shared.Vehicle.WaterModel)
local Propulsion = require(script.Parent.Parent.Vehicle.Propulsion)
local Drivetrain = require(script.Parent.Parent.Vehicle.Drivetrain)
local BlastModel = require(ReplicatedStorage.Shared.Vehicle.BlastModel)
local LiftModel = require(ReplicatedStorage.Shared.Vehicle.LiftModel)
local ReplayTimeline = require(ReplicatedStorage.Shared.Replay.ReplayTimeline)
local ImpactModel = require(script.Parent.Parent.Vehicle.ImpactModel)
local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)
local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)
local RaceTrack = require(ReplicatedStorage.Shared.Race.RaceTrack)
local ScrapRaceConfig = require(ReplicatedStorage.Shared.Config.ScrapRaceConfig)
local ScrapRaceLayout = require(ReplicatedStorage.Shared.Race.ScrapRaceLayout)
local ScrapHillConfig = require(ReplicatedStorage.Shared.Config.ScrapHillConfig)
local ScrapHillLayout = require(ReplicatedStorage.Shared.Race.ScrapHillLayout)
local TrackPath = require(ReplicatedStorage.Shared.Race.TrackPath)
local CartTrack = require(ReplicatedStorage.Shared.Race.CartTrack)
local RaceReferee = require(script.Parent.Parent.Match.RaceReferee)

local UP = Vector3.new(0, 1, 0)
local CUBE = Vector3.new(2, 2, 2)

local function near(actual: number, expected: number)
	assert(math.abs(actual - expected) < 1e-3, `esperado {expected}, veio {actual}`)
end

local function equal(actual: any, expected: any)
	assert(actual == expected, `esperado {expected}, veio {actual}`)
end

-- Uma pista reta de 1000, com a largada em 100 e a chegada em 800. Todos largam em 100, no instante 0.
local function sampleRace(ids: { string }): RaceReferee.RaceReferee
	local path = TrackPath.new({ { X = 0, Z = 0, Surface = "Asphalt" }, { X = 0, Z = -1000, Surface = "Asphalt" } }, 100, 5)
	local judge = RaceReferee.new({ Path = path, HalfWidth = 50, StartLine = 100, Finish = 800 }, 0)
	for _, id in ids do
		judge:add(id, Vector3.new(0, 0, -100))
	end
	return judge
end

-- Dois caixotes soldados e uma roda presa ao segundo.
local function sampleBuild(limits: BuildState.Limits?): (BuildState.BuildState, string, string, string)
	local state = BuildState.new(limits)
	local a = assert(state:addPiece("Crate", CFrame.new(0, 1.5, 0)))
	local b = assert(state:addPiece("Crate", CFrame.new(3, 1.5, 0)))
	local wheel = assert(state:addPiece("CartWheel", CFrame.new(4.9, 1.5, 0)))
	assert(state:connect(a.Id, b.Id))
	assert(state:connect(b.Id, wheel.Id))
	return state, a.Id, b.Id, wheel.Id
end

-- Banheira com banco, motor e quatro rodas; a da frente à direita foi montada virada.
local function sampleCar(): (BuildState.BuildState, { [string]: string })
	local state = BuildState.new()
	local ids: { [string]: string } = {}
	local function add(name: string, catalogId: string, cframe: CFrame, to: string?)
		ids[name] = assert(state:addPiece(catalogId, cframe)).Id
		if to then
			assert(state:connect(ids[name], ids[to]))
		end
	end
	add("body", "Bathtub", CFrame.new(0, 2.5, 0))
	add("seat", "DriverSeat", CFrame.new(0, 4, 0), "body")
	add("motor", "CarEngine", CFrame.new(0, 4.5, -2.5), "body")
	add("frontLeft", "CarWheel", CFrame.new(-2.5, 1.5, -2.5), "body")
	add("frontRight", "CarWheel", CFrame.new(2.5, 1.5, -2.5) * CFrame.Angles(0, math.pi, 0), "body")
	add("backLeft", "CarWheel", CFrame.new(-2.5, 1.5, 2.5), "body")
	add("backRight", "CarWheel", CFrame.new(2.5, 1.5, 2.5), "body")
	return state, ids
end

local function fullHealth(state: BuildState.BuildState): { [string]: number }
	local health = {}
	for id in state.pieces do
		health[id] = 1
	end
	return health
end

local tests: { [string]: () -> () } = {
	["carro salvo volta igual, com conexões, grupos e o mesmo banco"] = function()
		local state, ids = sampleCar()
		assert(state:groupPieces({ ids.body, ids.motor }))
		local project = BuildProject.encode(state)
		assert(BuildProject.isValid(project))
		local other = sampleBuild()
		equal(BuildProject.apply(other, project), 0)
		equal(other.pieceCount, state.pieceCount)
		equal(other.connectionCount, state.connectionCount)
		equal(other.mass, state.mass)
		local before, after = state:status(), other:status()
		equal(after.Loose, 0)
		equal(after.Wheels, before.Wheels)
		local grouped = 0
		for _, piece in other.pieces do
			grouped += if piece.Group then 1 else 0
		end
		equal(grouped, 2)
	end,
	["carro salvo com peça que não existe mais monta o resto"] = function()
		local state = sampleCar()
		local project = BuildProject.encode(state)
		project.Pieces[3].Catalog = "Wing"
		local other = BuildState.new()
		equal(BuildProject.apply(other, project), 1)
		equal(other.pieceCount, state.pieceCount - 1)
		for _, piece in project.Pieces do
			piece.Catalog = "Wing"
		end
		local count = other.pieceCount
		local missing, reason = BuildProject.apply(other, project)
		assert(missing == nil and reason == "BrokenSave")
		equal(other.pieceCount, count)
	end,
	["dados salvos estragados são recusados"] = function()
		assert(SavedCars.parse(nil), "jogador novo")
		assert(not SavedCars.parse("texto") and not SavedCars.parse({ Version = 99, Cars = {} }))
		local at = { 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 }
		assert(BuildProject.isValid({ Pieces = { { Catalog = "Crate", At = at } } }))
		assert(not BuildProject.isValid({ Pieces = {} }))
		assert(not BuildProject.isValid({ Pieces = { { Catalog = "Crate", At = { 1, 2 } } } }))
		at[1] = 0 / 0
		assert(not BuildProject.isValid({ Pieces = { { Catalog = "Crate", At = at } } }))
	end,
	["carros salvos: limite, apagar e reaproveitar o número"] = function()
		local project = BuildProject.encode((sampleCar()))
		local data = SavedCars.new()
		for number = 1, 5 do
			equal((SavedCars.add(data, project, 5) :: any).Number, number)
		end
		equal(SavedCars.add(data, project, 5), nil)
		assert(SavedCars.remove(data, "car2") and not SavedCars.remove(data, "car2"))
		equal((SavedCars.add(data, project, 5) :: any).Number, 2)
		assert(SavedCars.parse(data))
	end,
	["os carros prontos montam inteiros, sem peças soltas nem atravessadas"] = function()
		for _, ready in ReadyCars do
			assert(Texts.Strings.pt[ready.NameKey] and BuildProject.isValid(ready.Project), ready.Id)
			local state = BuildState.new()
			equal(BuildProject.apply(state, ready.Project), 0)
			local status = state:status()
			equal(status.Loose, 0)
			equal(status.Wheels, 4)
			assert((status.Motors > 0) == (ready.Id ~= "ready2") and not status.Overloaded, "motor errado ou peso demais")
			near(state:lowestPoint(), 0)
			for idA, a in state.pieces do
				for idB, b in state.pieces do
					local gap = BuildGeometry.gap(a.CFrame, a.Entry.Size, b.CFrame, b.Entry.Size)
					assert(idA == idB or gap > -0.01, `{a.Entry.Id} atravessa {b.Entry.Id}: {gap}`)
				end
			end
		end
	end,
	["folga: caixas separadas, encostadas e cruzadas"] = function()
		local origin = CFrame.new()
		near(BuildGeometry.gap(origin, CUBE, CFrame.new(3, 0, 0), CUBE), 1)
		near(BuildGeometry.gap(origin, CUBE, CFrame.new(2, 0, 0), CUBE), 0)
		near(BuildGeometry.gap(origin, CUBE, CFrame.new(1.5, 0, 0), CUBE), -0.5)
	end,
	["folga: caixa girada encosta com a quina"] = function()
		local turned = CFrame.new(1 + math.sqrt(2), 0, 0) * CFrame.Angles(0, math.rad(45), 0)
		near(BuildGeometry.gap(CFrame.new(), CUBE, turned, CUBE), 0)
	end,
	["limites da vaga consideram a rotação"] = function()
		local plotSize = Vector3.new(10, 10, 10)
		local long = Vector3.new(1, 1, 8)
		assert(BuildGeometry.isInsidePlot(CFrame.new(4, 1, 0), long, plotSize, 0.01))
		assert(not BuildGeometry.isInsidePlot(CFrame.new(4, 1, 0) * CFrame.Angles(0, math.rad(90), 0), long, plotSize, 0.01))
		assert(not BuildGeometry.isInsidePlot(CFrame.new(0, 0, 0), long, plotSize, 0.01), "atravessou o chão")
	end,
	["peça nova fica apoiada na superfície e presa à grade"] = function()
		local result = Placement.compute({
			Boxes = { { Offset = CFrame.new(), Size = CUBE } },
			AlignAxle = false,
			HitPosition = Vector3.new(1.2, 0, -3.4),
			HitNormal = UP,
			Rotation = CFrame.new(),
			Lift = 0,
			Grid = 0.5,
		})
		near(result.X, 1)
		near(result.Y, 1)
		near(result.Z, -3.5)
	end,
	["sem encaixe a posição é livre, e subir soma altura"] = function()
		local result = Placement.compute({
			Boxes = { { Offset = CFrame.new(), Size = CUBE } },
			AlignAxle = false,
			HitPosition = Vector3.new(1.23, 0, 0.07),
			HitNormal = UP,
			Rotation = CFrame.new(),
			Lift = 0.75,
			Grid = nil,
		})
		near(result.X, 1.23)
		near(result.Y, 1.75)
		near(result.Z, 0.07)
	end,
	["roda encostada em cada lateral aponta o eixo para fora"] = function()
		for _, normal in { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) } do
			local result = Placement.compute({
				Boxes = { { Offset = CFrame.new(), Size = Vector3.new(1, 3, 3) } },
				AlignAxle = true,
				HitPosition = Vector3.new(0, 5, 0),
				HitNormal = normal,
				Rotation = CFrame.new(),
				Lift = 0,
				Grid = nil,
			})
			near(result.XVector:Dot(normal), 1)
			near(result.YVector.Y, 1)
			near((result.Position - Vector3.new(0, 5, 0)):Dot(normal), 0.5)
		end
	end,
	["colocar, conectar e remover mantêm os totais certos"] = function()
		local state = BuildState.new()
		local plank = assert(state:addPiece("Plank", CFrame.new(0, 2, 0)))
		local wheel = assert(state:addPiece("CartWheel", CFrame.new(1.4, 2, 0)))
		local connection = assert(state:connect(plank.Id, wheel.Id))
		equal(connection.Kind, "Axle")
		equal(select(2, state:connect(wheel.Id, plank.Id)), "AlreadyConnected")
		equal(state.mass, plank.Entry.Mass + wheel.Entry.Mass)
		equal(state:removePieces({ wheel.Id }), 1)
		equal(state.pieceCount, 1)
		equal(state.connectionCount, 0)
		equal(state.mass, plank.Entry.Mass)
	end,
	["conexões inválidas são recusadas"] = function()
		local state = BuildState.new()
		local a = assert(state:addPiece("Crate", CFrame.new(0, 1.5, 0)))
		local b = assert(state:addPiece("Crate", CFrame.new(6, 1.5, 0)))
		equal(select(2, state:connect(a.Id, b.Id)), "NotTouching")
		equal(select(2, state:connect(a.Id, a.Id)), "SamePiece")
		equal(select(2, state:connect(a.Id, "p99")), "UnknownPiece")
		equal(select(2, state:disconnect(a.Id, b.Id)), "UnknownConnection")
	end,
	["afastar uma peça desfaz a conexão"] = function()
		local state = BuildState.new()
		local a = assert(state:addPiece("Crate", CFrame.new(0, 1.5, 0)))
		local b = assert(state:addPiece("Crate", CFrame.new(3, 1.5, 0)))
		assert(state:connect(a.Id, b.Id))
		equal(state:movePieces({ b.Id }, CFrame.new(0, 1, 0)), 0)
		equal(state:movePieces({ b.Id }, CFrame.new(5, -1, 0)), 1)
		equal(state.connectionCount, 0)
	end,
	["conjunto na mão fica inteiro acima da superfície"] = function()
		local boxes = {
			{ Offset = CFrame.new(), Size = CUBE },
			{ Offset = CFrame.new(3, -4, 0), Size = CUBE },
		}
		local pivot = Placement.compute({
			Boxes = boxes,
			AlignAxle = false,
			HitPosition = Vector3.zero,
			HitNormal = UP,
			Rotation = CFrame.new(),
			Lift = 0,
			Grid = 0.5,
		})
		near((pivot * boxes[2].Offset).Y, 1)
		near(pivot.Y, 5)
	end,
	["mover em conjunto mantém as conexões internas e solta as de fora"] = function()
		local state, a, b, wheel = sampleBuild()
		equal(state:movePieces({ b, wheel }, CFrame.new(5, 0, 0)), 1)
		equal(state.connectionCount, 1)
		near(state.pieces[b].CFrame.X, 8)
		near(state.pieces[wheel].CFrame.X, 9.9)
		near(state.pieces[a].CFrame.X, 0)
	end,
	["se uma peça do conjunto não cabe, nenhuma se move"] = function()
		local state, a, b, wheel = sampleBuild()
		equal(select(2, state:movePieces({ a, b, wheel }, CFrame.new(15, 0, 0))), "OutOfBounds")
		equal(select(2, state:movePieces({ a, "p99" }, CFrame.new(1, 0, 0))), "UnknownPiece")
		near(state.pieces[a].CFrame.X, 0)
		near(state.pieces[wheel].CFrame.X, 4.9)
	end,
	["duplicar copia peças, conexões internas e grupo"] = function()
		local state, a, b, wheel = sampleBuild()
		local group = assert(state:groupPieces({ b, wheel }))
		local created = assert(state:duplicatePieces({ b, wheel }, CFrame.new(0, 0, 8)))
		equal(#created, 2)
		equal(state.pieceCount, 5)
		equal(state.connectionCount, 3)
		assert(created[1].Group and created[1].Group == created[2].Group and created[1].Group ~= group)
		-- Copiar só um membro não deixa um grupo de uma peça.
		equal(assert(state:duplicatePieces({ wheel }, CFrame.new(0, 0, -8)))[1].Group ~= group, true)
		equal(state.pieces["p6"].Group, nil)
		equal(state.pieces[a].Group, nil)
	end,
	["duplicar respeita todos os limites sem copiar pela metade"] = function()
		local cases: { [string]: BuildState.Limits } = {
			PieceLimit = { MaxPieces = 5, MaxMass = 9999, MaxConnections = 99, MaxMotors = 9, MaxLights = 9, MaxExplosives = 9 },
			ConnectionLimit = { MaxPieces = 99, MaxMass = 9999, MaxConnections = 3, MaxMotors = 9, MaxLights = 9, MaxExplosives = 9 },
		}
		for expected, limits in cases do
			local state, a, b, wheel = sampleBuild(limits)
			equal(select(2, state:duplicatePieces({ a, b, wheel }, CFrame.new(0, 0, 8))), expected)
			equal(state.pieceCount, 3)
			equal(state.connectionCount, 2)
		end
		local state, a, b = sampleBuild()
		state.limits = { MaxPieces = 99, MaxMass = state.mass + 1, MaxConnections = 99, MaxMotors = 9, MaxLights = 9, MaxExplosives = 9 }
		equal(select(2, state:duplicatePieces({ a, b }, CFrame.new(0, 0, 8))), "MassLimit")
		equal(select(2, sampleBuild():duplicatePieces({ "p1" }, CFrame.new(0, 0, 50))), "OutOfBounds")
	end,
	["agrupar troca de grupo e desfaz grupo de uma peça só"] = function()
		local state, a, b, wheel = sampleBuild()
		equal(select(2, state:groupPieces({ a })), "GroupTooSmall")
		equal(select(2, state:groupPieces({ a, a })), "GroupTooSmall")
		local first = assert(state:groupPieces({ a, b }))
		equal(state.pieces[a].Group, first)
		local second = assert(state:groupPieces({ b, wheel }))
		equal(state.pieces[a].Group, nil)
		equal(state.pieces[b].Group, second)
		assert(state:removePieces({ wheel }))
		equal(state.pieces[b].Group, nil)
		assert(state:groupPieces({ a, b }))
		assert(state:ungroupPieces({ a, b }))
		equal(state.pieces[a].Group, nil)
	end,
	["desfazer e refazer voltam peças, conexões, grupos e totais"] = function()
		local state, a, b, wheel = sampleBuild()
		local history = BuildHistory.new(10)
		assert(state:groupPieces({ a, b }))
		local mass = state.mass
		history:record(state:snapshot())
		assert(state:removePieces({ a, b }))
		state:restore(assert(history:undo(state:snapshot())))
		equal(state.pieceCount, 3)
		equal(state.connectionCount, 2)
		equal(state.mass, mass)
		assert(state.pieces[a].Group and state.pieces[a].Group == state.pieces[b].Group)
		assert(not history:canUndo() and history:canRedo())
		state:restore(assert(history:redo(state:snapshot())))
		equal(state.pieceCount, 1)
		equal(state.pieces[wheel].Id, wheel)
		equal(assert(state:addPiece("Crate", CFrame.new(0, 1.5, 0))).Id, "p4")
	end,
	["o histórico tem tamanho máximo, e uma ação nova apaga o refazer"] = function()
		local state = BuildState.new()
		local history = BuildHistory.new(2)
		for _ = 1, 3 do
			history:record(state:snapshot())
		end
		assert(history:undo(state:snapshot()))
		assert(history:canRedo())
		history:record(state:snapshot())
		assert(not history:canRedo())
		assert(history:undo(state:snapshot()))
		assert(history:undo(state:snapshot()))
		equal(history:undo(state:snapshot()), nil)
	end,
	["listas de peças malformadas são recusadas"] = function()
		local check = NetDefinitions.RemovePieces.Args[1]
		assert(check({ "p1", "p2" }))
		assert(not check({}) and not check("p1") and not check({ 1 }) and not check({ a = "p1" }))
		assert(not check({ "p1", extra = "p2" } :: any))
		assert(not check(table.create(BuildConfig.Limits.MaxPieces + 1, "p1")))
	end,
	["cada limite tem o seu aviso"] = function()
		local state = BuildState.new({ MaxPieces = 2, MaxMass = 100, MaxConnections = 0, MaxMotors = 0, MaxLights = 9, MaxExplosives = 9 })
		equal(select(2, state:addPiece("Fridge", CFrame.new(0, 3, 0))), "MassLimit")
		local a = assert(state:addPiece("Crate", CFrame.new(0, 1.5, 0)))
		equal(select(2, state:addPiece("Crate", CFrame.new(100, 1.5, 0))), "OutOfBounds")
		local b = assert(state:addPiece("Crate", CFrame.new(3, 1.5, 0)))
		equal(select(2, state:connect(a.Id, b.Id)), "ConnectionLimit")
		equal(select(2, state:addPiece("BeachBall", CFrame.new(0, 5, 0))), "PieceLimit")
		local noMotors = BuildState.new({ MaxPieces = 9, MaxMass = 999, MaxConnections = 9, MaxMotors = 1, MaxLights = 9, MaxExplosives = 9 })
		local motor = assert(noMotors:addPiece("WasherMotor", CFrame.new(0, 1, 0)))
		equal(select(2, noMotors:addPiece("WasherMotor", CFrame.new(5, 1, 0))), "MotorLimit")
		equal(select(2, noMotors:duplicatePieces({ motor.Id }, CFrame.new(5, 0, 0))), "MotorLimit")
		equal(select(2, state:addPiece("NaoExiste", CFrame.new(0, 5, 0))), "UnknownPiece")
	end,
	["pedidos com valores malucos são recusados"] = function()
		local checkId, checkCFrame = NetDefinitions.PlacePiece.Args[1], NetDefinitions.PlacePiece.Args[2]
		assert(checkCFrame(CFrame.new(1, 2, 3)))
		assert(not checkCFrame(CFrame.new(0 / 0, 0, 0)))
		assert(not checkCFrame(CFrame.new(math.huge, 0, 0)))
		assert(not checkCFrame("texto"))
		assert(checkId("Plank") and not checkId("") and not checkId(5) and not checkId(string.rep("a", 41)))
	end,
	["a força do motor chega às rodas ligadas ao banco e se divide"] = function()
		local state, ids = sampleCar()
		local health = fullHealth(state)
		local steering = Drivetrain.steeringWheels(state.pieces)
		assert(steering[ids.frontLeft] and steering[ids.frontRight])
		assert(not steering[ids.backLeft] and not steering[ids.backRight])
		local axles = Drivetrain.compute(state.pieces, state.connections, ids.seat, health, steering)
		local torque = (assert(PartCatalog.get("CarEngine")).Motor :: PartCatalog.Motor).Torque
		local total, sum = 0, 0
		for key, axle in axles do
			total += 1
			sum += axle.Torque
			near(axle.Torque, torque / 4)
			assert(axle.BrakeTorque > 0)
			equal(axle.Steers, steering[Drivetrain.wheelOf(state.connections[key], state.pieces)] == true)
		end
		equal(total, 4)
		near(sum, torque)
		-- Motor danificado perde força.
		health[ids.motor] = 0.5
		local _, weak = next(Drivetrain.compute(state.pieces, state.connections, ids.seat, health, steering))
		near(assert(weak).Torque, torque / 8)
		-- Sem ligação com o motor, sem força. Sem piloto, também.
		assert(state:disconnect(ids.motor, ids.body))
		for _, axle in Drivetrain.compute(state.pieces, state.connections, ids.seat, health, steering) do
			equal(axle.Torque, 0)
		end
		for _, axle in Drivetrain.compute(state.pieces, state.connections, nil, health, steering) do
			equal(axle.Torque, 0)
			equal(axle.BrakeTorque, 0)
		end
	end,
	["roda montada ao contrário anda para o mesmo lado"] = function()
		local state, ids = sampleCar()
		local axles = Drivetrain.compute(state.pieces, state.connections, ids.seat, fullHealth(state), {})
		local directions: { [string]: number } = {}
		for key, axle in axles do
			directions[Drivetrain.wheelOf(state.connections[key], state.pieces)] = axle.Direction
		end
		equal(directions[ids.frontLeft], -1)
		equal(directions[ids.frontRight], 1) -- esta foi colocada virada
	end,
	["andar, frear e cair não são batida; parar de repente é"] = function()
		local function run(velocityAt: (number) -> Vector3): Vector3?
			local detector = ImpactModel.newDetector(196.2)
			local found: Vector3? = nil
			for frame = 0, 120 do
				found = found or detector:sample(frame / 60, velocityAt(frame / 60))
			end
			return found
		end
		equal(run(function(t)
			return Vector3.new(0, 0, -100 * t)
		end), nil)
		equal(run(function(t)
			return Vector3.new(0, -196.2 * t, 0)
		end), nil)
		local crash = assert(run(function(t)
			return Vector3.new(0, 0, if t < 1 then -80 else 5)
		end))
		near(crash.Z, 85)
	end,
	["explosão: dano e empurrão caem com a distância"] = function()
		local blast: PartCatalog.Blast = { Radius = 20, Power = 100, Fuse = 1 }
		local function body(x: number): BlastModel.Body
			return { CFrame = CFrame.new(x, 0, 0), Size = CUBE }
		end
		near(BlastModel.damage(Vector3.zero, body(0), blast), 100)
		near(BlastModel.damage(Vector3.zero, body(11), blast), 50) -- a face fica a 10
		equal(BlastModel.damage(Vector3.zero, body(22), blast), 0)
		local close, far = BlastModel.push(Vector3.zero, body(5), blast), BlastModel.push(Vector3.zero, body(25), blast)
		assert(close.X > 0 and close.Y > 0 and close.Magnitude > far.Magnitude and far.Magnitude > 0)
		equal(BlastModel.push(Vector3.zero, body(40), blast), Vector3.zero)
	end,
	["balões: aliviam o peso, mas juntos nunca levantam o veículo"] = function()
		equal(LiftModel.share(0, 500), 0)
		equal(LiftModel.share(100, 1000), 1)
		near(LiftModel.share(6000, 1000) * 6000, 1000 * VehicleConfig.MaxLift)
		assert(VehicleConfig.MaxLift < 1)
	end,
	["dinamite: só ela explode por comando, e conta no limite de explosivos"] = function()
		for _, entry in PartCatalog.List do
			equal(entry.Blast ~= nil and entry.Blast.IsTriggered == true, entry.Id == "Dynamite")
		end
		assert(PartCatalog.isExplosive(assert(PartCatalog.get("Dynamite"))))
	end,
	["batida forte sacode até as peças de longe, e o voo da explosão não é batida"] = function()
		local bodies = {
			front = { CFrame = CFrame.new(0, 0, -3), Size = CUBE },
			back = { CFrame = CFrame.new(0, 0, 9), Size = CUBE },
		}
		local damage = ImpactModel.damage(bodies, Vector3.new(0, 0, 130))
		near(damage.back, damage.front * VehicleConfig.Damage.Shake)
		local detector = ImpactModel.newDetector(196.2)
		detector:ignore(1)
		for tick = 1, 120 do
			local time = tick / 60
			local change = detector:sample(time, Vector3.new(0, 0, if time > 0.5 then 90 else 1))
			assert(change == nil, "contou como batida")
		end
	end,
	["explosivos têm limite próprio, e motor não conta"] = function()
		local state = BuildState.new({ MaxPieces = 9, MaxMass = 9999, MaxConnections = 9, MaxMotors = 9, MaxLights = 9, MaxExplosives = 1 })
		assert(state:addPiece("CarEngine", CFrame.new(0, 2, 0)))
		assert(state:addPiece("FuelBarrel", CFrame.new(6, 2, 0)))
		equal(select(2, state:addPiece("GasCylinder", CFrame.new(-6, 3, 0))), "ExplosiveLimit")
		for _, entry in PartCatalog.List do
			assert(not entry.Motor or entry.Blast, `motor que não explode: {entry.Id}`)
		end
	end,
	["replay: começa antes da batida, desacelera nela e termina"] = function()
		equal((ReplayTimeline.at(0) :: any).Time, -ReplayTimeline.Before)
		local total = ReplayTimeline.duration()
		assert(total > 10 and total < 40, `dura {total} s`)
		equal(ReplayTimeline.at(total + 0.01), nil)
		for step = 0, 200 do
			local moment = assert(ReplayTimeline.at(total * step / 201))
			assert(moment.Time >= -ReplayTimeline.Before and moment.Time <= ReplayTimeline.After)
			assert(math.abs(moment.Time) > 0.2 or moment.Speed < 0.5, "batida em velocidade normal")
		end
	end,
	["quem bate primeiro sofre mais, e peça longe não sofre"] = function()
		local bodies = {
			front = { CFrame = CFrame.new(0, 0, -3), Size = CUBE },
			middle = { CFrame = CFrame.new(0, 0, -1), Size = CUBE },
			back = { CFrame = CFrame.new(0, 0, 3), Size = CUBE },
		}
		local safe = VehicleConfig.Damage.SafeImpact
		local damage = ImpactModel.damage(bodies, Vector3.new(0, 0, safe + 40))
		near(damage.front, 40 * VehicleConfig.Damage.DamagePerSpeed)
		assert(damage.middle > 0 and damage.middle < damage.front)
		equal(damage.back, nil)
		equal(next(ImpactModel.damage(bodies, Vector3.new(0, 0, safe - 1))), nil)
	end,
	["pedal: S freia em movimento e dá ré parado, e o freio aperta aos poucos"] = function()
		local back: DriveModel.Input = { Forward = -1, Turn = 0, Brake = false }
		local first = DriveModel.step(DriveModel.neutral(), back, 50, 0.1)
		assert(first.Brake > 0 and first.Brake < 1 and first.Throttle == 0)
		local second = DriveModel.step(first, back, 50, 0.1)
		assert(second.Brake > first.Brake)
		local reverse = DriveModel.step(second, back, 0, 0.1)
		assert(reverse.Brake == 0 and reverse.Throttle < 0)
		local released = DriveModel.step(second, { Forward = 0, Turn = 1, Brake = false }, 50, 10)
		assert(released.Brake == 0 and released.Throttle == 0 and released.Steer == 1)
		local both = DriveModel.step(DriveModel.neutral(), { Forward = 1, Turn = 0, Brake = true }, 50, 0.1)
		assert(both.Brake > 0 and both.Throttle == 0)
	end,
	["peças que se encostam se unem sozinhas, com um eixo por roda"] = function()
		local state = BuildState.new()
		local function add(id: string, x: number, y: number, z: number): string
			return assert(state:addPiece(id, CFrame.new(x, y, z))).Id
		end
		local wheel = add("CarWheel", -2, 1.5, 0) -- colocada antes da peça que a segura
		local otherWheel = add("CarWheel", -2, 1.5, 4)
		local seat = add("DriverSeat", 0, 2, 0)
		equal(AutoJoin.joinTouching(state, { seat }), 1)
		local crate = add("Crate", 0, 4, 0)
		local far = add("Crate", 10, 4, 0)
		equal(AutoJoin.joinTouching(state, { crate, far }), 1)
		equal(AutoJoin.joinTouching(state, { crate, seat, wheel }), 0)
		local status = state:status()
		equal(status.Driver, seat)
		equal(status.Wheels, 1)
		equal(status.Loose, 2)
		assert(not status.Linked[far] and not status.Linked[otherWheel])
		-- Levantar o caixote solta; descer e unir de novo prende.
		assert(state:movePieces({ crate }, CFrame.new(0, 2, 0)))
		equal(state:status().Loose, 3)
		assert(state:movePieces({ crate }, CFrame.new(0, -2, 0)))
		AutoJoin.joinTouching(state, { crate })
		equal(state:status().Loose, 2)
	end,
	["unir tudo puxa o que está perto e deixa o que está longe"] = function()
		local state = BuildState.new()
		local seat = assert(state:addPiece("DriverSeat", CFrame.new(0, 2, 0))).Id
		local near1 = assert(state:addPiece("Crate", CFrame.new(4, 3, 4))).Id -- folga de 1 em dois lados
		local stacked = assert(state:addPiece("Crate", CFrame.new(4, 6, 4))).Id
		local wheel = assert(state:addPiece("CarWheel", CFrame.new(-2.5, 2, 0))).Id
		local far = assert(state:addPiece("Crate", CFrame.new(15, 3, 0))).Id
		local result = AutoJoin.unify(state)
		equal(result.Loose, 1)
		equal(result.Moved, 3)
		local linked = state:status().Linked
		assert(linked[seat] and linked[near1] and linked[stacked] and linked[wheel] and not linked[far])
		near(state.pieces[stacked].CFrame.Y - state.pieces[near1].CFrame.Y, 3)
		near(state.pieces[far].CFrame.X, 15)
		near(state.pieces[seat].CFrame.X, 0)
		local again = AutoJoin.unify(state)
		equal(again.Joined + again.Moved, 0)
	end,
	["as conexões indispensáveis vêm antes das de reforço"] = function()
		local state = BuildState.new({ MaxPieces = 99, MaxMass = 9999, MaxConnections = 4, MaxMotors = 9, MaxLights = 9, MaxExplosives = 9 })
		local ids = {}
		for _, position in { Vector3.new(0, 2, 0), Vector3.new(3, 2, 0), Vector3.new(0, 2, 3), Vector3.new(3, 2, 3) } do
			table.insert(ids, assert(state:addPiece("Crate", CFrame.new(position))).Id)
		end
		local seat = assert(state:addPiece("DriverSeat", CFrame.new(1.5, 4, 1.5))).Id
		table.insert(ids, seat)
		AutoJoin.joinTouching(state, ids)
		equal(state.connectionCount, 4)
		equal(state:status().Loose, 0)
	end,
	["só o banco do motorista permite dirigir, e roda de frente não conta"] = function()
		local state = BuildState.new()
		assert(state:addPiece("OldChair", CFrame.new(0, 2, 0)))
		equal(state:driver(), nil)
		equal(state:status().Loose, 0)
		local seat = assert(state:addPiece("DriverSeat", CFrame.new(5, 2, 0))).Id
		assert(state:addPiece("DriverSeat", CFrame.new(5, 2, 8)))
		equal(state:driver(), seat)
		local front = assert(state:addPiece("CarWheel", CFrame.new(5, 2, 2) * CFrame.Angles(0, math.rad(90), 0)))
		assert(BuildState.isSidewaysWheel(front))
		AutoJoin.joinTouching(state, { front.Id })
		assert(state:status().Linked[front.Id])
		equal(state:status().Wheels, 0)
	end,
	["rodas ficam niveladas, e nada mais atravessa o chão"] = function()
		local function place(align: boolean, y: number, lift: number, size: Vector3): number
			return Placement.compute({
				Boxes = { { Offset = CFrame.new(), Size = size } },
				AlignAxle = align,
				HitPosition = Vector3.new(2, y, 0),
				HitNormal = Vector3.new(1, 0, 0),
				Rotation = CFrame.new(),
				Lift = lift,
				Grid = 0.5,
				WheelBottom = -1,
				TargetRange = { Min = 0, Max = 2 },
			}).Y
		end
		local wheel = Vector3.new(1, 3, 3)
		near(place(true, 0.3, 0, wheel), 0.5)
		near(place(true, 1.9, 0, wheel), 0.5)
		near(place(true, 1.9, 0.75, wheel), 1.25)
		near(place(false, 0.5, 0, Vector3.new(3, 3, 3)), 1.5)
		near(place(false, 2, -5, Vector3.new(3, 3, 3)), 1.5)
	end,
	["hélices dividem a força do motor, e o propulsor não precisa de motor"] = function()
		local state = BuildState.new()
		local function add(id: string, z: number): string
			return assert(state:addPiece(id, CFrame.new(0, 5, z))).Id
		end
		local seat, engine = add("DriverSeat", 0), add("CarEngine", 0)
		local front, back, rocket = add("ShopFan", -5), add("ShopFan", 5), add("Rocket", 3)
		local linked: { [string]: boolean } = { [seat] = true, [engine] = true, [front] = true, [back] = true, [rocket] = true }
		local health = fullHealth(state)
		local outputs = Propulsion.compute(state.pieces, linked, health)
		near(outputs[front].Thrust, 8000)
		near(outputs[back].Thrust, 8000)
		equal(outputs[front].SteerSign, -1)
		equal(outputs[back].SteerSign, 1)
		equal(outputs[rocket].SteerSign, 0)
		equal(outputs[rocket].Reverses, false)
		linked[back] = nil
		local alone = Propulsion.compute(state.pieces, linked, health)
		near(alone[front].Thrust, 12000) -- o máximo do ventilador
		equal(alone[back].Thrust, 0)
		linked[engine] = nil
		local noMotor = Propulsion.compute(state.pieces, linked, health)
		equal(noMotor[front].Thrust, 0)
		near(noMotor[rocket].Thrust, 14000)
	end,
	["unir as escolhidas prende, agrupa e puxa; separar desfaz os dois"] = function()
		local state = BuildState.new()
		local function add(id: string, x: number): string
			return assert(state:addPiece(id, CFrame.new(x, 1.5, 0))).Id
		end
		local a, b, c, far = add("Crate", 0), add("Crate", 3), add("Crate", 7), add("Crate", 16)
		equal(AutoJoin.unite(state, { a, b, c }), true)
		equal(state.connectionCount, 2)
		near(state.pieces[c].CFrame.X, 6)
		assert(state.pieces[a].Group and state.pieces[a].Group == state.pieces[c].Group)
		-- Longe demais: nada muda, nem o que já estava perto.
		equal(select(2, AutoJoin.unite(state, { a, far })), "TooFar")
		near(state.pieces[far].CFrame.X, 16)
		assert(state.pieces[a].Group and not state.pieces[far].Group)
		equal(select(2, AutoJoin.unite(state, { a, "p99" })), "UnknownPiece")
		equal(state:separatePieces({ a, b, c }), true)
		equal(state.connectionCount, 0)
		equal(state.pieces[b].Group, nil)
	end,
	["ao unir, o que está no veículo fica parado e a peça solta vai até ele"] = function()
		local state = BuildState.new()
		local crate = assert(state:addPiece("Crate", CFrame.new(4, 2, 0))).Id
		local seat = assert(state:addPiece("DriverSeat", CFrame.new(0, 2, 0))).Id
		equal(AutoJoin.unite(state, { crate, seat }), true)
		near(state.pieces[seat].CFrame.X, 0)
		near(state.pieces[crate].CFrame.X, 3)
		equal(state:status().Loose, 0)
	end,
	["arrastar gira para os dois lados, e perto de reto fica reto"] = function()
		local right = Vector3.new(0.9, 0, 0.3)
		local function turn(from: CFrame, x: number, y: number): CFrame
			return Turning.drag(from, Vector2.new(x, y), right, true, 0.5)
		end
		-- 180 px para o lado são 90 graus, mesmo com a mão tremendo um pouco na vertical.
		local side = Turning.settle(turn(CFrame.new(), 180, 20), 15, 20)
		near(side.ZVector.X, 1)
		near(side.YVector.Y, 1)
		-- Para baixo, a frente da peça desce.
		local down = Turning.settle(turn(CFrame.new(), 0, 180), 15, 20)
		near(down.ZVector.Y, -1)
		near(down.XVector.X, 1)
		-- Os dois juntos chegam a uma posição que só um deles não alcança.
		local both = Turning.settle(turn(side, 0, 180), 15, 20)
		near(both.XVector.Y, 1)
		-- No meio do caminho para de 15 em 15 graus.
		local _, yaw = Turning.settle(turn(CFrame.new(), 92, 0), 15, 20):ToOrientation()
		near(math.deg(yaw), 45)
	end,
	["limite de luzes, e o farol aponta para a frente"] = function()
		local state = BuildState.new({ MaxPieces = 9, MaxMass = 999, MaxConnections = 9, MaxMotors = 1, MaxLights = 1, MaxExplosives = 9 })
		local lamp = assert(state:addPiece("Headlight", CFrame.new(0, 2, 0)))
		equal(assert(lamp.Entry.Light).Face, "Front")
		equal(select(2, state:addPiece("TailLight", CFrame.new(5, 2, 0))), "LightLimit")
		equal(select(2, state:duplicatePieces({ lamp.Id }, CFrame.new(5, 0, 0))), "LightLimit")
	end,
	["toda peça tem aparência, que cabe na caixa dela"] = function()
		for _, entry in PartCatalog.List do
			local shapes = assert(PieceShapes.get(entry.Id), `sem aparência: {entry.Id}`)
			assert(#shapes > 0 and #shapes <= 24, `{entry.Id} tem {#shapes} formas`)
			local reach = Vector3.new(0, 0, 0)
			for _, shape in shapes do
				local half = BuildGeometry.worldHalfExtents(shape.CFrame, shape.Size)
				local position = shape.CFrame.Position
				local far = Vector3.new(math.abs(position.X) + half.X, math.abs(position.Y) + half.Y, math.abs(position.Z) + half.Z)
				reach = Vector3.new(math.max(reach.X, far.X), math.max(reach.Y, far.Y), math.max(reach.Z, far.Z))
			end
			for _, axis in { "X", "Y", "Z" } do
				local limit, used = (entry.Size :: any)[axis] / 2, (reach :: any)[axis]
				local isTooBig = used > limit + 0.15 and not PieceShapes.Overflow[entry.Id]
				assert(not isTooBig, `{entry.Id} passa da caixa em {axis}: {used} de {limit}`)
				assert(used > limit * 0.75, `{entry.Id} é menor que a caixa em {axis}: {used} de {limit}`)
			end
		end
	end,
	["toda parte de veículo aparece em uma divisão do catálogo"] = function()
		for _, entry in PartCatalog.List do
			local section = PartCatalog.section(entry)
			equal(section ~= nil, entry.Category == "Vehicle")
			assert(not section or table.find(PartCatalog.Sections, section), entry.Id)
		end
	end,
	["água: sustenta conforme afunda, e resiste mais de lado do que de frente"] = function()
		near(WaterModel.submersion(5, 1, 0), 0)
		near(WaterModel.submersion(0, 1, 0), 0.5)
		near(WaterModel.submersion(-3, 1, 0), 1)
		local function force(velocity: Vector3): Vector3
			return WaterModel.force({
				Point = Vector3.new(0, 0, 0),
				Velocity = velocity,
				Surface = 0,
				HalfHeight = 1,
				Float = 100,
				Mass = 20,
				Forward = Vector3.new(0, 0.3, -1),
				Gravity = 196.2,
			})
		end
		near(force(Vector3.new(0, 0, 0)).Y, 9810)
		local ahead, sideways = force(Vector3.new(0, 0, -10)), force(Vector3.new(10, 0, 0))
		assert(ahead.Z > 0 and sideways.X < 0)
		assert(-sideways.X > 1.5 * ahead.Z)
	end,
	["frear com hélice empurra contra o movimento e some ao parar"] = function()
		equal(DriveModel.thrust({ Throttle = 0.5, Brake = 0, Steer = 0 }, 30), 0.5)
		equal(DriveModel.thrust({ Throttle = 0, Brake = 1, Steer = 0 }, 30), -1)
		equal(DriveModel.thrust({ Throttle = 0, Brake = 1, Steer = 0 }, -30), 1)
		equal(DriveModel.thrust({ Throttle = 0, Brake = 1, Steer = 0 }, 0), 0)
	end,
	["hélices, propulsores e rodas não têm limite próprio"] = function()
		local state = BuildState.new(BuildConfig.Limits)
		for index = 1, 20 do
			assert(state:addPiece("BoatPropeller", CFrame.new(-18 + index * 1.7, 1, 0)))
			assert(state:addPiece("ScooterWheel", CFrame.new(-18 + index * 1.7, 5, 0)))
		end
		equal(state.pieceCount, 40)
	end,
	["engasgo do servidor em uma curva não conta como batida"] = function()
		-- Desce a 60 graus e, em 0,4 s sem nenhuma medida, já está bem mais plano.
		local detector = ImpactModel.newDetector(196.2)
		local steep, flatter = math.rad(60), math.rad(40)
		assert(not detector:sample(0, Vector3.new(0, -math.sin(steep), -math.cos(steep)) * 110))
		assert(not detector:sample(0.4, Vector3.new(0, -math.sin(flatter), -math.cos(flatter)) * 140))
		equal(detector.peak, nil)
	end,
	["conexão que engasga não conta como batida, e a próxima batida conta"] = function()
		local detector = ImpactModel.newDetector(196.2)
		local function run(from: number, to: number, velocityAt: (number) -> number): boolean
			for frame = math.round(from * 60), math.round(to * 60) do
				if detector:sample(frame / 60, Vector3.new(0, 0, velocityAt(frame / 60))) then
					return true
				end
			end
			return false
		end
		-- Zero por 0,6 s e a volta gradual, como medido no Studio.
		assert(not run(0, 0.5, function() return -129 end))
		assert(not run(0.52, 1.1, function() return 0 end))
		assert(not run(1.12, 1.18, function(t) return -129 * (t - 1.1) / 0.08 end))
		assert(not run(1.2, 2, function() return -129 end))
		assert(run(2.02, 2.4, function() return 1 end), "a batida seguinte não contou")
	end,
	["muitos propulsores aceleram sem contar como batida"] = function()
		local detector = ImpactModel.newDetector(196.2)
		local function run(acceleration: number, expected: number): boolean
			for step = 0, 60 do
				if detector:sample(step / 60, Vector3.new(0, 0, -acceleration * step / 60), expected) then
					return true
				end
			end
			return false
		end
		equal(run(600, 600), false)
		detector = ImpactModel.newDetector(196.2)
		equal(run(600, 0), true)
	end,
	["roda: cada tipo gruda melhor no seu chão, e peso demais escorrega"] = function()
		local car, tractor = assert(PartCatalog.get("CarWheel")), assert(PartCatalog.get("TractorWheel"))
		local function friction(entry: PartCatalog.Entry, material: Enum.Material, grip: number?): number
			return WheelModel.friction(entry, WheelModel.surface(material), grip or 1)
		end
		assert(friction(car, Enum.Material.Asphalt) > friction(car, Enum.Material.Grass))
		assert(friction(car, Enum.Material.Grass) > friction(car, Enum.Material.Sand))
		assert(friction(tractor, Enum.Material.Grass) > friction(tractor, Enum.Material.Asphalt))
		equal(WheelModel.loadGrip(100, 200), 1)
		near(WheelModel.loadGrip(400, 200), 0.5)
		for _, entry in PartCatalog.List do
			equal(entry.Wheel ~= nil, entry.Behavior == "Wheel")
		end
	end,
	["pista: os trechos se ligam, e a largada cabe nela"] = function()
		local path = RaceTrack.Path
		for index, section in path.sections do
			local before = path.sections[index - 1]
			if before then
				near((section.From - before.To).Magnitude, 0)
				near(section.Start, before.Start + before.Length)
				-- Uma quina fechada demais apareceria como degrau nos muros.
				local turn = (section.To - section.From).Unit:Dot((before.To - before.From).Unit)
				assert(turn > math.cos(math.rad(MatchConfig.Track.CornerStep + 1)), `quina no trecho {index}`)
			end
		end
		for distance = 0, path.length - 1, 137 do
			local found, offset = path:locate(path:frameAt(distance).Position, distance + 50, 400)
			near(assert(found), distance)
			near(offset, 0)
		end
		for index = 1, MatchConfig.MaxPlayers do
			local slot = RaceTrack.gridSlot(index).Position
			local along, offset = path:locate(slot, 100, 400)
			assert(assert(along) < MatchConfig.Track.StartLine and offset < MatchConfig.Track.Width / 2 - 20, `lugar {index}`)
			for other = 1, index - 1 do
				assert((slot - RaceTrack.gridSlot(other).Position).Magnitude > 40, "lugares perto demais")
			end
		end
	end,
	["ferro-velho: todo circuito sorteado tem passagem, obstáculos longe da largada e muda com o sorteio"] = function()
		for _, kind in ScrapRaceLayout.Kinds do
			assert(ScrapRaceLayout.freeLane(kind) >= ScrapRaceConfig.FreeLane, `{kind} fecha a pista`)
		end
		local lengths = {}
		for seed = 1, 25 do
			local layout = ScrapRaceLayout.generate(seed)
			local lap, start = layout.LapLength, ScrapRaceConfig.StartLine
			lengths[math.round(lap)] = true
			assert(lap > 5800 and lap < 7000, `volta de {lap}`)
			near(layout.Finish, start + lap * ScrapRaceConfig.Laps)
			-- A volta fecha no mesmo lugar em que começou.
			near((layout.Path:frameAt(start).Position - layout.Path:frameAt(start + lap).Position).Magnitude, 0)
			local found = {}
			local places = table.clone(layout.Zones)
			for _, obstacle in layout.Obstacles do
				found[obstacle.Kind] = true
				if obstacle.Kind == "Fork" then
					local before, after = layout.Path:frameAt(obstacle.At - 170), layout.Path:frameAt(obstacle.At + 170)
					assert(before.LookVector:Dot(after.LookVector) > 0.999, `bifurcação na curva, circuito {seed}`)
				end
				table.insert(places, obstacle.At)
			end
			for _, kind in ScrapRaceLayout.Kinds do
				assert(found[kind], `sem {kind} no circuito {seed}`)
			end
			for index, at in places do
				assert(at > start + 350 and at < start + lap - 250, `obstáculo na largada: {at}`)
				for other = 1, index - 1 do
					assert(math.abs(at - places[other]) > 240, "obstáculos perto demais")
				end
			end
			local shortcut = layout.Shortcuts[1]
			assert(shortcut.To - shortcut.From > (shortcut.B - shortcut.A).Magnitude + 100, "o atalho não compensa")
		end
		local different = 0
		for _ in lengths do
			different += 1
		end
		assert(different > 15, `só {different} circuitos diferentes`)
		near(ScrapRaceLayout.generate(3).LapLength, ScrapRaceLayout.generate(3).LapLength)
	end,
	["ladeira do ferro-velho: toda faixa tem os mesmos obstáculos, nunca lado a lado, e a largada cabe"] = function()
		local rule, width = ScrapHillConfig.Rows, ScrapHillLayout.CellWidth
		for seed = 1, 60 do
			local layout = ScrapHillLayout.generate(seed)
			local found, perSide: { [number]: number } = {}, {}
			for index, obstacle in layout.Obstacles do
				found[obstacle.Kind] = true
				perSide[obstacle.Side] = (perSide[obstacle.Side] or 0) + 1
				assert(obstacle.At > 900 and obstacle.At < ScrapHillLayout.Finish - 200, `obstáculo em {obstacle.At}`)
				for other = 1, index - 1 do
					local near = layout.Obstacles[other]
					if near.At == obstacle.At then
						assert(math.abs(near.Side - obstacle.Side) > width * 1.5, `lado a lado no circuito {seed}`)
					end
				end
			end
			local lanes = 0
			for _, count in perSide do
				lanes += 1
				equal(count, rule.PerCell)
			end
			equal(lanes, rule.Cells)
			for _, kind in ScrapHillLayout.Kinds do
				assert(found[kind], `sem {kind} em {seed}`)
			end
		end
		local first = ScrapHillLayout.gridSlot(1)
		for index = 1, MatchConfig.MaxPlayers do
			local slot = ScrapHillLayout.gridSlot(index)
			near(slot.Position.Y, first.Position.Y)
			near(slot.Position.X, first.Position.X)
			assert(math.abs(slot.Position.Z - ScrapHillConfig.Top.Z) < ScrapHillConfig.Width / 2 - 25, `lugar {index}`)
			local along = ScrapHillLayout.Path:locate(slot.Position, 0, 400)
			near(assert(along), ScrapHillLayout.StartLine)
		end
	end,
	["corrida: o atalho conta, mas só para quem entrou pela boca"] = function()
		local layout = ScrapRaceLayout.generate(5)
		local shortcut = layout.Shortcuts[2]
		local track: RaceReferee.Track = { Path = layout.Path, HalfWidth = 95, StartLine = 180, Finish = layout.Finish, Shortcuts = layout.Shortcuts }
		local function through(from: number): number
			local judge = RaceReferee.new(track, 0)
			judge:add("a", layout.Path:frameAt(180).Position)
			judge.racers.a.Progress = from
			judge.racers.a.LastPosition = layout.Path:frameAt(from).Position
			local middle = shortcut.A:Lerp(shortcut.B, 0.5)
			judge.racers.a.Budget = 1e9
			judge:sample("a", 1, middle)
			return judge.racers.a.Progress
		end
		near(through(shortcut.From - 50), (shortcut.From + shortcut.To) / 2)
		near(through(shortcut.From - 700), shortcut.From - 700)
	end,
	["corrida: chegada, ordem e tempo entre dois quadros"] = function()
		local judge = sampleRace({ "a", "b", "c" })
		judge:sample("a", 1, Vector3.new(0, 0, -400))
		judge:sample("b", 1, Vector3.new(0, 0, -500))
		judge:sample("c", 1, Vector3.new(0, 0, -300))
		equal(judge:ranking()[1], "b")
		judge:sample("b", 2, Vector3.new(0, 0, -900)) -- a chegada é em 800
		judge:sample("a", 2, Vector3.new(0, 0, -950))
		equal(judge.racers.b.Status, "Finished")
		near(judge.racers.b.Time, 1.75)
		near(judge.racers.a.Time, 1 + 400 / 550)
		equal(table.concat(judge:ranking(), ""), "abc")
		equal(judge:isOver(), false)
		judge:eliminate("c", "GaveUp", 3)
		judge:eliminate("a", "Left", 3) -- quem já chegou não perde o resultado
		equal(judge.racers.a.Status, "Finished")
		equal(judge:isOver(), true)
		local function reward(id: string, place: number): number
			return RaceReferee.reward(judge:outcome(id), place)
		end
		assert(reward("a", 1) > reward("b", 2) and reward("c", 3) == 0)
	end,
	["corrida: parado por 30 segundos ou sem avançar elimina"] = function()
		local judge = sampleRace({ "parado", "roda", "anda" })
		for second = 1, 125 do
			judge:sample("parado", second, Vector3.new(0, 0, -100 - second % 2))
			judge:sample("roda", second, Vector3.new((second % 4) * 10, 0, -100))
			judge:sample("anda", second, Vector3.new(0, 0, -100 - second * 2))
			if second == 29 then
				equal(judge.racers.parado.Status, "Racing")
			end
		end
		equal(judge.racers.parado.Reason, "Still")
		near(judge.racers.parado.Time, 30)
		equal(judge.racers.roda.Reason, "NoAdvance")
		equal(judge.racers.anda.Status, "Racing")
	end,
	["sem motor: no plano, quem para termina logo; na ladeira, valem os 30 segundos"] = function()
		local path = CartTrack.Path
		local judge = RaceReferee.new({ Path = path, HalfWidth = math.huge, StartLine = 0, Finish = 3000, RestBelowY = -60 }, 0)
		local top = path:frameAt(0).Position
		judge:add("plano", top + Vector3.new(0, -80, 0))
		judge:add("ladeira", top + Vector3.new(0, 100, 0))
		for second = 1, 6 do
			judge:sample("plano", second, top + Vector3.new(0, -80, 0))
			judge:sample("ladeira", second, top + Vector3.new(0, 100, 0))
		end
		equal(judge.racers.plano.Reason, "Stopped")
		equal(judge.racers.ladeira.Status, "Racing")
	end,
	["sem motor: vale a melhor tentativa, na ordem do documento mestre"] = function()
		local function result(status: any, distance: number, time: number): RaceReferee.Outcome
			return { Status = status, Reason = nil, Distance = distance, Time = time }
		end
		local order = RaceReferee.rank({
			longe = result("Out", 900, 50),
			perto = result("Out", 800, 10),
			empate = result("Out", 900, 40),
			chegou = result("Finished", 1000, 90),
			antes = result("Finished", 1000, 80),
		})
		equal(table.concat(order, " "), "antes chegou empate longe perto")
		assert(RaceReferee.isBetter(result("Out", 500, 9), result("Out", 400, 1)))
	end,
	["sem motor: doze lugares lado a lado, todos na mesma altura"] = function()
		local first = CartTrack.gridSlot(1)
		for index = 1, MatchConfig.MaxPlayers do
			local slot = CartTrack.gridSlot(index)
			near(slot.Position.Y, first.Position.Y)
			near(slot.Position.Z, first.Position.Z)
			assert(math.abs(slot.Position.X - BuildConfig.TestHill.OffsetX) < 300, `lugar {index}`)
			for other = 1, index - 1 do
				assert((slot.Position - CartTrack.gridSlot(other).Position).Magnitude > 49, "lugares perto demais")
			end
		end
	end,
	["sem motor: motores, hélices e propulsores saem, e a cópia não muda junto"] = function()
		local state = BuildState.new()
		BuildProject.apply(state, ReadyCars[1].Project)
		local copied = state:copy()
		equal(state:removePropulsion(), 1)
		equal(state:status().Motors, 0)
		equal(copied:status().Motors, 1)
		equal(copied.pieceCount, state.pieceCount + 1)
		equal(state:status().Loose, 0)
		equal(NetDefinitions.JoinMatch.Args[1]("ScrapCart"), true)
		equal(NetDefinitions.JoinMatch.Args[1]("Outro"), false)
	end,
	["corrida: teletransporte e atalho não valem"] = function()
		local judge = sampleRace({ "pula", "fora", "nan", "atraso", "sem" })
		judge:sample("pula", 0.1, Vector3.new(0, 0, -1200))
		equal(judge.racers.pula.Reason, "InvalidMove")
		judge:sample("nan", 0.1, Vector3.new(0 / 0, 0, 0))
		equal(judge.racers.nan.Reason, "InvalidMove")
		-- Por fora dos muros, a distância não conta.
		for second = 1, 10 do
			judge:sample("fora", second, Vector3.new(200, 0, -100 - second * 90))
		end
		near(judge:distance("fora"), 0)
		-- Um segundo sem notícias da conexão e um pulo do tamanho certo não é trapaça.
		judge:sample("atraso", 1, Vector3.new(0, 0, -400))
		equal(judge.racers.atraso.Status, "Racing")
		judge:add("vazio", nil)
		equal(judge.racers.vazio.Reason, "NoVehicle")
	end,
	["cada versão segue a regra de numeração"] = function()
		for index = 2, #Version.History do
			local before, after = Version.History[index - 1], Version.History[index]
			local isUpdate = after.Major == before.Major and after.Minor == before.Minor + 1
			local isModule = after.Major == before.Major + 1 and after.Minor == 0
			assert(isUpdate or isModule, `{before.Major}.{before.Minor} -> {after.Major}.{after.Minor}`)
		end
	end,
	["limite de frequência recupera com o tempo"] = function()
		local limiter = RateLimiter.new(2, 2, 0)
		assert(limiter:allow(0))
		assert(limiter:allow(0))
		assert(not limiter:allow(0))
		assert(limiter:allow(0.5))
		assert(not limiter:allow(0.5))
	end,
	["todo texto existe em português e inglês, e toda peça tem nome"] = function()
		for key in Texts.Strings.pt do
			assert(Texts.Strings.en[key], `falta em inglês: {key}`)
		end
		for key in Texts.Strings.en do
			assert(Texts.Strings.pt[key], `falta em português: {key}`)
		end
		for _, entry in PartCatalog.List do
			assert(Texts.Strings.pt[`piece.{entry.Id}`], `sem nome: {entry.Id}`)
			assert(table.find(PartCatalog.Categories, entry.Category), `categoria inválida: {entry.Id}`)
			local size = BuildConfig.PlotSize
			assert(entry.Size.X <= size.X and entry.Size.Y <= size.Y and entry.Size.Z <= size.Z)
		end
	end,
}

local UnitTests = {}

function UnitTests.run(): (number, number)
	local passed, failed = 0, 0
	for name, test in tests do
		local ok, message = pcall(test)
		if ok then
			passed += 1
		else
			failed += 1
			warn(`[TESTE] FALHOU: {name}\n    {message}`)
		end
	end
	print(`[TESTE] unidade: {passed} passaram, {failed} falharam`)
	return passed, failed
end

return UnitTests
