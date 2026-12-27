-- Contorno vermelho nas peças que não estão ligadas ao banco do motorista e cairiam no teste.
local Players = game:GetService("Players")

local COLOR = Color3.fromRGB(255, 60, 50)

local LooseMarkers = {}

local folder: Folder
local boxes: { [Instance]: SelectionBox } = {}

local function update(piece: Instance)
	local isLoose = piece.Parent ~= nil and piece:GetAttribute("Loose") == true
	local box = boxes[piece]
	if isLoose and not box then
		local created = Instance.new("SelectionBox")
		created.Color3 = COLOR
		created.LineThickness = 0.05
		created.Adornee = piece :: BasePart
		created.Parent = folder
		boxes[piece] = created
	elseif box and not isLoose then
		box:Destroy()
		boxes[piece] = nil
	end
end

function LooseMarkers.start(pieces: Instance)
	folder = Instance.new("Folder")
	folder.Name = "LooseBoxes"
	folder.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local function watch(piece: Instance)
		piece:GetAttributeChangedSignal("Loose"):Connect(function()
			update(piece)
		end)
		update(piece)
	end
	pieces.ChildAdded:Connect(watch)
	pieces.ChildRemoved:Connect(function(piece)
		local box = boxes[piece]
		if box then
			box:Destroy()
			boxes[piece] = nil
		end
	end)
	for _, piece in pieces:GetChildren() do
		watch(piece)
	end
end

return LooseMarkers
