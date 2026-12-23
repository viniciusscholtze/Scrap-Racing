-- Só no arquivo de teste: monta um barco, um barco a ar e um foguete, e testa no lago.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)

local WaterTest = {}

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

function WaterTest.run(tools: Tools)
	local input: any = UserInputService:CreateVirtualInput()
	local humanoid = (Players.LocalPlayer.Character :: any).Humanoid
	local waterY = BuildConfig.TestLake.WaterY
	local vehicle: any, tub: any = nil, nil

	local function hold(code: Enum.KeyCode, seconds: number)
		input:SendKey(true, code)
		task.wait(seconds)
		input:SendKey(false, code)
	end
	local function speed(): number
		return tub.AssemblyLinearVelocity:Dot(tub.CFrame.LookVector)
	end
	local function log(text: string)
		table.insert(tools.Lines, `     {text}`)
	end
	local function clear()
		local ids = {}
		for _, part in tools.Plot.Pieces:GetChildren() do
			table.insert(ids, part:GetAttribute("PieceId"))
		end
		if #ids > 0 then
			tools.Request("RemovePieces", ids)
		end
	end
	local function stop()
		tools.Request("StopTest")
		task.wait(0.8)
	end
	local function hull()
		if tools.Plot:GetAttribute("Testing") then
			stop()
		end
		clear()
		tools.Place("tub", "Bathtub", CFrame.new(0, 3, 0))
		tools.Place("seat", "DriverSeat", CFrame.new(0, 4.5, 0.5), "tub")
	end
	local function launch()
		tools.Request("StartTest", "Water")
		vehicle = tools.Vehicle()
		tub = vehicle:WaitForChild("Bathtub")
		tools.WaitUntil("sentar", 5, function()
			return humanoid.SeatPart ~= nil
		end)
		task.wait(2)
	end

	tools.Test("barco: flutua de pé, anda, vira à direita, freia e dá ré", function()
		hull()
		tools.Place("motor", "CarEngine", CFrame.new(0, 5, -2.25), "tub")
		tools.Place("propeller", "BoatPropeller", CFrame.new(0, 2.75, 4), "tub")
		tools.WaitUntil("situação", 3, function()
			return tools.Plot:GetAttribute("Floats") == true and tools.Plot:GetAttribute("Propellers") == 1
		end)
		launch()
		local still = tub.Position.Y - waterY
		task.wait(0.5)
		log(string.format("banheira parada a %.2f da superfície, inclinação %.2f", still, tub.CFrame.YVector.Y))
		assert(math.abs(still) < 1.5, `altura {still}`)
		assert(math.abs(tub.Position.Y - waterY - still) < 0.2, "continua balançando")
		assert(tub.CFrame.YVector.Y > 0.95, "tombou parado")
		hold(Enum.KeyCode.W, 3)
		log(string.format("W por 3 s: %.0f studs/s, inclinação %.2f", speed(), tub.CFrame.YVector.Y))
		assert(speed() > 15, `só {speed()}`)
		input:SendKey(true, Enum.KeyCode.W)
		hold(Enum.KeyCode.D, 1.5)
		input:SendKey(false, Enum.KeyCode.W)
		local heading = math.deg(math.atan2(tub.CFrame.LookVector.X, -tub.CFrame.LookVector.Z))
		log(string.format("D por 1,5 s: virou %.0f graus, inclinação %.2f", heading, tub.CFrame.YVector.Y))
		assert(heading > 10 and heading < 150, `virou {heading}`)
		assert(tub.CFrame.YVector.Y > 0.8, "tombou na curva")
		hold(Enum.KeyCode.Space, 2.5)
		log(string.format("freio por 2,5 s: %.1f studs/s, inclinação %.2f", speed(), tub.CFrame.YVector.Y))
		assert(tub.CFrame.YVector.Y > 0.9, "tombou ao frear")
		assert(math.abs(speed()) < 6, `não freou: {speed()}`)
		hold(Enum.KeyCode.S, 2)
		log(string.format("ré: %.0f studs/s", speed()))
		assert(speed() < -3, `ré {speed()}`)
		-- Volante no máximo por bastante tempo, para os dois lados.
		input:SendKey(true, Enum.KeyCode.W)
		local lowest = 1
		for _, code in { Enum.KeyCode.A, Enum.KeyCode.D } do
			input:SendKey(true, code)
			for _ = 1, 30 do
				task.wait(0.1)
				lowest = math.min(lowest, tub.CFrame.YVector.Y)
			end
			input:SendKey(false, code)
		end
		input:SendKey(false, Enum.KeyCode.W)
		log(string.format("curvas fechadas por 6 s: maior inclinação %.2f", lowest))
		assert(lowest > 0.6, "capotou nas curvas")
		assert(vehicle:GetAttribute("Condition") == 1, `dano sem bater: {vehicle:GetAttribute("Condition")}`)
		stop()
	end)

	tools.Test("ventilador empurra na água", function()
		hull()
		tools.Place("motor", "WasherMotor", CFrame.new(0, 5, -2), "tub")
		tools.Place("fan", "ShopFan", CFrame.new(0, 6, 3), "tub")
		launch()
		hold(Enum.KeyCode.W, 2.5)
		log(string.format("barco a ar, W por 2,5 s: %.0f studs/s, inclinação %.2f", speed(), tub.CFrame.YVector.Y))
		assert(speed() > 8, `só {speed()}`)
		assert(tub.CFrame.YVector.Y > 0.7, "tombou")
		stop()
	end)

	tools.Test("propulsor funciona sem motor", function()
		hull()
		tools.Place("rocket", "Rocket", CFrame.new(0, 4.75, 4), "tub")
		launch()
		hold(Enum.KeyCode.W, 2)
		log(string.format("propulsor, W por 2 s: %.0f studs/s", speed()))
		assert(speed() > 15, `só {speed()}`)
		stop()
	end)

	tools.Test("peça pesada afunda", function()
		hull()
		clear()
		tools.Place("beam", "MetalBeam", CFrame.new(0, 3, 0))
		tools.Place("seat", "DriverSeat", CFrame.new(0, 4, 0), "beam")
		tools.Request("StartTest", "Water")
		vehicle = tools.Vehicle()
		tub = vehicle:WaitForChild("MetalBeam")
		tools.WaitUntil("afundar", 6, function()
			return tub.Position.Y < waterY - 5
		end)
		stop()
		clear()
	end)
end

return WaterTest
