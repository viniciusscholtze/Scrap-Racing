--[[
	Configuração da corrida no ferro-velho e dos eventos das corridas. PROVISÓRIO: tudo aguarda aprovação
	(ver docs/PENDENCIAS.md). Distâncias em studs e tempos em segundos. Side é o deslocamento para a direita.
]]
local ScrapRaceConfig = {}

ScrapRaceConfig.Laps = 3
ScrapRaceConfig.Center = { X = 2560, Z = 0 }
ScrapRaceConfig.Height = 1 -- acima do campo
ScrapRaceConfig.Width = 190
ScrapRaceConfig.WallHeight = 24
ScrapRaceConfig.CornerRadius = 240
ScrapRaceConfig.CornerStep = 5

-- O circuito parte da reta de StartX, no sentido -Z. Cada canto muda de lugar até Jitter studs a cada partida.
ScrapRaceConfig.StartX = -700
ScrapRaceConfig.StartZ = 420
ScrapRaceConfig.Corners = {
	{ X = -700, Z = -750, Jitter = 0, Surface = "Ground" },
	{ X = -250, Z = -1150, Jitter = 70, Surface = "Asphalt" },
	{ X = 350, Z = -1050, Jitter = 70, Surface = "Ground" },
	{ X = 750, Z = -550, Jitter = 50, Surface = "Sand" },
	{ X = 270, Z = 0, Jitter = 60, Surface = "Sand" },
	{ X = 750, Z = 550, Jitter = 50, Surface = "Asphalt" },
	{ X = 350, Z = 1100, Jitter = 70, Surface = "Ground" },
	{ X = -250, Z = 1150, Jitter = 70, Surface = "Asphalt" },
	{ X = -700, Z = 750, Jitter = 0, Surface = "Asphalt" },
}
-- O atalho liga estes dois cantos em linha reta, por fora da reentrância entre eles. É estreito e tem uma prensa.
ScrapRaceConfig.Shortcut = { FromCorner = 4, ToCorner = 6, HalfWidth = 30 }

ScrapRaceConfig.StartLine = 180 -- distância do começo do caminho
ScrapRaceConfig.EndMargin = 200
ScrapRaceConfig.SpawnClearance = 0.5

-- Obstáculos: um a cada SlotSpacing, mais ou menos, longe da largada e das bocas do atalho.
ScrapRaceConfig.Slots = { First = 420, Last = 330, Spacing = 300, Jitter = 25, JunctionClear = 170 }
-- Em todo obstáculo sobra uma passagem com pelo menos esta largura. O maior veículo tem 40.
ScrapRaceConfig.FreeLane = 46

ScrapRaceConfig.Hammer = { Reach = 38, Speed = 2 }
ScrapRaceConfig.Press = { Size = Vector3.new(80, 10, 50), Height = 40, OpenSeconds = 3.2, ClosedSeconds = 0.7, Power = 200 }
ScrapRaceConfig.ShortcutPress = { Size = Vector3.new(56, 10, 44), Height = 40, OpenSeconds = 2.6, ClosedSeconds = 0.7, Power = 200 }
ScrapRaceConfig.Kicker = { Width = 36, Length = 40, Angle = 20 }
ScrapRaceConfig.Boost = { Width = 24, Length = 80 }

-- Eventos: cada corrida tem um principal e, de vez em quando, um raro.
ScrapRaceConfig.Events = {
	FirstSeconds = 35, -- o principal começa entre este tempo e o próximo, contados da largada
	LastSeconds = 70,
	WarningSeconds = 7,
	ZoneLength = 150,
	RareChance = 0.15,
	RareAfter = 25, -- depois do principal
	Fall = { Bales = 10, Size = 14, Height = 110, Power = 160 },
	Blast = { Count = 7, Every = 0.4, Blast = { Radius = 26, Power = 150, Fuse = 0 } },
	Tower = { Height = 98, Side = 12, Power = 220 },
	Ducks = { Seconds = 20, Every = 0.3, Life = 8, MaxAlive = 140, Height = 60 },
}

return ScrapRaceConfig
