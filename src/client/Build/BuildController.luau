--[[
	Controla as ferramentas de construção: o que está na mão, o que está selecionado e o que cada
	clique, toque ou tecla faz. Nunca altera a construção: só pede ao servidor.
]]
local ContextActionService = game:GetService("ContextActionService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local BuildGeometry = require(ReplicatedStorage.Shared.Build.BuildGeometry)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local Placement = require(ReplicatedStorage.Shared.Build.Placement)
local Texts = require(ReplicatedStorage.Shared.Config.Texts)
local Turning = require(ReplicatedStorage.Shared.Build.Turning)
local BuildUI = require(script.Parent.Parent.UI.BuildUI)
local CatalogUI = require(script.Parent.Parent.UI.CatalogUI)
local ClientNet = require(script.Parent.Parent.Net.ClientNet)
local GhostPreview = require(script.Parent.GhostPreview)
local Held = require(script.Parent.Held)
local LooseMarkers = require(script.Parent.LooseMarkers)
local OwnPlot = require(script.Parent.OwnPlot)
local PieceVisuals = require(script.Parent.PieceVisuals)
local PlotGraph = require(script.Parent.PlotGraph)
local Pointer = require(script.Parent.Pointer)
local ReplayState = require(script.Parent.Parent.Replay.ReplayState)
local Selection = require(script.Parent.Selection)

local FAILED = Color3.fromRGB(240, 70, 60)
local FAIL_FLASH_SECONDS = 1
local CONFIRM_SECONDS = 5
local MOUSE_ACTION = "AdjustPiece"
local MOUSE_PRIORITY = Enum.ContextActionPriority.High.Value + 100
local LIFT_INTERVAL = 0.1 -- entre pedidos de subir e descer, para não passar do limite do servidor
local DIMMED = 0.75

local BuildController = {}

local player = Players.LocalPlayer
local plot: Model
local ui: BuildUI.BuildUI
local catalog: CatalogUI.CatalogUI

local tool: "select" | "place" = "select"
local held: Held.Held? = nil
local multi = false -- só no toque; com mouse é Ctrl
local catalogOpen = false
local rotation = CFrame.identity
local lift = 0
local angleIndex = 1
local snap = true
local autoConnect = true
local busy = false
local advanced = false
local keyPresses = 0
local giveUpConfirmUntil = 0
local testConfirmUntil = 0 -- até quando apertar TESTAR de novo vale mesmo com peças soltas

-- Giro em andamento com o botão direito. A peça fica parada no lugar até o botão ser solto.
type Turn = {
	Raw: CFrame, -- sem arredondar
	-- Peças montadas sendo giradas, ou nil se é a que está na mão.
	Selected: Held.Held?,
	Start: CFrame,
	Hit: Pointer.Hit?,
	LastMouse: Vector2,
	CameraType: Enum.CameraType,
}
local turn: Turn? = nil
local pendingLift = 0
local isLifting = false

local function isTesting(): boolean
	return plot:GetAttribute("Testing") == true
end

local function isRacing(): boolean
	return player:GetAttribute("RaceStatus") == "Racing"
end

local function plotOrigin(): CFrame
	local floor = plot:FindFirstChild("Floor") :: BasePart
	return floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0)
end

local function pieceId(part: Instance?): string?
	return if part then part:GetAttribute("PieceId") :: string? else nil
end

local function currentHint(): string
	local count = #Selection.get()
	if isTesting() then
		if isRacing() and player:GetAttribute("MatchMode") == "ScrapCart" and not Pointer.isTouch() then
			return "hint.racingCart"
		elseif isRacing() then
			return if Pointer.isTouch() then "hint.racingTouch" else "hint.racing"
		elseif Pointer.isTouch() then
			return "hint.testingTouch"
		elseif plot:GetAttribute("TestPlace") == "Hill" then
			return "hint.testingHill"
		elseif plot:GetAttribute("TestPlace") == "Scrapyard" then
			return "hint.testingScrapyard"
		end
		return "hint.testing"
	elseif held then
		if Pointer.isTouch() then
			return "hint.placeTouch"
		end
		return if held.Mode == "new" then "hint.place" else `hint.{held.Mode}`
	elseif count == 0 then
		if plot:GetAttribute("HasDriver") ~= true then
			return "hint.start"
		end
		if Pointer.isTouch() then
			return if multi then "hint.selectMany" else "hint.selectTouch"
		end
		return "hint.select"
	elseif Selection.isOneGroup() then
		return "hint.selectedGroup"
	end
	if Pointer.isTouch() then
		return if count > 1 then "hint.selectedManyTouch" else "hint.selectedTouch"
	end
	return if count > 1 then "hint.selectedMany" else "hint.selected"
end

local translate = Texts.translator(LocalizationService.RobloxLocaleId)

local function refresh()
	local count = #Selection.get()
	local hasNoTarget = count == 0 or tool ~= "select"
	local unite: "all" | "selected" | "separate" = "all"
	if not hasNoTarget and Selection.isOneGroup() then
		unite = "separate"
	elseif not hasNoTarget and count > 1 then
		unite = "selected"
	end
	local cannotAdjust = hasNoTarget and tool ~= "place"
	ui:render({
		Tool = tool,
		Multi = multi,
		Unite = unite,
		SelectedCount = count,
		CatalogOpen = catalogOpen,
		Unavailable = {
			up = cannotAdjust,
			down = cannotAdjust,
			rotateY = cannotAdjust,
			rotateX = cannotAdjust,
			rotateZ = cannotAdjust,
			whole = tool ~= "select" or (count == 0 and plot:GetAttribute("HasDriver") ~= true),
			cancel = tool == "select" and count == 0,
			move = hasNoTarget,
			duplicate = hasNoTarget,
			remove = hasNoTarget,
			undo = plot:GetAttribute("CanUndo") ~= true,
			redo = plot:GetAttribute("CanRedo") ~= true,
		},
		AngleStep = BuildConfig.RotationSteps[angleIndex],
		Snap = snap,
		AutoConnect = autoConnect,
		Testing = isTesting(),
		Racing = isRacing() and isTesting(),
		Touch = Pointer.isTouch(),
		Hint = (string.gsub(translate(currentHint()), "%%d", tostring(count))),
		Advanced = advanced,
	})
	catalog:render(
		catalogOpen and not isTesting(),
		if held and held.Mode == "new" then held.Entries[1].Id else nil,
		plot:GetAttribute("HasDriver") == true
	)
	local function value(name: string): number
		return (plot:GetAttribute(name) :: number?) or 0
	end
	ui:setStatus({
		HasDriver = plot:GetAttribute("HasDriver") == true,
		Motors = value("Motors"),
		Wheels = value("Wheels"),
		Propellers = value("Propellers"),
		Rockets = value("Rockets"),
		Overloaded = plot:GetAttribute("Overloaded") == true,
		Floats = plot:GetAttribute("Floats") == true,
		Loose = value("Loose"),
		Motorless = plot:GetAttribute("Motorless") == true,
	}, Pointer.isTouch())
end

local function refreshTotals()
	local function value(name: string): number
		return (plot:GetAttribute(name) :: number?) or 0
	end
	ui:setTotals(value("PieceCount"), value("TotalMass"), value("ConnectionCount"))
end

-- Um pedido por vez: evita colocar duas peças com um clique repetido.
local function request(name: string, ...: any): (boolean, any)
	if busy then
		return false, nil
	end
	busy = true
	local ok, result = ClientNet.request(name, ...)
	busy = false
	if not ok then
		ui:notify(`error.{result}`, false)
		catalog:notify(`error.{result}`, false)
	end
	return ok, result
end

-- Desiste do giro em andamento, ou só limpa a tela depois dele.
local function endTurn()
	local current = turn
	if not current then
		return
	end
	turn = nil
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	;(workspace.CurrentCamera :: Camera).CameraType = current.CameraType
	if current.Selected then
		GhostPreview.hide()
		for _, part in current.Selected.Parts do
			PieceVisuals.fade(part, 0)
		end
	end
end

local function dropHeld()
	endTurn()
	GhostPreview.hide()
	Pointer.clearTouch()
	held = nil
	lift = 0
	if tool == "place" then
		tool = "select"
	end
end

local function release()
	dropHeld()
	Selection.clear()
	refresh()
end

local function hold(newHeld: Held.Held)
	dropHeld()
	held = newHeld
	rotation = newHeld.Rotation
	tool = "place"
	GhostPreview.show(newHeld)
	refresh()
end

local function pickFromCatalog(catalogId: string)
	if isTesting() then
		return
	end
	-- Fecha para a vaga ficar à vista; a peça continua na mão para colocar várias.
	catalogOpen = false
	Selection.clear()
	hold(Held.fromCatalog(PartCatalog.get(catalogId) :: PartCatalog.Entry))
end

-- Pega a seleção na mão, para mover ou para copiar.
local function holdSelection(mode: "move" | "copy")
	if tool ~= "select" then
		return
	end
	local newHeld = Held.fromParts(mode, Selection.get(), plotOrigin())
	if newHeld then
		hold(newHeld)
	end
end

local function ignoredByPointer(): { BasePart }
	return if held and held.Mode == "move" then held.Parts else {}
end

-- Posição do que está na mão, relativa à vaga, e a peça em que encostaria.
local function computePlacement(): (CFrame?, BasePart?)
	local current = held
	local hit = if not current then nil elseif turn then turn.Hit else Pointer.get(plot, ignoredByPointer())
	if not current or not hit then
		return nil, nil
	end
	local origin = plotOrigin()
	local target = if pieceId(hit.Part) then hit.Part else nil
	local isWheel = current.Mode == "new" and current.Entries[1].Behavior == "Wheel"
	local wheelBottom: number?, targetRange: { Min: number, Max: number }? = nil, nil
	if isWheel and snap and target then
		wheelBottom = PlotGraph.wheelBottom(plot, origin, target)
		local relative = origin:ToObjectSpace(target.CFrame)
		local half = BuildGeometry.extentAlong(relative, target.Size, Vector3.yAxis)
		targetRange = { Min = relative.Y - half, Max = relative.Y + half }
	end
	local cframe = Placement.compute({
		Boxes = current.Boxes,
		AlignAxle = isWheel,
		WheelBottom = wheelBottom,
		TargetRange = targetRange,
		HitPosition = origin:PointToObjectSpace(hit.Position),
		HitNormal = origin:VectorToObjectSpace(hit.Normal),
		Rotation = rotation,
		Lift = lift,
		Grid = if snap then BuildConfig.GridStep else nil,
	})
	return cframe, target
end

-- Quanto o servidor vai levantar o veículo para a roda apontada nele caber acima do chão.
local function roomNeeded(current: Held.Held, pivot: CFrame, target: BasePart?): number
	if not target or not autoConnect or current.Mode ~= "new" or current.Entries[1].Behavior ~= "Wheel" then
		return 0
	end
	return math.max(0, BuildGeometry.extentAlong(pivot, current.Entries[1].Size, Vector3.yAxis) - pivot.Y)
end

local function placeHeld()
	local current = held
	local cframe, target = computePlacement()
	if not current or not cframe then
		return
	end
	if current.Mode == "move" then
		-- As peças continuam selecionadas depois de movidas.
		if request("MovePieces", current.Ids, cframe, autoConnect) and held == current then
			dropHeld()
		end
	else
		local ok, result
		if current.Mode == "new" then
			ok, result = request("PlacePiece", current.Entries[1].Id, cframe, autoConnect, pieceId(target))
		else
			ok, result = request("DuplicatePieces", current.Ids, cframe, autoConnect)
		end
		if ok then
			Pointer.clearTouch()
			if result.Warning then
				ui:notify(`error.{result.Warning}`, false)
			end
			-- Um veículo só precisa de um banco do motorista: a mão fica livre para escolher outra peça.
			if current.Mode == "new" and current.Entries[1].Behavior == "Seat" and held == current then
				dropHeld()
			end
		end
	end
	refresh()
end

-- Aviso visual: a peça que não pôde ser conectada pisca em vermelho.
local function flashFailure(part: BasePart)
	local highlight = Instance.new("Highlight")
	highlight.FillColor = FAILED
	highlight.OutlineColor = FAILED
	highlight.FillTransparency = 0.3
	highlight.Adornee = part
	highlight.Parent = part
	task.delay(FAIL_FLASH_SECONDS, function()
		highlight:Destroy()
	end)
end

local function isCtrlDown(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
end

local function useAt(hit: Pointer.Hit?)
	local part = if hit and pieceId(hit.Part) then hit.Part else nil
	if tool == "select" then
		local isAdding = isCtrlDown() or (multi and Pointer.isTouch())
		if part and isAdding then
			Selection.toggle(part)
		elseif part then
			Selection.only(part)
		elseif not isAdding then
			Selection.clear()
		end
		refresh()
	end
end

local function selectedIds(): { string }
	local ids = {}
	for _, part in Selection.get() do
		local id = pieceId(part)
		if id then
			table.insert(ids, id)
		end
	end
	return ids
end

local function travel(name: "Undo" | "Redo")
	-- Peças montadas que estão na mão ou sendo giradas podem deixar de existir.
	endTurn()
	if held and held.Mode ~= "new" then
		dropHeld()
	end
	request(name)
	refresh()
end

-- Sobe o conjunto o que faltar para nada atravessar o chão.
local function aboveFloor(selected: Held.Held, pivot: CFrame): CFrame
	local lowest = math.huge
	for _, box in selected.Boxes do
		local cframe = pivot * box.Offset
		lowest = math.min(lowest, cframe.Y - BuildGeometry.extentAlong(cframe, box.Size, Vector3.yAxis))
	end
	return if lowest < 0 then pivot + Vector3.new(0, -lowest, 0) else pivot
end

-- Muda a posição da seleção sem precisar pegá-la na mão. change recebe e devolve a posição da
-- peça central, relativa à vaga; as outras acompanham.
local function adjustSelection(change: (CFrame) -> CFrame)
	local origin = plotOrigin()
	local selected = if tool == "select" then Held.fromParts("move", Selection.get(), origin) else nil
	if selected then
		local current = origin:ToObjectSpace(selected.Parts[1].CFrame)
		local target = aboveFloor(selected, change(current):Orthonormalize())
		if not target:FuzzyEq(current) then
			request("MovePieces", selected.Ids, target, autoConnect)
		end
	end
end

local function rotate(axis: Vector3)
	-- Sempre em torno dos eixos da vaga, para o resultado ser previsível.
	local step = CFrame.fromAxisAngle(axis, math.rad(BuildConfig.RotationSteps[angleIndex]))
	if tool == "place" then
		rotation = (step * rotation):Orthonormalize()
	else
		adjustSelection(function(current)
			return CFrame.new(current.Position) * step * current.Rotation
		end)
	end
end

local function raise(amount: number)
	if tool == "place" then
		local before = computePlacement()
		lift += amount
		local after = computePlacement()
		if before and after and before.Y == after.Y then
			lift -= amount -- já está no chão
		end
	elseif #Selection.get() > 0 then
		-- O scroll manda passos mais depressa do que o servidor responde: eles se somam.
		pendingLift += amount
		if isLifting then
			return
		end
		isLifting = true
		task.spawn(function()
			while pendingLift ~= 0 do
				if busy then
					task.wait()
					continue
				end
				local step = pendingLift
				pendingLift = 0
				adjustSelection(function(current)
					return current + Vector3.new(0, step, 0)
				end)
				task.wait(LIFT_INTERVAL)
			end
			isLifting = false
		end)
	end
end

local function canAdjust(): boolean
	return not isTesting() and (held ~= nil or #Selection.get() > 0)
end

local function isShiftDown(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
end

-- Começa a girar o que está na mão ou a seleção. Falso se não deu.
local function beginTurn(): boolean
	if busy then
		return false
	end
	local origin = plotOrigin()
	local mouse = UserInputService:GetMouseLocation()
	local camera = workspace.CurrentCamera :: Camera
	if held then
		turn = { Raw = rotation, Start = CFrame.identity, Hit = Pointer.get(plot, ignoredByPointer()), LastMouse = mouse, CameraType = camera.CameraType }
	else
		local selected = Held.fromParts("move", Selection.get(), origin)
		if not selected then
			return false
		end
		local start = origin:ToObjectSpace(selected.Parts[1].CFrame)
		turn = { Raw = start.Rotation, Selected = selected, Start = start, LastMouse = mouse, CameraType = camera.CameraType }
		GhostPreview.show(selected)
		for _, part in selected.Parts do
			PieceVisuals.fade(part, DIMMED)
		end
	end
	-- Com o cursor preso, a câmera do Roblox gira com qualquer movimento do mouse: ela espera parada.
	camera.CameraType = Enum.CameraType.Scriptable
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
	return true
end

-- A posição da seleção com o giro atual, relativa à vaga.
local function turnedPivot(current: Turn, selected: Held.Held): CFrame
	local settled = current.Raw
	if snap then
		settled = Turning.settle(current.Raw, BuildConfig.DragTurn.Step, BuildConfig.DragTurn.Magnet)
	end
	return aboveFloor(selected, CFrame.new(current.Start.Position) * settled)
end

local function updateTurn(input: InputObject)
	local current = turn
	if not current or input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end
	-- Com o cursor preso, só Delta muda; se a câmera o soltar, só a posição muda.
	local mouse = UserInputService:GetMouseLocation()
	local moved = Vector2.new(input.Delta.X, input.Delta.Y)
	if moved.Magnitude == 0 then
		moved = mouse - current.LastMouse
	end
	current.LastMouse = mouse
	local right = plotOrigin():VectorToObjectSpace((workspace.CurrentCamera :: Camera).CFrame.RightVector)
	local settings = BuildConfig.DragTurn
	current.Raw = Turning.drag(current.Raw, moved, right, snap, settings.DegreesPerPixel)
	if held then
		rotation = if snap then Turning.settle(current.Raw, settings.Step, settings.Magnet) else current.Raw
	end
end

local function finishTurn()
	local current = turn
	local selected = if current then current.Selected else nil
	if current and selected then
		local target = turnedPivot(current, selected)
		if not target:FuzzyEq(current.Start) then
			request("MovePieces", selected.Ids, target, autoConnect)
		end
	end
	-- Enquanto o servidor respondia, o giro pode ter sido cancelado.
	if turn == current then
		endTurn()
	end
end

-- Com uma peça na mão ou selecionada, o scroll sobe e desce, e Ctrl + botão direito gira. O botão
-- direito sozinho é sempre da câmera; o scroll é dela sem peça ou segurando Shift.
local function onMouseAction(_: string, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	local sink, pass = Enum.ContextActionResult.Sink, Enum.ContextActionResult.Pass
	if input.UserInputType == Enum.UserInputType.MouseButton2 and state ~= Enum.UserInputState.Begin then
		if turn then
			task.spawn(finishTurn)
			return sink
		end
		return pass
	end
	if turn then
		return sink
	elseif catalogOpen or not canAdjust() or ui:covers(Vector2.new(input.Position.X, input.Position.Y)) then
		return pass
	end
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		if isShiftDown() then
			return pass
		end
		if input.Position.Z ~= 0 then
			raise(math.sign(input.Position.Z) * BuildConfig.LiftStep)
		end
		return sink
	end
	return if isCtrlDown() and beginTurn() then sink else pass
end

-- A tecla única de unir. Sem seleção, ou com uma peça só, une tudo ao banco do motorista. Com várias,
-- une só elas, que passam a ser selecionadas juntas. Se já estavam unidas, separa.
local function unify()
	if held then
		dropHeld()
	end
	endTurn()
	local selected = Selection.get()
	if #selected > 1 then
		local isSeparating = Selection.isOneGroup()
		local ok, reason = request(if isSeparating then "SeparatePieces" else "UnifyPieces", selectedIds())
		if ok then
			ui:notify(if isSeparating then "ok.separated" else "ok.unifiedSelected", true)
		elseif reason == "TooFar" then
			for _, part in selected do
				flashFailure(part)
			end
		end
	else
		local ok, result = request("UnifyPieces")
		if ok then
			local isComplete = result.Loose == 0
			ui:notify(if isComplete then "ok.unified" else "warn.stillLoose", isComplete)
		end
	end
	refresh()
end

-- Seleciona tudo que está ligado à peça selecionada ou, sem seleção, ao banco do motorista.
local function selectWhole()
	if tool ~= "select" then
		return
	end
	local start: BasePart? = Selection.get()[1]
	if not start then
		for _, piece in (plot:FindFirstChild("Pieces") :: Instance):GetChildren() do
			if piece:IsA("Seat") and piece:GetAttribute("Loose") ~= true then
				start = piece
			end
		end
	end
	if start then
		Selection.set(PlotGraph.linkedParts(plot, start))
		refresh()
	end
end

local function toggleTest(place: "Land" | "Water" | "Hill" | "Scrapyard")
	if isRacing() then
		-- Um toque sem querer no meio da corrida não pode eliminar ninguém.
		if os.clock() > giveUpConfirmUntil then
			giveUpConfirmUntil = os.clock() + CONFIRM_SECONDS
			ui:notify(if player:GetAttribute("MatchMode") == "ScrapCart" then "warn.giveUpCart" else "warn.giveUp", false)
		else
			giveUpConfirmUntil = 0
			request("LeaveMatch")
		end
		return
	elseif isTesting() then
		request("StopTest")
		return
	end
	local hasLoose = ((plot:GetAttribute("Loose") :: number?) or 0) > 0
	if hasLoose and os.clock() > testConfirmUntil then
		testConfirmUntil = os.clock() + CONFIRM_SECONDS
		ui:notify("warn.loose", false)
		return
	end
	testConfirmUntil = 0
	release()
	request("StartTest", place)
end

-- Os carros salvos aparecem no catálogo; a lista vem do servidor a cada mudança.
local savedActions: CatalogUI.SavedActions = {
	save = function()
		local ok, cars = request("SaveCar")
		if ok then
			catalog:setCars(cars)
			catalog:notify("ok.carSaved", true)
		end
	end,
	load = function(id: string)
		if isTesting() then
			return
		end
		release()
		local ok, result = request("LoadCar", id)
		if ok then
			catalogOpen = false
			local isWhole = result.Missing == 0
			if result.Motors > 0 then
				ui:notify("warn.motorsOut", false)
			else
				ui:notify(if isWhole then "ok.carLoaded" else "warn.carIncomplete", isWhole)
			end
			refresh()
		end
	end,
	delete = function(id: string)
		local ok, cars = request("DeleteCar", id)
		if ok then
			catalog:setCars(cars)
			catalog:notify("ok.carDeleted", true)
		end
	end,
}

local actions: BuildUI.Actions = {
	catalog = function()
		catalogOpen = not catalogOpen
		refresh()
	end,
	cancel = release,
	multi = function()
		local isOn = not multi
		if tool ~= "select" then
			release()
		end
		multi = isOn
		refresh()
	end,
	undo = function()
		travel("Undo")
	end,
	redo = function()
		travel("Redo")
	end,
	move = function()
		holdSelection("move")
	end,
	duplicate = function()
		holdSelection("copy")
	end,
	remove = function()
		local ids = selectedIds()
		if tool == "select" and #ids > 0 and request("RemovePieces", ids) then
			Selection.clear()
			refresh()
		end
	end,
	rotateY = function()
		rotate(Vector3.yAxis)
	end,
	rotateX = function()
		rotate(Vector3.xAxis)
	end,
	rotateZ = function()
		rotate(Vector3.zAxis)
	end,
	angle = function()
		angleIndex = angleIndex % #BuildConfig.RotationSteps + 1
		refresh()
	end,
	up = function()
		raise(BuildConfig.LiftStep)
	end,
	down = function()
		raise(-BuildConfig.LiftStep)
	end,
	snap = function()
		snap = not snap
		refresh()
	end,
	auto = function()
		autoConnect = not autoConnect
		refresh()
	end,
	place = placeHeld,
	unify = unify,
	whole = selectWhole,
	more = function()
		advanced = not advanced
		refresh()
	end,
	test = function()
		toggleTest("Land")
	end,
	testWater = function()
		toggleTest("Water")
	end,
	testHill = function()
		toggleTest("Hill")
	end,
	testScrapyard = function()
		toggleTest("Scrapyard")
	end,
}

local function onInput(input: InputObject, processed: boolean)
	if processed or ReplayState.isPlaying then
		return
	end
	if catalogOpen and not isTesting() then
		if input.KeyCode == BuildUI.CatalogKey then
			actions.catalog()
		end
		return
	end
	if input.KeyCode == BuildUI.TestKey then
		actions.test()
		return
	elseif isTesting() then
		return
	end
	if turn then
		return -- um clique ou tecla no meio do giro mexeria na peça errada
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if tool == "place" then
			placeHeld()
		else
			useAt(Pointer.get(plot, {}))
		end
		return
	end
	if isCtrlDown() then
		if input.KeyCode == Enum.KeyCode.Z then
			actions.undo()
		elseif input.KeyCode == Enum.KeyCode.Y then
			actions.redo()
		end
		return
	end
	if input.KeyCode == BuildUI.UnifyKey then
		actions.unify()
		return
	elseif input.KeyCode == BuildUI.CatalogKey then
		actions.catalog()
		return
	end
	for _, definition in BuildUI.Tools do
		local bound = definition.Key
		if bound and input.KeyCode == bound then
			if definition.Repeats then
				keyPresses += 1
				local press = keyPresses
				BuildUI.repeatWhile(function()
					return press == keyPresses and UserInputService:IsKeyDown(bound) and not isTesting()
				end, actions[definition.Id])
			end
			actions[definition.Id]()
			return
		end
	end
end

local function onTap(position: Vector2, processed: boolean)
	if processed or catalogOpen or ReplayState.isPlaying or isTesting() then
		return
	end
	local hit = Pointer.touch(position, plot, ignoredByPointer())
	if tool ~= "place" then
		useAt(hit)
	end
end

-- Durante o teste a câmera segue o veículo; sem banco, segue a maior peça.
local function updateCamera()
	local camera = workspace.CurrentCamera :: Camera
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if isTesting() and not (humanoid and humanoid.SeatPart) then
		local vehicles = workspace:WaitForChild("TestVehicles")
		local vehicle = vehicles:WaitForChild(`Vehicle_{player.UserId}`, 5)
		local largest: BasePart? = nil
		for _, part in if vehicle then vehicle:GetChildren() else {} do
			if part:IsA("BasePart") and (not largest or part.Mass > largest.Mass) then
				largest = part
			end
		end
		if largest and isTesting() then
			camera.CameraSubject = largest
			return
		end
	end
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

local function onTestingChanged()
	if isTesting() then
		catalogOpen = false
		release()
	end
	refresh()
	-- Dá tempo de o personagem sentar antes de decidir quem a câmera segue.
	task.delay(0.3, updateCamera)
end

local function updateGhost()
	local current = if turn and turn.Selected then turn.Selected else held
	if not current then
		return
	end
	local pivot: CFrame?, target: BasePart? = nil, nil
	if turn and turn.Selected then
		pivot = turnedPivot(turn, turn.Selected)
	else
		pivot, target = computePlacement()
	end
	if not pivot then
		GhostPreview.update(nil, false)
		return
	end
	local isValid = true
	local raised = CFrame.new(0, roomNeeded(current, pivot, target), 0) * pivot
	for _, box in current.Boxes do
		isValid = isValid
			and BuildGeometry.isInsidePlot(
				raised * box.Offset,
				box.Size,
				BuildConfig.PlotSize,
				BuildConfig.BoundsTolerance
			)
	end
	GhostPreview.update(plotOrigin() * pivot, isValid)
end

-- A construção também muda sem clique nas peças, ao desfazer e refazer.
local function watchPieces(folder: Instance)
	local function onChanged()
		Selection.revalidate()
		refresh()
	end
	local function watch(piece: Instance)
		piece:GetAttributeChangedSignal("GroupId"):Connect(onChanged)
	end
	folder.ChildAdded:Connect(watch)
	folder.ChildRemoved:Connect(onChanged)
	for _, piece in folder:GetChildren() do
		watch(piece)
	end
end

function BuildController.start()
	plot = OwnPlot.wait()
	for _, name in { "Floor", "Pieces", "Connections" } do
		plot:WaitForChild(name)
	end
	local pieces = plot:FindFirstChild("Pieces") :: Instance
	Selection.start(pieces)
	ui = BuildUI.new(translate, actions)
	catalog = CatalogUI.new(translate, pickFromCatalog, actions.catalog, savedActions)
	refresh()
	refreshTotals()
	task.spawn(function()
		local ok, cars = ClientNet.request("ListCars")
		if ok then
			catalog:setCars(cars)
		end
	end)

	for _, name in { "PieceCount", "TotalMass", "ConnectionCount" } do
		plot:GetAttributeChangedSignal(name):Connect(refreshTotals)
	end
	for _, name in { "CanUndo", "CanRedo", "HasDriver", "Motors", "Wheels", "Propellers", "Rockets", "Overloaded", "Floats", "Loose", "Motorless" } do
		plot:GetAttributeChangedSignal(name):Connect(refresh)
	end
	watchPieces(pieces)
	LooseMarkers.start(pieces)
	plot:GetAttributeChangedSignal("Testing"):Connect(onTestingChanged)
	player:GetAttributeChangedSignal("RaceStatus"):Connect(refresh)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	-- Os textos e o botão COLOCAR mudam entre mouse e toque.
	local wasTouch = Pointer.isTouch()
	UserInputService.LastInputTypeChanged:Connect(function()
		if Pointer.isTouch() ~= wasTouch then
			wasTouch = Pointer.isTouch()
			refresh()
		end
	end)
	UserInputService.InputBegan:Connect(onInput)
	UserInputService.InputChanged:Connect(updateTurn)
	UserInputService.WindowFocusReleased:Connect(endTurn)
	ContextActionService:BindActionAtPriority(
		MOUSE_ACTION,
		onMouseAction,
		false,
		MOUSE_PRIORITY,
		Enum.UserInputType.MouseWheel,
		Enum.UserInputType.MouseButton2
	)
	UserInputService.TouchTapInWorld:Connect(onTap)
	RunService.RenderStepped:Connect(updateGhost)
end

return BuildController
