-- Só no arquivo de teste: constrói um carrinho pelos mesmos pedidos do jogador e o testa na rampa.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientNet = require(script.Parent.Net.ClientNet)

local player = Players.LocalPlayer
local passed, failed = 0, 0
local lines: { string } = {}

local function test(name: string, body: () -> ())
	local ok, message = pcall(body)
	if ok then
		passed += 1
		table.insert(lines, `[ok] {name}`)
	else
		failed += 1
		table.insert(lines, `[FALHOU] {name}: {message}`)
	end
end

local function waitUntil(what: string, seconds: number, condition: () -> any): any
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		local value = condition()
		if value then
			return value
		end
		task.wait(0.05)
	end
	error(`tempo esgotado: {what}`)
end

local function request(name: string, ...: any): any
	task.wait(0.12) -- respeita o limite de frequência
	local ok, result = ClientNet.request(name, ...)
	assert(ok, `{name} recusado: {result}`)
	return result
end

local function refused(expected: string, name: string, ...: any)
	task.wait(0.12)
	local ok, reason = ClientNet.request(name, ...)
	assert(not ok and reason == expected, `esperava {expected}, veio {ok} {reason}`)
end

local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local plot = waitUntil("vaga", 10, function()
	local workshop = workspace:FindFirstChild("Workshop")
	for _, candidate in if workshop then workshop:GetChildren() else {} do
		if candidate:GetAttribute("OwnerUserId") == player.UserId then
			return candidate
		end
	end
	return nil
end)

local ids: { [string]: string } = {}
local function place(key: string, catalogId: string, cframe: CFrame, target: string?)
	local result = request("PlacePiece", catalogId, cframe, target ~= nil, if target then ids[target] else nil)
	assert(result.Warning == nil, `{key}: {result.Warning}`)
	ids[key] = result.PieceId
end

test("a interface aparece e o personagem nasce na própria vaga", function()
	assert(player:WaitForChild("PlayerGui"):WaitForChild("BuildUI", 5), "sem BuildUI")
	task.wait(1)
	local distance = (character:GetPivot().Position - plot.Spawn.Position).Magnitude
	assert(distance < 15, `nasceu a {distance} studs da vaga`)
end)

test("a versão aparece em preto dentro da tela", function()
	local Version = require(ReplicatedStorage.Shared.Config.Version)
	local label: any = player.PlayerGui:WaitForChild("VersionUI", 5).Version
	assert(label.Text == Version.Text and label.TextColor3 == Color3.new(0, 0, 0))
	local corner, screen = label.AbsolutePosition + label.AbsoluteSize, label.Parent.AbsoluteSize
	assert(label.TextFits and corner.X <= screen.X and corner.Y <= screen.Y, `{corner} em {screen}`)
	table.insert(lines, `     versão na tela: {label.Text}`)
end)

local CameraTest = require(script.Parent.CameraTest)
CameraTest.run(test)
require(script.Parent.InputTest).run({ Test = test, WaitUntil = waitUntil, Plot = plot })

-- Uma falha em uma parte não pode atrapalhar as seguintes.
local function reset()
	if plot:GetAttribute("Testing") then
		request("StopTest")
		task.wait(1)
	end
	local all = {}
	for _, part in plot.Pieces:GetChildren() do
		table.insert(all, part:GetAttribute("PieceId"))
	end
	if #all > 0 then
		request("RemovePieces", all)
	end
end

reset()
test("monta um carrinho com banheira, banco e quatro rodas", function()
	place("tub", "Bathtub", CFrame.new(0, 2.5, 0))
	place("chair", "DriverSeat", CFrame.new(0, 4, 0), "tub")
	for index, corner in { Vector3.new(-2.5, 1.5, -2.5), Vector3.new(2.5, 1.5, -2.5), Vector3.new(-2.5, 1.5, 2.5), Vector3.new(2.5, 1.5, 2.5) } do
		place(`wheel{index}`, "CarWheel", CFrame.new(corner), "tub")
	end
	waitUntil("totais", 3, function()
		return plot:GetAttribute("PieceCount") == 6 and plot:GetAttribute("ConnectionCount") == 5
	end)
	assert(#plot.Pieces:GetChildren() == 6 and #plot.Connections:GetChildren() == 5)
end)

test("o peso físico é o do catálogo", function()
	for _, part in plot.Pieces:GetChildren() do
		if part.Name == "Bathtub" then
			assert(math.abs(part.Mass - 140) < 1, `banheira pesa {part.Mass}`)
		elseif part.Name == "CarWheel" then
			assert(math.abs(part.Mass - 40) < 1, `roda pesa {part.Mass}`)
		end
	end
end)

test("mover, unir, separar e remover", function()
	place("ball", "BeachBall", CFrame.new(12, 1.5, 0))
	refused("TooFar", "UnifyPieces", { ids.ball, ids.tub })
	request("MovePieces", { ids.ball }, CFrame.new(0, 5, 2.5))
	local before = plot:GetAttribute("ConnectionCount")
	request("UnifyPieces", { ids.ball, ids.tub })
	assert(plot:GetAttribute("ConnectionCount") > before, "não uniu")
	request("SeparatePieces", { ids.tub, ids.ball })
	request("RemovePieces", { ids.ball })
	refused("UnknownPiece", "RemovePieces", { ids.ball })
end)

test("o servidor recusa pedidos inválidos", function()
	refused("OutOfBounds", "PlacePiece", "Crate", CFrame.new(500, 1.5, 0))
	refused("BadRequest", "PlacePiece", "Crate", CFrame.new(0 / 0, 0, 0))
	refused("BadRequest", "PlacePiece", 5, CFrame.new())
	refused("BadRequest", "UnifyPieces", ids.tub)
	refused("UnknownPiece", "PlacePiece", "Foguete", CFrame.new(0, 5, 0))
	refused("NotTesting", "StopTest")
	refused("BadRequest", "PlacePiece", "Crate", CFrame.new(0, 5, 0), "sim")
	refused("BadRequest", "RemovePieces", {})
	refused("BadRequest", "RemovePieces", ids.tub)
	refused("GroupTooSmall", "UnifyPieces", { ids.tub })
	refused("UnknownPiece", "MovePieces", { ids.tub, "p9999" }, CFrame.new(0, 5, 0))
end)

test("duplicar o carrinho inteiro, desfazer e refazer", function()
	local all = { ids.tub, ids.chair, ids.wheel1, ids.wheel2, ids.wheel3, ids.wheel4 }
	local function totals(pieces: number, connections: number)
		waitUntil(`{pieces} peças e {connections} conexões`, 3, function()
			return #plot.Pieces:GetChildren() == pieces and #plot.Connections:GetChildren() == connections
		end)
	end
	refused("OutOfBounds", "DuplicatePieces", all, CFrame.new(18, 2.5, 0))
	totals(6, 5)
	request("DuplicatePieces", all, CFrame.new(10, 2.5, 0))
	totals(12, 10)
	request("Undo")
	totals(6, 5)
	request("Redo")
	totals(12, 10)
	request("Undo")
	totals(6, 5)
end)

test("no teste o dono senta, o carrinho desce e as rodas giram", function()
	request("StartTest")
	local vehicle = waitUntil("veículo", 5, function()
		return workspace.TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
	end)
	waitUntil("sentar", 5, function()
		return humanoid.SeatPart ~= nil
	end)
	refused("Testing", "RemovePieces", { ids.tub })
	refused("Testing", "Undo")
	task.wait(0.4)
	CameraTest.drag("no veículo")
	local tub = vehicle:WaitForChild("Bathtub") :: BasePart
	local wheel = vehicle:WaitForChild("CarWheel") :: BasePart
	local start = tub.Position
	local fastestSpin = 0
	for _ = 1, 100 do
		task.wait(0.05)
		fastestSpin = math.max(fastestSpin, wheel.AssemblyAngularVelocity.Magnitude)
	end
	local distance = start.Z - tub.Position.Z
	table.insert(lines, string.format("     desceu %.0f studs em 5 s; giro máximo %.0f rad/s; inclinação lateral %.2f", distance, fastestSpin, tub.CFrame.XVector.Y))
	assert(distance > 60, `só andou {distance} studs`)
	assert(fastestSpin > 5, `as rodas quase não giraram: {fastestSpin}`)
	assert(tub.CFrame.YVector.Y > 0.8, "capotou")
	assert(#vehicle:GetChildren() == 6, "perdeu peças")
	for _, part in vehicle:GetChildren() do
		assert((part.Position - tub.Position).Magnitude < 8, `{part.Name} se soltou`)
	end
end)

test("parar o teste devolve o jogador à vaga", function()
	request("StopTest")
	waitUntil("veículo sumir", 5, function()
		return #workspace.TestVehicles:GetChildren() == 0
	end)
	task.wait(1)
	local now = player.Character :: Model
	local offset = now:GetPivot().Position - plot.Spawn.Position
	assert(offset.Magnitude < 15, `não voltou para a vaga: {offset}, personagem trocado: {now ~= character}`)
	assert(#plot.Pieces:GetChildren() == 6, "a construção original mudou")
end)

require(script.Parent.DriveTest).run({
	Test = test,
	WaitUntil = waitUntil,
	Request = request,
	Place = place,
	Ids = ids,
	Lines = lines,
	Vehicle = function(): any
		return waitUntil("veículo", 5, function()
			return workspace.TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
		end)
	end,
})

test("peça sem conexão se solta no teste", function()
	place("loose", "Crate", CFrame.new(0, 2, 8))
	request("StartTest")
	local vehicle = waitUntil("veículo", 5, function()
		return workspace.TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
	end)
	local tub, crate = vehicle:WaitForChild("Bathtub"), vehicle:WaitForChild("Crate")
	waitUntil("caixote ficar para trás", 12, function()
		return (crate.Position - tub.Position).Magnitude > 25
	end)
	task.wait(1)
	request("StopTest")
end)

reset()
require(script.Parent.WaterTest).run({
	Test = test,
	WaitUntil = waitUntil,
	Request = request,
	Place = place,
	Ids = ids,
	Lines = lines,
	Plot = plot,
	Vehicle = function(): any
		return waitUntil("veículo", 5, function()
			return workspace.TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
		end)
	end,
})

reset()
require(script.Parent.HillTest).run({
	Test = test,
	WaitUntil = waitUntil,
	Request = request,
	Place = place,
	Ids = ids,
	Lines = lines,
	Plot = plot,
	Vehicle = function(): any
		return waitUntil("veículo", 5, function()
			return workspace.TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
		end)
	end,
})

reset()
require(script.Parent.RaceTest).run({
	Test = test,
	WaitUntil = waitUntil,
	Request = request,
	Refused = refused,
	Lines = lines,
	Plot = plot,
	Vehicle = function(): any
		return waitUntil("veículo", 5, function()
			return workspace.TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
		end)
	end,
})

reset()
require(script.Parent.CartTest).run({
	Test = test,
	WaitUntil = waitUntil,
	Request = request,
	Refused = refused,
	Lines = lines,
	Plot = plot,
	Vehicle = function(): any
		return waitUntil("veículo", 5, function()
			return workspace.TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
		end)
	end,
})

reset()
require(script.Parent.ScrapHillTest).run({
	Test = test,
	WaitUntil = waitUntil,
	Request = request,
	Lines = lines,
	Vehicle = function(): any
		return waitUntil("veículo", 5, function()
			return workspace.TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
		end)
	end,
})

reset()
require(script.Parent.ScrapRaceTest).run({
	Test = test,
	WaitUntil = waitUntil,
	Request = request,
	Lines = lines,
	Vehicle = function(): any
		return waitUntil("veículo", 5, function()
			return workspace.TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
		end)
	end,
})

reset()
require(script.Parent.ScrapTest).run({
	Test = test,
	WaitUntil = waitUntil,
	Request = request,
	Lines = lines,
	Vehicle = function(): any
		return waitUntil("veículo", 5, function()
			return workspace.TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
		end)
	end,
})

reset()
test("o limite de peças é aplicado", function()
	-- Uma fila de 10 bolas, copiada em blocos até encher.
	local row = {}
	for index = 1, 10 do
		row[index] = request("PlacePiece", "BeachBall", CFrame.new(-18 + index * 3, 20, -18)).PieceId
	end
	local count = plot:GetAttribute("PieceCount") :: number
	local depth = 0
	while count < 60 do
		depth += 1
		local size = math.min(10, 60 - count)
		request("DuplicatePieces", table.move(row, 1, size, 1, {}), CFrame.new(-15, 20, -18 + depth * 3))
		count += size
	end
	refused("PieceLimit", "DuplicatePieces", { row[1] }, CFrame.new(0, 10, 0))
	refused("PieceLimit", "PlacePiece", "BeachBall", CFrame.new(0, 10, 0))
end)

local finish = ReplicatedStorage:WaitForChild("FinishTest") :: RemoteEvent
finish:FireServer(passed, failed, table.concat(lines, "\n"))
