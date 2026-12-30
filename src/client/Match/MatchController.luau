--[[
	Mostra a partida ao jogador: lê os atributos que o servidor publica e pede para entrar, sair e
	repetir. Não decide nada da corrida.
]]
local HttpService = game:GetService("HttpService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)
local Texts = require(ReplicatedStorage.Shared.Config.Texts)
local Sounds = require(script.Parent.Parent.Effects.Sounds)
local ClientNet = require(script.Parent.Parent.Net.ClientNet)
local MatchUI = require(script.Parent.Parent.UI.MatchUI)

local METERS_PER_STUD = 0.28 -- a mesma escala do velocímetro
local REFRESH_SECONDS = 0.1
local ATTRIBUTE_DELAY = 0.15
local ALARM_BEEPS, ALARM_EVERY = 5, 0.45

local MatchController = {}

local player = Players.LocalPlayer
local translate = Texts.translator(LocalizationService.RobloxLocaleId)
local board: Instance
local ui: MatchUI.MatchUI
local isBusy = false
local lastCount = 0
local resultsMode: string? = nil

local function clock(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

local function raceTime(seconds: number): string
	return string.format("%d:%04.1f", seconds // 60, seconds % 60)
end

local function meters(studs: number): string
	return `{math.round(studs * METERS_PER_STUD)} m`
end

-- Troca %s, na ordem, pelos valores.
local function fill(key: string, ...: any): string
	local values = table.pack(...)
	local index = 0
	return (string.gsub(translate(key), "%%s", function()
		index += 1
		return tostring(values[index])
	end))
end

local function get(name: string): any
	return player:GetAttribute(name)
end

local function remaining(): number
	local endsAt = board:GetAttribute("EndsAt") :: number?
	return if endsAt then endsAt - workspace:GetServerTimeNow() else 0
end

local function raceLength(): number
	return (board:GetAttribute("RaceLength") :: number?) or 0
end

local function modeName(): string
	return translate(if board:GetAttribute("Mode") == "ScrapCart" then "match.modeCart" else "match.modeRace")
end

local function describe(): string
	local phase, role = board:GetAttribute("Phase"), get("MatchRole")
	local count = board:GetAttribute("PlayerCount") or 0
	if role ~= "Playing" then
		if role == "Queued" and phase == "Waiting" and get("MatchMode") == board:GetAttribute("Mode") then
			return fill("match.waiting", modeName(), clock(remaining()), count, MatchConfig.MaxPlayers)
		elseif role == "Queued" then
			return translate("match.nextOne")
		elseif phase == "Waiting" then
			return fill("match.open", modeName(), clock(remaining()), count)
		elseif phase == "Building" or phase == "Countdown" or phase == "Racing" then
			return translate("match.running")
		end
		return ""
	elseif phase == "Building" then
		return `{fill("match.building", clock(remaining()), count)}\n{translate(`course.{board:GetAttribute("Course")}`)}`
	elseif phase == "Countdown" then
		return translate("match.lineUp")
	elseif get("RaceStatus") == "Racing" and get("MatchMode") == "ScrapCart" then
		local run, best = (get("RaceDistance") :: number?) or 0, (get("RaceBest") :: number?) or 0
		return fill(
			"match.cart",
			board:GetAttribute("Attempt"),
			board:GetAttribute("Attempts"),
			get("RacePlace") or 1,
			board:GetAttribute("RacerCount") or 1,
			meters(run),
			meters(raceLength()),
			meters(math.max(run, best))
		)
	elseif get("RaceStatus") == "Racing" then
		local startedAt = (board:GetAttribute("StartedAt") :: number?) or workspace:GetServerTimeNow()
		local left = math.max(0, raceLength() - ((get("RaceDistance") :: number?) or 0))
		local laps = (board:GetAttribute("Laps") :: number?) or 1
		local text = fill(
			"match.racing",
			get("RacePlace") or 1,
			board:GetAttribute("RacerCount") or 1,
			meters(left),
			raceTime(math.max(0, workspace:GetServerTimeNow() - startedAt))
		)
		if laps > 1 then
			local lap = ((get("RaceDistance") :: number?) or 0) // (board:GetAttribute("LapLength") :: number) + 1
			text ..= `\n{fill("match.lap", math.min(lap, laps), laps)}`
		end
		return text
	end
	local isLast = board:GetAttribute("Attempt") == board:GetAttribute("Attempts")
	return translate(if isLast then "match.watching" else "match.nextAttempt")
end

local function refresh()
	local phase, role = board:GetAttribute("Phase"), get("MatchRole")
	local mainText: string? = nil
	if role == nil then
		mainText = translate("match.join")
	elseif role == "Queued" then
		mainText = translate("match.leaveQueue")
	elseif phase == "Building" then
		mainText = translate("match.leave")
	end
	local canSkip = RunService:IsStudio() and role ~= nil and (phase == "Waiting" or phase == "Building")
	ui:render(mainText, role ~= nil, canSkip, describe())

	-- Contagem da largada.
	if phase == "Countdown" and role == "Playing" then
		local count = math.ceil(remaining())
		if count ~= lastCount and count >= 1 and count <= 3 then
			ui:announce(tostring(count), true)
		end
		lastCount = count
	end
end

local function request(name: string, ...: any): boolean
	if isBusy then
		return false
	end
	isBusy = true
	local ok, reason = ClientNet.request(name, ...)
	isBusy = false
	if not ok then
		ui:announce(translate(`error.{reason}`), false)
	end
	refresh()
	return ok
end

local function onStatusChanged()
	-- O motivo e a posição podem chegar um instante depois da situação.
	task.wait(ATTRIBUTE_DELAY)
	local status = get("RaceStatus")
	if status == "Finished" then
		ui:announce(fill("match.finished", get("RacePlace") or 1), true)
	elseif status == "Out" and get("RaceReason") == "Stopped" then
		ui:announce(fill("match.stopped", meters(get("RaceDistance") or 0)), true)
	elseif status == "Out" then
		ui:announce(`{translate("match.out")}\n{translate(`out.{get("RaceReason")}`)}`, false)
	end
end

local function showResults()
	local json = board:GetAttribute("Results") :: string?
	if not json or json == "" then
		return
	end
	local wasThere = false
	local rows = {}
	for place, result in HttpService:JSONDecode(json) do
		local isOwn = result.UserId == player.UserId
		wasThere = wasThere or isOwn
		rows[place] = {
			Place = `{place}º`,
			Name = result.Name,
			Detail = if result.Status == "Finished" then translate("match.arrived") else translate(`out.{result.Reason}`),
			Distance = meters(result.Distance),
			Time = raceTime(result.Time),
			Reward = `+{result.Reward}`,
			IsOwn = isOwn,
		}
	end
	-- Quem não correu não precisa ver.
	if wasThere then
		resultsMode = board:GetAttribute("Mode") :: string?
		ui:showResults({
			Place = "",
			Name = translate("column.name"),
			Detail = translate("column.result"),
			Distance = translate("drive.distance"),
			Time = translate("column.time"),
			Reward = translate("column.scrap"),
			IsOwn = false,
		}, rows)
	end
end

local function onPhaseChanged()
	local phase = board:GetAttribute("Phase")
	if phase == "Results" then
		showResults()
	elseif phase == "Building" or phase == "Countdown" then
		ui:hideResults()
	end
	if get("MatchRole") == "Playing" then
		if phase == "Building" then
			ui:announce(translate(if get("MatchMode") == "ScrapCart" then "match.startCart" else "match.startBuilding"), true)
		elseif phase == "Countdown" and board:GetAttribute("Mode") == "ScrapCart" then
			ui:announce(fill("match.attempt", board:GetAttribute("Attempt"), board:GetAttribute("Attempts")), true)
		elseif phase == "Racing" and get("RaceStatus") == "Racing" then
			ui:announce(translate("match.go"), true)
		end
	end
	refresh()
end

-- O aviso de um evento: texto na tela e alarme.
local function onEvent()
	if get("RaceStatus") ~= "Racing" then
		return
	end
	ui:announce(translate(`event.{board:GetAttribute("EventKind")}`), false)
	for _ = 1, ALARM_BEEPS do
		local camera = workspace.CurrentCamera :: Camera
		Sounds.play("alarm", camera.CFrame.Position, 1.5, 0.7)
		task.wait(ALARM_EVERY)
	end
end

function MatchController.start()
	board = ReplicatedStorage:WaitForChild("Match")
	ui = MatchUI.new(translate, {
		main = function()
			request(if get("MatchRole") == nil then "JoinMatch" else "LeaveMatch")
		end,
		cart = function()
			request("JoinMatch", "ScrapCart")
		end,
		skip = function()
			request("SkipPhase")
		end,
		again = function()
			-- Repete o modo que acabou de jogar.
			if get("MatchRole") ~= nil or request("JoinMatch", resultsMode) then
				ui:hideResults()
			end
		end,
		close = function()
			ui:hideResults()
		end,
	})
	board:GetAttributeChangedSignal("Phase"):Connect(onPhaseChanged)
	board:GetAttributeChangedSignal("EventCount"):Connect(onEvent)
	player:GetAttributeChangedSignal("RaceStatus"):Connect(onStatusChanged)
	refresh()
	while true do
		task.wait(REFRESH_SECONDS)
		refresh()
	end
end

return MatchController
