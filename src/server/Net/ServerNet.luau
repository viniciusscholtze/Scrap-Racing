--[[
	Única porta de entrada dos pedidos do cliente. Confere frequência e formato antes de chamar
	o serviço, e impede que um erro no serviço chegue ao jogador.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetDefinitions = require(ReplicatedStorage.Shared.Net.NetDefinitions)
local RateLimiter = require(ReplicatedStorage.Shared.Util.RateLimiter)

export type Handler = (player: Player, ...any) -> (boolean, any)

local ServerNet = {}

local handlers: { [string]: Handler } = {}
local limiters: { [Player]: { [string]: RateLimiter.RateLimiter } } = {}

local function isAllowed(player: Player, name: string): boolean
	local playerLimiters = limiters[player]
	if not playerLimiters then
		if player.Parent ~= Players then
			return false
		end
		playerLimiters = {}
		limiters[player] = playerLimiters
	end
	local limiter = playerLimiters[name]
	if not limiter then
		local definition = NetDefinitions[name]
		limiter = RateLimiter.new(definition.Rate, definition.Burst, os.clock())
		playerLimiters[name] = limiter
	end
	return limiter:allow(os.clock())
end

local function dispatch(player: Player, name: string, ...: any): (boolean, any)
	if not isAllowed(player, name) then
		return false, "RateLimited"
	end
	local checks = NetDefinitions[name].Args
	if select("#", ...) > #checks then
		return false, "BadRequest"
	end
	for index, check in checks do
		if not check((select(index, ...))) then
			return false, "BadRequest"
		end
	end
	local ran, ok, result = pcall(handlers[name], player, ...)
	if not ran then
		warn(`[ServerNet] {name} falhou para {player.UserId}: {ok}`)
		return false, "Internal"
	end
	return ok, result
end

function ServerNet.handle(name: string, handler: Handler)
	assert(NetDefinitions[name], `pedido não declarado em NetDefinitions: {name}`)
	assert(not handlers[name], `pedido com dois tratadores: {name}`)
	handlers[name] = handler
end

-- Cria os RemoteFunctions. Chamado por último, quando todos os serviços já registraram os seus.
function ServerNet.start()
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for name in NetDefinitions do
		assert(handlers[name], `pedido sem tratador: {name}`)
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.OnServerInvoke = function(player: Player, ...: any)
			return dispatch(player, name, ...)
		end
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
	Players.PlayerRemoving:Connect(function(player)
		limiters[player] = nil
	end)
end

return ServerNet
