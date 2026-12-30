-- Quanto os balões podem sustentar de um veículo. Módulo puro.
local VehicleConfig = require(script.Parent.Parent.Config.VehicleConfig)

local LiftModel = {}

-- Que fração da força dos balões vale, para eles não levantarem o veículo do chão.
function LiftModel.share(lift: number, mass: number): number
	return if lift > 0 then math.min(1, VehicleConfig.MaxLift * mass / lift) else 0
end

return LiftModel
