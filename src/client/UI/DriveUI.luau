--[[
	Painel provisório de direção: velocidade, estado do veículo e, no toque, os pedais e o volante.
	O visual definitivo é da Fase 11.
]]
local Players = game:GetService("Players")

local BACKGROUND = Color3.fromRGB(32, 34, 38)
local PRESSED = Color3.fromRGB(225, 130, 30)
local TEXT = Color3.fromRGB(240, 240, 240)
local BUTTON_SIZE = 76
local METERS_PER_STUD = 0.28
local KMH_PER_STUD = METERS_PER_STUD * 3.6

local DriveUI = {}
DriveUI.__index = DriveUI

type Data = {
	translate: (string) -> string,
	screen: ScreenGui,
	speed: TextLabel,
	status: TextLabel,
	pedals: Frame,
	pressed: { [string]: boolean },
}
export type DriveUI = typeof(setmetatable({} :: Data, DriveUI))

-- Distância do canto de baixo da tela, em pixels. Side: -1 à esquerda, 1 à direita.
local PEDALS: { { Id: string, Side: number, X: number, Y: number } } = {
	{ Id = "left", Side = -1, X = 20, Y = 40 },
	{ Id = "right", Side = -1, X = 110, Y = 40 },
	{ Id = "brake", Side = 1, X = 110, Y = 40 },
	{ Id = "forward", Side = 1, X = 20, Y = 130 },
	{ Id = "backward", Side = 1, X = 20, Y = 40 },
	{ Id = "detonate", Side = 1, X = 110, Y = 130 },
}

local function label(name: string, y: number, size: number, parent: Instance): TextLabel
	local created = Instance.new("TextLabel")
	created.Name = name
	created.AnchorPoint = Vector2.new(0.5, 1)
	created.Position = UDim2.new(0.5, 0, 1, -y)
	created.Size = UDim2.new(1, -430, 0, size + 8)
	created.BackgroundTransparency = 1
	created.Font = Enum.Font.GothamBold
	created.TextColor3 = TEXT
	created.TextSize = size
	created.TextWrapped = true
	created.TextStrokeTransparency = 0.3
	created.Text = ""
	created.Parent = parent
	return created
end

function DriveUI.new(translate: (string) -> string): DriveUI
	local screen = Instance.new("ScreenGui")
	screen.Name = "DriveUI"
	screen.ResetOnSpawn = false
	screen.Enabled = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local pedals = Instance.new("Frame")
	pedals.Name = "Pedals"
	pedals.Size = UDim2.fromScale(1, 1)
	pedals.BackgroundTransparency = 1
	pedals.Parent = screen
	local pressed: { [string]: boolean } = {}
	for _, pedal in PEDALS do
		local button = Instance.new("TextButton")
		button.Name = pedal.Id
		button.AnchorPoint = Vector2.new(if pedal.Side < 0 then 0 else 1, 1)
		button.Position = UDim2.new(if pedal.Side < 0 then 0 else 1, -pedal.Side * pedal.X, 1, -pedal.Y)
		button.Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE)
		button.BackgroundColor3 = BACKGROUND
		button.BackgroundTransparency = 0.25
		button.AutoButtonColor = false
		button.Font = Enum.Font.GothamBold
		button.TextColor3 = TEXT
		button.TextSize = if pedal.Side < 0 then 30 else 14
		button.TextWrapped = true
		button.Text = translate(`drive.{pedal.Id}`)
		button.Parent = pedals
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = button

		local function setPressed(isPressed: boolean)
			pressed[pedal.Id] = isPressed
			button.BackgroundColor3 = if isPressed then PRESSED else BACKGROUND
		end
		button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				setPressed(true)
			end
		end)
		-- Também dispara quando o dedo escorrega para fora do botão.
		button.InputEnded:Connect(function()
			setPressed(false)
		end)
	end

	return setmetatable({
		translate = translate,
		screen = screen,
		speed = label("Speed", 70, 30, screen),
		status = label("Status", 108, 15, screen),
		pedals = pedals,
		pressed = pressed,
	}, DriveUI)
end

function DriveUI.setVisible(self: DriveUI, isVisible: boolean)
	self.screen.Enabled = isVisible
	table.clear(self.pressed)
end

function DriveUI.isPressed(self: DriveUI, id: string): boolean
	return self.pressed[id] == true
end

-- warning é a chave de um texto que explica por que o veículo não anda, ou nil. distance em studs; nil não aparece.
function DriveUI.render(
	self: DriveUI,
	speed: number,
	condition: number,
	warning: string?,
	isTouch: boolean,
	distance: number?,
	hasDynamite: boolean
)
	local text = `{math.round(math.abs(speed) * KMH_PER_STUD)} km/h`
	if distance then
		text ..= `   {self.translate("drive.distance")} {math.round(distance * METERS_PER_STUD)} m`
	end
	self.speed.Text = text
	self.status.Text = if warning
		then self.translate(warning)
		else `{self.translate("drive.condition")}: {math.ceil(condition * 100)}%`
	if hasDynamite and not isTouch then
		self.status.Text ..= `   {self.translate("drive.dynamite")}`
	end
	self.pedals.Visible = isTouch;
	(self.pedals :: any).detonate.Visible = hasDynamite
end

return DriveUI
