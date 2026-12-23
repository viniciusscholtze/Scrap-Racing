-- Envia pedidos ao servidor. Sempre devolve (ok, resultado ou código do erro), nunca lança erro.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientNet = {}

function ClientNet.request(name: string, ...: any): (boolean, any)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild(name) :: RemoteFunction
	local arguments = table.pack(...)
	local sent, ok, result = pcall(function(): (boolean, any)
		return remote:InvokeServer(table.unpack(arguments, 1, arguments.n))
	end)
	if not sent then
		warn(`[ClientNet] {name}: {ok}`)
		return false, "Internal"
	end
	return ok, result
end

return ClientNet
