--[[
	Percebe batidas e calcula o dano de cada peça. Módulo puro.
	Uma batida é uma mudança brusca de velocidade do veículo. Isso funciona mesmo com o aparelho
	do piloto simulando a física, e não depende de o aparelho avisar que bateu.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Build.BuildGeometry)
local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)

type Sample = { Time: number, Velocity: Vector3 }
type Data = { samples: { Sample }, gravity: number, peak: Vector3?, peakStart: number, blindUntil: number }
export type Body = { CFrame: CFrame, Size: Vector3 }

-- Depois de um engasgo da conexão, a velocidade leva alguns quadros para voltar ao valor certo.
local RECOVERY_SECONDS = 0.3

local Detector = {}
Detector.__index = Detector
export type Detector = typeof(setmetatable({} :: Data, Detector))

local ImpactModel = {}

function ImpactModel.newDetector(gravity: number): Detector
	return setmetatable({ samples = {}, gravity = gravity, peak = nil :: Vector3?, peakStart = 0, blindUntil = 0 }, Detector)
end

-- Cair acelera para baixo sem ser batida, então a parte da gravidade é descontada.
local function withoutFalling(change: Vector3, seconds: number, gravity: number): Vector3
	if change.Y >= 0 then
		return change
	end
	return Vector3.new(change.X, math.min(0, change.Y + gravity * seconds), change.Z)
end

-- Muitas hélices ou propulsores aceleram quase tanto quanto uma batida: essa parte é descontada.
local function withoutThrust(change: Vector3, seconds: number, acceleration: number): Vector3
	local excess = change.Magnitude - acceleration * seconds
	return if excess > 0 then change.Unit * excess else Vector3.zero
end

-- Chamado a cada quadro. Devolve a mudança de velocidade quando uma batida termina.
-- acceleration é o quanto as hélices e os propulsores aceleram o veículo.
function Detector.sample(self: Detector, now: number, velocity: Vector3, acceleration: number?): Vector3?
	local window = VehicleConfig.Damage.Window
	-- Quando os dados do piloto atrasam, o Roblox mostra velocidade zero até eles voltarem. Uma parada
	-- de verdade nunca é zero exato de um quadro para o outro.
	local last = self.samples[#self.samples]
	if velocity == Vector3.zero and last and last.Velocity.Magnitude > VehicleConfig.Damage.SafeImpact then
		self.blindUntil = now + RECOVERY_SECONDS
	end
	if now < self.blindUntil then
		if velocity == Vector3.zero then
			self.blindUntil = now + RECOVERY_SECONDS
		end
		self.samples, self.peak = {}, nil
		return nil
	end
	table.insert(self.samples, { Time = now, Velocity = velocity })
	while #self.samples > 2 and now - self.samples[2].Time >= window do
		table.remove(self.samples, 1)
	end
	local oldest = self.samples[1]
	local change = withoutFalling(velocity - oldest.Velocity, now - oldest.Time, self.gravity)
	change = withoutThrust(change, now - oldest.Time, acceleration or 0)
	-- Se o servidor engasga, a medida cobre mais tempo, e uma curva suave pareceria batida.
	change *= math.min(1, 1.5 * window / math.max(now - oldest.Time, 1e-6))
	local peak = self.peak
	if not peak then
		if change.Magnitude > VehicleConfig.Damage.SafeImpact then
			self.peak = change
			self.peakStart = now
		end
		return nil
	end
	-- A batida pode levar alguns quadros: vale o pior momento.
	if change.Magnitude > peak.Magnitude then
		self.peak = change
		peak = change
	end
	if now - self.peakStart < window then
		return nil
	end
	self.peak = nil
	self.samples = { { Time = now, Velocity = velocity } }
	return peak
end

-- Até until, nenhuma mudança conta como batida: uma explosão acabou de jogar o veículo longe.
function Detector.ignore(self: Detector, untilTime: number)
	self.blindUntil = math.max(self.blindUntil, untilTime)
	self.samples, self.peak = {}, nil
end

-- O obstáculo está no lado contrário à mudança de velocidade: quem está mais para lá sofre mais.
function ImpactModel.damage(bodies: { [string]: Body }, change: Vector3): { [string]: number }
	local config = VehicleConfig.Damage
	local result: { [string]: number } = {}
	local strength = (change.Magnitude - config.SafeImpact) * config.DamagePerSpeed
	if strength <= 0 then
		return result
	end
	local shake = if change.Magnitude > config.ShakeImpact then config.Shake else 0
	local toObstacle = -change.Unit
	local reachOf: { [string]: number } = {}
	local contact = -math.huge
	for id, body in bodies do
		local reach = body.CFrame.Position:Dot(toObstacle)
			+ BuildGeometry.extentAlong(body.CFrame, body.Size, toObstacle)
		reachOf[id] = reach
		contact = math.max(contact, reach)
	end
	for id, reach in reachOf do
		local share = math.max(shake, 1 - (contact - reach) / config.Reach)
		if share > 0 then
			result[id] = strength * share
		end
	end
	return result
end

return ImpactModel
