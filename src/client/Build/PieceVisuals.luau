--[[
	Veste as peças com a aparência de PieceShapes. Só existe no aparelho de cada jogador: o servidor
	cuida de uma Part por peça, e a física não muda. A Part original fica invisível.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PieceFactory = require(ReplicatedStorage.Shared.Build.PieceFactory)
local PieceShapes = require(ReplicatedStorage.Shared.Build.PieceShapes)

local BURNT = Color3.fromRGB(25, 22, 20)
local FOLDER = "Visual"
local BEND = math.rad(45) -- quanto cada pedaço entorta, no máximo do dano
local SQUASH = 0.45 -- quanto encolhe

local PieceVisuals = {}

local function createShape(shape: PieceShapes.Shape): BasePart
	local part: BasePart
	if shape.Kind == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local created = Instance.new("Part")
		created.Shape = (Enum.PartType :: any)[shape.Kind]
		part = created
	end
	part.Size = shape.Size
	part.Color = shape.Color
	part.Material = shape.Material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	return part
end

-- Como um pedaço da peça fica depois de apanhar: torto, amassado e queimado. A mesma peça amassa sempre
-- do mesmo jeito, para o replay mostrar o que se viu. É só visual: a colisão não muda.
local function battered(shape: PieceShapes.Shape, index: number, damage: number): (CFrame, Vector3, Color3)
	local random = Random.new(index * 7919)
	local function turn(): number
		return random:NextNumber(-1, 1) * BEND * damage
	end
	local cframe = shape.CFrame * CFrame.Angles(turn(), turn(), turn())
	local function side(size: number): number
		return size * (1 - random:NextNumber(0, 1) * SQUASH * damage)
	end
	local size = Vector3.new(side(shape.Size.X), side(shape.Size.Y), side(shape.Size.Z))
	return cframe, size, shape.Color:Lerp(BURNT, damage)
end

export type Placed = { Catalog: string, CFrame: CFrame }

-- Modelo parado, para as imagens do catálogo: uma peça só ou um carro inteiro.
function PieceVisuals.createModel(pieces: { Placed }): Model
	local model = Instance.new("Model")
	for _, piece in pieces do
		for _, shape in PieceShapes.get(piece.Catalog) or {} do
			local part = createShape(shape)
			part.Anchored = true
			part.CFrame = piece.CFrame * shape.CFrame
			part.Parent = model
		end
	end
	return model
end

-- Amassa um modelo de uma peça só, feito por createModel. É o que o replay usa.
function PieceVisuals.batter(model: Model, catalog: string, damage: number)
	local pivot = model:GetPivot()
	local parts = model:GetChildren()
	for index, shape in PieceShapes.get(catalog) or {} do
		local part = parts[index]
		if part and part:IsA("BasePart") then
			local cframe, size, color = battered(shape, index, damage)
			part.CFrame, part.Size, part.Color = pivot * cframe, size, color
		end
	end
end

function PieceVisuals.dress(base: BasePart)
	local shapes = PieceShapes.get(base:GetAttribute("CatalogId") :: string)
	if not shapes or base:FindFirstChild(FOLDER) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	local parts, welds = {}, {}
	for index, shape in shapes do
		local part = createShape(shape)
		part.CFrame = base.CFrame * shape.CFrame
		-- Weld, e não WeldConstraint: assim o visual acompanha a peça ancorada quando ela é movida.
		local weld = Instance.new("Weld")
		weld.Part0 = base
		weld.Part1 = part
		weld.C0 = shape.CFrame
		weld.Parent = part
		part.Parent = folder
		parts[index], welds[index] = part, weld
	end
	folder.Parent = base
	base.Transparency = 1
	-- A batida escurece e amassa a peça (DamageService).
	base:GetAttributeChangedSignal("Darkening"):Connect(function()
		local darkening = (base:GetAttribute("Darkening") :: number?) or 0
		for index, part in parts do
			welds[index].C0, part.Size, part.Color = battered(shapes[index], index, darkening)
		end
	end)
end

-- 0 é a aparência normal, 1 é invisível.
function PieceVisuals.fade(base: BasePart, amount: number)
	local folder = base:FindFirstChild(FOLDER)
	for _, part in if folder then folder:GetChildren() else {} do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = amount
		end
	end
end

-- Vale para as peças de todos os jogadores, na oficina e nos testes.
function PieceVisuals.start()
	local function onPiece(piece: Instance)
		if piece:IsA("BasePart") then
			PieceVisuals.dress(piece)
		end
	end
	CollectionService:GetInstanceAddedSignal(PieceFactory.Tag):Connect(onPiece)
	for _, piece in CollectionService:GetTagged(PieceFactory.Tag) do
		onPiece(piece)
	end
end

return PieceVisuals
