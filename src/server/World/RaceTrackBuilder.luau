--[[
	Monta por código a pista provisória das corridas, no campo ao lado da oficina: chão, muros,
	largada, chegada e muretas. Os mapas definitivos são da Fase 7.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)
local RaceTrack = require(ReplicatedStorage.Shared.Race.RaceTrack)
local WorldParts = require(script.Parent.WorldParts)

local RaceTrackBuilder = {}

local WALL = 4
local LINE_EVERY = 250
local CHECKER = 10
local WHITE, BLACK = Color3.fromRGB(240, 240, 240), Color3.fromRGB(25, 25, 25)
local START, FINISH = Color3.fromRGB(90, 220, 110), Color3.fromRGB(255, 170, 40)
local COLORS: { [string]: Color3 } = {
	Asphalt = Color3.fromRGB(72, 75, 80),
	Ground = Color3.fromRGB(120, 88, 60),
	Sand = Color3.fromRGB(214, 192, 138),
	Grass = Color3.fromRGB(104, 150, 78),
}

local function at(distance: number): CFrame
	return CFrame.new(0, RaceTrack.SurfaceY, 0) * RaceTrack.Path:frameAt(distance)
end

-- Pórtico sobre a pista: dois postes e uma viga colorida.
local function buildArch(name: string, distance: number, color: Color3, parent: Instance)
	local track = MatchConfig.Track
	local frame = at(distance)
	local height = 34
	for _, side in { -1, 1 } do
		local offset = CFrame.new(side * (track.Width / 2 + WALL / 2), height / 2, 0)
		WorldParts.block(name, Vector3.new(WALL + 2, height, 6), frame * offset, color, Enum.Material.Metal, parent)
	end
	local beam = CFrame.new(0, height, 0)
	WorldParts.block(name, Vector3.new(track.Width + WALL * 2, 6, 6), frame * beam, color, Enum.Material.Neon, parent)
end

local function buildSection(index: number, parent: Instance)
	local track = MatchConfig.Track
	local section = RaceTrack.Path.sections[index]
	local middle = at(section.Start + section.Length / 2)
	-- Nas curvas, cada trecho avança um pouco sobre o vizinho para não sobrar buraco do lado de fora.
	local overlap = math.tan(math.rad(track.CornerStep)) * (track.Width / 2 + WALL)
	local length = section.Length + overlap
	-- Um pouco de diferença na altura evita que dois trechos sobrepostos fiquem piscando.
	local lower = CFrame.new(0, -1 - (index % 2) * 0.02, 0)
	WorldParts.block(
		"Track",
		Vector3.new(track.Width, 2, length),
		middle * lower,
		COLORS[section.Surface],
		(Enum.Material :: any)[section.Surface],
		parent
	)
	for _, side in { -1, 1 } do
		WorldParts.block(
			"TrackWall",
			Vector3.new(WALL, track.WallHeight + 2, length),
			middle * CFrame.new(side * (track.Width / 2 + WALL / 2), track.WallHeight / 2 - 1, 0),
			if index % 2 == 0 then Color3.fromRGB(200, 60, 50) else Color3.fromRGB(225, 225, 220),
			Enum.Material.Metal,
			parent
		)
	end
end

function RaceTrackBuilder.build()
	local track = MatchConfig.Track
	local folder = Instance.new("Folder")
	folder.Name = "RaceTrack"
	for index in RaceTrack.Path.sections do
		buildSection(index, folder)
	end
	-- Fecha as duas pontas.
	for _, distance in { 0, RaceTrack.Path.length } do
		WorldParts.block(
			"TrackWall",
			Vector3.new(track.Width + WALL * 2, track.WallHeight, WALL),
			at(distance) * CFrame.new(0, track.WallHeight / 2, 0),
			WHITE,
			Enum.Material.Metal,
			folder
		)
	end
	for distance = track.StartLine + LINE_EVERY, RaceTrack.Finish - LINE_EVERY, LINE_EVERY do
		WorldParts.paint("Line", Vector3.new(track.Width, 0.1, 1.5), at(distance), WHITE, folder)
	end
	WorldParts.paint("StartLine", Vector3.new(track.Width, 0.12, 3), at(track.StartLine), START, folder)
	buildArch("StartArch", track.StartLine, START, folder)
	buildArch("FinishArch", RaceTrack.Finish, FINISH, folder)
	local columns = track.Width // CHECKER
	for column = 1, columns do
		for row = 0, 1 do
			WorldParts.paint(
				"FinishLine",
				Vector3.new(CHECKER, 0.12, CHECKER),
				at(RaceTrack.Finish) * CFrame.new((column - (columns + 1) / 2) * CHECKER, 0, -(row + 0.5) * CHECKER),
				if (column + row) % 2 == 0 then WHITE else BLACK,
				folder
			)
		end
	end
	for _, barrier in track.Barriers do
		WorldParts.block(
			"TrackBarrier",
			track.BarrierSize,
			at(barrier.At) * CFrame.new(barrier.Side, track.BarrierSize.Y / 2, 0),
			Color3.fromRGB(230, 190, 60),
			Enum.Material.Concrete,
			folder
		)
	end
	folder.Parent = workspace
end

return RaceTrackBuilder
