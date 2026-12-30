--[[
	Os lugares em que uma corrida pode acontecer. Cada um diz ao juiz como é a pista, onde cada um larga e onde
	os eventos podem acontecer. O MatchService trata todos do mesmo jeito.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local CartTrack = require(ReplicatedStorage.Shared.Race.CartTrack)
local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)
local RaceTrack = require(ReplicatedStorage.Shared.Race.RaceTrack)
local ScrapRaceConfig = require(ReplicatedStorage.Shared.Config.ScrapRaceConfig)
local ScrapRaceLayout = require(ReplicatedStorage.Shared.Race.ScrapRaceLayout)
local ScrapRaceBuilder = require(script.Parent.Parent.World.ScrapRaceBuilder)
local RaceReferee = require(script.Parent.RaceReferee)

export type Course = {
	Id: string,
	Track: RaceReferee.Track,
	Laps: number,
	Clearance: number,
	Width: number,
	-- Distâncias em que um evento pode acontecer. Vazio: esta corrida não tem eventos.
	Zones: { number },
	frameAt: (distance: number) -> CFrame,
	gridSlot: (index: number) -> CFrame,
	-- Monta o que muda de uma corrida para outra.
	build: () -> (),
}

local Courses = {}

local function nothing() end

local makers: { [string]: (seed: number) -> Course } = {
	Field = function()
		return {
			Id = "Field",
			Track = {
				Path = RaceTrack.Path,
				HalfWidth = MatchConfig.Track.Width / 2,
				StartLine = MatchConfig.Track.StartLine,
				Finish = RaceTrack.Finish,
			},
			Laps = 1,
			Clearance = MatchConfig.Track.SpawnClearance,
			Width = MatchConfig.Track.Width,
			Zones = MatchConfig.Track.EventZones,
			frameAt = function(distance)
				return CFrame.new(0, RaceTrack.SurfaceY, 0) * RaceTrack.Path:frameAt(distance)
			end,
			gridSlot = RaceTrack.gridSlot,
			build = nothing,
		}
	end,
	Scrapyard = function(seed)
		local layout = ScrapRaceLayout.generate(seed)
		return {
			Id = "Scrapyard",
			Track = {
				Path = layout.Path,
				HalfWidth = ScrapRaceConfig.Width / 2,
				StartLine = ScrapRaceConfig.StartLine,
				Finish = layout.Finish,
				Shortcuts = layout.Shortcuts,
			},
			Laps = ScrapRaceConfig.Laps,
			Clearance = ScrapRaceConfig.SpawnClearance,
			Width = ScrapRaceConfig.Width,
			Zones = layout.Zones,
			frameAt = function(distance)
				return ScrapRaceLayout.frameAt(layout, distance)
			end,
			gridSlot = function(index)
				return ScrapRaceLayout.gridSlot(layout, index)
			end,
			build = function()
				ScrapRaceBuilder.build(layout)
			end,
		}
	end,
	Hill = function()
		return {
			Id = "Hill",
			Track = {
				Path = CartTrack.Path,
				HalfWidth = math.huge, -- o campo é aberto: quem desvia só perde velocidade
				StartLine = CartTrack.StartLine,
				Finish = CartTrack.Finish,
				RestBelowY = BuildConfig.Field.Y + MatchConfig.ScrapCart.RestHeight,
			},
			Laps = 1,
			Clearance = BuildConfig.TestHill.SpawnClearance,
			Width = math.huge,
			Zones = {},
			frameAt = function(distance)
				return CFrame.new(0, BuildConfig.Field.Y, 0) * CartTrack.Path:frameAt(distance)
			end,
			gridSlot = CartTrack.gridSlot,
			build = nothing,
		}
	end,
}

function Courses.create(id: string, seed: number): Course
	return makers[id](seed)
end

return Courses
