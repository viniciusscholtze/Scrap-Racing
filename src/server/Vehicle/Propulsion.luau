--[[
	Decide a força de cada hélice e propulsor. Módulo puro. Regras provisórias:
	  - Hélice usa a força dos motores, dividida igualmente entre as hélices, até o máximo de cada uma.
	  - Propulsor não precisa de motor. Não dá ré nem vira.
	  - Toda hélice vira com o volante. A que está na frente do veículo vira ao contrário da de trás.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local BuildState = require(script.Parent.Parent.Build.BuildState)

export type Output = {
	Thrust: number,
	Medium: PartCatalog.Medium,
	Reverses: boolean,
	SteerSign: number, -- 1 atrás do centro de massa, -1 na frente, 0 não vira
}

local Propulsion = {}

function Propulsion.compute(
	pieces: { [string]: BuildState.Piece },
	linked: { [string]: boolean },
	health: { [string]: number }
): { [string]: Output }
	local available, propellers, mass, moment = 0, 0, 0, 0
	for id in linked do
		local entry = pieces[id].Entry
		mass += entry.Mass
		moment += entry.Mass * pieces[id].CFrame.Z
		if entry.Motor then
			available += entry.Motor.Thrust * health[id]
		elseif entry.Thrust and not entry.Thrust.IsRocket then
			propellers += 1
		end
	end
	local outputs: { [string]: Output } = {}
	for id, piece in pieces do
		local thrust = piece.Entry.Thrust
		if not thrust then
			continue
		end
		local isPropeller = not thrust.IsRocket
		local force = 0
		if linked[id] and isPropeller then
			force = math.min(thrust.Force, available / propellers) * health[id]
		elseif linked[id] then
			force = thrust.Force * health[id]
		end
		outputs[id] = {
			Thrust = force,
			Medium = thrust.Medium,
			Reverses = isPropeller,
			SteerSign = if isPropeller and mass > 0 then math.sign(piece.CFrame.Z - moment / mass) else 0,
		}
	end
	return outputs
end

return Propulsion
