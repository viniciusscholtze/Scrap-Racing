--[[
	As peças selecionadas e o contorno amarelo em volta delas.
	Quem está em um grupo é sempre selecionado junto com o grupo inteiro.
]]
local Players = game:GetService("Players")

local COLOR = Color3.fromRGB(255, 200, 60)

local Selection = {}

local pieces: Instance
local boxes: Folder
local parts: { BasePart } = {}

local function withGroup(part: BasePart): { BasePart }
	local group = part:GetAttribute("GroupId")
	if not group then
		return { part }
	end
	local members = {}
	for _, other in pieces:GetChildren() do
		if other:IsA("BasePart") and other:GetAttribute("GroupId") == group then
			table.insert(members, other)
		end
	end
	return members
end

local function draw()
	boxes:ClearAllChildren()
	for _, part in parts do
		-- SelectionBox em vez de Highlight, que tem limite de quantos aparecem ao mesmo tempo.
		local box = Instance.new("SelectionBox")
		box.Color3 = COLOR
		box.LineThickness = 0.06
		box.SurfaceColor3 = COLOR
		box.SurfaceTransparency = 0.7
		box.Adornee = part
		box.Parent = boxes
	end
end

function Selection.start(piecesFolder: Instance)
	pieces = piecesFolder
	boxes = Instance.new("Folder")
	boxes.Name = "SelectionBoxes"
	boxes.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Selection.get(): { BasePart }
	return parts
end

function Selection.clear()
	parts = {}
	draw()
end

function Selection.set(newParts: { BasePart })
	parts = table.clone(newParts)
	draw()
end

function Selection.only(part: BasePart)
	Selection.set(withGroup(part))
end

-- Seleção múltipla: acrescenta a peça, ou tira se ela já estava selecionada.
function Selection.toggle(part: BasePart)
	local isRemoving = table.find(parts, part) ~= nil
	for _, member in withGroup(part) do
		local index = table.find(parts, member)
		if isRemoving and index then
			table.remove(parts, index)
		elseif not isRemoving and not index then
			table.insert(parts, member)
		end
	end
	draw()
end

-- Chamado quando a construção muda: tira o que sumiu e completa os grupos.
function Selection.revalidate()
	local valid: { BasePart } = {}
	for _, part in parts do
		if part.Parent ~= pieces then
			continue
		end
		for _, member in withGroup(part) do
			if not table.find(valid, member) then
				table.insert(valid, member)
			end
		end
	end
	Selection.set(valid)
end

-- Verdadeiro se a seleção é exatamente um grupo.
function Selection.isOneGroup(): boolean
	local group = if parts[1] then parts[1]:GetAttribute("GroupId") else nil
	if not group then
		return false
	end
	for _, part in parts do
		if part:GetAttribute("GroupId") ~= group then
			return false
		end
	end
	return true
end

return Selection
