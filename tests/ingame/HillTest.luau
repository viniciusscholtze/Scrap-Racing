-- Só no arquivo de teste: desce a ladeira sem motor e acelera um carro com muitos propulsores.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local HillTest = {}

type Tools = {
	Test: (string, () -> ()) -> (),
	WaitUntil: (string, number, () -> any) -> any,
	Request: (string, ...any) -> any,
	Place: (string, string, CFrame, string?) -> (),
	Ids: { [string]: string },
	Lines: { string },
	Plot: any,
	Vehicle: () -> any,
}

function HillTest.run(tools: Tools)
	local input: any = UserInputService:CreateVirtualInput()
	local player = Players.LocalPlayer
	local humanoid = (player.Character :: any).Humanoid
	local driveUI: any = player.PlayerGui:WaitForChild("DriveUI")
	local vehicle: any, tub: any = nil, nil

	local function hold(code: Enum.KeyCode, seconds: number)
		input:SendKey(true, code)
		task.wait(seconds)
		input:SendKey(false, code)
	end
	local function log(text: string)
		table.insert(tools.Lines, `     {text}`)
	end
	local function clear()
		if tools.Plot:GetAttribute("Testing") then
			tools.Request("StopTest")
			task.wait(0.8)
		end
		local ids = {}
		for _, part in tools.Plot.Pieces:GetChildren() do
			table.insert(ids, part:GetAttribute("PieceId"))
		end
		if #ids > 0 then
			tools.Request("RemovePieces", ids)
		end
	end
	local function launch(place: string)
		tools.Request("StartTest", place)
		vehicle = tools.Vehicle()
		tub = vehicle:WaitForChild("Bathtub")
		tools.WaitUntil("sentar", 5, function()
			return humanoid.SeatPart ~= nil
		end)
	end
	local function cart(wheel: string, height: number, x: number)
		tools.Place("tub", "Bathtub", CFrame.new(0, height + 1, 0))
		tools.Place("seat", "DriverSeat", CFrame.new(0, height + 2.5, 0.5), "tub")
		for index, corner in { Vector3.new(-x, height, -2.5), Vector3.new(x, height, -2.5), Vector3.new(-x, height, 2.5), Vector3.new(x, height, 2.5) } do
			tools.Place(`wheel{index}`, wheel, CFrame.new(corner), "tub")
		end
	end

	tools.Test("descida: o carrinho sem motor desce sozinho, e a tela mostra a distância", function()
		clear()
		cart("CarWheel", 1.5, 2.5)
		-- Com motor na descida, o motor não faz força.
		tools.Place("motor", "CarEngine", CFrame.new(0, 4.5, -2.5), "tub")
		launch("Hill")
		local start = tub.Position
		assert(start.X > 300 and start.Y > 120, `largou em {start}`)
		assert(tub.CFrame.LookVector.Y < -0.8, `inclinação {tub.CFrame.LookVector.Y}`)
		for _, part in vehicle:GetDescendants() do
			assert((part:GetAttribute("Torque") or 0) == 0, "o motor tem força na descida")
		end
		for second = 1, 12 do
			task.wait(1)
			if second <= 4 or second % 3 == 0 then
				log(string.format("descida, %d s: %.0f studs, %.0f studs/s, em pé %.2f, veículo %.2f", second, start.Z - tub.Position.Z, tub.AssemblyLinearVelocity.Magnitude, tub.CFrame.YVector.Y, vehicle:GetAttribute("Condition")))
			end
		end
		assert(start.Z - tub.Position.Z > 300, `só desceu {start.Z - tub.Position.Z}`)
		assert(tub.CFrame.YVector.Y > 0.8, "capotou sozinho")
		assert(vehicle:GetAttribute("Condition") == 1, `dano sem bater: {vehicle:GetAttribute("Condition")}`)
		assert(string.find(driveUI.Speed.Text, " m"), driveUI.Speed.Text)
		log(driveUI.Speed.Text)
		hold(Enum.KeyCode.Space, 3)
		log(string.format("freio por 3 s: %.0f studs/s", tub.AssemblyLinearVelocity.Magnitude))
		assert(tub.Position.Y > -90, `caiu do campo: {tub.Position}`)
		clear()
	end)

	tools.Test("descida: seis vezes seguidas, com dois veículos, sem se quebrar", function()
		for run = 1, 6 do
			clear()
			local isReady = run % 2 == 0
			if isReady then
				tools.Request("LoadCar", "ready1")
			else
				cart("CarWheel", 1.5, 2.5)
			end
			tools.Request("StartTest", "Hill")
			vehicle = tools.Vehicle()
			tub = vehicle:WaitForChild(if isReady then "DriverSeat" else "Bathtub")
			local fastest, lowest, side = 0, 1, tub.Position.X
			for _ = 1, 100 do
				task.wait(0.05)
				fastest = math.max(fastest, tub.AssemblyLinearVelocity.Magnitude)
				lowest = math.min(lowest, tub.CFrame.YVector.Y)
			end
			local condition = vehicle:GetAttribute("Condition")
			log(string.format("%s: até %.0f studs/s, em pé %.2f, veículo %.3f", if isReady then "carro pronto" else "carrinho", fastest, lowest, condition))
			log(string.format("     desviou %.0f para o lado", tub.Position.X - side))
			assert(condition == 1, `dano na descida {run}: {condition}`)
		end
		clear()
	end)

	-- Mede uma descida da rampa de teste com o carro pronto.
	local function runRamp(name: string, before: () -> ()): number
		clear()
		tools.Request("LoadCar", "ready1")
		tools.Request("StartTest", "Land")
		vehicle = tools.Vehicle()
		tub = vehicle:WaitForChild("DriverSeat")
		tools.WaitUntil("sentar", 5, function()
			return humanoid.SeatPart ~= nil
		end)
		local started = os.clock()
		local start = tub.Position
		local steepest, fastest = 0, 0
		task.spawn(before)
		for tick = 1, 60 do
			task.wait(0.05)
			steepest = math.min(steepest, tub.CFrame.LookVector.Y)
			fastest = math.max(fastest, tub.AssemblyLinearVelocity.Magnitude)
			if tick % 10 == 0 then
				log(string.format("%s, %.1f s: andou %.0f, desceu %.0f, desviou %.1f, %.0f studs/s, em pé %.2f, veículo %.1f%%", name, os.clock() - started, start.Z - tub.Position.Z, start.Y - tub.Position.Y, tub.Position.X - start.X, tub.AssemblyLinearVelocity.Magnitude, tub.CFrame.YVector.Y, vehicle:GetAttribute("Condition") * 100))
			end
		end
		assert(steepest < -0.8, `inclinação {steepest}`)
		return fastest
	end

	tools.Test("rampa: o carro pronto desce solto e com W sem se quebrar", function()
		for _, isPushing in { false, true } do
			runRamp(if isPushing then "rampa com W" else "rampa solto", function()
				if isPushing then
					hold(Enum.KeyCode.W, 2.8)
				end
			end)
			assert(tub.CFrame.YVector.Y > 0.8, "capotou")
			assert(vehicle:GetAttribute("Condition") == 1, `dano: {vehicle:GetAttribute("Condition")}`)
		end
		-- Só mede: frear em uma ladeira destas pode fazer o carro tombar, e nada no jogo impede isso.
		runRamp("rampa freando no alto", function()
			hold(Enum.KeyCode.Space, 1)
		end)
		clear()
	end)

	tools.Test("roda gigante, V8 e nove propulsores: anda sem dano, e a roda pequena avisa do peso", function()
		clear()
		cart("ScooterWheel", 0.6, 2.3)
		tools.Place("motor", "V8Engine", CFrame.new(0, 3.85, -2), "tub")
		assert(tools.Plot:GetAttribute("Overloaded") == true, "não avisou do peso")
		clear()
		tools.Place("tub", "Bathtub", CFrame.new(0, 4.5, 0))
		tools.Place("seat", "DriverSeat", CFrame.new(0, 6, 0.5), "tub")
		for index, corner in { Vector3.new(-3.4, 3.5, -4), Vector3.new(3.4, 3.5, -4), Vector3.new(-3.4, 3.5, 4), Vector3.new(3.4, 3.5, 4) } do
			tools.Place(`wheel{index}`, "MonsterWheel", CFrame.new(corner), "tub")
		end
		tools.Place("motor", "V8Engine", CFrame.new(0, 6.75, -2.5), "tub")
		for index = 1, 9 do
			local column, row = (index - 1) % 3 - 1, (index - 1) // 3
			tools.Place(`rocket{index}`, "Rocket", CFrame.new(column * 1.5, 4.25 + row * 1.5, 5.5), if row == 0 then "tub" else `rocket{index - 3}`)
		end
		assert(tools.Plot:GetAttribute("Rockets") == 9 and tools.Plot:GetAttribute("Overloaded") == false, "limite ou peso")
		launch("Land")
		input:SendKey(true, Enum.KeyCode.W)
		local before = 1
		for tick = 1, 40 do
			task.wait(0.05)
			local now = vehicle:GetAttribute("Condition")
			if tick % 5 == 0 or now ~= before then
				log(string.format("nove propulsores, %.2f s: z %.0f y %.1f, %.0f studs/s, vy %.0f, nariz %.0f°, veículo %.1f%%", tick * 0.05, tub.Position.Z, tub.Position.Y, tub.AssemblyLinearVelocity.Magnitude, tub.AssemblyLinearVelocity.Y, math.deg(math.asin(tub.CFrame.LookVector.Y)), now * 100))
			end
			before = now
			-- Só na parte reta da rampa: nela, a única mudança de velocidade é a aceleração.
			if tub.CFrame.LookVector.Y < -0.85 then
				assert(now == 1, "acelerar contou como batida")
			end
		end
		input:SendKey(false, Enum.KeyCode.W)
		assert(tub.AssemblyLinearVelocity.Magnitude > 60 and tub.CFrame.YVector.Y > 0.7, "não andou de pé")
		assert(before > 0.95, `dano demais: {before}`)
		clear()
	end)
end

return HillTest
