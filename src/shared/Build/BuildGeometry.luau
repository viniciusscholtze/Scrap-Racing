--[[
	Contas de geometria da construção. Módulo puro: só recebe e devolve números.
	Toda peça é tratada como uma caixa orientada, inclusive cilindros e bolas.
]]
local BuildGeometry = {}

-- Metade do espaço que a caixa ocupa ao longo de uma direção.
function BuildGeometry.extentAlong(cframe: CFrame, size: Vector3, direction: Vector3): number
	return math.abs(cframe.XVector:Dot(direction)) * size.X / 2
		+ math.abs(cframe.YVector:Dot(direction)) * size.Y / 2
		+ math.abs(cframe.ZVector:Dot(direction)) * size.Z / 2
end

function BuildGeometry.worldHalfExtents(cframe: CFrame, size: Vector3): Vector3
	return Vector3.new(
		BuildGeometry.extentAlong(cframe, size, Vector3.new(1, 0, 0)),
		BuildGeometry.extentAlong(cframe, size, Vector3.new(0, 1, 0)),
		BuildGeometry.extentAlong(cframe, size, Vector3.new(0, 0, 1))
	)
end

-- A origem da vaga fica no centro do chão, então Y vai de 0 até a altura.
function BuildGeometry.isInsidePlot(cframe: CFrame, size: Vector3, plotSize: Vector3, tolerance: number): boolean
	local half = BuildGeometry.worldHalfExtents(cframe, size)
	local position = cframe.Position
	return math.abs(position.X) + half.X <= plotSize.X / 2 + tolerance
		and math.abs(position.Z) + half.Z <= plotSize.Z / 2 + tolerance
		and position.Y - half.Y >= -tolerance
		and position.Y + half.Y <= plotSize.Y + tolerance
end

-- Folga entre duas caixas, pelo teorema do eixo separador, e a direção dela, de A para B.
-- Zero ou menos: elas se tocam ou se cruzam.
function BuildGeometry.separation(cframeA: CFrame, sizeA: Vector3, cframeB: CFrame, sizeB: Vector3): (number, Vector3)
	local axesA = { cframeA.XVector, cframeA.YVector, cframeA.ZVector }
	local axesB = { cframeB.XVector, cframeB.YVector, cframeB.ZVector }
	local offset = cframeB.Position - cframeA.Position
	local largest, direction = -math.huge, Vector3.zero

	local function try(axis: Vector3)
		local length = axis.Magnitude
		if length < 1e-3 then
			return -- arestas paralelas: os eixos das faces já cobrem este caso
		end
		local unit = axis / length
		local separation = math.abs(offset:Dot(unit))
			- BuildGeometry.extentAlong(cframeA, sizeA, unit)
			- BuildGeometry.extentAlong(cframeB, sizeB, unit)
		if separation > largest then
			largest = separation
			direction = if offset:Dot(unit) < 0 then -unit else unit
		end
	end

	for _, axis in axesA do
		try(axis)
	end
	for _, axis in axesB do
		try(axis)
	end
	for _, axisA in axesA do
		for _, axisB in axesB do
			try(axisA:Cross(axisB))
		end
	end
	return largest, direction
end

function BuildGeometry.gap(cframeA: CFrame, sizeA: Vector3, cframeB: CFrame, sizeB: Vector3): number
	return (BuildGeometry.separation(cframeA, sizeA, cframeB, sizeB))
end

local function closestPoint(cframe: CFrame, size: Vector3, point: Vector3): Vector3
	local localPoint = cframe:PointToObjectSpace(point)
	local half = size / 2
	local inside = Vector3.new(
		math.clamp(localPoint.X, -half.X, half.X),
		math.clamp(localPoint.Y, -half.Y, half.Y),
		math.clamp(localPoint.Z, -half.Z, half.Z)
	)
	return (cframe:PointToWorldSpace(inside))
end

-- Ponto aproximado de contato, usado para mostrar a conexão.
function BuildGeometry.contactPoint(cframeA: CFrame, sizeA: Vector3, cframeB: CFrame, sizeB: Vector3): Vector3
	local onB = closestPoint(cframeB, sizeB, cframeA.Position)
	local onA = closestPoint(cframeA, sizeA, onB)
	return (onA + onB) / 2
end

return BuildGeometry
