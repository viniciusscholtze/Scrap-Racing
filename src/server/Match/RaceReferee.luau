--[[
	O juiz da corrida: acompanha cada veículo, decide quem chegou e quem foi eliminado e faz a
	classificação. Módulo puro: recebe posições e horários, e não toca no mundo.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)
local TrackPath = require(ReplicatedStorage.Shared.Race.TrackPath)

-- Still: parado. NoAdvance: anda, mas não avança. InvalidMove: movimento impossível.
export type Reason = "Still" | "NoAdvance" | "InvalidMove" | "Destroyed" | "GaveUp" | "Left" | "NoVehicle"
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
export type Track = { Path: TrackPath.TrackPath, HalfWidth: number, StartLine: number, Finish: number }
type Data = { track: Track, racers: { [any]: Racer }, startedAt: number }

local RaceReferee = {}
RaceReferee.__index = RaceReferee
export type RaceReferee = typeof(setmetatable({} :: Data, RaceReferee))

local EDGE = 6 -- folga para um veículo encostado no muro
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
	local progress, offset = self.track.Path:locate(position, before, REACH)
	if progress and offset <= self.track.HalfWidth + EDGE then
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
	if now - racer.StillSince >= rules.StillSeconds then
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

-- Do primeiro ao último: quem chegou, pelo tempo; depois, quem foi mais longe.
function RaceReferee.ranking(self: RaceReferee): { any }
	local ids = {}
	for id in self.racers do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		local first, second = self.racers[a], self.racers[b]
		if (first.Status == "Finished") ~= (second.Status == "Finished") then
			return first.Status == "Finished"
		elseif first.Status == "Finished" then
			return first.Time < second.Time
		end
		-- Durante a corrida vale onde cada um está; depois de eliminado, o mais longe a que chegou.
		return first.Best > second.Best
	end)
	return ids
end

-- Sucata que esse resultado vale.
function RaceReferee.reward(self: RaceReferee, id: any, place: number): number
	local racer, prizes = self.racers[id], MatchConfig.Reward
	if racer.Reason == "Left" or racer.Reason == "InvalidMove" or self:distance(id) < prizes.MinDistance then
		return 0
	elseif racer.Status ~= "Finished" then
		return prizes.Participation
	end
	return prizes.Participation + prizes.Finish + (prizes.ByPlace[place] or 0)
end

return RaceReferee
