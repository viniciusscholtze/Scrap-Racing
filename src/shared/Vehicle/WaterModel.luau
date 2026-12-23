--[[
	Força da água em um ponto de uma peça. Módulo puro.
	Float é quanto peso a peça sustenta quando está toda submersa. Cada peça é medida nos quatro
	cantos, e é isso que endireita um barco largo e deixa virar um barco estreito e alto.
]]
local VehicleConfig = require(script.Parent.Parent.Config.VehicleConfig)

export type Sample = {
	Point: Vector3,
	Velocity: Vector3,
	Surface: number, -- altura da superfície da água
	HalfHeight: number, -- metade da altura que a peça ocupa
	Float: number,
	Mass: number,
	Forward: Vector3, -- frente do veículo
	Gravity: number,
}

local WaterModel = {}

WaterModel.Corners = { Vector3.new(-0.5, 0, -0.5), Vector3.new(0.5, 0, -0.5), Vector3.new(-0.5, 0, 0.5), Vector3.new(0.5, 0, 0.5) }

-- 0: fora da água. 1: toda submersa.
function WaterModel.submersion(y: number, halfHeight: number, surface: number): number
	return math.clamp((surface - (y - halfHeight)) / (2 * halfHeight), 0, 1)
end

function WaterModel.force(sample: Sample): Vector3
	local wet = WaterModel.submersion(sample.Point.Y, sample.HalfHeight, sample.Surface)
	if wet == 0 then
		return Vector3.new(0, 0, 0)
	end
	local water = VehicleConfig.Water
	local up = Vector3.new(0, 1, 0)
	local lift = up * sample.Gravity * sample.Float
	-- O casco corre para a frente com facilidade e resiste a escorregar de lado.
	local flat = Vector3.new(sample.Forward.X, 0, sample.Forward.Z)
	local forward = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local velocity = sample.Velocity
	local ahead = forward * velocity:Dot(forward)
	local vertical = up * velocity.Y
	local sideways = velocity - ahead - vertical
	local drag = ahead * water.ForwardDrag + sideways * water.SideDrag + vertical * water.VerticalDrag
	return (lift - drag * math.max(sample.Float, sample.Mass)) * wet
end

return WaterModel
