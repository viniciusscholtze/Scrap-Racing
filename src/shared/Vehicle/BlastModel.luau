-- O que uma explosão faz: dano, no servidor, e empurrão, no aparelho de quem simula o veículo. Módulo puro.
local BuildGeometry = require(script.Parent.Parent.Build.BuildGeometry)
local PartCatalog = require(script.Parent.Parent.Config.PartCatalog)
local VehicleConfig = require(script.Parent.Parent.Config.VehicleConfig)

export type Body = { CFrame: CFrame, Size: Vector3 }

local BlastModel = {}

-- 1 no centro, 0 fora do alcance. Mede até a face da peça mais próxima, não até o meio dela.
local function closeness(center: Vector3, body: Body, reach: number): number
	local offset = body.CFrame.Position - center
	if offset.Magnitude < 1e-3 then
		return 1
	end
	local half = BuildGeometry.extentAlong(body.CFrame, body.Size, offset.Unit)
	return math.clamp(1 - math.max(0, offset.Magnitude - half) / reach, 0, 1)
end

function BlastModel.damage(center: Vector3, body: Body, blast: PartCatalog.Blast): number
	return blast.Power * closeness(center, body, blast.Radius)
end

-- Velocidade que a peça ganha: para longe do centro e para cima.
function BlastModel.push(center: Vector3, body: Body, blast: PartCatalog.Blast): Vector3
	local config = VehicleConfig.Blast
	local near = closeness(center, body, blast.Radius * config.PushReach)
	if near <= 0 then
		return Vector3.zero
	end
	local offset = body.CFrame.Position - center
	local away = if offset.Magnitude < 1e-3 then Vector3.yAxis else offset.Unit
	local direction = away + Vector3.new(0, config.Lift, 0)
	if direction.Magnitude < 1e-3 then
		direction = Vector3.yAxis
	end
	return direction.Unit * blast.Power * config.PushPerPower * near
end

return BlastModel
