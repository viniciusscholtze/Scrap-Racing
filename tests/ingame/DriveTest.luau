-- Só no arquivo de teste: dirige o carrinho pelo teclado e bate de propósito.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local DriveTest = {}

type Tools = {
	Test: (string, () -> ()) -> (),
	WaitUntil: (string, number, () -> any) -> any,
	Request: (string, ...any) -> any,
	Place: (string, string, CFrame, string?) -> (),
	Ids: { [string]: string },
	Lines: { string },
	Vehicle: () -> any,
}

function DriveTest.run(tools: Tools)
	local player = Players.LocalPlayer
	local input: any = UserInputService:CreateVirtualInput()
	local vehicle: any, tub: any = nil, nil
	local humanoid = (player.Character :: any).Humanoid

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
	-- Põe o carrinho parado na parte plana, na mesma direção da largada.
	local function park(z: number)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { vehicle, humanoid.Parent }
		local ground = workspace:Raycast(Vector3.new(tub.Position.X, 20, z), Vector3.new(0, -200, 0), params)
		local target = CFrame.new(tub.Position.X, assert(ground, "sem chão").Position.Y + 2.7, z)
		vehicle:PivotTo(target * tub.CFrame:ToObjectSpace(vehicle:GetPivot()))
		for _, part in vehicle:GetChildren() do
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end
		task.wait(0.6)
	end

	local workshop: any = workspace:WaitForChild("Workshop")
	local flatZ = workshop.Flat.Position.Z + workshop.Flat.Size.Z / 2 - 20 -- começo da parte plana
	local wallZ = workshop.EndWall.Position.Z

	tools.Test("com motor: W acelera, D vira à direita e a câmera acompanha", function()
		tools.Place("motor", "CarEngine", CFrame.new(0, 4.5, -2.5), "tub")
		tools.Request("StartTest")
		vehicle = tools.Vehicle()
		tub = vehicle:WaitForChild("Bathtub")
		tools.WaitUntil("sentar", 5, function()
			return humanoid.SeatPart ~= nil
		end)
		task.wait(0.3)
		park(flatZ) -- parar de uma vez pode contar como batida; só o que vem depois interessa
		local condition = vehicle:GetAttribute("Condition")
		local start = tub.Position
		hold(Enum.KeyCode.W, 2)
		local top = speed()
		log(string.format("W por 2 s: %.0f studs/s, andou %.0f studs", top, start.Z - tub.Position.Z))
		assert(top > 25, `só chegou a {top}`)
		assert(tub.CFrame.YVector.Y > 0.9, "empinou")
		local look = (workspace.CurrentCamera :: Camera).CFrame.LookVector
		hold(Enum.KeyCode.D, 1)
		local after = (workspace.CurrentCamera :: Camera).CFrame.LookVector
		local heading = math.deg(math.atan2(tub.CFrame.LookVector.X, -tub.CFrame.LookVector.Z))
		local cameraTurn = math.deg(math.atan2(look.X * after.Z - look.Z * after.X, look.X * after.X + look.Z * after.Z))
		log(string.format("D por 1 s: virou %.0f graus, câmera %.0f graus", heading, cameraTurn))
		assert(heading > 10, `virou {heading}`)
		assert(math.abs(cameraTurn - heading) < 15, `câmera virou {cameraTurn}`)
		assert(tub.CFrame.YVector.Y > 0.8, "capotou")
		assert(vehicle:GetAttribute("Condition") == condition, `dano só por dirigir: {vehicle:GetAttribute("Condition")}`)
	end)

	tools.Test("Espaço freia sem sair do banco, e S dá ré", function()
		park(flatZ)
		local condition = vehicle:GetAttribute("Condition")
		hold(Enum.KeyCode.Up, 1.5)
		local before = speed()
		hold(Enum.KeyCode.Space, 1.2)
		local after = speed()
		log(string.format("freio por 1,2 s: de %.0f para %.0f studs/s", before, after))
		assert(before > 15 and math.abs(after) < 4, `de {before} para {after}`)
		assert(humanoid.SeatPart, "saiu do banco")
		hold(Enum.KeyCode.S, 1)
		log(string.format("ré: %.0f studs/s", speed()))
		assert(speed() < -4, `ré {speed()}`)
		local shown = player.PlayerGui.DriveUI
		assert(shown.Enabled and string.find(shown.Speed.Text, "km/h"), "sem velocímetro")
		assert(vehicle:GetAttribute("Condition") == condition, `dano sem bater: {vehicle:GetAttribute("Condition")}`)
	end)

	tools.Test("bater no muro em alta velocidade danifica e solta peças", function()
		local function countJoints(): number
			local joints = 0
			for _, item in vehicle:GetDescendants() do
				if item:IsA("HingeConstraint") or item:IsA("WeldConstraint") then
					joints += 1
				end
			end
			return joints
		end
		local original = countJoints()
		park(wallZ + 90)
		for _, part in vehicle:GetChildren() do
			part.AssemblyLinearVelocity = Vector3.new(0, 0, -90)
		end
		tools.WaitUntil("dano", 4, function()
			return vehicle:GetAttribute("Condition") < 1
		end)
		task.wait(0.5)
		local condition = vehicle:GetAttribute("Condition")
		local joints = countJoints()
		log(string.format("batida a 90: veículo em %.0f%%, %d de %d conexões restantes", condition * 100, joints, original))
		assert(joints < original, "nenhuma peça se soltou")
		assert(condition < 0.9, `quase sem dano: {condition}`)
	end)

	tools.Test("depois do teste a construção continua inteira", function()
		tools.Request("StopTest")
		task.wait(0.6)
		assert(not player.PlayerGui.DriveUI.Enabled, "o painel de direção ficou na tela")
		local plot = (workspace :: any).Workshop
		for _, candidate in plot:GetChildren() do
			if candidate:GetAttribute("OwnerUserId") == player.UserId then
				assert(#candidate.Pieces:GetChildren() == 7, "peças sumiram da vaga")
			end
		end
	end)
end

return DriveTest
