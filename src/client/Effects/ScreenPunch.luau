--[[
	O soco da explosão na tela: o campo de visão abre de repente e volta, e a tela clareia um instante.
	O clarão é fraco e não se repete em seguida, para uma reação em cadeia não piscar.
]]
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local MAX_KICK = 16 -- graus
local FADE_PER_SECOND = 3.5
local FLASH = 0.22
local FLASH_SECONDS = 0.35
local FLASH_PAUSE = 1.5 -- segundos, no mínimo, entre dois clarões

local ScreenPunch = {}

local kick = 0
local normalView: number? = nil -- o campo de visão de antes do soco
local flash: ColorCorrectionEffect
local lastFlash = -math.huge

-- power vai de 0 a 1.
function ScreenPunch.hit(power: number)
	kick = math.max(kick, power)
	if power > 0.4 and os.clock() - lastFlash > FLASH_PAUSE then
		lastFlash = os.clock()
		flash.Brightness = FLASH * power
		TweenService:Create(flash, TweenInfo.new(FLASH_SECONDS), { Brightness = 0 }):Play()
	end
end

function ScreenPunch.start()
	flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "BlastFlash"
	flash.Parent = Lighting
	RunService.RenderStepped:Connect(function(dt)
		if kick <= 0 then
			return
		end
		local camera = workspace.CurrentCamera :: Camera
		local view = normalView or camera.FieldOfView
		normalView = view
		kick = math.max(0, kick - FADE_PER_SECOND * kick * dt - 0.05 * dt)
		if kick < 0.01 then
			kick, normalView = 0, nil
			camera.FieldOfView = view
		else
			camera.FieldOfView = view + MAX_KICK * kick
		end
	end)
end

return ScreenPunch
