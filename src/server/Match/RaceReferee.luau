--[[
	O juiz da corrida: acompanha cada veículo, decide quem chegou e quem foi eliminado e faz a
	classificação. Módulo puro: recebe posições e horários, e não toca no mundo.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)
local TrackPath = require(ReplicatedStorage.Shared.Race.TrackPath)

-- Still: parado. Stopped: no plano, sem motor, não anda mais. NoAdvance: anda, mas não avança. InvalidMove: movimento impossível.
export type Reason = "Still" | "Stopped" | "NoAdvance" | "InvalidMove" | "Destroyed" | "GaveUp" | "Left" | "NoVehicle"
export type Racer = {
	Status: "Racing" | "Finished" | "Out",
	Reason: Reason?,
	-- Lugar na pista agora, e o mais longe a que já chegou.
	Progress: number,
	Best: number,
	-- Segundos desde a largada até a chegada ou a eliminação.
	Time: number,
	LastPosition: Vector3,
	LastSample: number,
	Budget: number,
	StillPosition: Vector3,
	StillSince: number,
	AdvanceMark: number,
	AdvanceSince: number,
}
-- RestBelowY: abaixo desta altura é plano, e um carrinho sem motor que parou não anda mais.
-- Shortcuts: caminhos em linha reta, de A a B, que valem da distância From à To da pista.
export type Shortcut = { From: number, To: number, A: Vector3, B: Vector3, HalfWidth: number }
export type Track = { Path: TrackPath.TrackPath, HalfWidth: number, StartLine: number, Finish: number, RestBelowY: number?, Shortcuts: { Shortcut }? }
-- O que ficou de uma tentativa. Distance conta da linha de largada.
export type Outcome = { Status: "Racing" | "Finished" | "Out", Reason: Reason?, Distance: number, Time: number }
type Data = { track: Track, racers: { [any]: Racer }, startedAt: number }

local RaceReferee = {}
RaceReferee.__index = RaceReferee
export type RaceReferee = typeof(setmetatable({} :: Data, RaceReferee))

local EDGE = 6 -- folga para um veículo encostado no muro
local MOUTH = 200 -- até esta distância antes da boca, dá para entrar no atalho
-- Quando a conexão engasga, a posição chega aos pulos: até isto de atraso é tolerado.
local MAX_LAG = 1
-- O quanto da pista é examinado em volta do veículo: o mais longe a que ele pode ter ido.
local REACH = MatchConfig.Elimination.MaxSpeed * MAX_LAG

function RaceReferee.new(track: Track, startedAt: number): RaceReferee
	return setmetatable({ track = track, racers = {}, startedAt = startedAt }, RaceReferee)
end

-- position é nil para quem não tem veículo: já entra eliminado.
function RaceReferee.add(self: RaceReferee, id: any, position: Vector3?)
	local place = position or Vector3.zero
	local progress = if position then self.track.Path:locate(position, self.track.StartLine, REACH) else nil
	local start = progress or 0
	self.racers[id] = {
		Status = if position then "Racing" else "Out",
		Reason = if position then nil else "NoVehicle",
		Progress = start,
		Best = start,
		Time = 0,
		LastPosition = place,
		LastSample = self.startedAt,
		Budget = MatchConfig.Elimination.MaxSpeed * MAX_LAG,
		StillPosition = place,
		StillSince = self.startedAt,
		AdvanceMark = start,
		AdvanceSince = self.startedAt,
	}
end

-- A largada: os relógios de todos começam agora.
function RaceReferee.begin(self: RaceReferee, now: number)
	self.startedAt = now
	for _, racer in self.racers do
		if racer.Status == "Racing" then
			racer.LastSample, racer.StillSince, racer.AdvanceSince = now, now, now
		end
	end
end

function RaceReferee.eliminate(self: RaceReferee, id: any, reason: Reason, now: number)
	local racer = self.racers[id]
	if racer and racer.Status == "Racing" then
		racer.Status = "Out"
		racer.Reason = reason
		racer.Time = math.max(0, now - self.startedAt)
	end
end

-- Em que distância da pista o veículo está, ou nil se está fora dela. before: onde estava há um instante.
local function findProgress(track: Track, position: Vector3, before: number): number?
	local progress, offset = track.Path:locate(position, before, REACH)
	if progress and offset <= track.HalfWidth + EDGE then
		return progress
	end
	local point = Vector3.new(position.X, 0, position.Z)
	for _, shortcut in track.Shortcuts or {} do
		if before > shortcut.From - MOUTH and before < shortcut.To + EDGE then
			local way = shortcut.B - shortcut.A
			local share = math.clamp((point - shortcut.A):Dot(way) / way:Dot(way), 0, 1)
			if (shortcut.A + way * share - point).Magnitude <= shortcut.HalfWidth + EDGE then
				return shortcut.From + share * (shortcut.To - shortcut.From)
			end
		end
	end
	return nil
end

-- Chamado a cada quadro com a posição do veículo.
function RaceReferee.sample(self: RaceReferee, id: any, now: number, position: Vector3)
	local racer = self.racers[id]
	if not racer or racer.Status ~= "Racing" then
		return
	end
	local rules = MatchConfig.Elimination
	local elapsed = now - racer.LastSample

	racer.Budget = math.min(racer.Budget + rules.MaxSpeed * elapsed, rules.MaxSpeed * MAX_LAG)
	racer.Budget -= (position - racer.LastPosition).Magnitude
	-- A comparação negada também pega posições inválidas (NaN).
	if not (racer.Budget >= 0) then
		self:eliminate(id, "InvalidMove", now)
		return
	end

	local before = racer.Progress
	local progress = findProgress(self.track, position, before)
	if progress then
		racer.Progress = progress
		racer.Best = math.max(racer.Best, progress)
		local finish = self.track.Finish
		if progress >= finish then
			-- O momento exato em que cruzou, entre um quadro e outro.
			local share = if progress > before then math.clamp((finish - before) / (progress - before), 0, 1) else 1
			racer.Status = "Finished"
			racer.Best = finish
			racer.Time = racer.LastSample + elapsed * share - self.startedAt
			return
		end
	end
	racer.LastPosition = position
	racer.LastSample = now

	if (position - racer.StillPosition).Magnitude > rules.StillRadius then
		racer.StillPosition = position
		racer.StillSince = now
	end
	if racer.Best >= racer.AdvanceMark + rules.MinAdvance then
		racer.AdvanceMark = racer.Best
		racer.AdvanceSince = now
	end
	local restBelow = self.track.RestBelowY
	if restBelow and position.Y < restBelow and now - racer.StillSince >= MatchConfig.ScrapCart.RestSeconds then
		self:eliminate(id, "Stopped", now)
	elseif now - racer.StillSince >= rules.StillSeconds then
		self:eliminate(id, "Still", now)
	elseif now - racer.AdvanceSince >= rules.NoAdvanceSeconds then
		self:eliminate(id, "NoAdvance", now)
	end
end

function RaceReferee.isOver(self: RaceReferee): boolean
	for _, racer in self.racers do
		if racer.Status == "Racing" then
			return false
		end
	end
	return true
end

-- Distância da linha de largada até o mais longe a que chegou.
function RaceReferee.distance(self: RaceReferee, id: any): number
	return math.max(0, self.racers[id].Best - self.track.StartLine)
end

function RaceReferee.outcome(self: RaceReferee, id: any): Outcome
	local racer = self.racers[id]
	-- Um movimento impossível não vale distância nenhuma.
	local distance = if racer.Reason == "InvalidMove" then 0 else self:distance(id)
	return { Status = racer.Status, Reason = racer.Reason, Distance = distance, Time = racer.Time }
end

-- A ordem do documento mestre: quem chegou, depois a distância, e o tempo só para desempatar.
function RaceReferee.isBetter(a: Outcome, b: Outcome): boolean
	if (a.Status == "Finished") ~= (b.Status == "Finished") then
		return a.Status == "Finished"
	elseif a.Status ~= "Finished" and a.Distance ~= b.Distance then
		return a.Distance > b.Distance
	end
	return a.Time < b.Time
end

-- Os ids do primeiro ao último.
function RaceReferee.rank(outcomes: { [any]: Outcome }): { any }
	local ids = {}
	for id in outcomes do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return RaceReferee.isBetter(outcomes[a], outcomes[b])
	end)
	return ids
end

-- A classificação desta tentativa, com a corrida ainda em andamento ou não.
function RaceReferee.ranking(self: RaceReferee): { any }
	local outcomes = {}
	for id in self.racers do
		outcomes[id] = self:outcome(id)
	end
	return RaceReferee.rank(outcomes)
end

-- Sucata que esse resultado vale.
function RaceReferee.reward(outcome: Outcome, place: number): number
	local prizes = MatchConfig.Reward
	if outcome.Reason == "Left" or outcome.Reason == "InvalidMove" or outcome.Distance < prizes.MinDistance then
		return 0
	elseif outcome.Status ~= "Finished" then
		return prizes.Participation
	end
	return prizes.Participation + prizes.Finish + (prizes.ByPlace[place] or 0)
end

return RaceReferee
