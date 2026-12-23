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
local RaceTrack = require(ReplicatedStorage.Shared.Race.RaceTrack)
local ServerNet = require(script.Parent.Parent.Net.ServerNet)
local VehicleService = require(script.Parent.Parent.Vehicle.VehicleService)
local RaceReferee = require(script.Parent.RaceReferee)

type Phase = "Lobby" | "Waiting" | "Building" | "Countdown" | "Racing" | "Results"

local PUBLISH_SECONDS = 0.2
local RETRY_SECONDS = 2

local MatchService = {}

local board: Folder
local phase: Phase = "Lobby"
local endsAt = math.huge
local queue: { Player } = {}
local participants: { Player } = {}
local referee: RaceReferee.RaceReferee? = nil

local function setPhase(newPhase: Phase, seconds: number?)
	phase = newPhase
	endsAt = if seconds then os.clock() + seconds else math.huge
	board:SetAttribute("EndsAt", if seconds then workspace:GetServerTimeNow() + seconds else nil)
	board:SetAttribute("Phase", newPhase)
end

local function countPlayers()
	board:SetAttribute("PlayerCount", if #participants == 0 then #queue else #participants)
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

local function gather()
	setPhase("Waiting", MatchConfig.Seconds.Waiting)
	waitPhase(function()
		-- Se não há mais ninguém para esperar, começa logo. Só encurta, nunca aumenta.
		if isEveryoneQueued() and endsAt - os.clock() > MatchConfig.Seconds.WaitingFull then
			setPhase("Waiting", MatchConfig.Seconds.WaitingFull)
		end
		return #queue == 0
	end)
	while #queue > 0 and #participants < MatchConfig.MaxPlayers do
		local player = table.remove(queue, 1) :: Player
		player:SetAttribute("MatchRole", "Playing")
		table.insert(participants, player)
	end
end

local function build()
	setPhase("Building", MatchConfig.Seconds.Building)
	countPlayers()
	waitPhase(hasNoPlayers)
end

-- Leva o veículo de cada um para a largada, parado. Quem não tem veículo já começa eliminado.
local function lineUp(judge: RaceReferee.RaceReferee, racers: { Player })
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
			return RaceTrack.gridSlot(index) * CFrame.new(0, MatchConfig.Track.SpawnClearance - lowest, 0)
		end, true)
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

local function race(racers: { Player }): RaceReferee.RaceReferee
	local track = MatchConfig.Track
	local judge = RaceReferee.new({
		Path = RaceTrack.Path,
		HalfWidth = track.Width / 2,
		StartLine = track.StartLine,
		Finish = RaceTrack.Finish,
	}, os.clock())
	local isLeaving: { [Player]: boolean } = {}
	setPhase("Countdown", MatchConfig.Seconds.Countdown)
	lineUp(judge, racers)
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
	publishRacers(judge, isLeaving)
	task.wait(MatchConfig.Seconds.Leaving)
	return judge
end

local function announce(judge: RaceReferee.RaceReferee)
	local rows = {}
	for place, player in judge:ranking() do
		local racer = judge.racers[player]
		local reward = judge:reward(player, place)
		player:SetAttribute("Scrap", ((player:GetAttribute("Scrap") :: number?) or 0) + reward)
		rows[place] = {
			UserId = player.UserId,
			Name = player.DisplayName,
			Status = racer.Status,
			Reason = racer.Reason,
			Distance = math.round(judge:distance(player)),
			Time = racer.Time,
			Reward = reward,
		}
	end
	board:SetAttribute("Results", HttpService:JSONEncode(rows))
end

-- Devolve todos à oficina. Também limpa uma partida que falhou no meio.
local function endMatch(racers: { Player })
	referee = nil
	for _, player in racers do
		for _, name in { "RaceStatus", "RacePlace", "RaceDistance", "RaceReason", "RaceTime", "MatchRole" } do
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

local function join(player: Player): (boolean, any)
	if player:GetAttribute("MatchRole") then
		return false, "AlreadyInMatch"
	end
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
		return true, nil
	elseif judge and judge.racers[player] and judge.racers[player].Status == "Racing" then
		judge:eliminate(player, "GaveUp", os.clock())
		return true, nil
	elseif phase == "Building" and removeFrom(participants, player) then
		player:SetAttribute("MatchRole", nil)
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
