-- Prévia transparente do que está na mão: verde se cabe na vaga, vermelha se não cabe.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PieceFactory = require(ReplicatedStorage.Shared.Build.PieceFactory)
local PieceVisuals = require(script.Parent.PieceVisuals)
local Held = require(script.Parent.Held)

local VALID = Color3.fromRGB(90, 230, 120)
local INVALID = Color3.fromRGB(240, 70, 60)

local GhostPreview = {}

type Ghost = { Model: Model, Outline: Highlight, Parts: { { Part: Part, Offset: CFrame } } }
local ghost: Ghost? = nil

function GhostPreview.hide()
	if ghost then
		ghost.Model:Destroy()
		ghost = nil
	end
end

function GhostPreview.show(held: Held.Held)
	GhostPreview.hide()
	local model = Instance.new("Model")
	model.Name = "Ghost"
	local parts = {}
	for index, entry in held.Entries do
		local part = PieceFactory.create(entry)
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		PieceVisuals.dress(part)
		PieceVisuals.fade(part, 1)
		part.Parent = model
		table.insert(parts, { Part = part, Offset = held.Boxes[index].Offset })
	end
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 0.5
	outline.OutlineTransparency = 0
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Enabled = false
	outline.Parent = model
	model.Parent = workspace
	ghost = { Model = model, Outline = outline, Parts = parts }
end

-- Sem posição, a prévia some até o jogador apontar para a vaga de novo.
function GhostPreview.update(pivot: CFrame?, isValid: boolean)
	local current = ghost
	if not current then
		return
	end
	current.Outline.Enabled = pivot ~= nil
	local color = if isValid then VALID else INVALID
	current.Outline.FillColor = color
	current.Outline.OutlineColor = color
	for _, item in current.Parts do
		PieceVisuals.fade(item.Part, if pivot then 0.35 else 1)
		if pivot then
			item.Part.CFrame = pivot * item.Offset
		end
	end
end

return GhostPreview
