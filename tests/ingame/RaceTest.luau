-- Só no arquivo de teste: joga partidas inteiras, da fila aos resultados, pela tela e pelo teclado.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)
local RaceTrack = require(ReplicatedStorage.Shared.Race.RaceTrack)

local RaceTest = {}

type Tools = {
	Test: (string, () -> ()) -> (),
	WaitUntil: (string, number, () -> any) -> any,
	Request: (string, ...any) -> any,
	Refused: (string, string, ...any) -> (),
	Lines: { string },
	Plot: any,
	Vehicle: () -> any,
}

function RaceTest.run(tools: Tools)
	local waitUntil, request, refused, plot = tools.WaitUntil, tools.Request, tools.Refused, tools.Plot
	local player = Players.LocalPlayer
	local input: any = UserInputService:CreateVirtualInput()
	input.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local gui: any = player.PlayerGui:WaitForChild("MatchUI")
	local buildGui: any = player.PlayerGui.BuildUI
	local board: any = ReplicatedStorage:WaitForChild("Match")

	local function log(text: string)
		table.insert(tools.Lines, `     {text}`)
	end
	local function press(target: any)
		assert(target.Visible, `{target.Name} não está na tela`)
		local position = target.AbsolutePosition + target.AbsoluteSize / 2
		for _ = 1, 2 do -- depois de toques simulados, o Roblox às vezes ignora o primeiro clique
			local before = `{board:GetAttribute("Phase")} {player:GetAttribute("MatchRole")} {gui.Results.Visible}`
			input:SendMousePosition(position)
			task.wait(0.15)
			input:SendMouseButton(position, Enum.UserInputType.MouseButton1, true)
			task.wait(0.05)
			input:SendMouseButton(position, Enum.UserInputType.MouseButton1, false)
			task.wait(0.5)
			if before ~= `{board:GetAttribute("Phase")} {player:GetAttribute("MatchRole")} {gui.Results.Visible}` then
				return
			end
		end
	end
	local function phase(name: string, seconds: number)
		waitUntil(`fase {name}, está em {board:GetAttribute("Phase")}`, seconds, function()
			return board:GetAttribute("Phase") == name
		end)
	end
	local function results(): any
		return HttpService:JSONDecode(board:GetAttribute("Results"))
	end
	-- Do botão JOGAR até a construção.
	local function enter()
		if player:GetAttribute("MatchRole") == nil then
			request("JoinMatch")
		end
		phase("Waiting", 5)
		request("SkipPhase")
		phase("Building", 3)
	end

	-- Estes testes conhecem a pista do campo; a do ferro-velho tem os dela.
	(ReplicatedStorage:WaitForChild("TestSetup") :: RemoteFunction):InvokeServer({ Course = "Field", Event = "None" })

	tools.Test("partida: entrar e sair da fila pelo botão, e a construção dura cinco minutos", function()
		assert(string.find(gui.main.Text, "JOGAR") or string.find(gui.main.Text, "PLAY"), gui.main.Text)
		refused("NotInMatch", "LeaveMatch")
		refused("NotAllowed", "SkipPhase")
		press(gui.main)
		assert(player:GetAttribute("MatchRole") == "Queued", "não entrou na fila")
		refused("AlreadyInMatch", "JoinMatch")
		press(gui.main)
		assert(player:GetAttribute("MatchRole") == nil, "não saiu da fila")
		phase("Lobby", 3)
		press(gui.main)
		phase("Waiting", 3)
		-- Sozinho no servidor, a espera é a curta.
		phase("Building", MatchConfig.Seconds.WaitingFull + 2)
		local left = board:GetAttribute("EndsAt") - workspace:GetServerTimeNow()
		assert(left > 295 and left <= 301, `construção de {left} s`)
		task.wait(0.3)
		assert(string.find(gui.Info.Text, "[45]:%d%d"), gui.Info.Text)
		log((string.gsub(gui.Info.Text, "\n", " | ")))
		-- Construir e testar continuam funcionando nesta fase.
		request("LoadCar", "ready1")
		request("StartTest", "Land")
		tools.Vehicle()
		press(gui.main) -- sair da partida, mesmo com o teste em andamento
		assert(player:GetAttribute("MatchRole") == nil, "não saiu da partida")
		phase("Lobby", 3)
		request("StopTest")
		task.wait(0.5)
	end)

	tools.Test("partida: sem veículo já começa eliminado, e ninguém ganha Sucata", function()
		local ids = {}
		for _, part in plot.Pieces:GetChildren() do
			table.insert(ids, part:GetAttribute("PieceId"))
		end
		if #ids > 0 then
			request("RemovePieces", ids)
		end
		enter()
		request("SkipPhase")
		phase("Results", 15)
		local row = results()[1]
		assert(row.Status == "Out" and row.Reason == "NoVehicle" and row.Reward == 0, HttpService:JSONEncode(row))
		task.wait(0.3)
		assert(gui.Results.Visible, "sem tela de resultados")
		assert(string.find(gui.Big.Text, "\n") and not string.find(gui.Big.Text, "out%."), `aviso: {gui.Big.Text}`)
	end)

	tools.Test("corrida: larga parado, corre a pista inteira até a chegada e recebe o resultado", function()
		request("LoadCar", "ready1")
		-- A câmera pode estar virada para qualquer lado antes da largada.
		local camera = workspace.CurrentCamera :: Camera
		camera.CFrame = CFrame.new(camera.Focus.Position) * CFrame.Angles(0, math.rad(150), 0) * CFrame.new(0, 3, 15)
		press(gui.Results.again)
		assert(player:GetAttribute("MatchRole") == "Queued", "JOGAR DE NOVO não entrou na fila")
		phase("Building", 12)
		-- A corrida interrompe um teste em andamento.
		request("StartTest", "Land")
		tools.Vehicle()
		request("SkipPhase")
		phase("Countdown", 3)
		waitUntil("largada", 4, function()
			return plot:GetAttribute("TestPlace") == "Race" and plot:GetAttribute("Testing")
		end)
		local vehicle = tools.Vehicle()
		local seat: BasePart = vehicle:WaitForChild("DriverSeat")
		local humanoid = (player.Character :: any).Humanoid
		waitUntil("sentar", 4, function()
			return humanoid.SeatPart == seat
		end)
		local start = seat.Position
		refused("Racing", "StopTest")
		refused("Testing", "LoadCar", "ready1")
		input:SendKey(true, Enum.KeyCode.W)
		task.wait(1)
		local look = (workspace.CurrentCamera :: Camera).CFrame.LookVector
		assert(Vector3.new(look.X, 0, look.Z).Unit:Dot(seat.CFrame.LookVector) > 0.95, `a câmera não está atrás do carro: {look}`)
		assert(board:GetAttribute("Phase") == "Countdown" and (seat.Position - start).Magnitude < 0.5, "queimou a largada")
		phase("Racing", 6)
		task.wait(3)
		log(string.format("3 s de corrida: %.0f studs, %.0f studs/s, em pé %.2f", (seat.Position - start).Magnitude, seat.AssemblyLinearVelocity.Magnitude, seat.CFrame.YVector.Y))
		assert((seat.Position - start).Magnitude > 60 and seat.CFrame.YVector.Y > 0.8, "não largou")
		log((string.gsub(gui.Info.Text, "\n", " | ")))
		input:SendKey(false, Enum.KeyCode.W)

		-- Um piloto de teste: vira para o ponto da pista à frente e desvia das muretas.
		local path = RaceTrack.Path
		local began = os.clock()
		local held: { [Enum.KeyCode]: boolean } = {}
		local function set(code: Enum.KeyCode, isDown: boolean)
			if (held[code] or false) ~= isDown then
				held[code] = isDown
				input:SendKey(isDown, code)
			end
		end
		local lastCondition = 1
		local movedAt, reverseUntil, resendAt = os.clock(), 0, 0
		local along, nextLog = MatchConfig.Track.StartLine, 0
		while player:GetAttribute("RaceStatus") == "Racing" and os.clock() - began < 200 do
			RunService.Heartbeat:Wait()
			if not seat.Parent then
				break
			end
			along = path:locate(seat.Position, along, 400) or along
			local side = 0
			for _, barrier in MatchConfig.Track.Barriers do
				if barrier.At > along - 20 and barrier.At < along + 420 then
					side = if barrier.Side == 0 then 45 elseif math.abs(barrier.Side) == 60 then 0 else -barrier.Side
					break
				end
			end
			local speed = seat.AssemblyLinearVelocity.Magnitude
			local target = (path:frameAt(math.min(along + 80 + speed * 1.3, path.length - 5)) * CFrame.new(side, 0, 0)).Position
			local offset = seat.CFrame:PointToObjectSpace(Vector3.new(target.X, seat.Position.Y, target.Z))
			local angle = math.deg(math.atan2(offset.X, -offset.Z))
			-- Conta com o giro que o carro já tem; sem isso, ele ziguezagueia até rodopiar.
			local turning = -math.deg(seat.AssemblyAngularVelocity.Y)
			local wanted = angle - turning * 0.35
			set(Enum.KeyCode.D, wanted > 3)
			set(Enum.KeyCode.A, wanted < -3)
			-- Encostado no muro, dá ré por um instante, como um jogador faria.
			if speed > 5 then
				movedAt = os.clock()
			elseif os.clock() - movedAt > 2 then
				reverseUntil, movedAt = os.clock() + 1.5, os.clock() + 1.5
			end
			local isReversing = os.clock() < reverseUntil
			set(Enum.KeyCode.S, isReversing)
			set(Enum.KeyCode.W, not isReversing and speed < (if math.abs(angle) < 20 then 95 else 45))
			-- O Studio solta as teclas se a janela perde o foco: de tempos em tempos, aperta de novo.
			if os.clock() > resendAt then
				resendAt = os.clock() + 1
				for code, isDown in held do
					if isDown then
						input:SendKey(true, code)
					end
				end
			end
			local condition = vehicle:GetAttribute("Condition")
			if condition < lastCondition then
				log(string.format("dano em %.0f da pista, a %.0f do meio: %.0f studs/s, veículo %.1f%%", along, path:frameAt(along):PointToObjectSpace(seat.Position).X, speed, condition * 100))
				lastCondition = condition
			end
			if os.clock() - began > nextLog then
				nextLog += 10
				log(string.format("%.0f s: %.0f de %.0f, %.0f studs/s, em pé %.2f, veículo %.0f%%", os.clock() - began, along, path.length, speed, seat.CFrame.YVector.Y, vehicle:GetAttribute("Condition") * 100))
			end
		end
		for code in held do
			set(code, false)
		end
		assert(player:GetAttribute("RaceStatus") == "Finished", `{player:GetAttribute("RaceStatus")} {player:GetAttribute("RaceReason")} em {along}`)
		phase("Results", 8)
		local row = results()[1]
		log(string.format("chegou em %.1f s, %d studs, +%d de Sucata", row.Time, row.Distance, row.Reward))
		assert(row.Status == "Finished" and row.Distance == math.round(RaceTrack.RaceLength) and row.Reward == 100, HttpService:JSONEncode(row))
		assert(player:GetAttribute("Scrap") == 100, `Sucata: {player:GetAttribute("Scrap")}`)
		task.wait(0.8)
		assert(gui.Results.Visible and not plot:GetAttribute("Testing"), "resultado ou veículo na pista")
		assert(((player.Character :: any):GetPivot().Position - plot.Spawn.Position).Magnitude < 20, "não voltou à vaga")
		assert(#plot.Pieces:GetChildren() == 21, "a construção mudou")
		press(gui.Results.close)
		assert(not gui.Results.Visible, "o resultado não fechou")
	end)

	tools.Test("corrida: V pede confirmação para desistir, e desistir elimina", function()
		enter()
		request("SkipPhase")
		phase("Racing", 12)
		task.wait(0.5)
		local function key()
			input:SendKey(true, Enum.KeyCode.V)
			task.wait(0.05)
			input:SendKey(false, Enum.KeyCode.V)
			task.wait(0.4)
		end
		key()
		assert(player:GetAttribute("RaceStatus") == "Racing" and buildGui.Toast.Visible, "desistiu sem perguntar")
		key()
		waitUntil("eliminação", 2, function()
			return player:GetAttribute("RaceReason") == "GaveUp"
		end)
		phase("Results", 8)
		assert(results()[1].Reward == 0, "ganhou Sucata sem correr")
	end)

	tools.Test("corrida: parado por 30 segundos é eliminado", function()
		enter()
		request("SkipPhase")
		phase("Racing", 12)
		local began = os.clock()
		waitUntil("eliminação", 40, function()
			return player:GetAttribute("RaceReason") == "Still"
		end)
		log(string.format("eliminado depois de %.1f s", os.clock() - began))
		assert(os.clock() - began > 28, "cedo demais")
		phase("Results", 8)
	end)

	tools.Test("corrida: sair da pista de repente é movimento impossível", function()
		enter()
		request("SkipPhase")
		phase("Racing", 12)
		task.wait(0.5)
		local vehicle = tools.Vehicle()
		vehicle:PivotTo(RaceTrack.gridSlot(1) + Vector3.new(-1900, 5, 0))
		waitUntil("eliminação", 5, function()
			return player:GetAttribute("RaceReason") == "InvalidMove"
		end)
		phase("Results", 8)
		press(gui.Results.close)
	end)
end

return RaceTest
