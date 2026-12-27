-- Lê as conexões da própria vaga: quem está ligado a quem e a que altura ficam rodas e carroceria.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local BuildGeometry = require(ReplicatedStorage.Shared.Build.BuildGeometry)
local ConnectionGraph = require(ReplicatedStorage.Shared.Build.ConnectionGraph)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)

local PlotGraph = {}

-- As peças ligadas a part, incluindo ela.
function PlotGraph.linkedParts(plot: Model, part: BasePart): { BasePart }
	local links = {}
	for _, marker in (plot:FindFirstChild("Connections") :: Instance):GetChildren() do
		table.insert(links, { A = marker:GetAttribute("A") :: string, B = marker:GetAttribute("B") :: string })
	end
	local linked = ConnectionGraph.linkedTo(part:GetAttribute("PieceId") :: string, links)
	local parts = {}
	for _, piece in (plot:FindFirstChild("Pieces") :: Instance):GetChildren() do
		if linked[piece:GetAttribute("PieceId") :: string] then
			table.insert(parts, piece :: BasePart)
		end
	end
	return parts
end

-- Altura em que uma roda nova deve se apoiar para ficar nivelada com as outras do veículo.
-- Na primeira roda, um pouco abaixo da carroceria.
function PlotGraph.wheelBottom(plot: Model, origin: CFrame, target: BasePart): number
	local wheels, body = math.huge, math.huge
	for _, part in PlotGraph.linkedParts(plot, target) do
		local cframe = origin:ToObjectSpace(part.CFrame)
		local bottom = cframe.Y - BuildGeometry.extentAlong(cframe, part.Size, Vector3.yAxis)
		local entry = PartCatalog.get(part:GetAttribute("CatalogId") :: string)
		if entry and entry.Behavior == "Wheel" then
			wheels = math.min(wheels, bottom)
		else
			body = math.min(body, bottom)
		end
	end
	return if wheels < math.huge then wheels else body - BuildConfig.GroundClearance
end

return PlotGraph
