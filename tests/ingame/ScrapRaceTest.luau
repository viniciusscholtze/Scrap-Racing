-- Só no arquivo de teste: corre no ferro-velho, com voltas, atalho e eventos.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ScrapRaceConfig = require(ReplicatedStorage.Shared.Config.ScrapRaceConfig)
local ScrapRaceLayout = require(ReplicatedStorage.Shared.Race.ScrapRaceLayout)

local ScrapRaceTest = {}

local SEED = 7

type Tools = {
	Test: (string, () -> ()) -> (),
	WaitUntil: (string, number, () -> any) -> any,
	Request: (string, ...any) -> any,
	Lines: { string },
	Vehicle: () -> any,
}

function ScrapRaceTest.run(tools: Tools)
	local waitUntil, request = tools.WaitUntil, tools.Request
	local player = Players.LocalPlayer
	local input: any = UserInputService:CreateVirtualInput()
	local gui: any = player.PlayerGui:WaitForChild("MatchUI")
	local board: any = ReplicatedStorage:WaitForChild("Match")
	local setup = ReplicatedStorage:WaitForChild("TestSetup") :: RemoteFunction
	local counts: { [string]: number } = {};
	(ReplicatedStorage:WaitForChild("Effects") :: RemoteEvent).OnClientEvent:Connect(function(kind: string)
		counts[kind] = (counts[kind] or 0) + 1
	end)

	local function log(text: string)
		table.insert(tools.Lines, `     {text}`)
	end
	local function phase(name: string, seconds: number)
		waitUntil(`fase {name}, está em {board:GetAttribute("Phase")}`, seconds, function()
			return board:GetAttribute("Phase") == name
		end)
	end
	local function begin(event: string): (any, BasePart)
		-- Uma corrida que falhou no meio não pode derrubar a seguinte.
		if player:GetAttribute("MatchRole") then
			pcall(request, "LeaveMatch")
			waitUntil("sair da partida", 15, function()
				return player:GetAttribute("MatchRole") == nil
			end)
		end
		waitUntil("vaga livre", 8, function()
			return (workspace :: any).TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`) == nil
		end)
		setup:InvokeServer({ Course = "Scrapyard", Seed = SEED, Event = event })
		request("LoadCar", "ready1")
		request("JoinMatch")
		phase("Waiting", 5)
		request("SkipPhase")
		phase("Building", 5)
		request("SkipPhase")
		phase("Racing", 15)
		local vehicle = tools.Vehicle()
		return vehicle, vehicle:WaitForChild("DriverSeat")
	end
	local function giveUp()
		request("LeaveMatch")
		phase("Results", 10)
		gui.Results.Visible = false
	end

	tools.Test("ferro-velho: uma volta dirigindo, o atalho, três voltas e a chegada", function()
		local layout = ScrapRaceLayout.generate(SEED)
		table.clear(counts)
		local vehicle, seat = begin("Tower")
		local scenery = workspace:WaitForChild("ScrapRace")
		log(string.format("volta de %.0f, corrida de %.0f, %d obstáculos, %d peças no cenário; montagem até a largada ok", layout.LapLength, board:GetAttribute("RaceLength"), #layout.Obstacles, #scenery:GetDescendants()))
		assert(math.abs(board:GetAttribute("RaceLength") - layout.LapLength * 3) < 1, "o cliente e o servidor têm pistas diferentes")

		local held: { [Enum.KeyCode]: boolean } = {}
		local function set(code: Enum.KeyCode, isDown: boolean)
			if (held[code] or false) ~= isDown then
				held[code] = isDown
				input:SendKey(isDown, code)
			end
		end
		-- Por onde passar em cada obstáculo.
		local function sideAt(along: number, side: number): number
			for _, obstacle in layout.Obstacles do
				local at = obstacle.At
				-- A bifurcação é comprida; dos outros dá para sair logo.
				local reach = if obstacle.Kind == "Fork" then 90 elseif obstacle.Kind == "Wrecks" then 100 else 45
				if at > along - reach and at < along + 330 then
					local kind = obstacle.Kind
					if kind == "Wrecks" then
						return 0
					elseif kind == "Barrels" then
						return obstacle.Side * -22
					elseif kind == "Boost" then
						return 0
					elseif kind == "Fork" and at < along + 200 and side * obstacle.Side > 0 then
						return obstacle.Side * 78 -- perto demais para trocar de lado: passa por fora dos barris
					end
					return obstacle.Side * -48
				end
			end
			for index, zone in layout.Zones do
				if zone > along - 60 and zone < along + 330 then
					return if index % 2 == 0 then -50 else 50
				end
			end
			return 0
		end
		local along, nextLog, resendAt = ScrapRaceConfig.StartLine, 0, 0
		local movedAt, reverseUntil = os.clock(), 0
		local sawWarning, warningText = false, ""
		local function drive(untilDistance: number, seconds: number)
			local began = os.clock()
			nextLog = 0
			while player:GetAttribute("RaceStatus") == "Racing" and os.clock() - began < seconds and along < untilDistance do
				RunService.Heartbeat:Wait()
				if not seat.Parent then
					break
				end
				along = layout.Path:locate(seat.Position, along, 400) or along
				local inLap = (along - ScrapRaceConfig.StartLine) % layout.LapLength + ScrapRaceConfig.StartLine
				local speed = seat.AssemblyLinearVelocity.Magnitude
				local ahead = layout.Path:frameAt(math.min(along + 60 + speed * 1.1, layout.Path.length - 5))
				local target = (ahead * CFrame.new(sideAt(inLap, layout.Path:frameAt(along):PointToObjectSpace(seat.Position).X), 0, 0)).Position
				local offset = seat.CFrame:PointToObjectSpace(Vector3.new(target.X, seat.Position.Y, target.Z))
				local angle = math.deg(math.atan2(offset.X, -offset.Z))
				local wanted = angle + math.deg(seat.AssemblyAngularVelocity.Y) * 0.35
				set(Enum.KeyCode.D, wanted > 3)
				set(Enum.KeyCode.A, wanted < -3)
				if speed > 5 then
					movedAt = os.clock()
				elseif os.clock() - movedAt > 2 then
					reverseUntil, movedAt = os.clock() + 2.5, os.clock() + 2.5
				end
				local isReversing = os.clock() < reverseUntil
				set(Enum.KeyCode.S, isReversing)
				set(Enum.KeyCode.W, not isReversing and speed < (if math.abs(angle) < 15 then 85 else 45))
				if os.clock() > resendAt then
					resendAt = os.clock() + 1
					for code, isDown in held do
						if isDown then
							input:SendKey(true, code)
						end
					end
				end
				if gui.Big.Visible and string.find(gui.Big.Text, "TOR") then
					sawWarning, warningText = true, gui.Big.Text
				end
				if os.clock() - began > nextLog then
					nextLog += 10
					log(string.format("%.0f s: %.0f, a %.0f do meio, %.0f studs/s, veículo %.0f%%", os.clock() - began, along, layout.Path:frameAt(along):PointToObjectSpace(seat.Position).X, speed, vehicle:GetAttribute("Condition") * 100))
				end
			end
			for code in held do
				set(code, false)
			end
		end
		local started = os.clock()
		drive(ScrapRaceConfig.StartLine + layout.LapLength + 150, 170)
		log(string.format("primeira volta em %.0f s; veículo %.0f%%; %s", os.clock() - started, vehicle:GetAttribute("Condition") * 100, (string.gsub(gui.Info.Text, "\n", " | "))))
		log(`aviso: {(string.gsub(warningText, "\n", " "))}; pancadas do cenário: {counts.Slam or 0}`)
		assert(player:GetAttribute("RaceStatus") == "Racing", `{player:GetAttribute("RaceStatus")} {player:GetAttribute("RaceReason")} em {along}`)
		assert(along > layout.LapLength, `parou em {along}`)
		assert(sawWarning, "sem aviso do evento")
		assert(string.find(gui.Info.Text, "2 de 3") or string.find(gui.Info.Text, "2 of 3"), gui.Info.Text)
		local fallen = 0
		for _, part in (workspace :: any).RaceEvents:GetChildren() do
			if part.Name == "EventTower" and math.abs(part.CFrame.YVector.Y) < 0.1 then
				fallen += 1
				assert(part.CanCollide, "a torre caída não é sólida")
			end
		end
		assert(fallen == 7, `{fallen} pedaços de torre no chão`)

		-- O resto aos pulos, dentro do que o juiz aceita, para o teste não durar cinco minutos.
		local function hop(frame: CFrame)
			vehicle:PivotTo(CFrame.new(0, 2.5, 0) * frame * seat.CFrame:ToObjectSpace(vehicle:GetPivot()).Rotation)
			for _, part in vehicle:GetChildren() do
				if part:IsA("BasePart") then
					part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
				end
			end
			task.wait(0.75)
		end
		local shortcut = layout.Shortcuts[2]
		local distance = along
		while distance < shortcut.From - 150 do
			distance = math.min(distance + 380, shortcut.From - 150)
			hop(ScrapRaceLayout.frameAt(layout, distance))
		end
		local lift = Vector3.new(0, ScrapRaceLayout.SurfaceY, 0)
		local line = CFrame.lookAt(shortcut.A + lift, shortcut.B + lift)
		local length = (shortcut.B - shortcut.A).Magnitude
		for _, share in { 0.3, 0.7 } do
			hop(line * CFrame.new(0, 0, -length * share))
			local expected = shortcut.From + share * (shortcut.To - shortcut.From) - ScrapRaceConfig.StartLine
			waitUntil(`o atalho contar em {share}`, 1, function()
				return math.abs(player:GetAttribute("RaceDistance") - expected) < 25
			end)
		end
		log(string.format("atalho: %.0f em vez de %.0f studs", length, shortcut.To - shortcut.From))
		distance = shortcut.To + 100
		while distance < layout.Finish - 300 do
			hop(ScrapRaceLayout.frameAt(layout, distance))
			distance += 380
		end
		assert(player:GetAttribute("RaceStatus") == "Racing", `{player:GetAttribute("RaceReason")}`)
		hop(ScrapRaceLayout.frameAt(layout, layout.Finish - 250))
		along = layout.Finish - 250
		drive(math.huge, 25)
		assert(player:GetAttribute("RaceStatus") == "Finished", `{player:GetAttribute("RaceStatus")} {player:GetAttribute("RaceReason")} em {along}`)
		phase("Results", 8)
		local row = HttpService:JSONDecode(board:GetAttribute("Results"))[1]
		assert(row.Status == "Finished" and row.Reward == 100, HttpService:JSONEncode(row))
		assert(not workspace:FindFirstChild("RaceEvents"), "sobrou um evento")
		gui.Results.Visible = false
	end)

	for event, check in {
		Blast = function()
			return (counts.Explosion or 0) >= 5
		end,
		Fall = function()
			local bales = 0
			for _, part in (workspace :: any).RaceEvents:GetChildren() do
				bales += if part.Name == "EventBale" then 1 else 0
			end
			return (counts.Slam or 0) >= 8 and bales >= 3
		end,
		Ducks = function()
			local ducks = 0
			for _, part in (workspace :: any).RaceEvents:GetChildren() do
				ducks += if part.Name == "RubberDuck" then 1 else 0
			end
			return ducks >= 15
		end,
	} do
		tools.Test(`evento {event}: avisa e acontece`, function()
			local vehicle = begin(event)
			table.clear(counts)
			waitUntil("aviso", 5, function()
				return board:GetAttribute("EventKind") == event and gui.Big.Visible and not string.find(gui.Big.Text, "event%.")
			end)
			local warnedAt = os.clock()
			waitUntil("evento", 20, check)
			log(string.format("%s: %.1f s depois do aviso; veículo %.2f", event, os.clock() - warnedAt, vehicle:GetAttribute("Condition")))
			assert(os.clock() - warnedAt > ScrapRaceConfig.Events.WarningSeconds - 1, "sem tempo para reagir")
			task.wait(1)
			giveUp()
		end)
	end
	setup:InvokeServer({})
end

return ScrapRaceTest
