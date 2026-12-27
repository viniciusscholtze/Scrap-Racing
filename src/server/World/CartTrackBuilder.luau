-- Marca a chegada do Scrap Cart no campo, embaixo do morro da descida.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local CartTrack = require(ReplicatedStorage.Shared.Race.CartTrack)
local WorldParts = require(script.Parent.WorldParts)

local CartTrackBuilder = {}

local CHECKER = 20

function CartTrackBuilder.build()
	local folder = Instance.new("Folder")
	folder.Name = "CartTrack"
	local width = BuildConfig.PlotCount * BuildConfig.PlotSpacing + BuildConfig.TestHill.Margin * 2
	local finish = CFrame.new(0, BuildConfig.Field.Y, 0) * CartTrack.Path:frameAt(CartTrack.Finish)
	WorldParts.checkers("CartFinishLine", width, CHECKER, finish, folder)
	WorldParts.arch("CartFinishArch", width, 50, finish, Color3.fromRGB(255, 170, 40), folder)
	folder.Parent = workspace
end

return CartTrackBuilder
