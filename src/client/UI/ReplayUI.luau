-- O botão de ver o replay e o aviso de como sair. Durante o replay, a tela fica limpa.
local Players = game:GetService("Players")

local HINT_SECONDS = 1.5

local ReplayUI = {}
ReplayUI.__index = ReplayUI

type Data = { button: TextButton, hint: TextLabel, text: string, key: string, hintId: number }
export type ReplayUI = typeof(setmetatable({} :: Data, ReplayUI))

function ReplayUI.new(text: string, key: string, onPressed: () -> ()): ReplayUI
	local screen = Instance.new("ScreenGui")
	screen.Name = "ReplayUI"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 4
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local button = Instance.new("TextButton")
	button.Name = "Watch"
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.new(1, -8, 0.66, 0)
	button.Size = UDim2.new(0, 200, 0, 44)
	button.BackgroundColor3 = Color3.fromRGB(150, 60, 190)
	button.Font = Enum.Font.GothamBold
	button.TextColor3 = Color3.fromRGB(240, 240, 240)
	button.TextSize = 15
	button.Visible = false
	button.Parent = screen
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = button
	button.Activated:Connect(function()
		onPressed()
	end)
	local hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -16)
	hint.Size = UDim2.new(0.8, 0, 0, 24)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.GothamMedium
	hint.TextColor3 = Color3.fromRGB(240, 240, 240)
	hint.TextStrokeTransparency = 0.4
	hint.TextSize = 15
	hint.Visible = false
	hint.Parent = screen
	return setmetatable({ button = button, hint = hint, text = text, key = key, hintId = 0 }, ReplayUI)
end

function ReplayUI.setAvailable(self: ReplayUI, isAvailable: boolean, isTouch: boolean)
	self.button.Visible = isAvailable
	self.button.Text = if isTouch then self.text else `{self.text} [{self.key}]`
end

function ReplayUI.showHint(self: ReplayUI, text: string)
	self.hintId += 1
	local id = self.hintId
	self.hint.Text = text
	self.hint.Visible = true
	task.delay(HINT_SECONDS, function()
		if self.hintId == id then
			self.hint.Visible = false
		end
	end)
end

function ReplayUI.hideHint(self: ReplayUI)
	self.hint.Visible = false
end

return ReplayUI
