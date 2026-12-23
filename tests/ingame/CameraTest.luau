-- Só no arquivo de teste: câmera pelo botão direito do mouse; WASD e setas só andam.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local CameraTest = {}

local function yaw(): number
	local look = (workspace.CurrentCamera :: Camera).CFrame.LookVector
	return math.deg(math.atan2(look.X, look.Z))
end

local function turned(from: number): number
	return math.abs((yaw() - from + 180) % 360 - 180)
end

local function dragRight(input: any)
	local size = (workspace.CurrentCamera :: Camera).ViewportSize
	local middle = size / 2
	input:SendMousePosition(middle)
	task.wait(0.1)
	input:SendMouseButton(middle, Enum.UserInputType.MouseButton2, true)
	task.wait(0.1)
	for _ = 1, 10 do
		if UserInputService.MouseBehavior == Enum.MouseBehavior.Default then
			middle += Vector2.new(15, 0)
			input:SendMousePosition(middle)
		else
			input:SendMouseDelta(Vector2.new(15, 0))
		end
		task.wait()
	end
	task.wait(0.1)
	input:SendMouseButton(middle, Enum.UserInputType.MouseButton2, false)
	task.wait(0.2)
end

function CameraTest.drag(label: string)
	local input: any = UserInputService:CreateVirtualInput()
	local before = yaw()
	dragRight(input)
	assert(turned(before) > 10, `{label}: a câmera só girou {turned(before)} graus`)
end

function CameraTest.run(test: (string, () -> ()) -> ())
	local input: any = UserInputService:CreateVirtualInput()
	local character = Players.LocalPlayer.Character :: Model

	test("botão direito do mouse gira a câmera", function()
		task.wait(0.3)
		CameraTest.drag("a pé")
	end)

	test("mover o mouse sem o botão direito não gira a câmera", function()
		local size = (workspace.CurrentCamera :: Camera).ViewportSize
		local before = yaw()
		for step = 1, 8 do
			input:SendMousePosition(size / 2 + Vector2.new(step * 10, 0))
			task.wait()
		end
		assert(turned(before) < 0.5, `girou {turned(before)} graus`)
	end)

	test("WASD e setas andam na direção certa sem girar a câmera", function()
		local directions = {
			W = Vector3.new(0, 0, -1),
			Up = Vector3.new(0, 0, -1),
			S = Vector3.new(0, 0, 1),
			Down = Vector3.new(0, 0, 1),
			A = Vector3.new(-1, 0, 0),
			Left = Vector3.new(-1, 0, 0),
			D = Vector3.new(1, 0, 0),
			Right = Vector3.new(1, 0, 0),
		}
		local problems = {}
		for name, direction in directions do
			local camera = workspace.CurrentCamera :: Camera
			local flat = CFrame.lookAlong(Vector3.zero, camera.CFrame.LookVector * Vector3.new(1, 0, 1))
			local before, start = yaw(), character:GetPivot().Position
			local code = (Enum.KeyCode :: any)[name]
			input:SendKey(true, code)
			task.wait(0.4)
			input:SendKey(false, code)
			task.wait(0.15)
			local moved = flat:VectorToObjectSpace(character:GetPivot().Position - start)
			if moved:Dot(direction) < 2 then
				table.insert(problems, `{name} andou {moved}`)
			end
			if turned(before) > 1 then
				table.insert(problems, `{name} girou a câmera {turned(before)} graus`)
			end
		end
		assert(#problems == 0, table.concat(problems, "; "))
	end)
end

return CameraTest
