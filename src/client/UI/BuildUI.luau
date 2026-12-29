--[[
	Interface provisória da construção. Só desenha e avisa o que foi apertado: as decisões
	ficam no BuildController. O visual definitivo é da Fase 11.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)

export type Actions = { [string]: () -> () }
export type View = {
	Tool: string,
	Multi: boolean,
	-- O que o botão de unir faz agora: tudo, só as peças selecionadas, ou separar o que já foi unido.
	Unite: "all" | "selected" | "separate",
	CatalogOpen: boolean,
	SelectedCount: number,
	-- Ferramentas que não fazem nada agora aparecem apagadas.
	Unavailable: { [string]: boolean },
	AngleStep: number,
	Snap: boolean,
	AutoConnect: boolean,
	Testing: boolean,
	-- Na corrida, o botão de parar o teste vira o de desistir.
	Racing: boolean,
	Touch: boolean,
	Hint: string,
	-- Mostra também as ferramentas avançadas.
	Advanced: boolean,
}
-- O que o veículo já tem, contando só o que está ligado ao banco do motorista.
export type Status = {
	HasDriver: boolean,
	Motors: number,
	Wheels: number,
	Propellers: number,
	Rockets: number,
	Overloaded: boolean,
	Floats: boolean,
	Loose: number,
	-- Partida sem motor: basta o banco e as rodas.
	Motorless: boolean,
}

local BACKGROUND = Color3.fromRGB(32, 34, 38)
local BUTTON = Color3.fromRGB(58, 62, 70)
local ACTIVE = Color3.fromRGB(225, 130, 30)
local TEXT = Color3.fromRGB(240, 240, 240)
local GOOD = Color3.fromRGB(60, 150, 80)
local BAD = Color3.fromRGB(190, 60, 50)
local WATER = Color3.fromRGB(45, 120, 180)
local BUTTON_HEIGHT = 44 -- tamanho confortável para o dedo
local TOAST_SECONDS = 3.5
-- Segurar Subir ou Descer repete a ação.
local REPEAT_DELAY = 0.4
local REPEAT_INTERVAL = 0.15

local BuildUI = {}
BuildUI.__index = BuildUI

type Data = {
	translate: (string) -> string,
	toolButtons: { [string]: TextButton },
	catalogOpener: TextButton,
	toolPanel: Frame,
	placeButton: TextButton,
	testButton: TextButton,
	waterButton: TextButton,
	hillButton: TextButton,
	scrapyardButton: TextButton,
	hint: TextLabel,
	totals: TextLabel,
	checklist: TextLabel,
	unifyButton: TextButton,
	toast: TextLabel,
	toastId: number,
	unite: string,
	selectedCount: number,
}
export type BuildUI = typeof(setmetatable({} :: Data, BuildUI))

-- Ferramentas na ordem em que aparecem, com a tecla no PC. Números não servem: o Roblox os reserva.
-- As avançadas só aparecem em "Mais opções", mas as teclas delas funcionam sempre.
-- Mouse e toque mostram coisas diferentes: no PC, subir e girar ficam no mouse, e várias, no Ctrl.
--   ByMouse  no PC, o mouse já faz isto: o botão vai para "Mais opções"
--   TouchOnly  no PC nem aparece
BuildUI.Tools = {
	{ Id = "up", Key = Enum.KeyCode.E, Repeats = true, ByMouse = true },
	{ Id = "down", Key = Enum.KeyCode.Q, Repeats = true, ByMouse = true },
	{ Id = "rotateY", Key = Enum.KeyCode.R, ByMouse = true },
	{ Id = "rotateX", Key = Enum.KeyCode.T, ByMouse = true },
	{ Id = "multi", TouchOnly = true },
	{ Id = "move", Key = Enum.KeyCode.M },
	{ Id = "whole" },
	{ Id = "duplicate", Key = Enum.KeyCode.K },
	{ Id = "remove", Key = Enum.KeyCode.X },
	{ Id = "undo", Key = Enum.KeyCode.U },
	{ Id = "redo", Key = Enum.KeyCode.J },
	{ Id = "cancel", Key = Enum.KeyCode.F },
	{ Id = "more" },
	{ Id = "rotateZ", Key = Enum.KeyCode.Y, Advanced = true },
	{ Id = "angle", Key = Enum.KeyCode.Z, Advanced = true },
	{ Id = "snap", Key = Enum.KeyCode.G, Advanced = true },
	{ Id = "auto", Key = Enum.KeyCode.H, Advanced = true },
} :: { { Id: string, Key: Enum.KeyCode?, Repeats: boolean?, Advanced: boolean?, ByMouse: boolean?, TouchOnly: boolean? } }
BuildUI.CatalogKey = Enum.KeyCode.B
BuildUI.UnifyKey = Enum.KeyCode.C
BuildUI.TestKey = Enum.KeyCode.V

-- Repete action enquanto isHeld continuar verdadeiro.
function BuildUI.repeatWhile(isHeld: () -> boolean, action: () -> ())
	task.delay(REPEAT_DELAY, function()
		while isHeld() do
			action()
			task.wait(REPEAT_INTERVAL)
		end
	end)
end

local function round(target: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = target
end

local function label(text: string, size: number, parent: Instance): TextLabel
	local created = Instance.new("TextLabel")
	created.BackgroundTransparency = 1
	created.Font = Enum.Font.GothamBold
	created.TextColor3 = TEXT
	created.TextSize = size
	created.TextWrapped = true
	created.Text = text
	created.Parent = parent
	return created
end

local function button(name: string, text: string, parent: Instance, onPressed: () -> ()): TextButton
	local created = Instance.new("TextButton")
	created.Name = name
	created.AutoButtonColor = true
	created.BackgroundColor3 = BUTTON
	created.Font = Enum.Font.GothamMedium
	created.TextColor3 = TEXT
	created.TextSize = 14
	created.TextWrapped = true
	created.Text = text
	created.Parent = parent
	round(created)
	created.Activated:Connect(function()
		onPressed()
	end)
	return created
end

-- Botão que age no clique e, se continuar apertado, repete.
local function repeatingButton(name: string, parent: Instance, onPressed: () -> ()): TextButton
	local press = 0
	local didRepeat = false
	local target = button(name, "", parent, function()
		-- Soltar depois de repetir não conta como mais um clique.
		if not didRepeat then
			onPressed()
		end
	end)
	target.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		press += 1
		didRepeat = false
		local current = press
		BuildUI.repeatWhile(function()
			return press == current
		end, function()
			didRepeat = true
			onPressed()
		end)
	end)
	target.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			press += 1
		end
	end)
	target.MouseLeave:Connect(function()
		press += 1
	end)
	return target
end

-- Painel com título e lista rolável. Ocupa só a parte de cima da tela, para não cobrir
-- o direcional nem o botão de pulo do celular.
local function panel(name: string, title: string, width: number, onRight: boolean, parent: Instance): (Frame, ScrollingFrame)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(if onRight then 1 else 0, 0)
	frame.Position = if onRight then UDim2.new(1, -8, 0, 8) else UDim2.new(0, 8, 0, 8)
	frame.Size = UDim2.new(0, width, 0.62, 0)
	frame.BackgroundColor3 = BACKGROUND
	frame.BackgroundTransparency = 0.15
	frame.Parent = parent
	round(frame)

	local heading = label(title, 16, frame)
	heading.Size = UDim2.new(1, 0, 0, 28)

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = UDim2.new(0, 6, 0, 30)
	list.Size = UDim2.new(1, -12, 1, -36)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = frame
	return frame, list
end

function BuildUI.new(translate: (string) -> string, actions: Actions): BuildUI
	local screen = Instance.new("ScreenGui")
	screen.Name = "BuildUI"
	screen.ResetOnSpawn = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local catalogOpener = button("openCatalog", "", screen, actions.catalog)
	catalogOpener.Position = UDim2.new(0, 8, 0, 8)
	catalogOpener.Size = UDim2.new(0, 150, 0, BUTTON_HEIGHT)
	catalogOpener.Font = Enum.Font.GothamBold
	catalogOpener.BackgroundColor3 = ACTIVE

	local toolPanel, toolList = panel("Tools", translate("ui.tools"), 200, true, screen)
	local unifyButton = button("unify", translate("tool.unify"), toolPanel, actions.unify)
	unifyButton.Font = Enum.Font.GothamBold
	unifyButton.Position = UDim2.new(0, 6, 0, 30)
	unifyButton.Size = UDim2.new(1, -12, 0, BUTTON_HEIGHT)
	toolList.Position = UDim2.new(0, 6, 0, 36 + BUTTON_HEIGHT)
	toolList.Size = UDim2.new(1, -12, 1, -42 - BUTTON_HEIGHT)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -7, 0, BUTTON_HEIGHT)
	grid.CellPadding = UDim2.new(0, 5, 0, 5)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = toolList
	local toolButtons = {}
	for index, tool in BuildUI.Tools do
		local created = if tool.Repeats
			then repeatingButton(tool.Id, toolList, actions[tool.Id])
			else button(tool.Id, "", toolList, actions[tool.Id])
		created.LayoutOrder = index
		toolButtons[tool.Id] = created
	end

	local totals = label("", 14, screen)
	totals.Name = "Totals"
	totals.AnchorPoint = Vector2.new(0.5, 0)
	totals.Position = UDim2.new(0.5, 0, 0, 8)
	totals.Size = UDim2.new(1, -430, 0, 34)
	totals.TextStrokeTransparency = 0.4

	local hint = label("", 14, screen)
	hint.Name = "Hint"
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.Position = UDim2.new(0.5, 0, 0, 44)
	hint.Size = UDim2.new(1, -430, 0, 40)
	hint.TextStrokeTransparency = 0.4

	local checklist = label("", 15, screen)
	checklist.Name = "Checklist"
	checklist.RichText = true
	checklist.AnchorPoint = Vector2.new(0.5, 0)
	checklist.Position = UDim2.new(0.5, 0, 0, 86)
	checklist.Size = UDim2.new(1, -430, 0, 40)
	checklist.TextStrokeTransparency = 0.2

	local toast = label("", 15, screen)
	toast.Name = "Toast"
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 132)
	toast.Size = UDim2.new(1, -450, 0, 44)
	toast.BackgroundTransparency = 0.1
	toast.Visible = false
	round(toast)

	local bottom = Instance.new("Frame")
	bottom.Name = "Bottom"
	bottom.BackgroundTransparency = 1
	bottom.AnchorPoint = Vector2.new(0.5, 1)
	bottom.Position = UDim2.new(0.5, 0, 1, -12)
	bottom.Size = UDim2.new(0, 526, 0, 52)
	bottom.Parent = screen
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.Padding = UDim.new(0, 10)
	row.Parent = bottom
	local placeButton = button("place", translate("tool.place"), bottom, actions.place)
	placeButton.Size = UDim2.new(0, 124, 1, 0)
	placeButton.BackgroundColor3 = GOOD
	local testButton = button("test", "", bottom, actions.test)
	testButton.Size = UDim2.new(0, 124, 1, 0)

	local waterButton = button("testWater", translate("tool.testWater"), bottom, actions.testWater)
	waterButton.Size = UDim2.new(0, 124, 1, 0)
	waterButton.BackgroundColor3 = WATER
	local hillButton = button("testHill", translate("tool.testHill"), bottom, actions.testHill)
	hillButton.Size = UDim2.new(0, 124, 1, 0)
	hillButton.BackgroundColor3 = GOOD
	local scrapyardButton = button("testScrapyard", translate("tool.testScrapyard"), bottom, actions.testScrapyard)
	scrapyardButton.Size = UDim2.new(0, 124, 1, 0)
	scrapyardButton.BackgroundColor3 = BAD

	return setmetatable({
		translate = translate,
		toolButtons = toolButtons,
		catalogOpener = catalogOpener,
		toolPanel = toolPanel,
		placeButton = placeButton,
		testButton = testButton,
		waterButton = waterButton,
		hillButton = hillButton,
		scrapyardButton = scrapyardButton,
		hint = hint,
		totals = totals,
		checklist = checklist,
		unifyButton = unifyButton,
		toast = toast,
		toastId = 0,
		unite = "all",
		selectedCount = 0,
	}, BuildUI)
end

function BuildUI.render(self: BuildUI, view: View)
	local t = self.translate
	self.unite, self.selectedCount = view.Unite, view.SelectedCount
	self.catalogOpener.Visible = not view.CatalogOpen and not view.Testing
	local openText = t("tool.catalog")
	self.catalogOpener.Text = if view.Touch then openText else `{openText} [{BuildUI.CatalogKey.Name}]`
	self.toolPanel.Visible = not view.Testing
	self.placeButton.Visible = view.Touch and view.Tool == "place" and not view.Testing
	-- No toque, dá lugar ao botão COLOCAR.
	self.waterButton.Visible = not view.Testing and not self.placeButton.Visible
	self.hillButton.Visible = self.waterButton.Visible
	self.scrapyardButton.Visible = self.waterButton.Visible
	self.checklist.Visible = not view.Testing
	self.hint.Text = view.Hint

	local values: { [string]: string } = {
		multi = t(if view.Multi then "on" else "off"),
		angle = `{view.AngleStep}°`,
		snap = t(if view.Snap then "on" else "off"),
		auto = t(if view.AutoConnect then "on" else "off"),
	}
	local isActive: { [string]: boolean } = {
		multi = view.Multi,
		snap = view.Snap,
		auto = view.AutoConnect,
		more = view.Advanced,
	}
	for _, tool in BuildUI.Tools do
		local created = self.toolButtons[tool.Id]
		local isExtra = tool.Advanced or (tool.ByMouse and not view.Touch)
		created.Visible = (view.Advanced or not isExtra) and (view.Touch or not tool.TouchOnly)
		local text = t(if tool.Id == "more" and view.Advanced then "tool.less" else `tool.{tool.Id}`)
		if values[tool.Id] then
			text ..= `: {values[tool.Id]}`
		end
		if tool.Key and not view.Touch then
			text ..= ` [{tool.Key.Name}]`
		end
		created.Text = text
		created.BackgroundColor3 = if isActive[tool.Id] then ACTIVE else BUTTON
		created.TextTransparency = if view.Unavailable[tool.Id] then 0.6 else 0
	end

	local testText = t(if view.Racing then "tool.giveUp" elseif view.Testing then "tool.stop" else "tool.test")
	self.testButton.Text = if view.Touch then testText else `{testText} [{BuildUI.TestKey.Name}]`
	self.testButton.BackgroundColor3 = if view.Testing then BAD else ACTIVE
end

function BuildUI.setTotals(self: BuildUI, pieces: number, mass: number, connections: number)
	local t = self.translate
	local limits = BuildConfig.Limits
	self.totals.Text = `{t("ui.pieces")} {pieces}/{limits.MaxPieces}   {t("ui.mass")} {mass}/{limits.MaxMass}   {t("ui.connections")} {connections}/{limits.MaxConnections}`
end

function BuildUI.setStatus(self: BuildUI, status: Status, isTouch: boolean)
	local t = self.translate
	local function item(name: string, isDone: boolean, value: string): string
		return `<font color="{if isDone then "#7CE38B" else "#FF7A6B"}">{t(name)}: {value}</font>`
	end
	local function has(name: string, count: number): string
		return item(name, count > 0, if count > 0 then tostring(count) else t("check.missing"))
	end
	local parts = {
		item("check.seat", status.HasDriver, if status.HasDriver then "OK" else t("check.missing")),
	}
	-- Só cobra o que falta para o tipo de veículo que está sendo montado.
	local thrusters = status.Propellers + status.Rockets
	if not status.Motorless and (status.Motors > 0 or status.Rockets == 0) then
		table.insert(parts, has("check.motor", status.Motors))
	end
	if status.Wheels > 0 or thrusters == 0 then
		if status.Overloaded then
			table.insert(parts, item("check.wheels", false, `{status.Wheels} ({t("check.overloaded")})`))
		else
			table.insert(parts, has("check.wheels", status.Wheels))
		end
	end
	if thrusters > 0 then
		table.insert(parts, has("check.thrusters", thrusters))
		table.insert(parts, item("check.floats", status.Floats, t(if status.Floats then "on" else "off")))
	end
	table.insert(parts, item("check.loose", status.Loose == 0, tostring(status.Loose)))
	local text = table.concat(parts, "   ")
	local moves = (status.Motorless and status.Wheels > 0) or status.Rockets > 0 or (status.Motors > 0 and (status.Wheels > 0 or status.Propellers > 0))
	if status.HasDriver and moves and status.Loose == 0 then
		text ..= `\n<font color="#7CE38B">{t("check.ready")}</font>`
	end
	self.checklist.Text = text

	-- Um botão só para unir: o que ele faz depende da seleção, e o texto diz o que vai acontecer.
	local key, count, color = "tool.unify", 0, GOOD
	if self.unite == "separate" then
		key, color = "tool.separate", BUTTON
	elseif self.unite == "selected" then
		key, count = "tool.unifySelected", self.selectedCount
	elseif status.Loose > 0 then
		key, count, color = "tool.unifyLoose", status.Loose, BAD
	end
	local unifyText = string.gsub(t(key), "%%d", tostring(count))
	self.unifyButton.Text = if isTouch then unifyText else `{unifyText} [{BuildUI.UnifyKey.Name}]`
	self.unifyButton.BackgroundColor3 = color
end

-- Verdadeiro se o ponto, em pixels da área útil da tela, está sobre o painel de comandos.
function BuildUI.covers(self: BuildUI, point: Vector2): boolean
	local target = self.toolPanel
	local corner = target.AbsolutePosition
	local far = corner + target.AbsoluteSize
	return target.Visible and point.X >= corner.X and point.Y >= corner.Y and point.X <= far.X and point.Y <= far.Y
end

function BuildUI.notify(self: BuildUI, key: string, isGood: boolean)
	self.toastId += 1
	local id = self.toastId
	self.toast.Text = self.translate(key)
	self.toast.BackgroundColor3 = if isGood then GOOD else BAD
	self.toast.Visible = true
	task.delay(TOAST_SECONDS, function()
		if self.toastId == id then
			self.toast.Visible = false
		end
	end)
end

return BuildUI
