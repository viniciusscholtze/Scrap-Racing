-- Só no arquivo de teste: desce a ladeira do ferro-velho, sem motor, com as duas tentativas e um evento.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ScrapHillLayout = require(ReplicatedStorage.Shared.Race.ScrapHillLayout)

local ScrapHillTest = {}

local SEED = 7

type Tools = {
	Test: (string, () -> ()) -> (),
	WaitUntil: (string, number, () -> any) -> any,
	Request: (string, ...any) -> any,
	Lines: { string },
	Vehicle: () -> any,
}

function ScrapHillTest.run(tools: Tools)
	local waitUntil, request = tools.WaitUntil, tools.Request
	local player = Players.LocalPlayer
	local input: any = UserInputService:CreateVirtualInput()
	local gui: any = player.PlayerGui:WaitForChild("MatchUI")
	local board: any = ReplicatedStorage:WaitForChild("Match")
	local setup = ReplicatedStorage:WaitForChild("TestSetup") :: RemoteFunction
	local explosions = 0;
	(ReplicatedStorage:WaitForChild("Effects") :: RemoteEvent).OnClientEvent:Connect(function(kind: string)
		explosions += if kind == "Explosion" then 1 else 0
	end)
	local function log(text: string)
		table.insert(tools.Lines, `     {text}`)
	end
	local function phase(name: string, seconds: number)
		waitUntil(`fase {name}, está em {board:GetAttribute("Phase")}`, seconds, function()
			return board:GetAttribute("Phase") == name
		end)
	end
	local layout = ScrapHillLayout.generate(SEED)

	-- Desce desviando de leve do que está na frente, como dá para fazer nessa velocidade. Devolve a distância.
	local function descend(name: string): number
		local vehicle = tools.Vehicle()
		local seat: BasePart = vehicle:WaitForChild("DriverSeat")
		assert(vehicle:GetAttribute("Unpowered"), "o carrinho tem força")
		local held: { [Enum.KeyCode]: boolean } = {}
		local function set(code: Enum.KeyCode, isDown: boolean)
			if (held[code] or false) ~= isDown then
				held[code] = isDown
				input:SendKey(isDown, code)
			end
		end
		local began, nextLog, along, fastest = os.clock(), 0, 0, 0
		while player:GetAttribute("RaceStatus") == "Racing" and os.clock() - began < 110 do
			RunService.Heartbeat:Wait()
			if not seat.Parent then
				break
			end
			along = ScrapHillLayout.Path:locate(seat.Position, along, 800) or along
			local speed = seat.AssemblyLinearVelocity.Magnitude
			fastest = math.max(fastest, speed)
			local here = ScrapHillLayout.frameAt(along):PointToObjectSpace(seat.Position).X
			local side, nearest = here, math.huge
			for _, obstacle in layout.Obstacles do
				local ahead = obstacle.At - along
				if ahead > -10 and ahead < math.min(nearest, 450) and math.abs(obstacle.Side - here) < 45 then
					nearest = ahead
					side = obstacle.Side + (if here >= obstacle.Side then 50 else -50)
				end
			end
			-- Na ladeira, só segue reto; no plano, vai para a passagem.
			local isSteering = along > 520
			local target = (ScrapHillLayout.frameAt(along + 60 + speed * 0.9) * CFrame.new(side, 0, 0)).Position
			local offset = seat.CFrame:PointToObjectSpace(Vector3.new(target.X, seat.Position.Y, target.Z))
			local wanted = math.deg(math.atan2(offset.X, -offset.Z)) + math.deg(seat.AssemblyAngularVelocity.Y) * 0.35
			-- Toques curtos: segurar a tecla a esta velocidade faz o carrinho capotar.
			local isTapping = speed < 80 or os.clock() % 0.3 < 0.1
			set(Enum.KeyCode.D, isSteering and isTapping and wanted > 2)
			set(Enum.KeyCode.A, isSteering and isTapping and wanted < -2)
			if os.clock() - began > nextLog then
				nextLog += 4
				log(string.format("%s, %.0f s: %.0f, a %.0f do meio (vai para %.0f), %.0f studs/s, em pé %.2f, veículo %.0f%%", name, os.clock() - began, along, here, side, speed, seat.CFrame.YVector.Y, vehicle:GetAttribute("Condition") * 100))
			end
		end
		for code in held do
			set(code, false)
		end
		task.wait(0.3)
		log(string.format("%s: %s %s, %d studs em %.0f s, até %.0f studs/s, veículo %.0f%%", name, player:GetAttribute("RaceStatus"), tostring(player:GetAttribute("RaceReason")), player:GetAttribute("RaceDistance"), os.clock() - began, fastest, vehicle:GetAttribute("Condition") * 100))
		return player:GetAttribute("RaceDistance")
	end
	local function attempt(number: number)
		waitUntil(`tentativa {number}`, 20, function()
			return board:GetAttribute("Attempt") == number and board:GetAttribute("Phase") == "Racing"
		end)
	end

	tools.Test("ladeira do ferro-velho: duas descidas por entre os obstáculos, com evento", function()
		setup:InvokeServer({ Course = "ScrapHill", Seed = SEED, Event = "Blast" })
		request("LoadCar", "ready2")
		request("JoinMatch", "ScrapCart")
		phase("Waiting", 5)
		request("SkipPhase")
		phase("Building", 5)
		task.wait(0.3)
		log((string.gsub(gui.Info.Text, "\n", " | ")))
		request("SkipPhase")
		attempt(1)
		log(`{#layout.Obstacles} obstáculos, {#(workspace :: any).ScrapHill:GetDescendants()} peças no cenário`)
		explosions = 0
		local first = descend("1ª")
		log(`{explosions} explosões`)
		assert(first > 1500, `só desceu {first}`)
		assert(board:GetAttribute("EventKind") == "Blast" and explosions >= 10, `{explosions} explosões do evento`)
		attempt(2)
		assert(tools.Vehicle():GetAttribute("Condition") == 1, "o carrinho não voltou inteiro")
		local second = descend("2ª")
		phase("Results", 12)
		local row = HttpService:JSONDecode(board:GetAttribute("Results"))[1]
		assert(math.abs(row.Distance - math.max(first, second)) <= 1, HttpService:JSONEncode(row))
		gui.Results.Visible = false
	end)
	setup:InvokeServer({})
end

return ScrapHillTest
