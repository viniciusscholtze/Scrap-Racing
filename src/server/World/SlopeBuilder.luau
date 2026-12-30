--[[
	Monta uma descida de verdade: começa muito inclinada e vai ficando plana aos poucos, até o campo. É a
	mesma para o morro ao lado da oficina e para o ferro-velho sem motor; só mudam o lugar e a aparência.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local WorldParts = require(script.Parent.WorldParts)

export type Look = { Name: string, Color: Color3, Material: Enum.Material, RockColor: Color3, RockMaterial: Enum.Material }

local SEAM_OVERLAP = 12

local SlopeBuilder = {}

local block = WorldParts.block

-- Um trecho de ladeira; surface fica na borda de cima, com -Z apontando para baixo. Em uma curva que vai
-- ficando plana, as pontas esticadas ficam enterradas no trecho vizinho. Sem isso, as rodas tropeçam
-- na quina de cada emenda quando passam muito rápido.
function SlopeBuilder.piece(name: string, width: number, length: number, surface: CFrame, isFirst: boolean, color: Color3, material: Enum.Material, parent: Instance)
	local back = if isFirst then 0 else SEAM_OVERLAP
	local size = Vector3.new(width, 2, length + back + SEAM_OVERLAP)
	block(name, size, surface * CFrame.new(0, -1, back - size.Z / 2), color, material, parent)
end

-- base fica embaixo da borda de cima, na altura zero, com -Z para onde se desce. Devolve o topo da descida.
function SlopeBuilder.build(base: CFrame, width: number, look: Look, parent: Instance): CFrame
	local hill = BuildConfig.TestHill
	local fieldY = BuildConfig.Field.Y
	-- Primeiro a curva, para saber quanto ela desce; a parte reta desce o que falta.
	local step = math.rad(hill.Angle) / hill.CurveSteps
	local curve = {}
	local curveDrop = 0
	for index = 1, hill.CurveSteps - 1 do
		local progress = index / hill.CurveSteps
		local radius = hill.CurveFirstRadius + (hill.CurveLastRadius - hill.CurveFirstRadius) * progress
		curve[index] = { Angle = math.rad(hill.Angle) * (1 - progress), Length = radius * step }
		curveDrop += curve[index].Length * math.sin(curve[index].Angle)
	end
	local straight = (hill.TopY - fieldY - curveDrop) / math.sin(math.rad(hill.Angle))
	assert(straight > hill.SpawnDistance * 2, `a parte reta da descida ficou com {straight}`)
	table.insert(curve, 1, { Angle = math.rad(hill.Angle), Length = straight })

	-- Daqui em diante, tudo é medido a partir de base.
	local point = Vector3.new(0, hill.TopY, 0)
	local travelled = 0
	local nextLine = 1
	local function line(offset: CFrame)
		local isMain = nextLine % 5 == 0
		local color = if isMain then Color3.fromRGB(255, 170, 40) else Color3.fromRGB(235, 235, 225)
		WorldParts.paint("Line", Vector3.new(width, 0.1, if isMain then 4 else 1.5), base * offset, color, parent)
		nextLine += 1
	end
	for index, part in curve do
		local surface = CFrame.new(point) * CFrame.Angles(-part.Angle, 0, 0)
		SlopeBuilder.piece(look.Name, width, part.Length, base * surface, index == 1, look.Color, look.Material, parent)
		while nextLine * hill.LineEvery < travelled + part.Length do
			line(surface * CFrame.new(0, 0, -(nextLine * hill.LineEvery - travelled)))
		end
		travelled += part.Length
		point = (surface * CFrame.new(0, 0, -part.Length)).Position
	end
	while nextLine <= hill.Lines do
		line(CFrame.new(0, fieldY, point.Z - (nextLine * hill.LineEvery - travelled)))
	end

	-- O corpo do morro: colunas embaixo da descida, sem encostar nela.
	local angle = math.rad(hill.Angle)
	local columns = 8
	local depth = straight * math.cos(angle) / columns
	for column = 0, columns do
		-- A primeira coluna é a plataforma do alto, atrás da largada.
		local height = hill.TopY - column * depth * math.tan(angle) - (if column == 0 then 0 else 3) - fieldY
		local size = if column == 0 then hill.PlatformDepth else depth
		local offset = CFrame.new(0, fieldY + height / 2, size / 2 - column * depth)
		block(`{look.Name}Rock`, Vector3.new(width, height, size), base * offset, look.RockColor, look.RockMaterial, parent)
	end
	return base * CFrame.new(0, hill.TopY, 0) * CFrame.Angles(-angle, 0, 0)
end

return SlopeBuilder
