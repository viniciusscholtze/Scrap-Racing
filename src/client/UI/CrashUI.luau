-- A frase que aparece quando algo quebra. Uma frase mais importante toma o lugar da outra.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local SECONDS = 1.6
local COLORS = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 170, 50),
	Color3.fromRGB(255, 90, 70),
	Color3.fromRGB(120, 220, 255),
}

local CrashUI = {}
CrashUI.__index = CrashUI

type Data = { label: TextLabel, scale: UIScale, priority: number, id: number }
export type CrashUI = typeof(setmetatable({} :: Data, CrashUI))

function CrashUI.new(): CrashUI
	local screen = Instance.new("ScreenGui")
	screen.Name = "CrashUI"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 2
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local label = Instance.new("TextLabel")
	label.Name = "Line"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.24)
	label.Size = UDim2.new(0.7, 0, 0, 70)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.LuckiestGuy
	label.TextSize = 40
	label.TextWrapped = true
	label.TextStrokeTransparency = 0
	label.Text = ""
	label.Visible = false
	label.Parent = screen
	local scale = Instance.new("UIScale")
	scale.Parent = label
	return setmetatable({ label = label, scale = scale, priority = 0, id = 0 }, CrashUI)
end

-- priority de 1, peça perdida, a 4, piloto ejetado.
function CrashUI.say(self: CrashUI, text: string, priority: number)
	if self.label.Visible and priority < self.priority then
		return
	end
	self.id += 1
	local id = self.id
	self.priority = priority
	self.label.Text = text
	self.label.TextColor3 = COLORS[priority]
	self.label.Rotation = if id % 2 == 0 then 4 else -4
	self.label.Visible = true
	self.scale.Scale = 0.3
	TweenService:Create(self.scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(SECONDS, function()
		if self.id == id then
			self.label.Visible = false
		end
	end)
end

return CrashUI
