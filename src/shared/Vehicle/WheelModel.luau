-- Aderência de uma roda conforme o chão e o peso que ela carrega. Módulo puro.
local PartCatalog = require(script.Parent.Parent.Config.PartCatalog)
local VehicleConfig = require(script.Parent.Parent.Config.VehicleConfig)

export type Surface = "Hard" | "Dirt" | "Sand"

local M = Enum.Material
local SURFACES: { [Enum.Material]: Surface } = {
	[M.Ground] = "Dirt",
	[M.Grass] = "Dirt",
	[M.LeafyGrass] = "Dirt",
	[M.Mud] = "Dirt",
	[M.Sand] = "Sand",
	[M.Snow] = "Sand",
}

local WheelModel = {}

function WheelModel.surface(material: Enum.Material): Surface
	return SURFACES[material] or "Hard"
end

-- 1 se a roda aguenta o peso; menos conforme passa do que ela suporta.
function WheelModel.loadGrip(load: number, maxLoad: number): number
	return if load <= maxLoad then 1 else maxLoad / load
end

-- grip junta o dano e o peso, e é calculado no servidor.
function WheelModel.friction(entry: PartCatalog.Entry, surface: Surface, grip: number): number
	local tread = if entry.Wheel then VehicleConfig.WheelGrip[entry.Wheel.Tread][surface] else 1
	return math.clamp(entry.Friction * tread * grip, 0, 2)
end

return WheelModel
