--[[
	Objetos soltos do cenário que se destroem: barris que explodem e pilhas de caixas que desabam.
	Os dois voltam sozinhos depois de um tempo, quando não há veículo por perto.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BlastModel = require(ReplicatedStorage.Shared.Vehicle.BlastModel)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local PieceFactory = require(ReplicatedStorage.Shared.Build.PieceFactory)
local ScrapyardConfig = require(ReplicatedStorage.Shared.Config.ScrapyardConfig)
local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)
local DamageService = require(script.Parent.Parent.Vehicle.DamageService)

-- Group: objetos de uma corrida. Não voltam depois de destruídos, e saem todos juntos no fim (clear).
type Barrel = { Home: CFrame, Part: BasePart?, IsLit: boolean, BackAt: number, Group: string? }
type Box = { Catalog: string, Home: CFrame }
type Pile = { Boxes: { Box }, Parts: { BasePart }, BrokenSince: number?, Group: string? }

local PROP_TAG = "ReplayProp" -- o replay grava o que tiver esta etiqueta
local CHECK_SECONDS = 1
local MOVED = 4 -- studs fora do lugar para uma pilha contar como desmontada

local PropService = {}

local random = Random.new()
local barrels: { Barrel } = {}
local piles: { Pile } = {}
local folder: Folder

local function create(catalog: string, cframe: CFrame): BasePart
	local part = PieceFactory.create(assert(PartCatalog.get(catalog)))
	part.CFrame = cframe
	part.Anchored = false
	CollectionService:AddTag(part, PROP_TAG)
	part.Parent = folder
	return part
end

local function isVehicleNear(position: Vector3): boolean
	local vehicles = workspace:FindFirstChild("TestVehicles")
	for _, vehicle in if vehicles then vehicles:GetChildren() else {} do
		for _, part in vehicle:GetChildren() do
			if part:IsA("BasePart") and (part.Position - position).Magnitude < ScrapyardConfig.Props.ClearDistance then
				return true
			end
		end
	end
	return false
end

local function detonate(barrel: Barrel)
	local part = barrel.Part
	if not part then
		return
	end
	barrel.Part = nil
	barrel.BackAt = os.clock() + ScrapyardConfig.Props.RespawnSeconds
	local position = part.Position
	part:Destroy()
	local entry = assert(PartCatalog.get("FuelBarrel"))
	DamageService.explode(position, entry.Blast :: PartCatalog.Blast)
end

local function light(barrel: Barrel)
	if barrel.IsLit or not barrel.Part then
		return
	end
	barrel.IsLit = true
	local config = VehicleConfig.Blast
	task.delay(random:NextNumber(config.ChainMin, config.ChainMax), detonate, barrel)
end

local function fill(barrel: Barrel)
	local part = create("FuelBarrel", barrel.Home)
	barrel.Part = part
	barrel.IsLit = false
	part.Touched:Connect(function(other)
		local vehicles = workspace:FindFirstChild("TestVehicles")
		if not vehicles or not other:IsDescendantOf(vehicles) then
			return
		end
		local relative = other.AssemblyLinearVelocity - part.AssemblyLinearVelocity
		if relative.Magnitude > ScrapyardConfig.Props.TouchSpeed and barrel.Part == part and not barrel.IsLit then
			barrel.IsLit = true
			detonate(barrel)
		end
	end)
end

local function stack(pile: Pile)
	for _, part in pile.Parts do
		part:Destroy()
	end
	pile.BrokenSince = nil
	pile.Parts = {}
	for index, box in pile.Boxes do
		pile.Parts[index] = create(box.Catalog, box.Home)
	end
end

function PropService.addBarrel(ground: CFrame, group: string?)
	local entry = assert(PartCatalog.get("FuelBarrel"))
	local barrel: Barrel = { Home = ground * CFrame.new(0, entry.Size.Y / 2, 0), Part = nil, IsLit = false, BackAt = 0, Group = group }
	table.insert(barrels, barrel)
	fill(barrel)
end

function PropService.addPile(boxes: { Box }, group: string?)
	local pile: Pile = { Boxes = boxes, Parts = {}, BrokenSince = nil, Group = group }
	table.insert(piles, pile)
	stack(pile)
end

-- Tira do mundo todos os objetos de uma corrida.
function PropService.clear(group: string)
	for index = #barrels, 1, -1 do
		local barrel = barrels[index]
		if barrel.Group == group then
			local part = barrel.Part
			barrel.Part = nil -- um barril aceso não explode mais
			if part then
				part:Destroy()
			end
			table.remove(barrels, index)
		end
	end
	for index = #piles, 1, -1 do
		if piles[index].Group == group then
			for _, part in piles[index].Parts do
				part:Destroy()
			end
			table.remove(piles, index)
		end
	end
end

local function onBlast(position: Vector3, blast: PartCatalog.Blast)
	local function pushOf(part: BasePart): Vector3
		return BlastModel.push(position, { CFrame = part.CFrame, Size = part.Size }, blast)
	end
	for _, barrel in barrels do
		local part = barrel.Part
		if part and (part.Position - position).Magnitude < blast.Radius then
			light(barrel)
		end
	end
	for _, pile in piles do
		for _, part in pile.Parts do
			local push = if part.Parent then pushOf(part) else Vector3.zero
			if push ~= Vector3.zero then
				-- Quem encostou na caixa pode estar simulando-a; o empurrão só vale com o servidor.
				part:SetNetworkOwner(nil)
				part.AssemblyLinearVelocity += push
				part.AssemblyAngularVelocity += Vector3.new(random:NextNumber(-8, 8), random:NextNumber(-8, 8), random:NextNumber(-8, 8))
				task.delay(CHECK_SECONDS, function()
					if part.Parent then
						part:SetNetworkOwnershipAuto()
					end
				end)
			end
		end
	end
end

local function isBroken(pile: Pile): boolean
	for index, part in pile.Parts do
		if not part.Parent or (part.Position - pile.Boxes[index].Home.Position).Magnitude > MOVED then
			return true
		end
	end
	return false
end

local function restore()
	local now = os.clock()
	for _, barrel in barrels do
		local part = barrel.Part
		if barrel.Group then
			continue
		end
		if part and not part.Parent then
			barrel.Part = nil -- caiu para fora do mundo
		elseif part and not barrel.IsLit and (part.Position - barrel.Home.Position).Magnitude > MOVED and not isVehicleNear(barrel.Home.Position) then
			part.CFrame = barrel.Home
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		elseif not part and now >= barrel.BackAt and not isVehicleNear(barrel.Home.Position) then
			fill(barrel)
		end
	end
	for _, pile in piles do
		if pile.Group then
			continue
		elseif not isBroken(pile) then
			pile.BrokenSince = nil
		elseif not pile.BrokenSince then
			pile.BrokenSince = now
		elseif now - pile.BrokenSince > ScrapyardConfig.Props.RebuildSeconds and not isVehicleNear(pile.Boxes[1].Home.Position) then
			stack(pile)
		end
	end
end

-- Chamado antes de os cenários acrescentarem os seus objetos.
function PropService.start()
	folder = Instance.new("Folder")
	folder.Name = "Props"
	folder.Parent = workspace
	DamageService.onBlast(onBlast)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			restore()
		end
	end)
end

return PropService
