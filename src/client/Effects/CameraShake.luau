--[[
	Treme a tela perto de batidas e explosões. Mexe só no deslocamento do personagem em relação à câmera,
	para não brigar com a câmera padrão do Roblox. Vale o quadrado da força: pancada leve quase não treme.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FADE_PER_SECOND = 1.3
local MAX_OFFSET = 2.6
local FREQUENCY = 22

local CameraShake = {}

local strength = 0
local wasShaking = false

function CameraShake.add(amount: number)
	strength = math.clamp(strength + amount, 0, 1)
end

-- Quanto somar à câmera agora. O replay usa isto direto.
function CameraShake.offset(): Vector3
	local size = strength * strength * MAX_OFFSET
	local time = os.clock() * FREQUENCY
	return Vector3.new(math.noise(time, 1), math.noise(time, 2), math.noise(time, 3)) * 2 * size
end

function CameraShake.start()
	RunService.RenderStepped:Connect(function(dt)
		strength = math.max(0, strength - FADE_PER_SECOND * dt)
		local character = Players.LocalPlayer.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if humanoid and (strength > 0 or wasShaking) then
			humanoid.CameraOffset = CameraShake.offset()
			wasShaking = strength > 0
		end
	end)
end

return CameraShake
