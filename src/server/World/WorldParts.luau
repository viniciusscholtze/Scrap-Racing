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

return WorldParts
