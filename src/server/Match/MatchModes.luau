--[[
	O que muda de um modo de jogo para o outro. O MatchService conduz a partida do mesmo jeito nos dois.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local CartTrack = require(ReplicatedStorage.Shared.Race.CartTrack)
local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)
local RaceTrack = require(ReplicatedStorage.Shared.Race.RaceTrack)
local RaceReferee = require(script.Parent.RaceReferee)

export type Mode = {
	Id: MatchConfig.ModeId,
	Attempts: number,
	-- Sem motores nem propulsores, na construção e na corrida.
	IsMotorless: boolean,
	Track: RaceReferee.Track,
	Clearance: number,
	gridSlot: (index: number) -> CFrame,
}

local MatchModes: { [string]: Mode } = {
	Motorized = {
		Id = "Motorized",
		Attempts = 1,
		IsMotorless = false,
		Track = {
			Path = RaceTrack.Path,
			HalfWidth = MatchConfig.Track.Width / 2,
			StartLine = MatchConfig.Track.StartLine,
			Finish = RaceTrack.Finish,
		},
		Clearance = MatchConfig.Track.SpawnClearance,
		gridSlot = RaceTrack.gridSlot,
	},
	ScrapCart = {
		Id = "ScrapCart",
		Attempts = MatchConfig.ScrapCart.Attempts,
		IsMotorless = true,
		Track = {
			Path = CartTrack.Path,
			HalfWidth = math.huge, -- o campo é aberto: quem desvia só perde velocidade
			StartLine = CartTrack.StartLine,
			Finish = CartTrack.Finish,
			RestBelowY = BuildConfig.Field.Y + MatchConfig.ScrapCart.RestHeight,
		},
		Clearance = BuildConfig.TestHill.SpawnClearance,
		gridSlot = CartTrack.gridSlot,
	},
}

return MatchModes
