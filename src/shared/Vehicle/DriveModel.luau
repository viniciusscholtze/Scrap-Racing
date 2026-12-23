--[[
	Transforma o que o jogador aperta em acelerador, freio e volante. Módulo puro.
	Só suaviza os comandos; não corrige a trajetória nem estabiliza (seção 4.1).
]]
local VehicleConfig = require(script.Parent.Parent.Config.VehicleConfig)

-- Forward e Turn vão de -1 a 1; Turn positivo é para a direita.
export type Input = { Forward: number, Turn: number, Brake: boolean }
-- Throttle negativo é ré.
export type Controls = { Throttle: number, Brake: number, Steer: number }

local DriveModel = {}

local function approach(value: number, target: number, step: number): number
	return if value < target then math.min(value + step, target) else math.max(value - step, target)
end

function DriveModel.neutral(): Controls
	return { Throttle = 0, Brake = 0, Steer = 0 }
end

function DriveModel.step(controls: Controls, input: Input, forwardSpeed: number, dt: number): Controls
	local drive = VehicleConfig.Drive
	-- Pedir o sentido contrário ao do movimento é frear.
	local isOpposing = (input.Forward < 0 and forwardSpeed > drive.ReverseBelow)
		or (input.Forward > 0 and forwardSpeed < -drive.ReverseBelow)
	local isBraking = input.Brake or isOpposing
	local throttle, brake = 0, 0
	if isBraking then
		brake = approach(controls.Brake, 1, drive.BrakePerSecond * dt)
	elseif input.Forward ~= 0 then
		throttle = approach(controls.Throttle, input.Forward, drive.ThrottlePerSecond * dt)
	end
	return {
		Throttle = throttle,
		Brake = brake,
		Steer = approach(controls.Steer, input.Turn, drive.SteerPerSecond * dt),
	}
end

-- O que as hélices fazem, de -1 a 1. Frear é empurrar contra o movimento.
function DriveModel.thrust(controls: Controls, forwardSpeed: number): number
	if controls.Brake > 0 then
		return -controls.Brake * math.clamp(forwardSpeed / VehicleConfig.Thrust.SoftBrakeSpeed, -1, 1)
	end
	return controls.Throttle
end

return DriveModel
