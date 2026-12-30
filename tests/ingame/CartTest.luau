-- Só no arquivo de teste: joga o modo sem motor, com as duas tentativas, pela tela e pelo teclado.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)

local CartTest = {}

type Tools = {
	Test: (string, () -> ()) -> (),
	WaitUntil: (string, number, () -> any) -> any,
	Request: (string, ...any) -> any,
	Refused: (string, string, ...any) -> (),
	Lines: { string },
	Plot: any,
	Vehicle: () -> any,
}

function CartTest.run(tools: Tools)
	local waitUntil, request, refused, plot = tools.WaitUntil, tools.Request, tools.Refused, tools.Plot
	local player = Players.LocalPlayer
	local input: any = UserInputService:CreateVirtualInput()
	input.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local gui: any = player.PlayerGui:WaitForChild("MatchUI")
	local board: any = ReplicatedStorage:WaitForChild("Match")
	local rollBest = 0

	local function log(text: string)
		table.insert(tools.Lines, `     {text}`)
	end
	local function phase(name: string, seconds: number)
		waitUntil(`fase {name}, está em {board:GetAttribute("Phase")}`, seconds, function()
			return board:GetAttribute("Phase") == name
		end)
	end
	local function press(target: any, isDone: () -> any)
		assert(target.Visible, `{target.Name} não está na tela`)
		local position = target.AbsolutePosition + target.AbsoluteSize / 2
		for _ = 1, 3 do
			input:SendMousePosition(position)
			task.wait(0.15)
			input:SendMouseButton(position, Enum.UserInputType.MouseButton1, true)
			task.wait(0.05)
			input:SendMouseButton(position, Enum.UserInputType.MouseButton1, false)
			task.wait(0.5)
			if isDone() then
				return
			end
		end
		error(`{target.Name} não respondeu`)
	end
	local function attempt(number: number)
		waitUntil(`tentativa {number}`, 15, function()
			return board:GetAttribute("Attempt") == number and board:GetAttribute("Phase") == "Racing"
		end)
		task.wait(0.3)
	end
	-- Deixa o carrinho rolar até acabar e devolve a distância.
	local function roll(name: string): number
		local vehicle = tools.Vehicle()
		local seat: BasePart = vehicle:WaitForChild("DriverSeat")
		assert(vehicle:GetAttribute("Unpowered"), "o carrinho tem força")
		local began, fastest, nextLog = os.clock(), 0, 5
		while player:GetAttribute("RaceStatus") == "Racing" and os.clock() - began < 110 do
			task.wait(0.05)
			if seat.Parent then
				fastest = math.max(fastest, seat.AssemblyLinearVelocity.Magnitude)
				if os.clock() - began > nextLog then
					nextLog += 10
					log(string.format("%s, %.0f s: %d studs, %.0f studs/s", name, os.clock() - began, player:GetAttribute("RaceDistance"), seat.AssemblyLinearVelocity.Magnitude))
				end
			end
		end
		task.wait(0.3)
		log(string.format("%s: %s %s, %d studs em %.1f s, até %.0f studs/s, veículo %.0f%%", name, player:GetAttribute("RaceStatus"), tostring(player:GetAttribute("RaceReason")), player:GetAttribute("RaceDistance"), os.clock() - began, fastest, vehicle:GetAttribute("Condition") * 100))
		assert(player:GetAttribute("RaceStatus") ~= "Racing", "a tentativa não acabou")
		return player:GetAttribute("RaceDistance")
	end

	-- Estes testes conhecem o morro; a ladeira do ferro-velho tem os dela.
	(ReplicatedStorage:WaitForChild("TestSetup") :: RemoteFunction):InvokeServer({ Course = "Hill", Event = "None" })

	tools.Test("sem motor: o botão entra no modo, e motores não valem na construção", function()
		request("LoadCar", "ready1")
		assert(plot:GetAttribute("Motors") == 1, "o carro pronto está sem motor")
		press(gui.cart, function()
			return player:GetAttribute("MatchMode") == "ScrapCart"
		end)
		assert(not gui.cart.Visible, "o botão do outro modo continuou na tela")
		phase("Building", 15)
		waitUntil("sem motores", 2, function()
			return plot:GetAttribute("Motorless") and plot:GetAttribute("Motors") == 0
		end)
		assert(plot:GetAttribute("Loose") == 0, "sobrou peça solta")
		refused("NoMotors", "PlacePiece", "CarEngine", CFrame.new(15, 5, 15))
		refused("NoMotors", "PlacePiece", "Rocket", CFrame.new(15, 5, 15))
		request("Undo")
		assert(plot:GetAttribute("Motors") == 0, "desfazer trouxe o motor")
		assert(request("LoadCar", "ready1").Motors == 1, "carregar não avisou do motor")
		task.wait(0.2)
		assert(plot:GetAttribute("Motors") == 0, "carregar trouxe o motor")
		assert(string.find(player.PlayerGui.BuildUI:FindFirstChild("Checklist", true).Text, "Motor") == nil, "a tela pede motor")
	end)

	tools.Test("sem motor: duas tentativas seguidas, com o mesmo carrinho, e vale a melhor", function()
		request("LoadCar", "ready2")
		request("SkipPhase")
		waitUntil("sentar na largada", 12, function()
			return board:GetAttribute("Phase") == "Countdown" and (player.Character :: any).Humanoid.SeatPart ~= nil
		end)
		task.wait(1.5)
		local view = (workspace.CurrentCamera :: Camera).CFrame
		log(string.format("câmera na largada: a %.0f studs, olhando %.0f graus", (view.Position - (player.Character :: any):GetPivot().Position).Magnitude, math.deg(math.asin(view.LookVector.Y))))
		assert(view.LookVector.Y < -0.85, "a câmera não olha para a descida")
		attempt(1)
		task.wait(1)
		log((string.gsub(gui.Info.Text, "\n", " | ")))
		assert(string.find(gui.Info.Text, "1 de 2") or string.find(gui.Info.Text, "1 of 2"), gui.Info.Text)
		rollBest = roll("carrinho")
		local tilt = math.deg(math.asin((workspace.CurrentCamera :: Camera).CFrame.LookVector.Y))
		log(string.format("câmera na chegada: %.0f graus", tilt))
		assert(tilt > -35, "a câmera continuou olhando para baixo")
		assert(rollBest > 1000, `andou só {rollBest}`)
		-- Entre as tentativas, mexer na vaga não muda o carrinho.
		waitUntil("volta à vaga", 6, function()
			return not plot:GetAttribute("Testing") or board:GetAttribute("Attempt") == 2
		end)
		attempt(2)
		assert(#tools.Vehicle():GetChildren() >= 6, "o carrinho voltou incompleto")
		for _ = 1, 2 do
			input:SendKey(true, Enum.KeyCode.V)
			task.wait(0.05)
			input:SendKey(false, Enum.KeyCode.V)
			task.wait(0.4)
		end
		waitUntil("encerrar a tentativa", 2, function()
			return player:GetAttribute("RaceReason") == "GaveUp"
		end)
		phase("Results", 8)
		local row = HttpService:JSONDecode(board:GetAttribute("Results"))[1]
		assert(math.abs(row.Distance - rollBest) <= 1 and row.Reason ~= "GaveUp", HttpService:JSONEncode(row))
		assert(row.Reward > 0, "sem Sucata")
		assert(not plot:GetAttribute("Motorless"), "a regra continuou depois da partida")
		request("PlacePiece", "CarEngine", CFrame.new(15, 5, 15))
	end)

	tools.Test("sem motor: JOGAR DE NOVO repete o modo, e chegar vale mais que a distância", function()
		press(gui.Results.again, function()
			return player:GetAttribute("MatchRole") ~= nil
		end)
		assert(player:GetAttribute("MatchMode") == "ScrapCart", `entrou em {player:GetAttribute("MatchMode")}`)
		phase("Building", 15)
		request("LoadCar", "ready1")
		request("SkipPhase")
		attempt(1)
		local first = roll("carro pronto sem motor")
		attempt(2)
		local second = roll("carro pronto sem motor, de novo")
		phase("Results", 8)
		local row = HttpService:JSONDecode(board:GetAttribute("Results"))[1]
		assert(math.abs(row.Distance - math.max(first, second)) <= 1, HttpService:JSONEncode(row))
		log(`resultado: {HttpService:JSONEncode(row)}; chegada a {MatchConfig.ScrapCart.FinishDistance}`)
		press(gui.Results.close, function()
			return not gui.Results.Visible
		end)
	end)
end

return CartTest
