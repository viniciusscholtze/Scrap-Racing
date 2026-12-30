-- O fogo e a fumaça de uma peça em chamas. size é o tamanho da peça; speed, a velocidade do tempo.
local PieceFire = {}

function PieceFire.light(part: BasePart, size: number, speed: number)
	if part:FindFirstChildOfClass("Fire") then
		return
	end
	local fire = Instance.new("Fire")
	fire.Size = math.clamp(size * 1.8, 5, 18)
	fire.Heat = 14
	fire.TimeScale = speed
	fire.Parent = part
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(32, 30, 28)
	smoke.Opacity = 0.4
	smoke.RiseVelocity = 10
	smoke.Size = 2.5
	smoke.TimeScale = speed
	smoke.Parent = part
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 130, 30)
	glow.Range = 18
	glow.Brightness = 3
	glow.Parent = part
end

function PieceFire.putOut(part: BasePart)
	for _, item in part:GetChildren() do
		if item:IsA("Fire") or item:IsA("Smoke") or item:IsA("PointLight") then
			item:Destroy()
		end
	end
end

return PieceFire
