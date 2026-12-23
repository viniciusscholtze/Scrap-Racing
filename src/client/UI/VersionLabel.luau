-- Mostra a versão do jogo no canto inferior direito, em todas as telas.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Version = require(ReplicatedStorage.Shared.Config.Version)

local VersionLabel = {}

function VersionLabel.start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "VersionUI"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 100

	local label = Instance.new("TextLabel")
	label.Name = "Version"
	label.AnchorPoint = Vector2.new(1, 1)
	label.Position = UDim2.new(1, -8, 1, -4)
	label.Size = UDim2.new(0, 90, 0, 24)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = Version.Text
	label.TextColor3 = Color3.new(0, 0, 0)
	label.TextSize = 20
	label.TextXAlignment = Enum.TextXAlignment.Right
	-- Contorno claro: sem ele, o preto some sobre o chão escuro.
	label.TextStrokeColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Parent = screen

	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return VersionLabel
