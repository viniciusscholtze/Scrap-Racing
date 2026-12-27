-- Só no arquivo de teste: usa a construção como um jogador, com mouse, teclado e toque simulados.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)

local InputTest = {}

type Tools = {
	Test: (string, () -> ()) -> (),
	WaitUntil: (string, number, () -> any) -> any,
	Plot: any,
}

function InputTest.run(tools: Tools)
	local test, waitUntil, plot = tools.Test, tools.WaitUntil, tools.Plot
	local player = Players.LocalPlayer
	local gui: any = player:WaitForChild("PlayerGui"):WaitForChild("BuildUI")
	local catalogGui: any = player.PlayerGui:WaitForChild("CatalogUI")
	local boxes: any = player.PlayerGui:WaitForChild("SelectionBoxes")
	local camera = workspace.CurrentCamera :: Camera
	local input: any = UserInputService:CreateVirtualInput()
	input.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local floor = plot.Floor :: BasePart

	local function click(position: Vector2)
		input:SendMousePosition(position)
		task.wait(0.15)
		input:SendMouseButton(position, Enum.UserInputType.MouseButton1, true)
		task.wait(0.05)
		input:SendMouseButton(position, Enum.UserInputType.MouseButton1, false)
		task.wait(0.35)
	end

	local function tap(position: Vector2)
		input:SendTouch(1, Enum.UserInputState.Begin, position)
		task.wait(0.05)
		input:SendTouch(1, Enum.UserInputState.End, position)
		task.wait(0.4)
	end

	local function key(code: Enum.KeyCode)
		input:SendKey(true, code)
		task.wait(0.05)
		input:SendKey(false, code)
		task.wait(0.25)
	end

	local function scroll(position: Vector2, steps: number)
		input:SendMousePosition(position)
		task.wait(0.1)
		for _ = 1, math.abs(steps) do
			input:SendPointerAction(position, { Wheel = math.sign(steps) })
			task.wait(0.05)
		end
		task.wait(0.35)
	end

	-- Arrasta com o botão direito. O cursor pode ficar preso no lugar, como na câmera.
	local function dragRight(from: Vector2, offset: Vector2, modifier: Enum.KeyCode?)
		if modifier then
			input:SendKey(true, modifier)
		end
		input:SendMousePosition(from)
		task.wait(0.15)
		input:SendMouseButton(from, Enum.UserInputType.MouseButton2, true)
		task.wait(0.1)
		local position = from
		for _ = 1, 10 do
			if UserInputService.MouseBehavior == Enum.MouseBehavior.Default then
				position += offset / 10
				input:SendMousePosition(position)
			else
				input:SendMouseDelta(offset / 10)
			end
			task.wait()
		end
		task.wait(0.1)
		input:SendMouseButton(position, Enum.UserInputType.MouseButton2, false)
		if modifier then
			input:SendKey(false, modifier)
		end
		task.wait(0.4)
	end

	local function center(target: any): Vector2
		return target.AbsolutePosition + target.AbsoluteSize / 2
	end

	-- Abre a tela de itens com B, se estiver fechada, e rola até a peça.
	local function catalogButton(id: string): Vector2
		if not catalogGui.Enabled then
			key(Enum.KeyCode.B)
			assert(catalogGui.Enabled, "B não abriu o catálogo")
		end
		local list = catalogGui.Catalog.List
		local created = list[id]
		local offset = created.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y
		list.CanvasPosition = Vector2.new(0, math.max(0, offset - 20))
		task.wait(0.1)
		return center(created)
	end

	-- Rola a lista de comandos até o botão aparecer.
	local function toolButton(id: string): Vector2
		local list = gui.Tools.List
		list.CanvasPosition = Vector2.zero
		task.wait(0.1)
		local target = list:FindFirstChild(id) -- list.remove seria o método antigo do Roblox
		local offset = target.AbsolutePosition.Y - list.AbsolutePosition.Y
		list.CanvasPosition = Vector2.new(0, math.max(0, offset - 20))
		task.wait(0.1)
		return center(target)
	end

	-- Ponto da vaga (relativo ao centro do chão) na tela.
	local function onScreen(point: Vector3): Vector2
		local world = floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0) * point
		local screen, visible = camera:WorldToScreenPoint(world)
		assert(visible, `ponto fora da tela: {point}`)
		return Vector2.new(screen.X, screen.Y)
	end

	local function isOnlySelected(part: BasePart): boolean
		local shown = boxes:GetChildren()
		return #shown == 1 and shown[1].Adornee == part
	end

	local function selectedCount(expected: number)
		local shown = #boxes:GetChildren()
		assert(shown == expected, `{shown} selecionadas, esperava {expected}`)
	end

	local function count(name: string): number
		return plot:GetAttribute(name) or 0
	end

	local function find(name: string): any
		return waitUntil(name, 3, function()
			return plot.Pieces:FindFirstChild(name)
		end)
	end

	local function pivot(part: BasePart): CFrame
		return (floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0)):ToObjectSpace(part.CFrame)
	end

	-- Câmera fixa, para os pontos da tela não dependerem de onde o personagem está.
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(floor.Position + Vector3.new(14, 20, 24), floor.Position)
	task.wait(0.3)

	test("B abre a tela de itens, com 3D, categorias e busca", function()
		assert(not catalogGui.Enabled and gui.openCatalog.Visible, "não começou fechada")
		key(Enum.KeyCode.B)
		assert(catalogGui.Enabled, "não abriu")
		task.wait(1)
		local panel = catalogGui.Catalog
		local list = panel.List
		local function shown(): number
			local total = 0
			for _, cell in list:GetChildren() do
				total += if cell:IsA("TextButton") and cell.Visible then 1 else 0
			end
			return total
		end
		assert(shown() == #PartCatalog.List, `{shown()} itens`)
		for _, entry in PartCatalog.List do
			local model = list[entry.Id].View:FindFirstChildOfClass("Model")
			assert(model and #model:GetChildren() > 0, `sem imagem: {entry.Id}`)
			assert(list[entry.Id].Title.TextFits, `nome cortado: {entry.Id}`)
		end
		-- Percorre a lista inteira, para as imagens do teste mostrarem todos os itens.
		for page = 0, math.floor(list.AbsoluteCanvasSize.Y / list.AbsoluteWindowSize.Y) do
			list.CanvasPosition = Vector2.new(0, page * list.AbsoluteWindowSize.Y * 0.9)
			task.wait(2.5)
		end
		input:SendMousePosition(catalogButton("Sofa"))
		task.wait(1.5)
		assert(string.find(panel.Preview.Title.Text, "Sof"), `prévia: {panel.Preview.Title.Text}`)
		assert(panel.Preview.View:FindFirstChildOfClass("Model"), "prévia sem modelo")
		click(center(panel.Side.Categories.Wheels))
		local wheels = 0
		for _, entry in PartCatalog.List do
			wheels += if entry.Behavior == "Wheel" then 1 else 0
		end
		assert(shown() == wheels and list.CarWheel.Visible, `{shown()} rodas`)
		task.wait(1)
		panel.Side.Search.Text = "MAQUINA"
		local pt = shown()
		panel.Side.Search.Text = "machine"
		assert(pt == 2 or shown() == 2, "a busca não achou as duas máquinas")
		panel.Side.Search.Text = ""
		click(center(panel.Side.Categories.All))
		for _, row in panel.Side.Categories:GetChildren() do
			assert(not row:IsA("TextButton") or row.TextFits, `texto cortado: {row.Name}`)
		end
		-- Só fecha clicando fora: nem repetir a aba, nem clicar entre dois botões, nem no vazio.
		for _, name in { "Wheels", "Furniture", "Seat", "SavedCars", "All" } do
			local row = panel.Side.Categories[name]
			local between = Vector2.new(center(row).X, row.AbsolutePosition.Y + row.AbsoluteSize.Y + 2)
			for _, point in { center(row), center(row), between, between } do
				click(point)
				assert(catalogGui.Enabled, `fechou ao clicar em {name}`)
			end
		end
		click(center(panel.Side.Categories.Seat))
		click(list.AbsolutePosition + list.AbsoluteSize * 0.8)
		click(center(panel.Preview.Title))
		assert(catalogGui.Enabled, "fechou ao clicar no vazio")
		click(center(panel.Side.Categories.All))
		key(Enum.KeyCode.B)
		assert(not catalogGui.Enabled, "não fechou com B")
		click(center(gui.openCatalog))
		assert(catalogGui.Enabled, "o botão não abriu")
		click(Vector2.new(4, catalogGui.Backdrop.AbsoluteSize.Y / 2))
		assert(not catalogGui.Enabled, "clicar fora não fechou")
		assert(not gui.Tools.List.multi.Visible, "Várias não deveria aparecer com mouse")
	end)

	-- Antes dos testes de toque: o Roblox às vezes ignora o primeiro clique do mouse depois de um toque simulado.
	local function attribute(name: string, expected: any)
		waitUntil(`{name} = {expected}`, 3, function()
			return plot:GetAttribute(name) == expected
		end)
	end

	test("carros salvos: usar o carro pronto, salvar, recarregar e apagar", function()
		key(Enum.KeyCode.B)
		local panel = catalogGui.Catalog
		local cells = panel.Saved.List
		local function openTab()
			if not catalogGui.Enabled then
				key(Enum.KeyCode.B)
			end
			click(center(panel.Side.Categories.SavedCars))
			assert(panel.Saved.Visible and not panel.List.Visible, `a aba não abriu: tela {catalogGui.Enabled}, salvos {panel.Saved.Visible}, itens {panel.List.Visible}, botão em {center(panel.Side.Categories.SavedCars)}`)
		end
		openTab()
		assert(cells:FindFirstChild("ready1"), "sem o carro pronto")
		assert(not cells.ready1:FindFirstChild("delete"), "o carro pronto pode ser apagado")
		assert(cells.save.TextFits and panel.Saved.Info.TextFits and panel.Preview.Info.TextFits and panel.Preview.take.TextFits, "texto cortado")
		task.wait(3) -- para as imagens do teste
		click(center(cells.save))
		assert(panel.Notice.Visible and #cells:GetChildren() == 4, "salvou a vaga vazia")
		task.wait(1)
		click(center(cells.ready1))
		assert(not catalogGui.Enabled, "o catálogo ficou aberto")
		attribute("PieceCount", 21)
		attribute("Loose", 0)
		attribute("Wheels", 4)
		task.wait(3)
		key(Enum.KeyCode.U)
		attribute("PieceCount", 0)
		key(Enum.KeyCode.J)
		attribute("PieceCount", 21)
		local connections = count("ConnectionCount")
		openTab()
		task.wait(1)
		click(center(cells.save))
		waitUntil("salvar", 3, function()
			return cells:FindFirstChild("car1")
		end)
		task.wait(3)
		key(Enum.KeyCode.B)
		click(toolButton("whole"))
		key(Enum.KeyCode.X)
		attribute("PieceCount", 0)
		openTab()
		click(center(cells.car1))
		attribute("PieceCount", 21)
		assert(count("ConnectionCount") == connections, "as conexões mudaram")
		openTab()
		click(center(cells.car1.delete))
		assert(cells:FindFirstChild("car1"), "apagou no primeiro clique")
		click(center(cells.car1.delete))
		waitUntil("apagar", 3, function()
			return not cells:FindFirstChild("car1")
		end)
		attribute("PieceCount", 21)
		click(center(panel.Side.Categories.All))
		assert(panel.List.Visible and not panel.Saved.Visible, "a aba não fechou")
		key(Enum.KeyCode.B)
		click(toolButton("whole"))
		key(Enum.KeyCode.X)
		attribute("PieceCount", 0)
	end)

	test("mouse: escolher no catálogo, girar e colocar", function()
		click(catalogButton("Bathtub"))
		assert(workspace:FindFirstChild("Ghost"), "sem prévia")
		assert(not catalogGui.Enabled, "o catálogo ficou aberto")
		key(Enum.KeyCode.R)
		click(onScreen(Vector3.new(0, 0, 0)))
		local tub = find("Bathtub")
		local placed = pivot(tub)
		assert(math.abs(placed.Y - 1) < 0.01, `altura {placed.Y}`)
		assert(math.abs(placed.ZVector.X) > 0.99, "não girou 90 graus")
		assert(math.abs(placed.X) < 1 and math.abs(placed.Z) < 1, `ficou em {placed.Position}`)
	end)

	test("mouse: a roda gruda na lateral com o eixo para fora", function()
		click(catalogButton("CartWheel"))
		-- Lateral da banheira virada para a câmera (+Z depois de girada).
		local tub = find("Bathtub")
		local side = pivot(tub).Position + Vector3.new(0, 0, 2)
		click(onScreen(side))
		local wheel = find("CartWheel")
		assert(math.abs(pivot(wheel).XVector.Z) > 0.99, "eixo errado")
		waitUntil("conexão automática", 2, function()
			return count("ConnectionCount") == 1
		end)
		assert(plot.Connections:GetChildren()[1].Color == Color3.fromRGB(70, 200, 255), "não é eixo")
	end)

	test("teclado e mouse: selecionar, mover e subir", function()
		key(Enum.KeyCode.F)
		assert(not workspace:FindFirstChild("Ghost"), "a prévia ficou")
		click(catalogButton("Crate"))
		click(onScreen(Vector3.new(8, 0, 5)))
		local crate = find("Crate")
		key(Enum.KeyCode.F)
		click(onScreen(pivot(crate).Position))
		assert(isOnlySelected(crate), "não selecionou")
		key(Enum.KeyCode.M)
		scroll(onScreen(Vector3.new(-9, 0, 5)), 2)
		local before = crate.Position
		click(onScreen(Vector3.new(-9, 0, 5)))
		waitUntil("mover", 2, function()
			return crate.Position ~= before
		end)
		local moved = pivot(crate)
		assert(math.abs(moved.Y - 2) < 0.01, `altura {moved.Y}`)
		assert(math.abs(moved.X + 9) < 1, `ficou em {moved.Position}`)
	end)

	local function ctrlClick(position: Vector2)
		input:SendKey(true, Enum.KeyCode.LeftControl)
		click(position)
		input:SendKey(false, Enum.KeyCode.LeftControl)
		task.wait(0.1)
	end

	test("unir peças distantes avisa e não muda nada", function()
		key(Enum.KeyCode.F)
		click(onScreen(pivot(find("Crate")).Position))
		ctrlClick(onScreen(pivot(find("Bathtub")).Position + Vector3.new(0, 1, 0)))
		selectedCount(2)
		key(Enum.KeyCode.C)
		assert(gui.Toast.Visible, "sem aviso")
		assert(count("ConnectionCount") == 1)
		assert(not find("Crate"):GetAttribute("GroupId"))
	end)

	test("C une as selecionadas, e C de novo separa", function()
		key(Enum.KeyCode.F)
		click(onScreen(pivot(find("CartWheel")).Position))
		ctrlClick(onScreen(pivot(find("Bathtub")).Position + Vector3.new(0, 1, 0)))
		selectedCount(2)
		assert(string.find(gui.Tools.unify.Text, "2"), gui.Tools.unify.Text)
		key(Enum.KeyCode.C)
		waitUntil("unir", 2, function()
			return find("Bathtub"):GetAttribute("GroupId") ~= nil
		end)
		assert(count("ConnectionCount") == 1)
		key(Enum.KeyCode.C)
		waitUntil("separar", 2, function()
			return count("ConnectionCount") == 0 and not find("Bathtub"):GetAttribute("GroupId")
		end)
	end)

	test("scroll sobe e desce a seleção sem mexer no zoom", function()
		key(Enum.KeyCode.F)
		local crate = find("Crate")
		click(onScreen(pivot(crate).Position))
		assert(isOnlySelected(crate), "não selecionou")
		local start = pivot(crate).Y
		scroll(onScreen(Vector3.new(0, 0, 9)), 6)
		waitUntil("subir 1,5", 2, function()
			return math.abs(pivot(crate).Y - start - 1.5) < 0.01
		end)
		scroll(onScreen(Vector3.new(0, 0, 9)), -20)
		waitUntil("parar no chão", 3, function()
			return math.abs(pivot(crate).Y - 1.5) < 0.01
		end)
	end)

	test("Ctrl + botão direito na peça selecionada gira para os dois lados", function()
		local tub = find("Bathtub")
		key(Enum.KeyCode.F)
		click(onScreen(pivot(tub).Position + Vector3.new(0, 1, 0)))
		assert(isOnlySelected(tub), "não selecionou")
		local before = pivot(tub)
		dragRight(onScreen(before.Position + Vector3.new(0, 1, 0)), Vector2.new(180, 0), Enum.KeyCode.LeftControl)
		waitUntil("girar 90 graus", 2, function()
			return math.abs(pivot(tub).ZVector:Dot(before.ZVector)) < 0.01
		end)
		assert(pivot(tub).YVector.Y > 0.999, "tombou")
		dragRight(onScreen(pivot(tub).Position + Vector3.new(0, 1, 0)), Vector2.new(0, 180), Enum.KeyCode.LeftControl)
		waitUntil("tombar 90 graus", 2, function()
			return math.abs(pivot(tub).YVector.Y) < 0.01
		end)
		assert(tub.Visual:GetChildren()[1].LocalTransparencyModifier == 0 and not workspace:FindFirstChild("Ghost"), "a prévia ficou")
		assert(UserInputService.MouseBehavior == Enum.MouseBehavior.Default, "o cursor ficou preso")
		key(Enum.KeyCode.U)
		key(Enum.KeyCode.U)
		waitUntil("desfazer os giros", 2, function()
			return pivot(tub):FuzzyEq(before, 0.001)
		end)
	end)

	test("Ctrl + botão direito gira a peça que está na mão", function()
		click(catalogButton("Plank"))
		local spot = onScreen(Vector3.new(6, 0, -6))
		dragRight(spot, Vector2.new(180, 0), Enum.KeyCode.LeftControl)
		click(spot)
		local plank = find("Plank")
		assert(math.abs(pivot(plank).ZVector.X) > 0.99, `ficou {pivot(plank).ZVector}`)
		key(Enum.KeyCode.F)
		click(onScreen(pivot(plank).Position))
		key(Enum.KeyCode.X)
	end)

	test("botão direito sozinho é da câmera; scroll só sem peça ou com Shift", function()
		key(Enum.KeyCode.F)
		local fixed = camera.CFrame
		camera.CameraType = Enum.CameraType.Custom
		task.wait(0.5)
		local function look(): (Vector3, number)
			return camera.CFrame.LookVector, (camera.CFrame.Position - camera.Focus.Position).Magnitude
		end
		local middle = camera.ViewportSize / 2 - Vector2.new(0, 60)
		local direction, zoom = look()
		scroll(middle, -3)
		dragRight(middle, Vector2.new(120, 0))
		task.wait(0.5)
		local newDirection, newZoom = look()
		assert(newZoom > zoom + 1, `sem peça, zoom de {zoom} para {newZoom}`)
		assert(direction:Dot(newDirection) < 0.99, "sem peça, a câmera não girou")
		-- Com uma peça na mão, os dois mexem na peça, e a câmera fica parada.
		click(catalogButton("Crate"))
		-- O cursor precisa estar na vaga; o personagem está nela, então o centro serve.
		local spot = nil
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = fixed
		task.wait(0.2)
		camera.CameraType = Enum.CameraType.Custom
		task.wait(0.5)
		for index = 0, 48 do
			local x, y = 0.3 + 0.07 * (index % 7), 0.3 + 0.08 * (index // 7)
			local candidate = Vector2.new(camera.ViewportSize.X * x, camera.ViewportSize.Y * y)
			input:SendMousePosition(candidate)
			task.wait(0.05)
			local ghost: any = workspace:FindFirstChild("Ghost")
			if ghost and ghost:FindFirstChildOfClass("Highlight").Enabled then
				spot = candidate
				break
			end
		end
		assert(spot, "a vaga não está na tela")
		direction, zoom = look()
		scroll(spot, -3)
		dragRight(spot, Vector2.new(120, 0), Enum.KeyCode.LeftControl)
		task.wait(0.5)
		newDirection, newZoom = look()
		assert(math.abs(newZoom - zoom) < 0.5, `com peça, zoom de {zoom} para {newZoom}`)
		assert(direction:Dot(newDirection) > 0.999, "com peça, a câmera girou")
		dragRight(spot, Vector2.new(120, 0))
		task.wait(0.3)
		newDirection = look()
		assert(direction:Dot(newDirection) < 0.99, "sem Ctrl, a câmera não girou")
		input:SendKey(true, Enum.KeyCode.LeftShift)
		scroll(spot, 3)
		input:SendKey(false, Enum.KeyCode.LeftShift)
		newZoom = select(2, look())
		assert(newZoom < zoom - 1, `com Shift, zoom de {zoom} para {newZoom}`)
		key(Enum.KeyCode.F)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = fixed
		task.wait(0.3)
	end)

	test("toque: tocar posiciona e COLOCAR confirma", function()
		tap(catalogButton("Barrel"))
		assert(catalogGui.Enabled and catalogGui.Catalog.Preview.Title.Text ~= "", "o primeiro toque deveria só mostrar")
		tap(catalogButton("Barrel"))
		assert(
			workspace:FindFirstChild("Ghost") and gui.Bottom.place.Visible,
			`prévia {workspace:FindFirstChild("Ghost")}, preferida {UserInputService.PreferredInput}, última {UserInputService:GetLastInputType()}, toque {UserInputService.TouchEnabled}`
		)
		tap(onScreen(Vector3.new(0, 0, 9)))
		assert(not plot.Pieces:FindFirstChild("Barrel"), "colocou sem confirmar")
		tap(center(gui.Bottom.place))
		local barrel = find("Barrel")
		assert(math.abs(pivot(barrel).Z - 9) < 1, `ficou em {pivot(barrel).Position}`)
		tap(toolButton("cancel"))
		tap(onScreen(pivot(barrel).Position))
		assert(isOnlySelected(barrel), "não selecionou com toque")
	end)

	test("remover todas as peças pelo teclado", function()
		for _, part in plot.Pieces:GetChildren() do
			key(Enum.KeyCode.F)
			click(onScreen(pivot(part).Position))
			key(Enum.KeyCode.X)
		end
		waitUntil("vaga vazia", 2, function()
			return count("PieceCount") == 0
		end)
	end)

	local function pieceCount(expected: number)
		waitUntil(`{expected} peças`, 3, function()
			return count("PieceCount") == expected and #plot.Pieces:GetChildren() == expected
		end)
		task.wait(0.1)
	end

	local function clickPiece(part: BasePart)
		click(onScreen(pivot(part).Position))
	end

	local originals: { any } = {}
	local copies: { any } = {}

	test("seleção múltipla com Ctrl e duplicar as duas juntas", function()
		click(catalogButton("Crate"))
		click(onScreen(Vector3.new(-9, 0, 4)))
		click(onScreen(Vector3.new(-5, 0, 4)))
		pieceCount(2)
		originals = plot.Pieces:GetChildren()
		key(Enum.KeyCode.F)
		clickPiece(originals[1])
		input:SendKey(true, Enum.KeyCode.LeftControl)
		clickPiece(originals[2])
		input:SendKey(false, Enum.KeyCode.LeftControl)
		selectedCount(2)
		key(Enum.KeyCode.K)
		assert(#(workspace :: any).Ghost:GetChildren() == 3, "a prévia não mostra as duas peças")
		click(onScreen(Vector3.new(4, 0, 4)))
		pieceCount(4)
		key(Enum.KeyCode.F)
		for _, part in plot.Pieces:GetChildren() do
			if not table.find(originals, part) then
				table.insert(copies, part)
			end
		end
		local before = (originals[1].Position - originals[2].Position).Magnitude
		local after = (copies[1].Position - copies[2].Position).Magnitude
		assert(math.abs(before - after) < 0.01, `distância {before} virou {after}`)
	end)

	test("unidas: um clique seleciona o grupo, que se move junto", function()
		clickPiece(copies[1])
		ctrlClick(onScreen(pivot(copies[2]).Position))
		selectedCount(2)
		key(Enum.KeyCode.C)
		key(Enum.KeyCode.F)
		selectedCount(0)
		clickPiece(copies[1])
		selectedCount(2)
		local offset = copies[2].Position - copies[1].Position
		local before = copies[1].Position
		key(Enum.KeyCode.M)
		click(onScreen(Vector3.new(4, 0, -4)))
		waitUntil("mover o grupo", 2, function()
			return copies[1].Position ~= before
		end)
		assert((copies[2].Position - copies[1].Position - offset).Magnitude < 0.01, "o grupo se deformou")
		selectedCount(2)
	end)

	test("remover o grupo, desfazer e refazer pelo teclado", function()
		key(Enum.KeyCode.X)
		pieceCount(2)
		key(Enum.KeyCode.U)
		pieceCount(4)
		key(Enum.KeyCode.J)
		pieceCount(2)
		input:SendKey(true, Enum.KeyCode.LeftControl)
		key(Enum.KeyCode.Z)
		input:SendKey(false, Enum.KeyCode.LeftControl)
		pieceCount(4)
		local restored: any = nil
		for _, part in plot.Pieces:GetChildren() do
			if not table.find(originals, part) then
				restored = part
			end
		end
		clickPiece(restored)
		selectedCount(2)
		key(Enum.KeyCode.C) -- separa
		key(Enum.KeyCode.F)
		clickPiece(restored)
		selectedCount(1)
	end)

	test("toque: botões Várias, Remover e Desfazer", function()
		local list = gui.Tools.List
		local function press(name: string)
			tap(toolButton(name))
		end
		tap(onScreen(Vector3.new(0, 0, 16))) -- o primeiro toque troca os botões do mouse pelos do toque
		press("more")
		assert(list.snap.Visible, "as opções avançadas não abriram")
		press("cancel")
		assert(list.up.Visible and list.multi.Visible, "faltam os botões do toque")
		press("multi")
		for _, part in plot.Pieces:GetChildren() do
			tap(onScreen(pivot(part).Position))
		end
		selectedCount(4)
		press("remove")
		pieceCount(0)
		press("undo")
		pieceCount(4)
		press("redo")
		pieceCount(0)
		press("multi")
		press("more")
		assert(not list.snap.Visible, "as opções avançadas não fecharam")
	end)

	test("carro do zero só com cliques, começando pelo banco do motorista", function()
		key(Enum.KeyCode.V)
		assert(gui.Toast.Visible and plot:GetAttribute("Testing") ~= true, "testou sem peças")
		click(catalogButton("Bathtub"))
		click(onScreen(Vector3.new(0, 0, 0)))
		local tub = find("Bathtub")
		click(catalogButton("DriverSeat"))
		click(onScreen(pivot(tub).Position + Vector3.new(0, 1, 1)))
		attribute("HasDriver", true)
		attribute("Loose", 0)
		assert(not workspace:FindFirstChild("Ghost"), "o banco continuou na mão")
		click(catalogButton("CarEngine"))
		click(onScreen(pivot(tub).Position + Vector3.new(0, 1, -2)))
		attribute("Motors", 1)
		click(catalogButton("CarWheel"))
		-- A primeira roda levanta a banheira do chão; a segunda fica na mesma altura.
		click(onScreen(pivot(tub).Position + Vector3.new(2, 0, 2)))
		attribute("Wheels", 1)
		click(onScreen(pivot(tub).Position + Vector3.new(2, 0.4, -2)))
		attribute("Wheels", 2)
		assert(math.abs(pivot(tub).Y - 2) < 0.01, `banheira em {pivot(tub).Y}`)
		for _, part in plot.Pieces:GetChildren() do
			if part.Name == "CarWheel" then
				assert(math.abs(pivot(part).Y - 1.5) < 0.01, `roda em {pivot(part).Y}`)
			end
		end
		-- As do outro lado são tapadas pela banheira: vê-se o lado esquerdo mudando a câmera.
		local before = camera.CFrame
		camera.CFrame = CFrame.lookAt(floor.Position + Vector3.new(-14, 20, 24), floor.Position)
		task.wait(0.3)
		click(onScreen(pivot(tub).Position + Vector3.new(-2, 0, 2)))
		click(onScreen(pivot(tub).Position + Vector3.new(-2, 0, -2)))
		attribute("Wheels", 4)
		camera.CFrame = before
		task.wait(0.3)
		key(Enum.KeyCode.F)
		attribute("Loose", 0)
		assert(string.find(gui.Checklist.Text, "\n"), `lista: {gui.Checklist.Text}`)
	end)

	local crate: any = nil

	test("subir e descer a peça selecionada solta e prende de novo", function()
		click(catalogButton("Crate"))
		click(onScreen(pivot(find("CarEngine")).Position + Vector3.new(0, 1, 0)))
		key(Enum.KeyCode.F)
		crate = find("Crate")
		attribute("Loose", 0)
		clickPiece(crate)
		assert(isOnlySelected(crate), "não selecionou")
		local start = pivot(crate).Y
		key(Enum.KeyCode.E)
		waitUntil("subir 0,25", 2, function()
			return math.abs(pivot(crate).Y - start - 0.25) < 0.01
		end)
		input:SendKey(true, Enum.KeyCode.E)
		task.wait(1.1)
		input:SendKey(false, Enum.KeyCode.E)
		task.wait(0.3)
		local top = pivot(crate).Y
		assert(top - start >= 1, `segurar só subiu {top - start}`)
		attribute("Loose", 1)
		waitUntil("contorno vermelho", 2, function()
			return #player.PlayerGui.LooseBoxes:GetChildren() == 1
		end)
		assert(isOnlySelected(crate), "perdeu a seleção")
		scroll(onScreen(Vector3.new(0, 0, 14)), -1)
		waitUntil("descer pelo scroll", 2, function()
			return math.abs(pivot(crate).Y - top + 0.25) < 0.01
		end)
	end)

	test("testar avisa das peças soltas, e UNIR TUDO prende", function()
		key(Enum.KeyCode.V)
		task.wait(0.3)
		assert(plot:GetAttribute("Testing") ~= true and gui.Toast.Visible, "não avisou")
		key(Enum.KeyCode.F)
		click(center(gui.Tools.unify))
		attribute("Loose", 0)
		waitUntil("sem contorno vermelho", 2, function()
			return #player.PlayerGui.LooseBoxes:GetChildren() == 0
		end)
		key(Enum.KeyCode.U)
		attribute("Loose", 1)
		key(Enum.KeyCode.J)
		attribute("Loose", 0)
	end)

	test("carro inteiro: um botão seleciona e sobe tudo junto", function()
		key(Enum.KeyCode.F)
		click(toolButton("whole"))
		selectedCount(count("PieceCount"))
		local tub = find("Bathtub")
		local y = pivot(tub).Y
		key(Enum.KeyCode.E)
		waitUntil("subir tudo", 2, function()
			return math.abs(pivot(tub).Y - y - 0.25) < 0.01
		end)
		attribute("Loose", 0)
	end)

	test("o carro montado com cliques anda sem perder peças", function()
		key(Enum.KeyCode.V)
		attribute("Testing", true)
		local vehicle: any = waitUntil("veículo", 5, function()
			return (workspace :: any).TestVehicles:FindFirstChild(`Vehicle_{player.UserId}`)
		end)
		local tub = assert(vehicle:WaitForChild("Bathtub", 5), "sem a banheira")
		waitUntil("sentar", 5, function()
			return (player.Character :: any).Humanoid.SeatPart ~= nil
		end)
		local start = tub.Position
		input:SendKey(true, Enum.KeyCode.W)
		task.wait(3)
		input:SendKey(false, Enum.KeyCode.W)
		assert(start.Z - tub.Position.Z > 60, `andou {start.Z - tub.Position.Z}`)
		assert(tub.CFrame.YVector.Y > 0.8, "capotou")
		for _, part in vehicle:GetChildren() do
			assert((part.Position - tub.Position).Magnitude < 10, `{part.Name} se soltou`)
		end
		key(Enum.KeyCode.V)
		task.wait(1.5)
		assert(plot:GetAttribute("Testing") ~= true, "não parou")
		click(toolButton("whole"))
		key(Enum.KeyCode.X)
		attribute("PieceCount", 0)
	end)

	camera.CameraType = Enum.CameraType.Custom
end

return InputTest
