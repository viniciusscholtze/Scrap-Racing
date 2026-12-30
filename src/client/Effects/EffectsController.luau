--[[
	Recebe do servidor o que explodiu, bateu ou foi ejetado e mostra: efeitos, sons, tremor e mensagens.
	Também dá os empurrões no próprio veículo e no próprio personagem, porque é este aparelho que os
	simula. O dano já foi decidido no servidor.
]]
local CollectionService = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BlastModel = require(ReplicatedStorage.Shared.Vehicle.BlastModel)
local EffectTypes = require(ReplicatedStorage.Shared.Net.EffectTypes)
local Texts = require(ReplicatedStorage.Shared.Config.Texts)
local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)
local CrashUI = require(script.Parent.Parent.UI.CrashUI)
local Recorder = require(script.Parent.Parent.Replay.Recorder)
local ReplayState = require(script.Parent.Parent.Replay.ReplayState)
local BlastVisuals = require(script.Parent.BlastVisuals)
local CameraShake = require(script.Parent.CameraShake)
local PieceFire = require(script.Parent.PieceFire)
local ScreenPunch = require(script.Parent.ScreenPunch)
local Sounds = require(script.Parent.Sounds)

local FIRE_TAG = "OnFire"
local SHAKE_REACH = 260
-- As conexões quebradas chegam por outro caminho; sem esta espera, o empurrão levaria o carro inteiro.
local PUSH_DELAY = 0.05
local LOOSE_SPEED = 42
local MAX_FLING = 130 -- velocidade máxima que uma explosão dá ao piloto mole
local WRECKED = 0.25 -- fração do veículo que conta como perda total
-- Quantas frases diferentes há para cada situação, em Texts.
local LINES = { boom = 4, eject = 4, wreck = 4, lost = 4 }

local EffectsController = {}

local player = Players.LocalPlayer
local random = Random.new()
local translate = Texts.translator(LocalizationService.RobloxLocaleId)
local ui: CrashUI.CrashUI
local wreckedVehicle: Instance? = nil

local function ownVehicle(): Model?
	local vehicles = workspace:FindFirstChild("TestVehicles")
	return if vehicles then vehicles:FindFirstChild(`Vehicle_{player.UserId}`) :: Model? else nil
end

local function shakeFrom(position: Vector3, power: number)
	local camera = workspace.CurrentCamera :: Camera
	local near = 1 - (camera.CFrame.Position - position).Magnitude / SHAKE_REACH
	if near > 0 then
		CameraShake.add(power * near)
		ScreenPunch.hit(power * near)
	end
end

local function say(kind: string, priority: number, detail: string?)
	local text = translate(`crash.{kind}{random:NextInteger(1, (LINES :: any)[kind])}`)
	ui:say(if detail then (string.gsub(text, "%%s", detail)) else text, priority)
end

local function pushVehicle(data: EffectTypes.Explosion)
	local vehicle = ownVehicle()
	for _, part in if vehicle then vehicle:GetChildren() else {} do
		if part:IsA("BasePart") and not part.Anchored then
			local push = BlastModel.push(data.Position, { CFrame = part.CFrame, Size = part.Size }, data.Blast)
			if push ~= Vector3.zero then
				part:ApplyImpulse(push * part.Mass)
				local spin = Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1))
				part:ApplyAngularImpulse(spin * part.Mass * push.Magnitude * 0.15)
			end
		end
	end
end

-- O piloto que já está voando leva o empurrão também. Só ele: quem está de pé não é afetado.
local function flingPilot(data: EffectTypes.Explosion)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not humanoid or not root or not root:IsA("BasePart") or humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		return
	end
	local velocity = root.AssemblyLinearVelocity + BlastModel.push(data.Position, { CFrame = root.CFrame, Size = root.Size }, data.Blast)
	root.AssemblyLinearVelocity = if velocity.Magnitude > MAX_FLING then velocity.Unit * MAX_FLING else velocity
end

local function onExplosion(data: EffectTypes.Explosion)
	Recorder.event("Explosion", data)
	if data.Owner == player.UserId then
		Recorder.mark(data.Blast.Power)
		say("boom", 2)
	end
	task.delay(PUSH_DELAY, pushVehicle, data)
	task.delay(PUSH_DELAY, flingPilot, data)
	if not ReplayState.isPlaying then
		BlastVisuals.explode(data, 1)
		shakeFrom(data.Position, math.clamp(data.Blast.Power / 130, 0.5, 1))
	end
end

-- As peças que se soltaram pulam para longe do veículo.
local function popLoose(data: EffectTypes.Crash)
	for _, part in data.Loose do
		if part and part.Parent and not part.Anchored then
			local away = part.Position - data.Position
			local flat = Vector3.new(away.X, 0, away.Z)
			local direction = (if flat.Magnitude > 0.1 then flat.Unit else Vector3.zero) + Vector3.new(random:NextNumber(-0.5, 0.5), 1, random:NextNumber(-0.5, 0.5))
			part:ApplyImpulse(direction.Unit * LOOSE_SPEED * random:NextNumber(0.6, 1.4) * part.Mass)
		end
	end
end

local function onCrash(data: EffectTypes.Crash)
	Recorder.event("Crash", data)
	if data.Owner == player.UserId then
		if #data.Lost > 0 then
			Recorder.mark(data.Strength)
		end
		task.delay(PUSH_DELAY, popLoose, data)
		local vehicle = ownVehicle()
		if data.Condition < WRECKED and vehicle ~= wreckedVehicle then
			wreckedVehicle = vehicle
			say("wreck", 3)
		elseif #data.Lost > 0 then
			say("lost", 1, translate(`piece.{data.Lost[random:NextInteger(1, #data.Lost)]}`))
		end
	end
	if not ReplayState.isPlaying then
		BlastVisuals.crash(data, 1)
		shakeFrom(data.Position, math.clamp(data.Strength / 220, 0.15, 0.8))
	end
end

local function onEject(data: EffectTypes.Eject)
	local target = Players:GetPlayerByUserId(data.UserId)
	local character = if target then target.Character else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	if not ReplayState.isPlaying then
		Sounds.play("ouch", root.Position, 1, 1)
	end
	if target ~= player then
		return
	end
	Recorder.mark(200)
	say("eject", 4)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	humanoid.Sit = false
	task.wait(PUSH_DELAY)
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	root.AssemblyLinearVelocity = data.Velocity
	local spin = VehicleConfig.Eject.Spin
	root.AssemblyAngularVelocity = Vector3.new(random:NextNumber(-spin, spin), random:NextNumber(-spin, spin), random:NextNumber(-spin, spin))
	task.wait(data.Seconds)
	if humanoid.Parent and humanoid.Health > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

local function onSlam(data: EffectTypes.Slam)
	Recorder.event("Slam", data)
	if ReplayState.isPlaying then
		return
	end
	Sounds.play("thud", data.Position, 2, 0.35)
	shakeFrom(data.Position, 0.45)
end

local function burn(part: Instance)
	if part:IsA("BasePart") then
		PieceFire.light(part, part.Size.Magnitude, 1)
	end
end

function EffectsController.start()
	ui = CrashUI.new()
	CameraShake.start()
	ScreenPunch.start()
	CollectionService:GetInstanceAddedSignal(FIRE_TAG):Connect(burn)
	local remote = ReplicatedStorage:WaitForChild(EffectTypes.RemoteName) :: RemoteEvent
	local handlers: { [string]: (any) -> () } = { Explosion = onExplosion, Crash = onCrash, Eject = onEject, Slam = onSlam }
	remote.OnClientEvent:Connect(function(kind: string, data: any)
		handlers[kind](data)
	end)
end

return EffectsController
