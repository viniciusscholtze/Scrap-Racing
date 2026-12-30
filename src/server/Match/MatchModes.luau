--[[
	O que muda de um modo de jogo para o outro. O MatchService conduz a partida do mesmo jeito nos dois.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)

export type Mode = {
	Id: MatchConfig.ModeId,
	Attempts: number,
	-- Sem motores nem propulsores, na construção e na corrida.
	IsMotorless: boolean,
	-- Lugares em que a corrida pode acontecer (ver Courses). O mesmo não sai duas vezes seguidas.
	Courses: { string },
}

local MatchModes: { [string]: Mode } = {
	Motorized = {
		Id = "Motorized",
		Attempts = 1,
		IsMotorless = false,
		Courses = { "Scrapyard", "Field" },
	},
	ScrapCart = {
		Id = "ScrapCart",
		Attempts = MatchConfig.ScrapCart.Attempts,
		IsMotorless = true,
		Courses = { "ScrapHill", "Hill" },
	},
}

return MatchModes
