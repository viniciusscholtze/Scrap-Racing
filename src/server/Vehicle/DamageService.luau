--[[
	Aplica o dano das batidas e das explosões nos veículos em movimento: a peça escurece, perde função aos
	poucos, se solta e, por fim, some. Motores e explosivos muito danificados pegam fogo e explodem, e uma
	explosão pode acender outras. Tudo é decidido no servidor.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BlastModel = require(ReplicatedStorage.Shared.Vehicle.BlastModel)
local ConnectionGraph = require(ReplicatedStorage.Shared.Build.ConnectionGraph)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local WaterVolumes = require(ReplicatedStorage.Shared.Vehicle.WaterVolumes)
local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)
local EffectNet = require(script.Parent.Parent.Net.EffectNet)
local ImpactModel = require(script.Parent.ImpactModel)
local Ragdoll = require(script.Parent.Ragdoll)
local VehicleAssembler = require(script.Parent.VehicleAssembler)

type Vehicle = VehicleAssembler.Vehicle
type Amounts = { [string]: number }
-- Fires: quando explode cada peça que está pegando fogo.
type Watch = { Detector: ImpactModel.Detector, Owner: number, Fires: { [string]: number } }

local MAX_DARKENING = 0.7
local FIRE_TAG = "OnFire" -- o fogo aparece no aparelho de cada um (EffectsController)

local DamageService = {}

local watched: { [Vehicle]: Watch } = {}
local random = Random.new()
local blastListeners: { (Vector3, PartCatalog.Blast) -> () } = {}

-- Devolve verdadeiro se havia o que quebrar.
local function breakConnections(vehicle: Vehicle, id: string): boolean
	local hadAny = false
	for key, connection in table.clone(vehicle.Connections) do
		if connection.A == id or connection.B == id then
			for _, joint in vehicle.Joints[key] do
				joint:Destroy()
			end
			vehicle.Connections[key] = nil
			vehicle.Joints[key] = nil
			vehicle.Hinges[key] = nil
			hadAny = true
		end
	end
	return hadAny
end

local function showDamage(vehicle: Vehicle, id: string)
	local part, health = vehicle.Parts[id], vehicle.Health[id]
	part:SetAttribute("Darkening", (1 - health) * MAX_DARKENING) -- quem escurece é o PieceVisuals
end

-- Quanto do veículo original continua inteiro e preso, por peso.
local function updateCondition(vehicle: Vehicle): number
	local linked = ConnectionGraph.linkedTo(vehicle.CoreId, vehicle.Connections)
	local total, remaining = 0, 0
	for id, piece in vehicle.Pieces do
		total += piece.Entry.Mass
		if linked[id] then
			remaining += piece.Entry.Mass * vehicle.Health[id]
		end
	end
	vehicle.Model:SetAttribute("Condition", remaining / total)
	return remaining / total
end

local function ignite(watch: Watch, part: BasePart, id: string, seconds: number)
	local explodeAt = os.clock() + seconds
	watch.Fires[id] = math.min(watch.Fires[id] or math.huge, explodeAt)
	CollectionService:AddTag(part, FIRE_TAG)
end

-- Um banco que se solta é o fim do veículo: ele some, e o piloto voa.
local function loseDriver(core: BasePart)
	local occupant = if core:IsA("Seat") then core.Occupant else nil
	local velocity = core.AssemblyLinearVelocity
	core:Destroy()
	if occupant then
		Ragdoll.eject(occupant, velocity)
	end
end

-- isChain: o dano veio de uma explosão, e o que pegar fogo estoura quase na hora.
local function hurt(vehicle: Vehicle, watch: Watch, amounts: Amounts, position: Vector3, strength: number, isChain: boolean)
	local config = VehicleConfig.Blast
	local loose: { BasePart } = {}
	local shattered: { { Catalog: string, CFrame: CFrame } } = {}
	local lost: { string } = {}
	for id, amount in amounts do
		local part = vehicle.Parts[id]
		if not part.Parent or amount <= 0 then
			continue
		end
		local entry = vehicle.Pieces[id].Entry
		local health = math.max(0, vehicle.Health[id] - amount / entry.Strength)
		vehicle.Health[id] = health
		if health <= VehicleConfig.Damage.DetachHealth and breakConnections(vehicle, id) then
			table.insert(lost, entry.Id)
			if health > 0 then
				table.insert(loose, part)
			end
		end
		if id == vehicle.CoreId and health <= VehicleConfig.Damage.DetachHealth then
			table.insert(shattered, { Catalog = entry.Id, CFrame = part.CFrame })
			loseDriver(part)
		elseif entry.Blast and health <= config.IgniteHealth then
			local fuse = if isChain or health <= 0
				then random:NextNumber(config.ChainMin, config.ChainMax)
				else entry.Blast.Fuse
			ignite(watch, part, id, fuse)
			showDamage(vehicle, id)
		elseif health <= 0 then
			table.insert(shattered, { Catalog = entry.Id, CFrame = part.CFrame })
			part:Destroy()
		else
			showDamage(vehicle, id)
		end
	end
	VehicleAssembler.updateDrivetrain(vehicle)
	EffectNet.crash({
		Owner = watch.Owner,
		Position = position,
		Strength = strength,
		Loose = loose,
		Shattered = shattered,
		Lost = lost,
		Condition = updateCondition(vehicle),
	})
end

local function applyImpact(vehicle: Vehicle, watch: Watch, change: Vector3)
	-- Peças que já se soltaram não participam mais.
	local bodies: { [string]: ImpactModel.Body } = {}
	for id in ConnectionGraph.linkedTo(vehicle.CoreId, vehicle.Connections) do
		local part = vehicle.Parts[id]
		if part.Parent then
			bodies[id] = { CFrame = part.CFrame, Size = part.Size }
		end
	end
	local amounts = ImpactModel.damage(bodies, change)
	-- O ponto da batida é a peça que mais sofreu.
	local position, most = vehicle.Parts[vehicle.CoreId].Position, 0
	for id, amount in amounts do
		if amount > most then
			position, most = bodies[id].CFrame.Position, amount
		end
	end
	hurt(vehicle, watch, amounts, position, change.Magnitude, false)
end

-- Explode em um ponto: danifica todos os veículos por perto e avisa o cenário e os jogadores.
function DamageService.explode(position: Vector3, blast: PartCatalog.Blast, owner: number?)
	EffectNet.explosion({ Position = position, Blast = blast, Owner = owner })
	for vehicle, watch in table.clone(watched) do
		local amounts: Amounts = {}
		local isHit = false
		for id, part in vehicle.Parts do
			if part.Parent then
				local body = { CFrame = part.CFrame, Size = part.Size }
				local amount = BlastModel.damage(position, body, blast)
				if amount > 0 then
					amounts[id] = amount
				end
				isHit = isHit or BlastModel.push(position, body, blast) ~= Vector3.zero
			end
		end
		if isHit then
			watch.Detector:ignore(os.clock() + VehicleConfig.Blast.GraceSeconds)
		end
		if next(amounts) then
			hurt(vehicle, watch, amounts, position, blast.Power, true)
		end
	end
	for _, listener in blastListeners do
		listener(position, blast)
	end
end

-- Dano igual em tudo o que está dentro de uma caixa, como a de uma prensa.
function DamageService.crush(frame: CFrame, size: Vector3, power: number)
	for vehicle, watch in table.clone(watched) do
		local amounts: Amounts = {}
		for id, part in vehicle.Parts do
			local offset = frame:PointToObjectSpace(part.Position)
			if part.Parent and math.abs(offset.X) < size.X / 2 and math.abs(offset.Y) < size.Y / 2 and math.abs(offset.Z) < size.Z / 2 then
				amounts[id] = power
			end
		end
		if next(amounts) then
			hurt(vehicle, watch, amounts, frame.Position, power, false)
		end
	end
end

-- Chamado a cada explosão, para o cenário reagir.
function DamageService.onBlast(listener: (Vector3, PartCatalog.Blast) -> ())
	table.insert(blastListeners, listener)
end

function DamageService.watch(vehicle: Vehicle, owner: number)
	watched[vehicle] = { Detector = ImpactModel.newDetector(workspace.Gravity), Owner = owner, Fires = {} }
end

function DamageService.unwatch(vehicle: Vehicle)
	watched[vehicle] = nil
end

local function burn(vehicle: Vehicle, watch: Watch, now: number)
	for id, explodeAt in table.clone(watch.Fires) do
		local part = vehicle.Parts[id]
		if not part.Parent then
			watch.Fires[id] = nil
		elseif now >= explodeAt then
			watch.Fires[id] = nil
			vehicle.Health[id] = 0
			breakConnections(vehicle, id)
			local position = part.Position
			part:Destroy()
			DamageService.explode(position, vehicle.Pieces[id].Entry.Blast :: PartCatalog.Blast, watch.Owner)
		end
	end
end

local function findImpact(vehicle: Vehicle, watch: Watch, now: number)
	local core = vehicle.Parts[vehicle.CoreId]
	if not core.Parent then
		return
	end
	local change = watch.Detector:sample(now, core.AssemblyLinearVelocity, vehicle.ThrustAcceleration)
	if change and WaterVolumes.surfaceAt(core.Position) then
		-- Balançar nas ondas ou cair na água não é batida; bater de lado ou de frente é.
		change = Vector3.new(change.X, 0, change.Z)
	end
	if change then
		applyImpact(vehicle, watch, change)
	end
end

function DamageService.start()
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		-- Cópia: uma explosão pode tirar um veículo da lista no meio do caminho.
		for vehicle, watch in table.clone(watched) do
			findImpact(vehicle, watch, now)
			burn(vehicle, watch, now)
		end
	end)
end

return DamageService
