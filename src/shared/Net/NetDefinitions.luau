--[[
	Contrato de rede: todo pedido que o cliente pode fazer ao servidor está nesta lista.
	Args confere só o formato. As regras do jogo são conferidas pelo serviço que atende o pedido.
	Rate = pedidos por segundo; Burst = quantos podem vir de uma vez.
	Todo pedido responde (ok: boolean, código do erro ou resultado).
]]
local BuildConfig = require(script.Parent.Parent.Config.BuildConfig)

export type Check = (value: any) -> boolean
export type Definition = { Args: { Check }, Rate: number, Burst: number }

local MAX_COORDINATE = 10000

local function id(value: any): boolean
	return type(value) == "string" and #value > 0 and #value <= 40
end

local function optionalId(value: any): boolean
	return value == nil or id(value)
end

local function optionalBoolean(value: any): boolean
	return value == nil or type(value) == "boolean"
end

local function optionalPlace(value: any): boolean
	return value == nil or value == "Land" or value == "Water" or value == "Hill" or value == "Scrapyard"
end

local function optionalMode(value: any): boolean
	return value == nil or value == "Motorized" or value == "ScrapCart"
end

-- Lista de 1 até o limite de peças, sem buracos nem chaves estranhas.
local function idList(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	local count = #value
	if count < 1 or count > BuildConfig.Limits.MaxPieces then
		return false
	end
	local seen = 0
	for key, item in value do
		seen += 1
		if type(key) ~= "number" or not id(item) then
			return false
		end
	end
	return seen == count
end

local function optionalIdList(value: any): boolean
	return value == nil or idList(value)
end

-- Recusa NaN, infinito e posições absurdas.
local function finiteCFrame(value: any): boolean
	if typeof(value) ~= "CFrame" then
		return false
	end
	for _, component in { (value :: CFrame):GetComponents() } do
		if component ~= component or math.abs(component) > MAX_COORDINATE then
			return false
		end
	end
	return true
end

local NetDefinitions: { [string]: Definition } = {
	-- Nos três pedidos abaixo, o booleano opcional diz se as peças grudam em tudo que encostam.
	-- catalogId, posição relativa à vaga, grudar?, peça apontada (opcional)
	PlacePiece = { Args = { id, finiteCFrame, optionalBoolean, optionalId }, Rate = 10, Burst = 15 },
	-- pieceIds, para onde vai a primeira peça da lista (as outras acompanham), grudar?
	MovePieces = { Args = { idList, finiteCFrame, optionalBoolean }, Rate = 10, Burst = 15 },
	-- pieceIds, onde fica a cópia da primeira, grudar?
	DuplicatePieces = { Args = { idList, finiteCFrame, optionalBoolean }, Rate = 10, Burst = 15 },
	RemovePieces = { Args = { idList }, Rate = 10, Burst = 15 },
	Undo = { Args = {}, Rate = 10, Burst = 15 },
	Redo = { Args = {}, Rate = 10, Burst = 15 },
	-- Sem lista, une tudo ao banco. Com lista, une e agrupa só essas peças.
	UnifyPieces = { Args = { optionalIdList }, Rate = 2, Burst = 4 },
	SeparatePieces = { Args = { idList }, Rate = 10, Burst = 15 },
	-- Onde testar: na rampa (padrão), no lago, na descida ou no ferro-velho.
	StartTest = { Args = { optionalPlace }, Rate = 1, Burst = 3 },
	StopTest = { Args = {}, Rate = 1, Burst = 3 },
	-- Estoura a dinamite do próprio veículo.
	Detonate = { Args = {}, Rate = 2, Burst = 3 },
	-- Carros salvos. Salvar guarda a construção que está no servidor; por isso não leva nada.
	ListCars = { Args = {}, Rate = 1, Burst = 3 },
	SaveCar = { Args = {}, Rate = 1, Burst = 3 },
	LoadCar = { Args = { id }, Rate = 1, Burst = 3 },
	DeleteCar = { Args = { id }, Rate = 1, Burst = 3 },
	-- Partida: entrar na fila de um modo (o padrão é com motor); sair da fila, da construção ou da corrida; e, só no Studio, pular a espera.
	JoinMatch = { Args = { optionalMode }, Rate = 1, Burst = 3 },
	LeaveMatch = { Args = {}, Rate = 1, Burst = 3 },
	SkipPhase = { Args = {}, Rate = 1, Burst = 3 },
}

return NetDefinitions
