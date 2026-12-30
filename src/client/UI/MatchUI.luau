--[[
	Tela provisória das partidas: botão de jogar, situação, contagem e resultados. Só desenha e avisa
	o que foi apertado; quem decide é o MatchController. O visual definitivo é da Fase 11.
]]
local Players = game:GetService("Players")

local BACKGROUND = Color3.fromRGB(32, 34, 38)
local ROW = Color3.fromRGB(48, 52, 60)
local OWN_ROW = Color3.fromRGB(120, 78, 30)
local TEXT = Color3.fromRGB(240, 240, 240)
local GOOD = Color3.fromRGB(60, 150, 80)
local BAD = Color3.fromRGB(190, 60, 50)
local CART = Color3.fromRGB(45, 115, 175)
local NEUTRAL = Color3.fromRGB(58, 62, 70)
local BIG_SECONDS = 3

-- Uma linha dos resultados, já com os textos prontos.
export type Row = { Place: string, Name: string, Detail: string, Distance: string, Time: string, Reward: string, IsOwn: boolean }
export type Actions = { main: () -> (), cart: () -> (), skip: () -> (), again: () -> (), close: () -> () }
type Data = {
	mainButton: TextButton,
	cartButton: TextButton,
	skipButton: TextButton,
	info: TextLabel,
	big: TextLabel,
	bigId: number,
	results: Frame,
	list: ScrollingFrame,
}

local MatchUI = {}
MatchUI.__index = MatchUI
export type MatchUI = typeof(setmetatable({} :: Data, MatchUI))

-- Largura de cada coluna dos resultados, em fração, e o campo que ela mostra.
local COLUMNS = {
	{ Field = "Place", Width = 0.08 },
	{ Field = "Name", Width = 0.25 },
	{ Field = "Detail", Width = 0.27 },
	{ Field = "Distance", Width = 0.13 },
	{ Field = "Time", Width = 0.12 },
	{ Field = "Reward", Width = 0.15 },
}

local function round(target: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = target
end

local function label(name: string, size: number, parent: Instance): TextLabel
	local created = Instance.new("TextLabel")
	created.Name = name
	created.BackgroundTransparency = 1
	created.Font = Enum.Font.GothamBold
	created.TextColor3 = TEXT
	created.TextSize = size
	created.TextWrapped = true
	created.Text = ""
	created.Parent = parent
	return created
end

local function button(name: string, text: string, color: Color3, parent: Instance, onPressed: () -> ()): TextButton
	local created = Instance.new("TextButton")
	created.Name = name
	created.BackgroundColor3 = color
	created.Font = Enum.Font.GothamBold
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

function MatchUI.new(translate: (string) -> string, actions: Actions): MatchUI
	local screen = Instance.new("ScreenGui")
	screen.Name = "MatchUI"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 3 -- acima da construção, abaixo do catálogo
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local mainButton = button("main", "", GOOD, screen, actions.main)
	mainButton.Position = UDim2.new(0, 8, 0, 60)
	mainButton.Size = UDim2.new(0, 150, 0, 44)
	local cartButton = button("cart", translate("match.joinCart"), CART, screen, actions.cart)
	cartButton.Position = UDim2.new(0, 8, 0, 110)
	cartButton.Size = UDim2.new(0, 150, 0, 44)
	local info = label("Info", 14, screen)
	info.Size = UDim2.new(0, 200, 0, 0)
	info.AutomaticSize = Enum.AutomaticSize.Y
	info.BackgroundColor3 = BACKGROUND
	info.BackgroundTransparency = 0.2
	info.TextXAlignment = Enum.TextXAlignment.Left
	round(info)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	padding.Parent = info
	local skipButton = button("skip", translate("match.skip"), NEUTRAL, screen, actions.skip)
	skipButton.TextSize = 12
	skipButton.Position = UDim2.new(0, 8, 0, 194) -- embaixo do quadro, que tem até três linhas nessas fases
	skipButton.Size = UDim2.new(0, 150, 0, 36)

	local big = label("Big", 44, screen)
	big.AnchorPoint = Vector2.new(0.5, 0.5)
	big.Position = UDim2.fromScale(0.5, 0.34)
	big.Size = UDim2.new(0.8, 0, 0, 110)
	big.TextStrokeTransparency = 0.2
	big.Visible = false

	local results = Instance.new("Frame")
	results.Name = "Results"
	results.AnchorPoint = Vector2.new(0.5, 0.5)
	results.Position = UDim2.fromScale(0.5, 0.5)
	results.Size = UDim2.new(0.9, 0, 0.8, 0)
	results.BackgroundColor3 = BACKGROUND
	results.BackgroundTransparency = 0.05
	results.Active = true -- os cliques não passam para a vaga
	results.Visible = false
	results.Parent = screen
	round(results)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(820, 520)
	limit.Parent = results
	local title = label("Title", 24, results)
	title.Size = UDim2.new(1, 0, 0, 48)
	title.Text = translate("match.results")
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = UDim2.new(0, 12, 0, 50)
	list.Size = UDim2.new(1, -24, 1, -116)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = results
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local again = button("again", translate("match.again"), GOOD, results, actions.again)
	again.AnchorPoint = Vector2.new(1, 1)
	again.Position = UDim2.new(0.5, -6, 1, -12)
	again.Size = UDim2.new(0.5, -24, 0, 44)
	local close = button("close", translate("match.close"), NEUTRAL, results, actions.close)
	close.AnchorPoint = Vector2.new(0, 1)
	close.Position = UDim2.new(0.5, 6, 1, -12)
	close.Size = UDim2.new(0.5, -24, 0, 44)

	return setmetatable({
		mainButton = mainButton,
		cartButton = cartButton,
		skipButton = skipButton,
		info = info,
		big = big,
		bigId = 0,
		results = results,
		list = list,
	}, MatchUI)
end

-- mainText nil esconde o botão; info vazio esconde o quadro.
function MatchUI.render(self: MatchUI, mainText: string?, isLeaving: boolean, canSkip: boolean, info: string)
	self.mainButton.Visible = mainText ~= nil
	self.mainButton.Text = mainText or ""
	self.mainButton.BackgroundColor3 = if isLeaving then BAD else GOOD
	-- Os dois modos só aparecem para quem ainda não escolheu.
	self.cartButton.Visible = not isLeaving
	self.info.Position = UDim2.new(0, 8, 0, if isLeaving then 112 else 162)
	self.skipButton.Visible = canSkip
	self.info.Visible = info ~= ""
	self.info.Text = info
end

-- Texto grande no meio da tela, que some sozinho.
function MatchUI.announce(self: MatchUI, text: string, isGood: boolean)
	self.bigId += 1
	local id = self.bigId
	self.big.Text = text
	self.big.TextColor3 = if isGood then TEXT else Color3.fromRGB(255, 130, 110)
	self.big.Visible = true
	task.delay(BIG_SECONDS, function()
		if self.bigId == id then
			self.big.Visible = false
		end
	end)
end

function MatchUI.showResults(self: MatchUI, header: Row, rows: { Row })
	for _, child in self.list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local function add(row: Row, order: number)
		local frame = Instance.new("Frame")
		frame.Name = if order == 0 then "Header" else "Row"
		frame.LayoutOrder = order
		frame.Size = UDim2.new(1, -8, 0, if order == 0 then 24 else 40)
		frame.BackgroundColor3 = if row.IsOwn then OWN_ROW else ROW
		frame.BackgroundTransparency = if order == 0 then 1 else 0
		frame.Parent = self.list
		round(frame)
		local x = 0
		for _, column in COLUMNS do
			local cell = label(column.Field, if order == 0 then 12 else 14, frame)
			cell.Position = UDim2.fromScale(x, 0)
			cell.Size = UDim2.fromScale(column.Width, 1)
			cell.Text = (row :: any)[column.Field]
			x += column.Width
		end
	end
	add(header, 0)
	for index, row in rows do
		add(row, index)
	end
	self.results.Visible = true
end

function MatchUI.hideResults(self: MatchUI)
	self.results.Visible = false
end

return MatchUI
