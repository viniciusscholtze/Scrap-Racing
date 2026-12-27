--[[
	Contas de girar uma peça arrastando o mouse. Módulo puro.
	Arrastar para o lado gira na horizontal; arrastar para cima ou para baixo tomba. Combinando os
	dois, a peça chega a qualquer posição.
]]
local Turning = {}

local UP = Vector3.new(0, 1, 0)

local function strongestAxis(direction: Vector3): Vector3
	local x, y, z = math.abs(direction.X), math.abs(direction.Y), math.abs(direction.Z)
	if x >= y and x >= z then
		return Vector3.new(math.sign(direction.X), 0, 0)
	elseif y >= z then
		return Vector3.new(0, math.sign(direction.Y), 0)
	end
	return Vector3.new(0, 0, math.sign(direction.Z))
end

-- moved: quanto o mouse andou, em pixels. right: a direita da câmera, relativa à vaga.
-- isSnapped tomba sempre em volta de um lado da vaga, para a peça poder voltar a ficar reta.
function Turning.drag(rotation: CFrame, moved: Vector2, right: Vector3, isSnapped: boolean, degreesPerPixel: number): CFrame
	local axis = Vector3.new(right.X, 0, right.Z)
	if axis.Magnitude < 1e-3 then
		axis = Vector3.new(1, 0, 0)
	end
	axis = if isSnapped then strongestAxis(axis) else axis.Unit
	local pitch = CFrame.fromAxisAngle(axis, math.rad(moved.Y * degreesPerPixel))
	local yaw = CFrame.fromAxisAngle(UP, math.rad(moved.X * degreesPerPixel))
	return (pitch * yaw * rotation):Orthonormalize()
end

-- A posição reta mais próxima: cada lado da peça paralelo a um lado da vaga.
local function straight(rotation: CFrame): CFrame
	local x = strongestAxis(rotation.XVector)
	local y = rotation.YVector
	y = strongestAxis(y - x * y:Dot(x))
	return CFrame.fromMatrix(Vector3.new(0, 0, 0), x, y, x:Cross(y))
end

local function angleBetween(a: CFrame, b: CFrame): number
	local trace = a.XVector:Dot(b.XVector) + a.YVector:Dot(b.YVector) + a.ZVector:Dot(b.ZVector)
	return math.deg(math.acos(math.clamp((trace - 1) / 2, -1, 1)))
end

-- Arredonda para a posição reta, se estiver a menos de magnet graus dela, ou para passos de step.
function Turning.settle(rotation: CFrame, step: number, magnet: number): CFrame
	local nearest = straight(rotation)
	if angleBetween(rotation, nearest) <= magnet then
		return nearest
	end
	local function round(angle: number): number
		return math.rad(math.round(math.deg(angle) / step) * step)
	end
	local x, y, z = rotation:ToOrientation()
	return CFrame.fromOrientation(round(x), round(y), round(z))
end

return Turning
