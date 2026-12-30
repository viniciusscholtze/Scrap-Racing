--[[
	Conduz as partidas, uma de cada vez: espera, construção, corrida e resultados. Quem não está na
	partida continua livre na oficina, que por enquanto faz o papel do lobby.
	O que a tela precisa saber vai por atributos: a fase, na pasta Match; a situação de cada um, no Player.
]]
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)
local BuildService = require(script.Parent.Parent.Build.BuildService)
local BuildState = require(script.Parent.Parent.Build.BuildState)
local ServerNet = require(script.Parent.Parent.Net.ServerNet)
local VehicleService = require(script.Parent.Parent.Vehicle.VehicleService)
local Courses = require(script.Parent.Courses)
local EventDirector = require(script.Parent.EventDirector)
local MatchModes = require(script.Parent.MatchModes)
local RaceReferee = require(script.Parent.RaceReferee)

type Phase = "Lobby" | "Waiting" | "Building" | "Countdown" | "Racing" | "Results"

local PUBLISH_SECONDS = 0.2
local RETRY_SECONDS = 2
local LEAVING_SLACK = 0.5

local MatchService = {}

local board: Folder
local phase: Phase = "Lobby"
local endsAt = math.huge
local queue: { Player } = {}
local participants: { Player } = {}
local mode: MatchModes.Mode = MatchModes.Motorized
local referee: RaceReferee.RaceReferee? = nil
local course: Courses.Course
local events: EventDirector.EventDirector? = nil
local lastCourse: { [string]: string } = {} -- modo -> lugar da última corrida
local random = Random.new()

local function setPhase(newPhase: Phase, seconds: number?)
	phase = newPhase
	endsAt = if seconds then os.clock() + seconds else math.huge
	board:SetAttribute("EndsAt", if seconds then workspace:GetServerTimeNow() + seconds else nil)
	board:SetAttribute("Phase", newPhase)
end

local function wants(player: Player): boolean
	return player:GetAttribute("MatchMode") == mode.Id
end

-- Quantos da fila esperam pelo modo desta partida.
local function countWaiting(): number
	local count = 0
	for _, player in queue do
		count += if wants(player) then 1 else 0
	end
	return count
end

local function countPlayers()
	board:SetAttribute("PlayerCount", if #participants == 0 then countWaiting() else #participants)
end

local function setMode(id: string)
	mode = MatchModes[id]
	board:SetAttribute("Mode", id)
	board:SetAttribute("Attempts", mode.Attempts)
end

-- Só o servidor do arquivo de teste escreve estes atributos; um jogador não consegue.
local function forTests(name: string): any
	return if RunService:IsStudio() then board:GetAttribute(`Test{name}`) else nil
end

-- Sorteia o lugar da corrida, sem repetir o anterior, e o monta. A primeira de cada modo é no primeiro da lista.
local function prepareCourse()
	local options = {}
	for _, id in mode.Courses do
		if id ~= lastCourse[mode.Id] or #mode.Courses == 1 then
			table.insert(options, id)
		end
	end
	local id = forTests("Course") or if lastCourse[mode.Id] then options[random:NextInteger(1, #options)] else options[1]
	if not table.find(mode.Courses, id) then
		id = options[1]
	end
	lastCourse[mode.Id] = id
	course = Courses.create(id, forTests("Seed") or random:NextInteger(1, 1000000))
	course.build()
	local length = course.Track.Finish - course.Track.StartLine
	board:SetAttribute("RaceLength", length)
	board:SetAttribute("Laps", course.Laps)
	board:SetAttribute("LapLength", length / course.Laps)
	board:SetAttribute("Course", id)
end

-- Espera a fase acabar, ou shouldStop avisar que não há mais o que esperar.
local function waitPhase(shouldStop: () -> boolean)
	while os.clock() < endsAt and not shouldStop() do
		task.wait(0.1)
	end
end

local function removeFrom(list: { Player }, player: Player): boolean
	local index = table.find(list, player)
	if index then
		table.remove(list, index)
		countPlayers()
	end
	return index ~= nil
end

local function hasNoPlayers(): boolean
	return #participants == 0
end

local function isEveryoneQueued(): boolean
	return #queue >= math.min(MatchConfig.MaxPlayers, #Players:GetPlayers())
end

-- A partida é do modo de quem está há mais tempo na fila. Os outros esperam a próxima.
local function gather()
	setMode(queue[1]:GetAttribute("MatchMode") :: string)
	countPlayers()
	setPhase("Waiting", MatchConfig.Seconds.Waiting)
	waitPhase(function()
		-- Se não há mais ninguém para esperar, começa logo. Só encurta, nunca aumenta.
		if isEveryoneQueued() and endsAt - os.clock() > MatchConfig.Seconds.WaitingFull then
			setPhase("Waiting", MatchConfig.Seconds.WaitingFull)
		end
		return countWaiting() == 0
	end)
	for _, player in table.clone(queue) do
		if wants(player) and #participants < MatchConfig.MaxPlayers then
			removeFrom(queue, player)
			player:SetAttribute("MatchRole", "Playing")
			table.insert(participants, player)
		end
	end
end

local function build()
	prepareCourse()
	setPhase("Building", MatchConfig.Seconds.Building)
	countPlayers()
	for _, player in participants do
		BuildService.setMotorless(player, mode.IsMotorless)
	end
	waitPhase(hasNoPlayers)
end

-- A construção de cada um como estava na primeira largada: entre as tentativas, nada muda.
type Builds = { [Player]: BuildState.BuildState }

-- Leva o veículo de cada um para a largada, parado. Quem não tem veículo já começa eliminado.
local function lineUp(judge: RaceReferee.RaceReferee, racers: { Player }, builds: Builds)
	for _, player in racers do
		player:SetAttribute("RaceStatus", "Racing") -- a partir daqui, não dá para começar outro teste
	end
	for index, player in racers do
		VehicleService.remove(player)
		if player.Parent ~= Players then
			judge:add(player, nil)
			judge.racers[player].Reason = "Left"
			continue
		end
		local isReady = VehicleService.launch(player, "Race", function(_, lowest)
			return course.gridSlot(index) * CFrame.new(0, course.Clearance - lowest, 0)
		end, { State = builds[player], IsHeld = true, IsUnpowered = mode.IsMotorless })
		local vehicle = VehicleService.get(player)
		judge:add(player, if isReady and vehicle then vehicle.Parts[vehicle.CoreId].Position else nil)
	end
end

local function getCondition(player: Player): (Vector3?, RaceReferee.Reason?)
	local vehicle = VehicleService.get(player)
	local core = if vehicle then vehicle.Parts[vehicle.CoreId] else nil
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if player.Parent ~= Players then
		return nil, "Left"
	elseif not core or not core.Parent then
		return nil, "Destroyed"
	elseif not humanoid or humanoid.Health <= 0 then
		return nil, "GaveUp" -- reiniciar o personagem é abandonar o veículo
	end
	return core.Position, nil
end

-- Mostra a situação de cada um e tira da pista, depois de um instante, quem já terminou.
local function publishRacers(judge: RaceReferee.RaceReferee, isLeaving: { [Player]: boolean })
	for place, player in judge:ranking() do
		local racer = judge.racers[player]
		player:SetAttribute("RacePlace", place)
		player:SetAttribute("RaceDistance", math.round(judge:distance(player)))
		player:SetAttribute("RaceReason", racer.Reason)
		player:SetAttribute("RaceStatus", racer.Status)
		if racer.Status ~= "Racing" and not isLeaving[player] then
			isLeaving[player] = true
			player:SetAttribute("RaceTime", racer.Time)
			local vehicle = VehicleService.get(player)
			if vehicle then
				task.delay(MatchConfig.Seconds.Leaving, VehicleService.remove, player, vehicle)
			end
		end
	end
end

-- Uma largada, até o último chegar ou ser eliminado.
local function runAttempt(racers: { Player }, builds: Builds): RaceReferee.RaceReferee
	local judge = RaceReferee.new(course.Track, os.clock())
	local isLeaving: { [Player]: boolean } = {}
	if events then
		events.clear()
	end
	local director = EventDirector.new(course, board, function()
		local cores = {}
		for _, player in racers do
			local vehicle = VehicleService.get(player)
			local core = if vehicle then vehicle.Parts[vehicle.CoreId] else nil
			if core and core.Parent and judge.racers[player].Status == "Racing" then
				table.insert(cores, core)
			end
		end
		return cores
	end, forTests("Event"))
	events = director
	setPhase("Countdown", MatchConfig.Seconds.Countdown)
	lineUp(judge, racers, builds)
	referee = judge
	board:SetAttribute("RacerCount", #racers)
	publishRacers(judge, isLeaving)
	waitPhase(function()
		return judge:isOver()
	end)

	judge:begin(os.clock())
	for _, player in racers do
		if judge.racers[player].Status == "Racing" then
			VehicleService.release(player)
		end
	end
	setPhase("Racing")
	board:SetAttribute("StartedAt", workspace:GetServerTimeNow())
	director.start()
	local nextPublish = 0
	while not judge:isOver() do
		RunService.Heartbeat:Wait()
		local now = os.clock()
		for _, player in racers do
			if judge.racers[player].Status == "Racing" then
				local position, reason = getCondition(player)
				if position then
					judge:sample(player, now, position)
				elseif reason then
					judge:eliminate(player, reason, now)
				end
			end
		end
		if now >= nextPublish then
			nextPublish = now + PUBLISH_SECONDS
			publishRacers(judge, isLeaving)
		end
	end
	director.stop()
	publishRacers(judge, isLeaving)
	-- A folga dá tempo de o último veículo sair antes de outra largada.
	task.wait(MatchConfig.Seconds.Leaving + LEAVING_SLACK)
	return judge
end

-- Todas as tentativas, uma atrás da outra. De cada um, vale a melhor.
local function race(racers: { Player }): { [any]: RaceReferee.Outcome }
	local builds: Builds = {}
	for _, player in racers do
		local state = BuildService.getState(player)
		builds[player] = if state then state:copy() else nil :: any
	end
	VehicleService.reserveHill(course.Id == "Hill")
	local best: { [any]: RaceReferee.Outcome } = {}
	for attempt = 1, mode.Attempts do
		board:SetAttribute("Attempt", attempt)
		local judge = runAttempt(racers, builds)
		for _, player in racers do
			local outcome = judge:outcome(player)
			if not best[player] or RaceReferee.isBetter(outcome, best[player]) then
				best[player] = outcome
			end
			player:SetAttribute("RaceBest", math.round(best[player].Distance))
		end
	end
	return best
end

local function announce(outcomes: { [any]: RaceReferee.Outcome })
	local rows = {}
	for place, player in RaceReferee.rank(outcomes) do
		local outcome = outcomes[player]
		local reward = RaceReferee.reward(outcome, place)
		player:SetAttribute("Scrap", ((player:GetAttribute("Scrap") :: number?) or 0) + reward)
		rows[place] = {
			UserId = player.UserId,
			Name = player.DisplayName,
			Status = outcome.Status,
			Reason = outcome.Reason,
			Distance = math.round(outcome.Distance),
			Time = outcome.Time,
			Reward = reward,
		}
	end
	board:SetAttribute("Results", HttpService:JSONEncode(rows))
end

-- Devolve todos à oficina. Também limpa uma partida que falhou no meio.
local function endMatch(racers: { Player })
	referee = nil
	if events then
		events.clear()
		events = nil
	end
	VehicleService.reserveHill(false)
	for _, player in racers do
		BuildService.setMotorless(player, false)
		for _, name in { "RaceStatus", "RacePlace", "RaceDistance", "RaceReason", "RaceTime", "RaceBest", "MatchRole", "MatchMode" } do
			player:SetAttribute(name, nil)
		end
		task.spawn(function()
			local vehicle = VehicleService.get(player)
			if vehicle then
				VehicleService.remove(player, vehicle)
			end
		end)
	end
	table.clear(participants)
end

local function runMatch()
	setPhase("Lobby")
	countPlayers()
	while #queue == 0 do
		task.wait(0.1)
	end
	gather()
	if hasNoPlayers() then
		return
	end
	build()
	if hasNoPlayers() then
		return
	end
	local racers = table.clone(participants)
	announce(race(racers))
	endMatch(racers)
	setPhase("Results", MatchConfig.Seconds.Results)
	waitPhase(function()
		-- Se todos já pediram para repetir, não há por que esperar.
		return #queue > 0 and isEveryoneQueued()
	end)
end

local function join(player: Player, wanted: string?): (boolean, any)
	if player:GetAttribute("MatchRole") then
		return false, "AlreadyInMatch"
	end
	player:SetAttribute("MatchMode", wanted or "Motorized")
	player:SetAttribute("MatchRole", "Queued")
	table.insert(queue, player)
	countPlayers()
	return true, nil
end

-- Sai da fila, da construção ou da corrida.
local function leave(player: Player): (boolean, any)
	local judge = referee
	if removeFrom(queue, player) then
		player:SetAttribute("MatchRole", nil)
		player:SetAttribute("MatchMode", nil)
		return true, nil
	elseif judge and judge.racers[player] and judge.racers[player].Status == "Racing" then
		judge:eliminate(player, "GaveUp", os.clock())
		return true, nil
	elseif phase == "Building" and removeFrom(participants, player) then
		BuildService.setMotorless(player, false)
		player:SetAttribute("MatchRole", nil)
		player:SetAttribute("MatchMode", nil)
		return true, nil
	end
	return false, "NotInMatch"
end

-- Só existe no Studio, para não esperar cinco minutos a cada teste.
local function skipPhase(): (boolean, any)
	if not RunService:IsStudio() or (phase ~= "Waiting" and phase ~= "Building") then
		return false, "NotAllowed"
	end
	endsAt = os.clock()
	return true, nil
end

function MatchService.start()
	board = Instance.new("Folder")
	board.Name = "Match"
	board:SetAttribute("Phase", "Lobby")
	setMode("Motorized")
	board.Parent = ReplicatedStorage
	ServerNet.handle("JoinMatch", join)
	ServerNet.handle("LeaveMatch", leave)
	ServerNet.handle("SkipPhase", skipPhase)
	Players.PlayerRemoving:Connect(function(player)
		removeFrom(queue, player)
		local judge = referee
		if judge then
			judge:eliminate(player, "Left", os.clock())
		else
			removeFrom(participants, player)
		end
	end)
	task.spawn(function()
		while true do
			local ok, message = pcall(runMatch)
			if not ok then
				warn(`[MatchService] partida interrompida: {message}`)
				endMatch(table.clone(participants))
				task.wait(RETRY_SECONDS)
			end
		end
	end)
end

return MatchService
