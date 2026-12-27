-- Cria a Part de uma peça do catálogo. Usado pelo servidor (peça real) e pelo cliente (prévia).
local PartCatalog = require(script.Parent.Parent.Config.PartCatalog)

local ARROW = Color3.fromRGB(255, 210, 40)

local PieceFactory = {}

-- Etiqueta de toda peça. O cliente veste com a aparência o que tiver esta etiqueta (PieceVisuals).
PieceFactory.Tag = "Piece"

function PieceFactory.volume(shape: PartCatalog.Shape, size: Vector3): number
	if shape == "Cylinder" then
		return math.pi * (math.min(size.Y, size.Z) / 2) ^ 2 * size.X
	elseif shape == "Ball" then
		return 4 / 3 * math.pi * (math.min(size.X, size.Y, size.Z) / 2) ^ 3
	end
	return size.X * size.Y * size.Z
end

-- Seta que mostra para que lado uma hélice ou um propulsor empurra.
local function addArrow(part: Part)
	local arrow = Instance.new("ConeHandleAdornment")
	arrow.Name = "PushArrow"
	arrow.Radius = 0.45
	arrow.Height = 1.2
	arrow.Color3 = ARROW
	arrow.CFrame = CFrame.new(0, part.Size.Y / 2 + 0.6, 0)
	arrow.Adornee = part
	arrow.Parent = part
end

local function addLight(part: Part, light: PartCatalog.Light)
	local lamp = Instance.new("SpotLight")
	lamp.Color = light.Color
	lamp.Face = (Enum.NormalId :: any)[light.Face]
	lamp.Range = light.Range
	lamp.Brightness = light.Brightness
	lamp.Angle = 80
	lamp.Shadows = false -- sombra em cada farol pesaria com 12 jogadores
	lamp.Parent = part
end

function PieceFactory.create(entry: PartCatalog.Entry): Part
	local part: Part
	if entry.Behavior == "Seat" then
		part = Instance.new("Seat") :: any
	else
		part = Instance.new("Part")
	end
	part.Name = entry.Id
	part:SetAttribute("CatalogId", entry.Id)
	part:AddTag(PieceFactory.Tag)
	part.Shape = (Enum.PartType :: any)[entry.Shape]
	part.Size = entry.Size
	part.Color = entry.Color
	part.Material = entry.Material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	local density = entry.Mass / PieceFactory.volume(entry.Shape, entry.Size)
	part.CustomPhysicalProperties = PhysicalProperties.new(density, entry.Friction, entry.Elasticity)
	if entry.Thrust then
		addArrow(part)
	end
	if entry.Light then
		addLight(part, entry.Light)
	end
	return part
end

return PieceFactory
