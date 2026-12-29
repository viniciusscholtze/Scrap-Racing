--[[
	Avisa os jogadores do que acabou de acontecer, para cada aparelho mostrar: explosões, batidas e
	pilotos ejetados. Só vai do servidor para o cliente; nada do que o cliente faz com isto volta.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EffectTypes = require(ReplicatedStorage.Shared.Net.EffectTypes)

local EffectNet = {}

local remote: RemoteEvent? = nil

function EffectNet.start()
	local created = Instance.new("RemoteEvent")
	created.Name = EffectTypes.RemoteName
	created.Parent = ReplicatedStorage
	remote = created
end

local function send(kind: string, data: any)
	if remote then
		remote:FireAllClients(kind, data)
	end
end

function EffectNet.explosion(data: EffectTypes.Explosion)
	send("Explosion", data)
end

function EffectNet.crash(data: EffectTypes.Crash)
	send("Crash", data)
end

function EffectNet.eject(data: EffectTypes.Eject)
	send("Eject", data)
end

function EffectNet.slam(data: EffectTypes.Slam)
	send("Slam", data)
end

return EffectNet
