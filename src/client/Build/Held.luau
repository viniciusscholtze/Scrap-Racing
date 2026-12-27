--[[
	O que está na mão: uma peça nova do catálogo, ou peças montadas sendo movidas ou copiadas.
	Tudo é guardado em relação a um pivô, que é o centro da primeira peça da lista.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local Placement = require(ReplicatedStorage.Shared.Build.Placement)

export type Held = {
	Mode: "new" | "move" | "copy",
	Entries: { PartCatalog.Entry },
	Boxes: { Placement.Box },
	-- Rotação inicial do pivô.
	Rotation: CFrame,
	-- Vazios para peça nova. Mesma ordem de Entries.
	Parts: { BasePart },
	Ids: { string },
}

local Held = {}

function Held.fromCatalog(entry: PartCatalog.Entry): Held
	return {
		Mode = "new",
		Entries = { entry },
		Boxes = { { Offset = CFrame.identity, Size = entry.Size } },
		Rotation = CFrame.identity,
		Parts = {},
		Ids = {},
	}
end

-- A peça mais próxima do meio do conjunto. O cursor segura o conjunto por ela, o que também
-- mantém todas as peças alinhadas à grade.
local function mostCentral(parts: { BasePart }): BasePart
	local sum = Vector3.zero
	for _, part in parts do
		sum += part.Position
	end
	local middle = sum / #parts
	local best = parts[1]
	for _, part in parts do
		if (part.Position - middle).Magnitude < (best.Position - middle).Magnitude then
			best = part
		end
	end
	return best
end

function Held.fromParts(mode: "move" | "copy", parts: { BasePart }, plotOrigin: CFrame): Held?
	if #parts == 0 then
		return nil
	end
	local anchor = mostCentral(parts)
	local ordered = { anchor }
	for _, part in parts do
		if part ~= anchor then
			table.insert(ordered, part)
		end
	end

	local held: Held = {
		Mode = mode,
		Entries = {},
		Boxes = {},
		Rotation = plotOrigin:ToObjectSpace(anchor.CFrame).Rotation,
		Parts = ordered,
		Ids = {},
	}
	for _, part in ordered do
		local entry = PartCatalog.get(part:GetAttribute("CatalogId") :: string)
		if not entry then
			return nil
		end
		table.insert(held.Entries, entry)
		table.insert(held.Boxes, { Offset = anchor.CFrame:ToObjectSpace(part.CFrame), Size = entry.Size })
		table.insert(held.Ids, part:GetAttribute("PieceId") :: string)
	end
	return held
end

return Held
