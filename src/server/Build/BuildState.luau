--[[
	A construção de um jogador como dados puros: peças, grupos, conexões, peso e limites.
	Não cria nada no mundo; quem faz isso é o BuildService. Posições são relativas à vaga.
	Será a base do formato de projeto salvo (Fase 8).

	Piece e Connection nunca são alteradas depois de criadas: mudar uma peça é trocar a tabela
	dela por outra. Por isso snapshot() pode só copiar as listas.
	Pedidos com várias peças valem por inteiro ou não mudam nada.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local BuildGeometry = require(ReplicatedStorage.Shared.Build.BuildGeometry)
local ConnectionGraph = require(ReplicatedStorage.Shared.Build.ConnectionGraph)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)

export type Piece = { Id: string, Entry: PartCatalog.Entry, CFrame: CFrame, Group: string? }
export type Connection = { Key: string, A: string, B: string, Kind: "Weld" | "Axle" }
export type Limits = { MaxPieces: number, MaxMass: number, MaxConnections: number, MaxMotors: number, MaxLights: number, MaxExplosives: number }
export type Snapshot = { Pieces: { [string]: Piece }, Connections: { [string]: Connection } }
-- O que falta para andar. Loose: peças sem ligação com o banco. Wheels: rodas ligadas que empurram.
-- Propellers precisam de motor; Rockets não.
export type Status = {
	Driver: string?,
	Linked: { [string]: boolean },
	Motors: number,
	Wheels: number,
	Propellers: number,
	Rockets: number,
	-- Alguma roda carrega mais peso do que aguenta.
	Overloaded: boolean,
	Floats: boolean,
	Loose: number,
}
type Data = {
	pieces: { [string]: Piece },
	connections: { [string]: Connection },
	pieceCount: number,
	connectionCount: number,
	mass: number,
	nextId: number,
	nextGroup: number,
	limits: Limits,
}

local BuildState = {}
BuildState.__index = BuildState
export type BuildState = typeof(setmetatable({} :: Data, BuildState))

function BuildState.new(limits: Limits?): BuildState
	return setmetatable({
		pieces = {},
		connections = {},
		pieceCount = 0,
		connectionCount = 0,
		mass = 0,
		nextId = 1,
		nextGroup = 1,
		limits = limits or BuildConfig.Limits,
	}, BuildState)
end

-- A mesma chave para A-B e B-A.
local function connectionKey(a: string, b: string): string
	return if a < b then `{a}|{b}` else `{b}|{a}`
end

local function fits(entry: PartCatalog.Entry, cframe: CFrame): boolean
	return BuildGeometry.isInsidePlot(cframe, entry.Size, BuildConfig.PlotSize, BuildConfig.BoundsTolerance)
end

local function touching(a: Piece, b: Piece): boolean
	return BuildGeometry.gap(a.CFrame, a.Entry.Size, b.CFrame, b.Entry.Size) <= BuildConfig.ConnectionTolerance
end

-- Quantos motores, luzes e explosivos há nas peças.
local function countActive(pieces: { [string]: Piece }): (number, number, number)
	local motors, lights, explosives = 0, 0, 0
	for _, piece in pieces do
		motors += if piece.Entry.Motor then 1 else 0
		lights += if piece.Entry.Light then 1 else 0
		explosives += if PartCatalog.isExplosive(piece.Entry) then 1 else 0
	end
	return motors, lights, explosives
end

-- O limite que seria ultrapassado ao acrescentar estes componentes, ou nil.
local function activeLimit(self: BuildState, newMotors: number, newLights: number, newExplosives: number): string?
	local motors, lights, explosives = countActive(self.pieces)
	if newMotors > 0 and motors + newMotors > self.limits.MaxMotors then
		return "MotorLimit"
	elseif newLights > 0 and lights + newLights > self.limits.MaxLights then
		return "LightLimit"
	elseif newExplosives > 0 and explosives + newExplosives > self.limits.MaxExplosives then
		return "ExplosiveLimit"
	end
	return nil
end

local function insertPiece(self: BuildState, entry: PartCatalog.Entry, cframe: CFrame, group: string?): Piece
	local piece: Piece = { Id = `p{self.nextId}`, Entry = entry, CFrame = cframe, Group = group }
	self.nextId += 1
	self.pieces[piece.Id] = piece
	self.pieceCount += 1
	self.mass += entry.Mass
	return piece
end

local function insertConnection(self: BuildState, a: string, b: string, kind: "Weld" | "Axle"): Connection
	local connection: Connection = { Key = connectionKey(a, b), A = a, B = b, Kind = kind }
	self.connections[connection.Key] = connection
	self.connectionCount += 1
	return connection
end

local function newGroup(self: BuildState): string
	local group = `g{self.nextGroup}`
	self.nextGroup += 1
	return group
end

local function setGroup(self: BuildState, piece: Piece, group: string?)
	self.pieces[piece.Id] = { Id = piece.Id, Entry = piece.Entry, CFrame = piece.CFrame, Group = group }
end

-- Um grupo de uma peça só não serve para nada.
local function dissolveTinyGroups(self: BuildState)
	local sizes: { [string]: number } = {}
	for _, piece in self.pieces do
		if piece.Group then
			sizes[piece.Group] = (sizes[piece.Group] or 0) + 1
		end
	end
	for _, piece in table.clone(self.pieces) do
		if piece.Group and sizes[piece.Group] < 2 then
			setGroup(self, piece, nil)
		end
	end
end

-- As peças pedidas, sem repetição, ou nil se alguma não existe.
local function collect(self: BuildState, ids: { string }): { [string]: Piece }?
	local found: { [string]: Piece } = {}
	for _, id in ids do
		local piece = self.pieces[id]
		if not piece then
			return nil
		end
		found[id] = piece
	end
	return found
end

-- As novas posições das peças, ou nil se alguma ficaria fora da vaga.
local function transformed(pieces: { [string]: Piece }, transform: CFrame): { [string]: CFrame }?
	local result: { [string]: CFrame } = {}
	for id, piece in pieces do
		local cframe = (transform * piece.CFrame):Orthonormalize()
		if not fits(piece.Entry, cframe) then
			return nil
		end
		result[id] = cframe
	end
	return result
end

local function dropConnections(self: BuildState, shouldDrop: (Connection) -> boolean): number
	local dropped = 0
	for key, connection in table.clone(self.connections) do
		if shouldDrop(connection) then
			self.connections[key] = nil
			self.connectionCount -= 1
			dropped += 1
		end
	end
	return dropped
end

function BuildState.addPiece(self: BuildState, catalogId: string, cframe: CFrame): (Piece?, string?)
	local entry = PartCatalog.get(catalogId)
	if not entry then
		return nil, "UnknownPiece"
	elseif self.pieceCount >= self.limits.MaxPieces then
		return nil, "PieceLimit"
	elseif self.mass + entry.Mass > self.limits.MaxMass then
		return nil, "MassLimit"
	end
	local reached = activeLimit(self, if entry.Motor then 1 else 0, if entry.Light then 1 else 0, if PartCatalog.isExplosive(entry) then 1 else 0)
	if reached then
		return nil, reached
	elseif not fits(entry, cframe) then
		return nil, "OutOfBounds"
	end
	return insertPiece(self, entry, cframe, nil), nil
end

-- Move o conjunto como um bloco rígido. Devolve quantas conexões se desfizeram porque as peças
-- deixaram de se encostar; as conexões entre peças que se movem juntas sempre continuam.
function BuildState.movePieces(self: BuildState, ids: { string }, transform: CFrame): (number?, string?)
	local moving = collect(self, ids)
	if not moving then
		return nil, "UnknownPiece"
	end
	local cframes = transformed(moving, transform)
	if not cframes then
		return nil, "OutOfBounds"
	end
	for id, piece in moving do
		self.pieces[id] = { Id = id, Entry = piece.Entry, CFrame = cframes[id], Group = piece.Group }
	end
	return dropConnections(self, function(connection)
		local bothOrNone = (moving[connection.A] ~= nil) == (moving[connection.B] ~= nil)
		return not bothOrNone and not touching(self.pieces[connection.A], self.pieces[connection.B])
	end),
		nil
end

-- Copia as peças, as conexões e os grupos entre elas. Devolve as peças novas.
function BuildState.duplicatePieces(self: BuildState, ids: { string }, transform: CFrame): ({ Piece }?, string?)
	local sources = collect(self, ids)
	if not sources then
		return nil, "UnknownPiece"
	end
	local count, mass, connections = 0, 0, {}
	for _, piece in sources do
		count += 1
		mass += piece.Entry.Mass
	end
	for _, connection in self.connections do
		if sources[connection.A] and sources[connection.B] then
			table.insert(connections, connection)
		end
	end
	if self.pieceCount + count > self.limits.MaxPieces then
		return nil, "PieceLimit"
	elseif self.mass + mass > self.limits.MaxMass then
		return nil, "MassLimit"
	elseif self.connectionCount + #connections > self.limits.MaxConnections then
		return nil, "ConnectionLimit"
	end
	local reached = activeLimit(self, countActive(sources))
	if reached then
		return nil, reached
	end
	local cframes = transformed(sources, transform)
	if not cframes then
		return nil, "OutOfBounds"
	end

	local created: { Piece } = {}
	local copyOf: { [string]: string } = {}
	local groupOf: { [string]: string } = {}
	for id, source in sources do
		local group = source.Group
		if group and not groupOf[group] then
			groupOf[group] = newGroup(self)
		end
		local piece = insertPiece(self, source.Entry, cframes[id], if group then groupOf[group] else nil)
		copyOf[id] = piece.Id
		table.insert(created, piece)
	end
	for _, connection in connections do
		insertConnection(self, copyOf[connection.A], copyOf[connection.B], connection.Kind)
	end
	dissolveTinyGroups(self)
	return created, nil
end

-- Devolve quantas conexões saíram junto.
function BuildState.removePieces(self: BuildState, ids: { string }): (number?, string?)
	local removing = collect(self, ids)
	if not removing then
		return nil, "UnknownPiece"
	end
	local dropped = dropConnections(self, function(connection)
		return removing[connection.A] ~= nil or removing[connection.B] ~= nil
	end)
	for id, piece in removing do
		self.pieces[id] = nil
		self.pieceCount -= 1
		self.mass -= piece.Entry.Mass
	end
	dissolveTinyGroups(self)
	return dropped, nil
end

-- Junta as peças em um grupo novo; elas saem do grupo em que estavam.
function BuildState.groupPieces(self: BuildState, ids: { string }): (string?, string?)
	local members = collect(self, ids)
	if not members then
		return nil, "UnknownPiece"
	end
	local count = 0
	for _ in members do
		count += 1
	end
	if count < 2 then
		return nil, "GroupTooSmall"
	end
	local group = newGroup(self)
	for _, piece in members do
		setGroup(self, piece, group)
	end
	dissolveTinyGroups(self)
	return group, nil
end

function BuildState.ungroupPieces(self: BuildState, ids: { string }): (boolean, string?)
	local members = collect(self, ids)
	if not members then
		return false, "UnknownPiece"
	end
	for _, piece in members do
		setGroup(self, piece, nil)
	end
	dissolveTinyGroups(self)
	return true, nil
end

-- O contrário de unir: desfaz o grupo e as conexões entre estas peças. As ligações com as outras ficam.
function BuildState.separatePieces(self: BuildState, ids: { string }): (boolean, string?)
	local members = collect(self, ids)
	if not members then
		return false, "UnknownPiece"
	end
	dropConnections(self, function(connection)
		return members[connection.A] ~= nil and members[connection.B] ~= nil
	end)
	return self:ungroupPieces(ids)
end

function BuildState.connect(self: BuildState, a: string, b: string): (Connection?, string?)
	local pieceA, pieceB = self.pieces[a], self.pieces[b]
	if a == b then
		return nil, "SamePiece"
	elseif not pieceA or not pieceB then
		return nil, "UnknownPiece"
	elseif self.connections[connectionKey(a, b)] then
		return nil, "AlreadyConnected"
	elseif self.connectionCount >= self.limits.MaxConnections then
		return nil, "ConnectionLimit"
	elseif not touching(pieceA, pieceB) then
		return nil, "NotTouching"
	end
	local isAxle = pieceA.Entry.Behavior == "Wheel" or pieceB.Entry.Behavior == "Wheel"
	return insertConnection(self, a, b, if isAxle then "Axle" else "Weld"), nil
end

function BuildState.disconnect(self: BuildState, a: string, b: string): (Connection?, string?)
	local key = connectionKey(a, b)
	local connection = self.connections[key]
	if not connection then
		return nil, "UnknownConnection"
	end
	self.connections[key] = nil
	self.connectionCount -= 1
	return connection, nil
end

function BuildState.snapshot(self: BuildState): Snapshot
	return { Pieces = table.clone(self.pieces), Connections = table.clone(self.connections) }
end

-- Volta a um estado guardado. Os contadores de id não voltam, para nunca repetir um id.
function BuildState.restore(self: BuildState, snapshot: Snapshot)
	self.pieces = table.clone(snapshot.Pieces)
	self.connections = table.clone(snapshot.Connections)
	self.pieceCount, self.connectionCount, self.mass = 0, 0, 0
	for _, piece in self.pieces do
		self.pieceCount += 1
		self.mass += piece.Entry.Mass
	end
	for _ in self.connections do
		self.connectionCount += 1
	end
end

-- Uma cópia que não muda mais quando esta mudar.
function BuildState.copy(self: BuildState): BuildState
	local copied = BuildState.new(self.limits)
	copied:restore(self:snapshot())
	return copied
end

-- Tira motores, hélices e propulsores. Devolve quantos eram.
function BuildState.removePropulsion(self: BuildState): number
	local ids = {}
	for id, piece in self.pieces do
		if PartCatalog.isPropulsion(piece.Entry) then
			table.insert(ids, id)
		end
	end
	self:removePieces(ids)
	return #ids
end

-- Os ids são "p1", "p2"... na ordem em que as peças foram colocadas.
function BuildState.placedOrder(id: string): number
	return tonumber(string.sub(id, 2)) or 0
end

-- O banco do motorista. Se houver mais de um, vale o primeiro colocado.
function BuildState.driver(self: BuildState): string?
	local driver: string? = nil
	for id, piece in self.pieces do
		if piece.Entry.Behavior == "Seat" and (not driver or BuildState.placedOrder(id) < BuildState.placedOrder(driver)) then
			driver = id
		end
	end
	return driver
end

-- Roda virada para a frente ou deitada gira, mas não empurra o veículo.
function BuildState.isSidewaysWheel(piece: Piece): boolean
	return piece.Entry.Behavior == "Wheel" and math.abs(piece.CFrame.XVector.X) < 0.5
end

function BuildState.status(self: BuildState): Status
	local driver = self:driver()
	local linked = if driver then ConnectionGraph.linkedTo(driver, self.connections) else {}
	local status: Status = {
		Driver = driver,
		Linked = linked,
		Motors = 0,
		Wheels = 0,
		Propellers = 0,
		Rockets = 0,
		Overloaded = false,
		Floats = false,
		Loose = 0,
	}
	local mass, float = 0, 0
	for id, piece in self.pieces do
		if not linked[id] then
			status.Loose += 1
			continue
		end
		mass += piece.Entry.Mass
		float += piece.Entry.Float
		if piece.Entry.Thrust then
			if piece.Entry.Thrust.IsRocket then
				status.Rockets += 1
			else
				status.Propellers += 1
			end
		elseif piece.Entry.Motor then
			status.Motors += 1
		elseif piece.Entry.Behavior == "Wheel" and not BuildState.isSidewaysWheel(piece) then
			status.Wheels += 1
		end
	end
	for id in linked do
		local wheel = self.pieces[id].Entry.Wheel
		if wheel and status.Wheels > 0 and mass / status.Wheels > wheel.MaxLoad then
			status.Overloaded = true
		end
	end
	status.Floats = float > mass
	if not driver then
		status.Loose = 0 -- sem banco ainda não há veículo do qual estar solto
	end
	return status
end

function BuildState.lowestPoint(self: BuildState): number
	local lowest = math.huge
	for _, piece in self.pieces do
		local half = BuildGeometry.worldHalfExtents(piece.CFrame, piece.Entry.Size)
		lowest = math.min(lowest, piece.CFrame.Position.Y - half.Y)
	end
	return lowest
end

return BuildState
