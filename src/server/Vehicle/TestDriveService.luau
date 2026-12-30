-- Teste do veículo: solta uma cópia da construção na rampa, no lago, na descida ou no ferro-velho.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local ServerNet = require(script.Parent.Parent.Net.ServerNet)
local ScrapyardBuilder = require(script.Parent.Parent.World.ScrapyardBuilder)
local DamageService = require(script.Parent.DamageService)
local VehicleService = require(script.Parent.VehicleService)

type Place = "Land" | "Water" | "Hill" | "Scrapyard"

local TestDriveService = {}

local rampTop: CFrame
local hillTop: CFrame

-- Onde fica o centro do chão da vaga quando o veículo está na largada.
local function startPoint(place: Place, plotX: number, lowest: number): CFrame
	if place == "Water" then
		local lake = BuildConfig.TestLake
		return CFrame.new(plotX, lake.WaterY - lake.StartDepth - lowest, lake.NearZ + lake.Length - lake.StartMargin)
	end
	if place == "Hill" then
		local hill = BuildConfig.TestHill
		return CFrame.new(plotX, 0, 0) * hillTop * CFrame.new(0, hill.SpawnClearance - lowest, -hill.SpawnDistance)
	end
	if place == "Scrapyard" then
		return ScrapyardBuilder.startPoint(plotX, lowest)
	end
	local ramp = BuildConfig.TestRamp
	return CFrame.new(plotX, 0, 0) * rampTop * CFrame.new(0, ramp.SpawnClearance - lowest, -ramp.SpawnDistance)
end

local function isRacing(player: Player): boolean
	return player:GetAttribute("RaceStatus") == "Racing"
end

local function startTest(player: Player, place: Place?): (boolean, any)
	if isRacing(player) then
		return false, "Racing"
	end
	local chosen: Place = place or "Land"
	return VehicleService.launch(player, chosen, function(plotX, lowest)
		return startPoint(chosen, plotX, lowest)
	end, { IsHeld = false, IsUnpowered = chosen == "Hill" })
end

local function stopTest(player: Player): (boolean, any)
	if isRacing(player) then
		return false, "Racing"
	elseif not VehicleService.remove(player) then
		return false, "NotTesting"
	end
	return true, nil
end

-- Vale no teste e na corrida.
local function detonate(player: Player): (boolean, any)
	local vehicle = VehicleService.get(player)
	if not vehicle then
		return false, "NotTesting"
	elseif DamageService.detonate(vehicle) == 0 then
		return false, "NoDynamite"
	end
	return true, nil
end

function TestDriveService.start(rampTopCFrame: CFrame, hillTopCFrame: CFrame)
	rampTop, hillTop = rampTopCFrame, hillTopCFrame
	ServerNet.handle("StartTest", startTest)
	ServerNet.handle("StopTest", stopTest)
	ServerNet.handle("Detonate", detonate)
end

return TestDriveService
