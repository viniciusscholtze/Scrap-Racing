--[[
	Grava sem parar os últimos segundos em volta do próprio veículo: onde estava cada peça, cada objeto
	solto e cada personagem, e o que explodiu. Uma batida marca o instante, e o trecho em volta dela
	vira um clipe. Fica tudo na memória deste aparelho; nada é enviado.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ReplayTimeline = require(ReplicatedStorage.Shared.Replay.ReplayTimeline)

-- Focus: o banco, ou o piloto ejetado. Wreck: o banco, ou onde ele se perdeu.
-- Damage: quanto cada peça danificada já apanhou. Fires: peças pegando fogo.
export type Frame = { Time: number, Poses: { [BasePart]: CFrame }, Focus: Vector3, Wreck: Vector3, Damage: { [BasePart]: number }, Fires: { [BasePart]: boolean } }
export type Event = { Time: number, Kind: string, Data: any }
-- Copies: objetos do cenário, copiados enquanto existiam. Catalogs: peça -> nome no catálogo.
export type Clip = {
	Peak: number,
	Frames: { Frame },
	Events: { Event },
	Catalogs: { [BasePart]: string },
	Copies: { [BasePart]: BasePart },
}

local FRAME_SECONDS = 1 / 30
local REACH = 220
local MAX_PARTS = 420
local PROP_TAG = "ReplayProp"
local FIRE_TAG = "OnFire"
local JUMP = 60 -- studs entre dois quadros: o veículo foi levado para outro lugar, e a cena é outra
local SPARE = 2 -- segundos guardados além do necessário

local Recorder = {}

local player = Players.LocalPlayer
local frames: { Frame } = {}
local events: { Event } = {}
local catalogs: { [BasePart]: string } = {}
local copies: { [BasePart]: BasePart } = {}
local peak: number? = nil
local peakWeight = 0
-- Funções comuns, e não um BindableEvent: ele copiaria as tabelas e trocaria cada peça pelo nome dela.
local listeners: { (Clip) -> () } = {}

-- O centro da cena: o banco, ou o piloto, se ele já não está mais no banco.
local wreck = Vector3.zero
local function findFocus(): Vector3?
	local vehicles = workspace:FindFirstChild("TestVehicles")
	local vehicle = if vehicles then vehicles:FindFirstChild(`Vehicle_{player.UserId}`) else nil
	if not vehicle or not vehicle:IsA("Model") then
		return nil
	end
	local core = vehicle.PrimaryPart
	if core then
		wreck = core.Position
		return core.Position
	end
	local character = player.Character
	return if character then character:GetPivot().Position else nil
end

local function capture(now: number, focus: Vector3)
	local poses: { [BasePart]: CFrame } = {}
	local damage: { [BasePart]: number } = {}
	local fires: { [BasePart]: boolean } = {}
	local count = 0
	local function add(part: BasePart)
		if count < MAX_PARTS and (part.Position - focus).Magnitude < REACH then
			poses[part] = part.CFrame
			count += 1
		end
	end
	-- Os personagens primeiro: são poucos, e sem o piloto não tem graça.
	for _, other in Players:GetPlayers() do
		local character = other.Character
		for _, part in if character then character:GetChildren() else {} do
			if part:IsA("BasePart") then
				add(part)
			end
		end
	end
	local vehicles = workspace:FindFirstChild("TestVehicles")
	for _, vehicle in if vehicles then vehicles:GetChildren() else {} do
		for _, part in vehicle:GetChildren() do
			if part:IsA("BasePart") then
				catalogs[part] = catalogs[part] or part.Name
				damage[part] = part:GetAttribute("Darkening") :: number?
				fires[part] = if CollectionService:HasTag(part, FIRE_TAG) then true else nil
				add(part)
			end
		end
	end
	for _, part in CollectionService:GetTagged(PROP_TAG) do
		if part:IsA("BasePart") and part.Parent then
			if part:GetAttribute("CatalogId") then
				catalogs[part] = part.Name
			elseif not copies[part] then
				copies[part] = part:Clone()
			end
			add(part)
		end
	end
	table.insert(frames, { Time = now, Poses = poses, Focus = focus, Wreck = wreck, Damage = damage, Fires = fires })
end

local function trim(now: number)
	local oldest = now - ReplayTimeline.Before - ReplayTimeline.After - SPARE
	while frames[1] and frames[1].Time < oldest do
		table.remove(frames, 1)
	end
	while events[1] and events[1].Time < oldest do
		table.remove(events, 1)
	end
end

local function finish(at: number)
	peak, peakWeight = nil, 0
	local clip: Clip = { Peak = at, Frames = table.clone(frames), Events = table.clone(events), Catalogs = {}, Copies = {} }
	-- Só o que aparece no clipe; o resto pode sair da memória.
	for _, frame in frames do
		for part in frame.Poses do
			clip.Catalogs[part] = catalogs[part]
			clip.Copies[part] = copies[part]
		end
	end
	catalogs = table.clone(clip.Catalogs)
	copies = table.clone(clip.Copies)
	for _, listener in listeners do
		task.spawn(listener, clip)
	end
end

function Recorder.onClip(listener: (Clip) -> ())
	table.insert(listeners, listener)
end

function Recorder.event(kind: string, data: any)
	table.insert(events, { Time = os.clock(), Kind = kind, Data = data })
end

-- Aconteceu algo digno de replay. weight diz o quanto; vale o mais forte de uma mesma confusão.
function Recorder.mark(weight: number)
	if #frames == 0 or weight <= peakWeight then
		return
	end
	local now = os.clock()
	-- Não empurra o clipe para sempre: em uma reação em cadeia, fica perto do começo.
	if not peak or now - peak < 1 then
		peak, peakWeight = now, weight
	end
end

function Recorder.start()
	local nextFrame = 0
	RunService.PostSimulation:Connect(function()
		local now = os.clock()
		if now < nextFrame then
			return
		end
		nextFrame = now + FRAME_SECONDS
		local focus = findFocus()
		if focus then
			local last = frames[#frames]
			if last and (last.Focus - focus).Magnitude > JUMP then
				frames, events = {}, {}
			end
			capture(now, focus)
			trim(now)
			if peak and now > peak + ReplayTimeline.After then
				finish(peak)
			end
		elseif peak then
			-- O veículo saiu do mundo antes da hora: o clipe acaba aqui.
			finish(peak)
		elseif #frames > 0 then
			frames, events, catalogs, copies = {}, {}, {}, {}
		end
	end)
end

return Recorder
