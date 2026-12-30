--[[
	Tela de itens, aberta por cima do jogo: categorias e busca à esquerda, os itens em 3D no meio e,
	à direita, o item apontado girando, com os dados dele. A aba Carros salvos troca os itens pelos
	carros do jogador. Só desenha e avisa o que foi escolhido.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local PieceVisuals = require(script.Parent.Parent.Build.PieceVisuals)

local BACKGROUND = Color3.fromRGB(44, 47, 53)
local SIDE = Color3.fromRGB(32, 34, 38)
local CELL = Color3.fromRGB(70, 75, 84)
local HOVER = Color3.fromRGB(98, 106, 120)
local ACTIVE = Color3.fromRGB(225, 130, 30)
local GOOD = Color3.fromRGB(60, 150, 80)
local BAD = Color3.fromRGB(190, 60, 50)
local TEXT = Color3.fromRGB(240, 240, 240)
local SIDE_WIDTH, PREVIEW_WIDTH = 160, 200
local MIN_WIDTH_FOR_PREVIEW = 620
local FIELD_OF_VIEW = 30
local TURN_SPEED = 0.8 -- radianos por segundo
local ICONS_PER_FRAME = 6 -- montar todos de uma vez travaria a tela na primeira abertura
local NOTICE_SECONDS = 4
local CONFIRM_SECONDS = 3 -- quanto tempo o segundo clique em apagar vale
local READY_LAST = 1000 -- soma na ordem dos carros prontos, para ficarem depois dos do jogador
local ICON_ANGLE = math.rad(-150) -- mostra a frente e um lado da peça

local CatalogUI = {}
CatalogUI.__index = CatalogUI

type Filter = { Category: string?, Section: string?, Saved: boolean? }
-- NameKey: carro que já vem com o jogo e não pode ser apagado. Os do jogador têm Number.
export type Car = { Id: string, NameKey: string?, Number: number?, Pieces: { PieceVisuals.Placed } }
-- IsKept: falso quando os carros só valem até o jogador sair.
export type Cars = { Cars: { Car }, Count: number, Max: number, IsKept: boolean }
export type SavedActions = { save: () -> (), load: (string) -> (), delete: (string) -> () }
type Cell = { Entry: PartCatalog.Entry, Button: TextButton, View: ViewportFrame }
type Data = {
	translate: (string) -> string,
	screen: ScreenGui,
	panel: TextButton,
	list: ScrollingFrame,
	saved: Frame,
	savedList: ScrollingFrame,
	savedInfo: TextLabel,
	savedActions: SavedActions,
	savedCells: { [string]: TextButton },
	cars: Cars,
	areCarsDrawn: boolean,
	shownCar: string?,
	take: TextButton,
	notice: TextLabel,
	noticeId: number,
	search: TextBox,
	empty: TextLabel,
	cells: { [string]: Cell },
	filters: { [TextButton]: Filter },
	filter: Filter,
	preview: Frame,
	previewView: ViewportFrame,
	previewCamera: Camera,
	previewName: TextLabel,
	previewInfo: TextLabel,
	shown: string?,
	touched: string?,
	middle: Vector3,
	distance: number,
	angle: number,
	held: string?,
	hasDriver: boolean,
	hasIcons: boolean,
}
export type CatalogUI = typeof(setmetatable({} :: Data, CatalogUI))

local function round(target: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

local function label(name: string, size: number, parent: Instance): TextLabel
	local created = Instance.new("TextLabel")
	created.Name = name
	created.BackgroundTransparency = 1
	created.Font = Enum.Font.GothamMedium
	created.TextColor3 = TEXT
	created.TextSize = size
	created.TextWrapped = true
	created.Text = ""
	created.Parent = parent
	return created
end

local function button(name: string, text: string, color: Color3, parent: Instance): TextButton
	local created = Instance.new("TextButton")
	created.Name = name
	created.BackgroundColor3 = color
	created.Font = Enum.Font.GothamMedium
	created.TextColor3 = TEXT
	created.TextSize = 13
	created.TextWrapped = true
	created.Text = text
	created.Parent = parent
	round(created, 6)
	return created
end

local function viewport(parent: Instance): (ViewportFrame, Camera)
	local view = Instance.new("ViewportFrame")
	view.Name = "View"
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(205, 205, 210)
	view.LightColor = Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(0.6, -1, 0.8)
	local camera = Instance.new("Camera")
	camera.FieldOfView = FIELD_OF_VIEW
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	return view, camera
end

-- Põe uma peça ou um carro na imagem. Devolve a que distância a câmera mostra tudo.
local function showModel(view: ViewportFrame, pieces: { PieceVisuals.Placed }): (number, Vector3)
	local old = view:FindFirstChildOfClass("Model")
	if old then
		old:Destroy()
	end
	local model = PieceVisuals.createModel(pieces)
	model.Parent = view
	local box, size = model:GetBoundingBox()
	return size.Magnitude / 2 / math.sin(math.rad(FIELD_OF_VIEW / 2)), box.Position
end

local function onePiece(id: string): { PieceVisuals.Placed }
	return { { Catalog = id, CFrame = CFrame.identity } }
end

local function aim(camera: Camera, middle: Vector3, distance: number, angle: number)
	local direction = CFrame.Angles(0, angle, 0) * CFrame.Angles(math.rad(-22), 0, 0) * Vector3.new(0, 0, 1)
	camera.CFrame = CFrame.lookAt(middle + direction * distance, middle)
end

-- Sem acentos nem maiúsculas, para "chapéu" ser achado com "chapeu".
local PLAIN: { [string]: string } = { ["á"] = "a", ["à"] = "a", ["â"] = "a", ["ã"] = "a", ["é"] = "e", ["ê"] = "e", ["í"] = "i", ["ó"] = "o", ["ô"] = "o", ["õ"] = "o", ["ú"] = "u", ["ç"] = "c", ["Á"] = "a", ["É"] = "e", ["Ó"] = "o", ["Ô"] = "o" }
local function plain(text: string): string
	for accented, letter in PLAIN do
		text = string.gsub(text, accented, letter)
	end
	return string.lower(text)
end

function CatalogUI.new(
	translate: (string) -> string,
	onPick: (string) -> (),
	onClose: () -> (),
	savedActions: SavedActions
): CatalogUI
	local screen = Instance.new("ScreenGui")
	screen.Name = "CatalogUI"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 5
	screen.Enabled = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Clicar fora fecha, e nenhum clique passa para a vaga.
	local backdrop = Instance.new("TextButton")
	backdrop.Name = "Backdrop"
	backdrop.AutoButtonColor = false
	backdrop.Text = ""
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.BackgroundTransparency = 0.5
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.Parent = screen
	backdrop.Activated:Connect(function()
		onClose()
	end)

	-- É um botão que não faz nada, para segurar os cliques entre um item e outro. Uma Frame os deixaria
	-- passar para o fundo, que fecha a tela.
	local panel = Instance.new("TextButton")
	panel.Name = "Catalog"
	panel.AutoButtonColor = false
	panel.Text = ""
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(0.94, 0, 0.92, 0)
	panel.BackgroundColor3 = BACKGROUND
	panel.BackgroundTransparency = 0.02
	panel.Parent = screen
	round(panel, 10)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(1300, 820)
	limit.Parent = panel

	local side = Instance.new("Frame")
	side.Name = "Side"
	side.BackgroundColor3 = SIDE
	side.Size = UDim2.new(0, SIDE_WIDTH, 1, 0)
	side.Parent = panel
	round(side, 10)
	local search = Instance.new("TextBox")
	search.Name = "Search"
	search.BackgroundColor3 = TEXT
	search.TextColor3 = SIDE
	search.PlaceholderColor3 = Color3.fromRGB(120, 120, 125)
	search.PlaceholderText = translate("ui.search")
	search.Text = ""
	search.ClearTextOnFocus = false
	search.Font = Enum.Font.GothamMedium
	search.TextSize = 14
	search.Position = UDim2.new(0, 8, 0, 8)
	search.Size = UDim2.new(1, -16, 0, 34)
	search.Parent = side
	round(search, 6)
	local tree = Instance.new("ScrollingFrame")
	tree.Name = "Categories"
	tree.BackgroundTransparency = 1
	tree.BorderSizePixel = 0
	tree.ScrollBarThickness = 5
	tree.CanvasSize = UDim2.new()
	tree.AutomaticCanvasSize = Enum.AutomaticSize.Y
	tree.ScrollingDirection = Enum.ScrollingDirection.Y
	tree.Position = UDim2.new(0, 8, 0, 50)
	tree.Size = UDim2.new(1, -12, 1, -58)
	tree.Parent = side
	local treeLayout = Instance.new("UIListLayout")
	treeLayout.Padding = UDim.new(0, 4)
	treeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	treeLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	treeLayout.Parent = tree

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Position = UDim2.new(0, SIDE_WIDTH + 10, 0, 10)
	list.Parent = panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(89, 104)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list
	local empty = label("Empty", 15, panel)
	empty.Position = UDim2.new(0, SIDE_WIDTH + 10, 0, 20)
	empty.Size = UDim2.new(1, -SIDE_WIDTH - PREVIEW_WIDTH - 30, 0, 40)
	empty.Text = translate("ui.noResults")
	empty.Visible = false

	local saved = Instance.new("Frame")
	saved.Name = "Saved"
	saved.BackgroundTransparency = 1
	saved.Position = list.Position
	saved.Visible = false
	saved.Parent = panel
	local savedInfo = label("Info", 14, saved)
	savedInfo.TextXAlignment = Enum.TextXAlignment.Left
	savedInfo.Size = UDim2.new(1, 0, 0, 40)
	local savedList = Instance.new("ScrollingFrame")
	savedList.Name = "List"
	savedList.BackgroundTransparency = 1
	savedList.BorderSizePixel = 0
	savedList.ScrollBarThickness = 8
	savedList.CanvasSize = UDim2.new()
	savedList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	savedList.ScrollingDirection = Enum.ScrollingDirection.Y
	savedList.Position = UDim2.fromOffset(0, 46)
	savedList.Size = UDim2.new(1, 0, 1, -46)
	savedList.Parent = saved
	local savedGrid = Instance.new("UIGridLayout")
	savedGrid.CellSize = UDim2.fromOffset(150, 150)
	savedGrid.CellPadding = UDim2.fromOffset(8, 8)
	savedGrid.SortOrder = Enum.SortOrder.LayoutOrder
	savedGrid.Parent = savedList
	local save = button("save", translate("saved.save"), GOOD, savedList)
	save.Font = Enum.Font.GothamBold
	save.TextSize = 15
	save.Activated:Connect(function()
		savedActions.save()
	end)

	-- Avisos: os da construção ficam atrás desta tela.
	local notice = label("Notice", 15, panel)
	notice.AnchorPoint = Vector2.new(0.5, 1)
	notice.Position = UDim2.new(0.5, 0, 1, -64) -- acima do botão da direita
	notice.Size = UDim2.new(0.6, 0, 0, 44)
	notice.BackgroundTransparency = 0
	notice.ZIndex = 3
	notice.Visible = false
	round(notice, 8)

	local preview = Instance.new("Frame")
	preview.Name = "Preview"
	preview.BackgroundColor3 = SIDE
	preview.AnchorPoint = Vector2.new(1, 0)
	preview.Position = UDim2.fromScale(1, 0)
	preview.Size = UDim2.new(0, PREVIEW_WIDTH, 1, 0)
	preview.Parent = panel
	round(preview, 10)
	local previewView, previewCamera = viewport(preview)
	previewView.Position = UDim2.new(0, 8, 0, 36)
	previewView.Size = UDim2.new(1, -16, 0.45, -36)
	local previewName = label("Title", 16, preview)
	previewName.Font = Enum.Font.GothamBold
	previewName.Position = UDim2.new(0, 8, 0.45, 4)
	previewName.Size = UDim2.new(1, -16, 0, 40)
	local previewInfo = label("Info", 13, preview)
	previewInfo.TextYAlignment = Enum.TextYAlignment.Top
	previewInfo.Position = UDim2.new(0, 10, 0.45, 48)
	previewInfo.Size = UDim2.new(1, -20, 0.55, -108)
	local take = button("take", translate("tool.take"), GOOD, preview)
	take.Font = Enum.Font.GothamBold
	take.TextSize = 16
	take.AnchorPoint = Vector2.new(0, 1)
	take.Position = UDim2.new(0, 8, 1, -8)
	take.Size = UDim2.new(1, -16, 0, 44)

	local close = button("close", "X", BAD, panel)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -4, 0, 4)
	close.Size = UDim2.fromOffset(36, 30)
	close.ZIndex = 2
	close.Activated:Connect(function()
		onClose()
	end)

	local self = setmetatable({
		translate = translate,
		screen = screen,
		panel = panel,
		list = list,
		saved = saved,
		savedList = savedList,
		savedInfo = savedInfo,
		savedActions = savedActions,
		savedCells = {},
		cars = { Cars = {}, Count = 0, Max = 0, IsKept = true },
		areCarsDrawn = true,
		shownCar = nil,
		take = take,
		notice = notice,
		noticeId = 0,
		search = search,
		empty = empty,
		cells = {},
		filters = {},
		filter = {},
		preview = preview,
		previewView = previewView,
		previewCamera = previewCamera,
		previewName = previewName,
		previewInfo = previewInfo,
		shown = nil,
		touched = nil,
		middle = Vector3.zero,
		distance = 10,
		angle = ICON_ANGLE,
		held = nil,
		hasDriver = false,
		hasIcons = false,
	} :: Data, CatalogUI)

	take.Activated:Connect(function()
		if self.shownCar then
			savedActions.load(self.shownCar)
		elseif self.shown then
			onPick(self.shown)
		end
	end)

	local rows = 0
	local function addFilter(name: string, text: string, filter: Filter, isInner: boolean)
		rows += 1
		local row = button(name, text, CELL, tree)
		row.LayoutOrder = rows
		row.TextSize = if isInner then 12 else 13
		row.Font = if isInner then Enum.Font.Gotham else Enum.Font.GothamBold
		row.Size = UDim2.new(1, if isInner then -20 else -6, 0, if isInner then 28 else 34)
		self.filters[row] = filter
		row.Activated:Connect(function()
			self.search.Text = ""
			self.filter = filter
			if self.shownCar and not filter.Saved then
				self:show(self.shown or "DriverSeat")
			elseif filter.Saved and self.cars.Cars[1] then
				self:showCar(self.cars.Cars[1])
			end
			self:refresh()
			self.list.CanvasPosition = Vector2.zero
		end)
	end
	addFilter("All", translate("ui.all"), self.filter, false)
	addFilter("SavedCars", translate("ui.savedCars"), { Saved = true }, false)
	for _, category in PartCatalog.Categories do
		addFilter(category, translate(`category.{category}`), { Category = category }, false)
		if category == "Vehicle" then
			for _, section in PartCatalog.Sections do
				addFilter(section, translate(`section.{section}`), { Category = category, Section = section }, true)
			end
		end
	end

	for index, entry in PartCatalog.List do
		local cell = button(entry.Id, "", CELL, list)
		-- O banco vem primeiro: todo veículo começa por ele.
		cell.LayoutOrder = if entry.Behavior == "Seat" then 0 else table.find(PartCatalog.Categories, entry.Category) :: number * 1000 + index
		local view, camera = viewport(cell)
		view.Position = UDim2.fromOffset(4, 2)
		view.Size = UDim2.new(1, -8, 0, 70)
		view.Active = false
		camera.Name = "IconCamera"
		local name = label("Title", 11, cell)
		name.Text = translate(`piece.{entry.Id}`)
		name.Position = UDim2.new(0, 2, 1, -31)
		name.Size = UDim2.new(1, -4, 0, 29)
		self.cells[entry.Id] = { Entry = entry, Button = cell, View = view }
		cell.MouseEnter:Connect(function()
			self:show(entry.Id)
		end)
		cell.Activated:Connect(function(input)
			-- No toque não há como apontar: o primeiro toque mostra, e o segundo pega.
			local isFirstTouch = input.UserInputType == Enum.UserInputType.Touch and self.touched ~= entry.Id
			self.touched = entry.Id
			self:show(entry.Id)
			if not isFirstTouch then
				onPick(entry.Id)
			end
		end)
	end

	search:GetPropertyChangedSignal("Text"):Connect(function()
		self:refresh()
	end)
	local function layout()
		local hasPreview = panel.AbsoluteSize.X >= MIN_WIDTH_FOR_PREVIEW
		preview.Visible = hasPreview
		list.Size = UDim2.new(1, -SIDE_WIDTH - 20 - (if hasPreview then PREVIEW_WIDTH else 36), 1, -20)
		saved.Size = list.Size
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	self:show("DriverSeat")
	self:refresh()
	RunService.RenderStepped:Connect(function(dt)
		if screen.Enabled then
			self.angle += TURN_SPEED * dt
			aim(self.previewCamera, self.middle, self.distance, self.angle)
		end
	end)
	return self
end

-- O que fica na traseira do veículo, como a lanterna, é mostrado por trás.
local function iconAngle(entry: PartCatalog.Entry): number
	return if entry.Light and entry.Light.Face == "Back" then ICON_ANGLE + math.pi else ICON_ANGLE
end

-- Mostra o item na área da direita.
function CatalogUI.show(self: CatalogUI, id: string)
	if self.shown == id and not self.shownCar then
		return
	end
	self.shownCar = nil
	self.take.Text = self.translate("tool.take")
	local t = self.translate
	local entry = self.cells[id].Entry
	self.shown = id
	self.angle = iconAngle(entry)
	self.distance, self.middle = showModel(self.previewView, onePiece(id))
	self.previewName.Text = t(`piece.{id}`)
	local lines = {
		`{t("ui.mass")}: {entry.Mass}`,
		`{t("info.strength")}: {entry.Strength}`,
		`{t("check.floats")}: {t(if entry.Float > entry.Mass then "on" else "off")}`,
	}
	local power = if entry.Motor then entry.Motor.Torque elseif entry.Thrust then entry.Thrust.Force else nil
	if power then
		table.insert(lines, `{t("info.power")}: {math.round(power / 1000)}`)
	end
	if entry.Wheel then
		table.insert(lines, `{t("info.load")}: {entry.Wheel.MaxLoad}`)
		table.insert(lines, `\n{t(`tread.{entry.Wheel.Tread}`)}`)
	end
	local section = PartCatalog.section(entry)
	if section then
		table.insert(lines, `\n{t(`info.{section}`)}`)
	end
	if entry.Blast then
		table.insert(lines, `\n{t("info.blast")}`)
	end
	if entry.Blast and entry.Blast.IsTriggered then
		table.insert(lines, t("info.trigger"))
	end
	if entry.Lift then
		table.insert(lines, `\n{t("info.lift")}`)
	end
	self.previewInfo.Text = table.concat(lines, "\n")
	self:refresh()
end

local function carName(self: CatalogUI, car: Car): string
	if car.NameKey then
		return self.translate(car.NameKey)
	end
	return (string.gsub(self.translate("car.name"), "%%d", tostring(car.Number)))
end

-- Mostra um carro salvo na área da direita.
function CatalogUI.showCar(self: CatalogUI, car: Car)
	if self.shownCar == car.Id then
		return
	end
	local t = self.translate
	self.shownCar = car.Id
	self.angle = ICON_ANGLE
	self.distance, self.middle = showModel(self.previewView, car.Pieces)
	self.previewName.Text = carName(self, car)
	self.take.Text = t("saved.load")
	local mass = 0
	for _, piece in car.Pieces do
		local entry = PartCatalog.get(piece.Catalog)
		mass += if entry then entry.Mass else 0
	end
	self.previewInfo.Text = `{t("ui.pieces")}: {#car.Pieces}\n{t("ui.mass")}: {mass}\n\n{t("saved.replaces")}`
	self:refresh()
end

local function addDelete(self: CatalogUI, car: Car, cell: TextButton)
	local delete = button("delete", "X", BAD, cell)
	delete.AnchorPoint = Vector2.new(1, 0)
	delete.Position = UDim2.new(1, -4, 0, 4)
	delete.Size = UDim2.fromOffset(32, 32)
	delete.ZIndex = 2
	local isConfirming = false
	delete.Activated:Connect(function()
		if isConfirming then
			self.savedActions.delete(car.Id)
			return
		end
		-- Apagar não tem volta: só vale no segundo clique.
		isConfirming = true
		delete.Text = self.translate("saved.delete")
		delete.Size = UDim2.new(1, -8, 0, 32)
		task.delay(CONFIRM_SECONDS, function()
			isConfirming = false
			delete.Text = "X"
			delete.Size = UDim2.fromOffset(32, 32)
		end)
	end)
end

local function drawCars(self: CatalogUI)
	self.areCarsDrawn = true
	for _, cell in self.savedCells do
		cell:Destroy()
	end
	table.clear(self.savedCells)
	for index, car in self.cars.Cars do
		local cell = button(car.Id, "", CELL, self.savedList)
		-- Os carros do jogador vêm primeiro; os prontos, no fim.
		cell.LayoutOrder = if car.NameKey then index + READY_LAST else index
		local view, camera = viewport(cell)
		view.Position = UDim2.fromOffset(4, 4)
		view.Size = UDim2.new(1, -8, 1, -34)
		view.Active = false
		local distance, middle = showModel(view, car.Pieces)
		aim(camera, middle, distance, ICON_ANGLE)
		local name = label("Title", 14, cell)
		name.Text = carName(self, car)
		name.Position = UDim2.new(0, 2, 1, -30)
		name.Size = UDim2.new(1, -4, 0, 28)
		cell.MouseEnter:Connect(function()
			self:showCar(car)
		end)
		cell.Activated:Connect(function(input)
			local isFirstTouch = input.UserInputType == Enum.UserInputType.Touch and self.touched ~= car.Id
			self.touched = car.Id
			self:showCar(car)
			if not isFirstTouch then
				self.savedActions.load(car.Id)
			end
		end)
		if not car.NameKey then
			addDelete(self, car, cell)
		end
		self.savedCells[car.Id] = cell
	end
end

-- Recebe a lista do servidor. As imagens só são montadas quando a aba é aberta.
function CatalogUI.setCars(self: CatalogUI, cars: Cars)
	self.cars = cars
	self.areCarsDrawn = false
	local t = self.translate
	local text = string.gsub(string.gsub(t("saved.count"), "%%d", tostring(cars.Count)), "%%m", tostring(cars.Max))
	if not cars.IsKept then
		text ..= `\n{t(if RunService:IsStudio() then "saved.notKeptStudio" else "saved.notKept")}`
	end
	self.savedInfo.Text = text
	local isStillSaved = false
	for _, car in cars.Cars do
		isStillSaved = isStillSaved or car.Id == self.shownCar
	end
	if self.shownCar and not isStillSaved then
		self:show(self.shown or "DriverSeat")
	end
	self:refresh()
end

function CatalogUI.notify(self: CatalogUI, key: string, isGood: boolean)
	self.noticeId += 1
	local id = self.noticeId
	self.notice.Text = self.translate(key)
	self.notice.BackgroundColor3 = if isGood then GOOD else BAD
	self.notice.Visible = true
	task.delay(NOTICE_SECONDS, function()
		if self.noticeId == id then
			self.notice.Visible = false
		end
	end)
end

-- Aplica a categoria e a busca, e as cores. A busca olha todas as categorias.
function CatalogUI.refresh(self: CatalogUI)
	local wanted = plain(self.search.Text)
	local isSearching = wanted ~= ""
	local count = 0
	for id, cell in self.cells do
		local isVisible: boolean
		if isSearching then
			isVisible = string.find(plain(self.translate(`piece.{id}`)), wanted, 1, true) ~= nil
		else
			local filter = self.filter
			isVisible = (not filter.Category or cell.Entry.Category == filter.Category)
				and (not filter.Section or PartCatalog.section(cell.Entry) == filter.Section)
		end
		cell.Button.Visible = isVisible
		count += if isVisible then 1 else 0
		local color = if self.shown == id then HOVER else CELL
		if self.held == id then
			color = ACTIVE
		elseif not self.hasDriver and cell.Entry.Behavior == "Seat" then
			color = GOOD
		end
		cell.Button.BackgroundColor3 = color
	end
	local isSaved = self.filter.Saved == true and not isSearching
	self.saved.Visible = isSaved
	self.list.Visible = not isSaved
	self.empty.Visible = count == 0 and not isSaved
	if isSaved and not self.areCarsDrawn then
		drawCars(self)
	end
	for id, cell in self.savedCells do
		cell.BackgroundColor3 = if self.shownCar == id then HOVER else CELL
	end
	for row, filter in self.filters do
		row.BackgroundColor3 = if not isSearching and filter == self.filter then ACTIVE else CELL
	end
end

local function drawIcons(self: CatalogUI)
	local drawn = 0
	for _, entry in PartCatalog.List do
		local view = self.cells[entry.Id].View
		local distance, middle = showModel(view, onePiece(entry.Id))
		aim(view.CurrentCamera :: Camera, middle, distance, iconAngle(entry))
		drawn += 1
		if drawn % ICONS_PER_FRAME == 0 then
			task.wait()
		end
	end
end

function CatalogUI.render(self: CatalogUI, isOpen: boolean, held: string?, hasDriver: boolean)
	if self.held ~= held or self.hasDriver ~= hasDriver then
		self.held, self.hasDriver = held, hasDriver
		self:refresh()
	end
	if self.screen.Enabled == isOpen then
		return
	end
	self.screen.Enabled = isOpen
	self.touched = nil
	self.notice.Visible = false
	if not isOpen then
		self.search:ReleaseFocus()
	elseif not self.hasIcons then
		self.hasIcons = true
		task.spawn(drawIcons, self)
	end
end

return CatalogUI
