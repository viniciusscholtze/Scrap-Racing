-- Cria os blocos parados com que os cenários provisórios são montados.
local WorldParts = {}

function WorldParts.block(name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Faixa pintada no chão: não bate em nada.
function WorldParts.paint(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local part = WorldParts.block(name, size, cframe, color, Enum.Material.SmoothPlastic, parent)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- Pórtico sobre uma pista: dois postes, por fora da largura, e uma viga colorida.
function WorldParts.arch(name: string, width: number, height: number, frame: CFrame, color: Color3, parent: Instance)
	for _, side in { -1, 1 } do
		local offset = CFrame.new(side * (width / 2 + 2), height / 2, 0)
		WorldParts.block(name, Vector3.new(6, height, 6), frame * offset, color, Enum.Material.Metal, parent)
	end
	local beam = frame * CFrame.new(0, height, 0)
	WorldParts.block(name, Vector3.new(width + 8, 6, 6), beam, color, Enum.Material.Neon, parent)
end

-- Faixa quadriculada da chegada, com duas fileiras. frame fica na borda por onde se chega.
function WorldParts.checkers(name: string, width: number, square: number, frame: CFrame, parent: Instance)
	local columns = width // square
	for column = 1, columns do
		for row = 0, 1 do
			WorldParts.paint(
				name,
				Vector3.new(square, 0.12, square),
				frame * CFrame.new((column - (columns + 1) / 2) * square, 0, -(row + 0.5) * square),
				if (column + row) % 2 == 0 then Color3.fromRGB(240, 240, 240) else Color3.fromRGB(25, 25, 25),
				parent
			)
		end
	end
end

return WorldParts
