-- Só no arquivo de teste: destrói carros no ferro-velho e assiste ao replay.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local ScrapyardConfig = require(ReplicatedStorage.Shared.Config.ScrapyardConfig)
local Recorder = require(script.Parent.Replay.Recorder)
local ReplayState = require(script.Parent.Replay.ReplayState)

local ScrapTest = {}

type Tools = {
	Test: (string, () -> ()) -> (),
	WaitUntil: (string, number, () -> any) -> any,
	Request: (string, ...any) -> any,
	Lines: { string },
	Vehicle: () -> any,
}

function ScrapTest.run(tools: Tools)
	local player = Players.LocalPlayer
	local input: any = UserInputService:CreateVirtualInput()
	local vehicle: any, seat: any = nil, nil
	local counts: { [string]: number } = {}
	local remote = ReplicatedStorage:WaitForChild("Effects") :: RemoteEvent
	remote.OnClientEvent:Connect(function(kind: string)
		counts[kind] = (counts[kind] or 0) + 1
	end)
	local clip: any = nil
	Recorder.onClip(function(newClip)
		clip = newClip
	end)

	local function log(text: string)
		table.insert(tools.Lines, `     {text}`)
	end
	local function humanoid(): Humanoid
		return (player.Character :: any).Humanoid
	end
	local function hold(code: Enum.KeyCode, seconds: number)
		input:SendKey(true, code)
		task.wait(seconds)
		input:SendKey(false, code)
	end
	local function launch(car: string)
		-- Um teste que falhou no meio não pode derrubar os seguintes.
		if (workspace :: any).TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`) then
			tools.Request("StopTest")
			task.wait(1)
		end
		tools.Request("LoadCar", car)
		tools.Request("StartTest", "Scrapyard")
		vehicle = tools.Vehicle()
		seat = vehicle:WaitForChild("DriverSeat")
		tools.WaitUntil("sentar", 5, function()
			return humanoid().SeatPart ~= nil
		end)
		task.wait(1)
		table.clear(counts)
		clip = nil
	end
	local function stop()
		tools.Request("StopTest")
		task.wait(1)
	end
	-- Leva o carro para um ponto do ferro-velho, com uma velocidade.
	local function put(distance: number, x: number, speed: number)
		local config = ScrapyardConfig
		local target = CFrame.new(config.Center.X + x, seat.Position.Y + 0.2, config.Center.StartZ - distance)
		vehicle:PivotTo(target * seat.CFrame:ToObjectSpace(vehicle:GetPivot()).Rotation)
		for _, part in vehicle:GetChildren() do
			part.AssemblyLinearVelocity = Vector3.new(0, 0, -speed)
			part.AssemblyAngularVelocity = Vector3.zero
		end
	end
	local function condition(): number
		return vehicle:GetAttribute("Condition")
	end

	tools.Test("ferro-velho: larga inteiro, e o impulso acelera sem danificar", function()
		launch("ready1")
		assert(condition() == 1, `dano na largada: {condition()}`)
		assert(#workspace.Props:GetChildren() > 80, `só {#workspace.Props:GetChildren()} objetos`)
		local start = seat.Position
		put(ScrapyardConfig.Boosts.At - 12, 0, 25)
		local fastest = 0
		for _ = 1, 30 do
			task.wait(0.05)
			fastest = math.max(fastest, seat.AssemblyLinearVelocity.Magnitude)
		end
		log(string.format("impulso: até %.0f studs/s; largou em %s; veículo %.2f", fastest, tostring(start), condition()))
		assert(fastest > 90, `só chegou a {fastest}`)
		assert(condition() == 1, `dano no impulso: {condition()}`)
		stop()
	end)

	tools.Test("ferro-velho: dirigir reto com W acaba em destruição", function()
		launch("ready1")
		hold(Enum.KeyCode.W, 14)
		log(string.format("14 s de W: veículo %.2f, %d peças, a %.0f da largada, %d explosões, %d batidas, %d ejeções", condition(), #vehicle:GetChildren(), ScrapyardConfig.Center.StartZ - (seat.Parent and seat.Position.Z or player.Character:GetPivot().Position.Z), counts.Explosion or 0, counts.Crash or 0, counts.Eject or 0))
		assert(condition() < 1, "nada quebrou")
		stop()
	end)

	tools.Test("barril: explode, danifica o carro e começa uma reação em cadeia", function()
		launch("ready3")
		local barrels = ScrapyardConfig.Barrels
		put(barrels.At - 95, 0, 100)
		tools.WaitUntil("explosão", 4, function()
			return (counts.Explosion or 0) > 0
		end)
		tools.WaitUntil("cadeia", 4, function()
			return (counts.Explosion or 0) >= 3
		end)
		tools.WaitUntil("piloto ejetado", 6, function()
			return (counts.Eject or 0) > 0
		end)
		task.wait(0.4)
		local root: any = (player.Character :: any).HumanoidRootPart
		log(string.format("cadeia: %d explosões, %d batidas, veículo %.2f, %d peças; piloto a %.0f studs/s, estado %s", counts.Explosion, counts.Crash or 0, condition(), #vehicle:GetChildren(), root.AssemblyLinearVelocity.Magnitude, tostring(humanoid():GetState())))
		assert(humanoid().SeatPart == nil, "continuou sentado")
		assert(humanoid():GetState() == Enum.HumanoidStateType.Physics, "não ficou mole")
	end)

	tools.Test("replay: aparece depois da batida, esconde a tela e devolve tudo no fim", function()
		tools.WaitUntil("clipe", 8, function()
			return clip
		end)
		log(string.format("clipe: %d quadros, %d acontecimentos, de %.1f a %.1f s", #clip.Frames, #clip.Events, clip.Frames[1].Time - clip.Peak, clip.Frames[#clip.Frames].Time - clip.Peak))
		assert(#clip.Frames > 60 and #clip.Events > 0)
		local gui: any = player.PlayerGui
		assert(gui.ReplayUI.Watch.Visible, "sem botão de replay")
		hold(Enum.KeyCode.P, 0.1)
		task.wait(0.3)
		local camera = workspace.CurrentCamera :: Camera
		assert(ReplayState.isPlaying and camera.CameraType == Enum.CameraType.Scriptable, "não começou")
		local actors, hasPilot, hasBarrel = 0, false, false
		for _, item in (workspace :: any).ReplayStage:GetChildren() do
			actors += 1
			hasPilot = hasPilot or item:FindFirstChildOfClass("Humanoid") ~= nil
			hasBarrel = hasBarrel or item:IsA("Model")
		end
		log(`{actors} objetos no palco do replay`)
		assert(hasPilot and hasBarrel and actors > 40, "falta gente no replay")
		assert(not gui:FindFirstChild("BuildUI") and not gui.ReplayUI.Watch.Visible, "a interface ficou na tela")
		local slowest, total, count = 0, 0, 0
		local started = os.clock()
		while ReplayState.isPlaying and os.clock() - started < 45 do
			local dt = task.wait()
			slowest = math.max(slowest, dt)
			total += dt
			count += 1
		end
		log(string.format("replay: %.1f s, %.0f quadros por segundo, pior quadro %.0f ms", total, count / total, slowest * 1000))
		assert(not ReplayState.isPlaying, "não terminou")
		assert(gui:FindFirstChild("BuildUI") and camera.CameraType ~= Enum.CameraType.Scriptable, "não devolveu a tela")
		assert(not workspace:FindFirstChild("ReplayStage"), "sobrou o cenário do replay")
	end)

	tools.Test("o piloto ejetado se levanta e volta inteiro para a vaga", function()
		assert(humanoid().Health > 0, "morreu")
		for _, joint in (player.Character :: any):GetDescendants() do
			assert(not joint:IsA("Motor6D") or joint.Enabled, `{joint.Name} continua solta`)
		end
		assert(humanoid():GetState() ~= Enum.HumanoidStateType.Physics, "continua mole")
		stop()
		assert(humanoid().Health > 0, "morreu na volta")
	end)

	tools.Test("dinamite: a tecla G estoura, e o carro acaba em pedaços", function()
		launch("ready3")
		local dynamite = vehicle:FindFirstChild("Dynamite")
		assert(dynamite, "sem dinamite")
		put(60, 0, 60)
		task.wait(0.4)
		hold(Enum.KeyCode.G, 0.1)
		tools.WaitUntil("explosão", 2, function()
			return (counts.Explosion or 0) > 0
		end)
		local bent = 0
		for _, part in vehicle:GetChildren() do
			bent += if ((part:GetAttribute("Darkening") :: number?) or 0) > 0 then 1 else 0
		end
		tools.WaitUntil("piloto ejetado", 4, function()
			return (counts.Eject or 0) > 0
		end)
		local frames, started = 0, os.clock()
		while os.clock() - started < 1.5 do
			task.wait()
			frames += 1
		end
		log(string.format("durante a explosão: %.0f quadros por segundo", frames / 1.5))
		local welds = 0
		for _, item in vehicle:GetDescendants() do
			welds += if item:IsA("WeldConstraint") then 1 else 0
		end
		log(string.format("dinamite: %d explosões, %d peças amassadas, %d peças e %d soldas no fim", counts.Explosion, bent, #vehicle:GetChildren(), welds))
		assert(counts.Explosion >= 3, "faltou a reação em cadeia")
		assert(welds == 0, "o carro não se desmontou inteiro")
		assert(#vehicle:GetChildren() >= 5, "sobraram poucos destroços")
		task.wait(6)
		stop()
	end)

	tools.Test("balões: aliviam o carro sem tirá-lo do chão", function()
		tools.Request("LoadCar", "ready1")
		tools.Request("PlacePiece", "BalloonBunch", CFrame.new(0, 10.35, -0.7), true)
		tools.Request("PlacePiece", "BalloonBunch", CFrame.new(0, 16.35, -0.7), true)
		tools.Request("StartTest", "Scrapyard")
		vehicle = tools.Vehicle()
		seat = vehicle:WaitForChild("DriverSeat")
		task.wait(2)
		local lift, height = 0, seat.Position.Y
		for _, part in vehicle:GetChildren() do
			lift += (part:GetAttribute("Lift") :: number?) or 0
		end
		task.wait(2)
		log(string.format("balões: puxam %.0f de %.0f; o banco subiu %.2f", lift, seat.AssemblyMass, seat.Position.Y - height))
		assert(lift > 200, "os balões não puxam")
		assert(math.abs(seat.Position.Y - height) < 1, "o carro voou")
		stop()
	end)

	tools.Test("martelo e prensa destroem o carro", function()
		launch("ready1")
		local press = ScrapyardConfig.Presses
		put(press.At, 0, 0)
		tools.WaitUntil("prensa", 7, function()
			return (counts.Slam or 0) > 0 and condition() < 0.5
		end)
		log(string.format("prensa: veículo %.2f, %d peças", condition(), #vehicle:GetChildren()))
		stop()
		launch("ready1")
		local hammer = ScrapyardConfig.Hammers
		put(hammer.At - 25, hammer.Spacing / 2, 0)
		task.wait(5)
		log(string.format("martelo: veículo %.2f, %d peças, andou para %s", condition(), #vehicle:GetChildren(), tostring(seat.Position)))
		assert(condition() < 1, "o martelo não danificou")
		stop()
	end)

	tools.Test("os barris e as pilhas voltam ao lugar", function()
		task.wait(ScrapyardConfig.Props.RebuildSeconds + 4)
		local barrels = 0
		for _, part in workspace.Props:GetChildren() do
			barrels += if part.Name == "FuelBarrel" then 1 else 0
		end
		log(`{barrels} barris, {#workspace.Props:GetChildren()} objetos`)
		assert(barrels >= 60, `só {barrels} barris`)
	end)
end

return ScrapTest
