-- Calcula onde ficam as peças da mão a partir do ponto apontado. Módulo puro, no espaço da vaga.
local BuildGeometry = require(script.Parent.BuildGeometry)

-- Uma peça da mão, em relação ao pivô.
export type Box = { Offset: CFrame, Size: Vector3 }
export type Request = {
	Boxes: { Box },
	-- Rodas novas viram o eixo para a lateral em que foram encostadas.
	AlignAxle: boolean,
	HitPosition: Vector3,
	HitNormal: Vector3,
	Rotation: CFrame,
	Lift: number,
	-- Passo da grade; nil deixa a posição totalmente livre.
	Grid: number?,
	-- Altura em que a base de uma roda nova deve ficar, se ainda encostar em TargetRange.
	WheelBottom: number?,
	-- De que altura até que altura vai a peça apontada.
	TargetRange: { Min: number, Max: number }?,
}

local Placement = {}

-- Rotação que aponta o eixo X para a normal, com o Y o mais para cima possível.
local function axleRotation(normal: Vector3): CFrame
	local back = normal:Cross(Vector3.new(0, 1, 0)).Unit
	return CFrame.fromMatrix(Vector3.zero, normal, back:Cross(normal), back)
end

local function snapToGrid(position: Vector3, normal: Vector3, grid: number): Vector3
	-- No eixo da superfície a peça precisa encostar, então ele fica fora da grade.
	local function snap(value: number, normalComponent: number): number
		if math.abs(normalComponent) > 0.5 then
			return value
		end
		return math.round(value / grid) * grid
	end
	return Vector3.new(snap(position.X, normal.X), snap(position.Y, normal.Y), snap(position.Z, normal.Z))
end

-- Quanto o conjunto se estende do pivô para dentro da superfície apontada.
local function reachInto(boxes: { Box }, rotation: CFrame, normal: Vector3): number
	local reach = -math.huge
	for _, box in boxes do
		local cframe = rotation * box.Offset
		local extent = BuildGeometry.extentAlong(cframe, box.Size, normal)
		reach = math.max(reach, extent - cframe.Position:Dot(normal))
	end
	return reach
end

-- Devolve a posição do pivô.
function Placement.compute(request: Request): CFrame
	local normal = request.HitNormal.Unit
	local rotation = request.Rotation
	local isMounting = request.AlignAxle and math.abs(normal.Y) < 0.7
	if isMounting then
		rotation = rotation * axleRotation(normal)
	end

	local position = request.HitPosition
	if request.Grid then
		position = snapToGrid(position, normal, request.Grid)
	end
	position += normal * reachInto(request.Boxes, rotation, normal)
	local up = Vector3.new(0, 1, 0)
	local toBottom = reachInto(request.Boxes, rotation, up)
	local bottom, range = request.WheelBottom, request.TargetRange
	if isMounting and bottom and range and bottom < range.Max and bottom + 2 * toBottom > range.Min then
		position = Vector3.new(position.X, bottom + toBottom, position.Z)
	end
	position += up * request.Lift
	-- Nada atravessa o chão. A roda montada pode: o servidor levanta o veículo para ela caber.
	if not isMounting then
		position = Vector3.new(position.X, math.max(position.Y, toBottom), position.Z)
	end
	return CFrame.new(position) * rotation
end

return Placement
