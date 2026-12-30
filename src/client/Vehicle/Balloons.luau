-- Puxa para cima os balões do próprio veículo, inclusive os que se soltaram. A força vem do servidor.
local Balloons = {}

function Balloons.apply(vehicle: Model, dt: number)
	for _, part in vehicle:GetChildren() do
		local lift = part:GetAttribute("Lift") :: number?
		if lift and part:IsA("BasePart") and not part.Anchored then
			part:ApplyImpulse(Vector3.new(0, lift * workspace.Gravity * dt, 0))
		end
	end
end

return Balloons
