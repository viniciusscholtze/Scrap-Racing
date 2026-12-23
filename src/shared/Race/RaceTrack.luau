-- A pista em uso, montada a partir da configuração. Servidor e cliente chegam ao mesmo resultado.
local BuildConfig = require(script.Parent.Parent.Config.BuildConfig)
local MatchConfig = require(script.Parent.Parent.Config.MatchConfig)
local TrackPath = require(script.Parent.TrackPath)

local track = MatchConfig.Track

local RaceTrack = {}

RaceTrack.Path = TrackPath.new(track.Points, track.CornerRadius, track.CornerStep)
RaceTrack.SurfaceY = BuildConfig.Field.Y + track.Height
RaceTrack.Finish = RaceTrack.Path.length - track.FinishMargin
RaceTrack.RaceLength = RaceTrack.Finish - track.StartLine

-- Onde fica o centro do chão da vaga quando o veículo está nesse lugar da largada.
function RaceTrack.gridSlot(index: number): CFrame
	local column = (index - 1) % track.GridColumns
	local row = (index - 1) // track.GridColumns
	local distance = track.StartLine - track.GridFirstRow - row * track.GridRowSpacing
	local side = (column - (track.GridColumns - 1) / 2) * track.GridColumnSpacing
	return CFrame.new(0, RaceTrack.SurfaceY, 0) * RaceTrack.Path:frameAt(distance) * CFrame.new(side, 0, 0)
end

return RaceTrack
