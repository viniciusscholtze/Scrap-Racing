--[[
	Converte uma construção em dados simples, que podem ser guardados, e de volta. Módulo puro.
	Ao carregar, tudo passa de novo pelas regras do BuildState: uma peça que saiu do catálogo, ou
	que não cabe mais nos limites, fica de fora, e o resto é montado.
]]
local AutoJoin = require(script.Parent.AutoJoin)
local BuildState = require(script.Parent.BuildState)

-- At: os 12 números da posição, relativa à vaga. Group: peças com o mesmo número são selecionadas juntas.
export type SavedPiece = { Catalog: string, At: { number }, Group: number? }
-- Links: pares de posições na lista Pieces. Sem Links, as peças que se encostam são unidas.
export type Project = { Pieces: { SavedPiece }, Links: { { number } }? }

local BuildProject = {}

local PRECISION = 1e5
local MAX_LIST = 1000

function BuildProject.encode(state: BuildState.BuildState): Project
	local ids = {}
	for id in state.pieces do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return BuildState.placedOrder(a) < BuildState.placedOrder(b)
	end)
	local pieces: { SavedPiece } = {}
	local indexOf: { [string]: number } = {}
	local groups: { [string]: number } = {}
	local groupCount = 0
	for index, id in ids do
		local piece = state.pieces[id]
		local at = { piece.CFrame:GetComponents() }
		for position, component in at do
			at[position] = math.round(component * PRECISION) / PRECISION
		end
		if piece.Group and not groups[piece.Group] then
			groupCount += 1
			groups[piece.Group] = groupCount
		end
		pieces[index] = { Catalog = piece.Entry.Id, At = at, Group = if piece.Group then groups[piece.Group] else nil }
		indexOf[id] = index
	end
	local links = {}
	for _, connection in state.connections do
		table.insert(links, { indexOf[connection.A], indexOf[connection.B] })
	end
	return { Pieces = pieces, Links = links }
end

local function isList(value: any): boolean
	return type(value) == "table" and #value <= MAX_LIST
end

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Confere o formato do que veio do armazenamento.
function BuildProject.isValid(value: any): boolean
	if type(value) ~= "table" or not isList(value.Pieces) or #value.Pieces == 0 then
		return false
	elseif value.Links ~= nil and not isList(value.Links) then
		return false
	end
	for _, piece in value.Pieces do
		if type(piece) ~= "table" or type(piece.Catalog) ~= "string" or type(piece.At) ~= "table" or #piece.At ~= 12 then
			return false
		elseif piece.Group ~= nil and not isFinite(piece.Group) then
			return false
		end
		for _, component in piece.At do
			if not isFinite(component) then
				return false
			end
		end
	end
	for _, link in value.Links or {} do
		if type(link) ~= "table" or not isFinite(link[1]) or not isFinite(link[2]) then
			return false
		end
	end
	return true
end

function BuildProject.cframe(piece: SavedPiece): CFrame
	return (CFrame.new :: any)(table.unpack(piece.At)):Orthonormalize()
end

-- Troca a construção inteira pela guardada. Devolve quantas peças ficaram de fora, ou nil se nenhuma
-- pôde ser montada; nesse caso, nada muda.
function BuildProject.apply(state: BuildState.BuildState, project: Project): (number?, string?)
	local before = state:snapshot()
	local old = {}
	for id in state.pieces do
		table.insert(old, id)
	end
	state:removePieces(old)

	local missing = 0
	local ids: { [number]: string } = {}
	local created: { string } = {}
	local groups: { [number]: { string } } = {}
	for index, saved in project.Pieces do
		local piece = state:addPiece(saved.Catalog, BuildProject.cframe(saved))
		if not piece then
			missing += 1
			continue
		end
		ids[index] = piece.Id
		table.insert(created, piece.Id)
		if saved.Group then
			groups[saved.Group] = groups[saved.Group] or {}
			table.insert(groups[saved.Group], piece.Id)
		end
	end
	if #created == 0 then
		state:restore(before)
		return nil, "BrokenSave"
	end
	if project.Links then
		for _, link in project.Links do
			local a, b = ids[link[1]], ids[link[2]]
			if a and b then
				state:connect(a, b)
			end
		end
	else
		AutoJoin.joinTouching(state, created)
	end
	for _, members in groups do
		if #members > 1 then
			state:groupPieces(members)
		end
	end
	return missing, nil
end

return BuildProject
