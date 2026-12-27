--[[
	Une peças sozinho, para o jogador não precisar conectar uma por uma. Módulo puro.
	  joinTouching  conecta o que já se encosta
	  unify         além disso, puxa as peças soltas que estão perto do veículo
	  unite         o mesmo, só entre as peças escolhidas, que viram um grupo
	Cada roda recebe um eixo só; roda não se prende a roda.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local BuildGeometry = require(ReplicatedStorage.Shared.Build.BuildGeometry)
local ConnectionGraph = require(ReplicatedStorage.Shared.Build.ConnectionGraph)
local BuildState = require(script.Parent.BuildState)

local AutoJoin = {}

-- Puxar em diagonal pode precisar de um passo por direção.
local MAX_PULL_STEPS = 6

type State = BuildState.BuildState
type Piece = BuildState.Piece

local function isWheel(piece: Piece): boolean
	return piece.Entry.Behavior == "Wheel"
end

-- Distância entre duas peças e a direção de a para b. nil se com certeza passa de reach.
local function distance(a: Piece, b: Piece, reach: number): (number?, Vector3)
	local far = (a.CFrame.Position - b.CFrame.Position).Magnitude
	if far - a.Entry.Size.Magnitude / 2 - b.Entry.Size.Magnitude / 2 > reach then
		return nil, Vector3.zero
	end
	local gap, axis = BuildGeometry.separation(a.CFrame, a.Entry.Size, b.CFrame, b.Entry.Size)
	return if gap <= reach then gap else nil, axis
end

local function wheelsWithAxle(state: State): { [string]: boolean }
	local found = {}
	for _, connection in state.connections do
		if connection.Kind == "Axle" then
			for _, id in { connection.A, connection.B } do
				if isWheel(state.pieces[id]) then
					found[id] = true
				end
			end
		end
	end
	return found
end

-- Ordem fixa, para o mesmo pedido dar sempre o mesmo resultado.
local function sortedIds(state: State): { string }
	local ids = {}
	for id in state.pieces do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return BuildState.placedOrder(a) < BuildState.placedOrder(b)
	end)
	return ids
end

-- Conecta as peças de ids a tudo em que encostam. Devolve quantas conexões fez.
function AutoJoin.joinTouching(state: State, ids: { string }): number
	local all = sortedIds(state)
	local wanted: { [string]: boolean } = {}
	for _, id in ids do
		wanted[id] = true
	end

	-- Conjuntos de peças já ligadas entre si.
	local parent: { [string]: string } = {}
	local function root(id: string): string
		while parent[id] do
			id = parent[id]
		end
		return id
	end
	local function merge(a: string, b: string)
		local rootA, rootB = root(a), root(b)
		if rootA ~= rootB then
			parent[rootA] = rootB
		end
	end
	for _, connection in state.connections do
		merge(connection.A, connection.B)
	end

	local made = 0
	local function connect(a: string, b: string)
		if state:connect(a, b) then
			made += 1
			merge(a, b)
		end
	end

	local welds: { { string } } = {}
	local supports: { [string]: { { Id: string, Gap: number } } } = {}
	for index, a in all do
		for other = index + 1, #all do
			local b = all[other]
			if not wanted[a] and not wanted[b] then
				continue
			end
			local pieceA, pieceB = state.pieces[a], state.pieces[b]
			local wheelA, wheelB = isWheel(pieceA), isWheel(pieceB)
			local gap = if wheelA and wheelB then nil else (distance(pieceA, pieceB, BuildConfig.ConnectionTolerance))
			if not gap then
				continue
			elseif wheelA or wheelB then
				local wheel = if wheelA then a else b
				supports[wheel] = supports[wheel] or {}
				table.insert(supports[wheel], { Id = if wheelA then b else a, Gap = gap })
			else
				table.insert(welds, { a, b })
			end
		end
	end

	-- Primeiro as conexões indispensáveis; as de reforço só usam o que sobrar do limite.
	for _, pair in welds do
		if root(pair[1]) ~= root(pair[2]) then
			connect(pair[1], pair[2])
		end
	end
	local hasAxle = wheelsWithAxle(state)
	local driver = state:driver()
	for _, wheel in all do
		local best: string? = nil
		local bestScore = -math.huge
		for _, support in supports[wheel] or {} do
			-- De preferência, uma peça já ligada ao banco; entre elas, a mais encostada.
			local score = (if driver and root(support.Id) == root(driver) then 1000 else 0) - support.Gap
			if score > bestScore then
				best, bestScore = support.Id, score
			end
		end
		if best and not hasAxle[wheel] then
			connect(wheel, best)
		end
	end
	for _, pair in welds do
		connect(pair[1], pair[2])
	end
	return made
end

-- Encosta o bloco solto em target. Falso se não couber na vaga.
local function pull(state: State, block: { string }, from: string, target: string): boolean
	for _ = 1, MAX_PULL_STEPS do
		local a, b = state.pieces[target], state.pieces[from]
		local gap, axis = BuildGeometry.separation(a.CFrame, a.Entry.Size, b.CFrame, b.Entry.Size)
		if gap <= BuildConfig.ConnectionTolerance / 2 then
			return true
		elseif not state:movePieces(block, CFrame.new(-axis * gap)) then
			return false
		end
	end
	return false
end

-- Puxa para junto de core as peças de ids que estão perto. Devolve quantas conexões fez e quantas
-- peças moveu.
local function gather(state: State, core: string, ids: { string }): (number, number)
	local joined, moved = 0, 0
	local failed: { [string]: boolean } = {}
	while true do
		local main = ConnectionGraph.linkedTo(core, state.connections)
		local hasAxle = wheelsWithAxle(state)
		local bestFrom: string?, bestTo: string? = nil, nil
		local nearest = math.huge
		for _, id in ids do
			if main[id] or failed[id] or hasAxle[id] then
				continue
			end
			for targetId in main do
				local target, piece = state.pieces[targetId], state.pieces[id]
				if isWheel(target) then
					continue
				end
				local gap = distance(target, piece, BuildConfig.UnifyReach)
				if gap and gap < nearest then
					bestFrom, bestTo, nearest = id, targetId, gap
				end
			end
		end
		local from, to = bestFrom, bestTo
		if not from or not to then
			return joined, moved
		end
		local block = {}
		for id in ConnectionGraph.linkedTo(from, state.connections) do
			table.insert(block, id)
		end
		local before = state:snapshot()
		local made = if pull(state, block, from, to) then AutoJoin.joinTouching(state, block) else 0
		if ConnectionGraph.linkedTo(core, state.connections)[from] then
			joined += made
			moved += #block
		else
			state:restore(before)
			failed[from] = true
		end
	end
end

export type Result = { Joined: number, Moved: number, Loose: number }

-- Une o que dá ao veículo do banco do motorista. Sem banco, só conecta o que já se encosta.
function AutoJoin.unify(state: State): Result
	local all = sortedIds(state)
	local joined, moved = AutoJoin.joinTouching(state, all), 0
	local driver = state:driver()
	if driver then
		local made
		made, moved = gather(state, driver, all)
		joined += made
	end
	return { Joined = joined, Moved = moved, Loose = state:status().Loose }
end

-- Prende as peças escolhidas umas às outras e as agrupa. Se alguma ficar de fora, nada muda.
function AutoJoin.unite(state: State, ids: { string }): (boolean, string?)
	for _, id in ids do
		if not state.pieces[id] then
			return false, "UnknownPiece"
		end
	end
	local before = state:snapshot()
	AutoJoin.joinTouching(state, ids)
	-- O que já está no veículo fica parado, e o resto vai até ele. Roda não segura outra peça.
	local linked = state:status().Linked
	local core, best = ids[1], -1
	for _, id in ids do
		local score = (if linked[id] then 2 else 0) + (if isWheel(state.pieces[id]) then 0 else 1)
		if score > best then
			core, best = id, score
		end
	end
	gather(state, core, ids)
	local together = ConnectionGraph.linkedTo(core, state.connections)
	for _, id in ids do
		if not together[id] then
			local isFull = state.connectionCount >= state.limits.MaxConnections
			state:restore(before)
			return false, if isFull then "ConnectionLimit" else "TooFar"
		end
	end
	local group, reason = state:groupPieces(ids)
	if not group then
		state:restore(before)
	end
	return group ~= nil, reason
end

return AutoJoin
