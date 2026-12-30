--[[
	Configuração das partidas. A construção de cinco minutos, os 12 jogadores e os 30 segundos parado
	são do documento mestre. O resto é PROVISÓRIO e aguarda aprovação (ver docs/PENDENCIAS.md).
	Distâncias em studs e tempos em segundos.
]]
local MatchConfig = {}

export type ModeId = "Motorized" | "ScrapCart"

MatchConfig.MaxPlayers = 12

MatchConfig.Seconds = {
	Waiting = 20, -- PROVISÓRIO: espera por mais jogadores
	WaitingFull = 5, -- PROVISÓRIO: quando não há mais ninguém para esperar
	Building = 300,
	Countdown = 5, -- PROVISÓRIO
	Results = 25, -- PROVISÓRIO
	Leaving = 3, -- PROVISÓRIO: quanto o veículo fica na pista depois de terminar ou ser eliminado
}

MatchConfig.Elimination = {
	StillSeconds = 30,
	-- PROVISÓRIO: mexer-se menos do que isto conta como parado.
	StillRadius = 4,
	-- PROVISÓRIO: sem avançar MinAdvance na pista durante este tempo, o veículo é eliminado. É o que
	-- impede uma corrida sem fim, já que não há limite de tempo geral.
	NoAdvanceSeconds = 120,
	MinAdvance = 20,
	-- Conferência do movimento: nenhum veículo do jogo chega a esta velocidade.
	MaxSpeed = 800,
}

-- PROVISÓRIO: Sucata por partida. Os valores definitivos são da Fase 9; por enquanto não é guardada.
MatchConfig.Reward = {
	MinDistance = 500, -- quem não andou isto não recebe nada
	Participation = 20,
	Finish = 30,
	ByPlace = { 50, 30, 20 },
}

-- Carrinhos sem motor. As duas tentativas são do documento mestre; o resto é PROVISÓRIO.
MatchConfig.ScrapCart = {
	Attempts = 2,
	FinishDistance = 3600, -- da largada até a chegada, vista de cima; o campo acaba pouco depois de 4000
	-- No plano, um carrinho parado não anda mais. Em vez dos 30 segundos, bastam estes.
	RestSeconds = 5,
	RestHeight = 20, -- até esta altura acima do campo conta como plano
}

-- PROVISÓRIO: a pista do campo, um dos lugares da corrida com motor. A do ferro-velho está em ScrapRaceConfig.
MatchConfig.Track = {
	Height = 1, -- acima do campo
	Width = 190,
	WallHeight = 16,
	CornerRadius = 300,
	CornerStep = 5, -- graus por trecho das curvas
	-- X e Z de cada canto. Surface vale do ponto até o seguinte.
	Points = {
		{ X = -600, Z = 1800, Surface = "Asphalt" },
		{ X = -600, Z = 200, Surface = "Ground" },
		{ X = -1000, Z = -600, Surface = "Asphalt" },
		{ X = -1000, Z = -1800, Surface = "Sand" },
		{ X = -1700, Z = -2600, Surface = "Asphalt" },
		{ X = -2400, Z = -2000, Surface = "Ground" },
		{ X = -2200, Z = -800, Surface = "Asphalt" },
		{ X = -2800, Z = 200, Surface = "Grass" },
		{ X = -2600, Z = 1500, Surface = "Asphalt" },
	},
	StartLine = 200, -- distância do começo da pista
	FinishMargin = 350, -- o que sobra de pista depois da chegada
	-- Largada: quatro por fila. Cada espaço comporta um veículo do tamanho da vaga.
	GridColumns = 4,
	GridColumnSpacing = 43,
	GridRowSpacing = 44,
	GridFirstRow = 26, -- atrás da linha
	SpawnClearance = 0.5,
	-- Muretas no caminho: distância na pista, e deslocamento para a direita.
	Barriers = {
		{ At = 900, Side = -50 },
		{ At = 1250, Side = 45 },
		{ At = 2900, Side = 0 },
		{ At = 3300, Side = -60 },
		{ At = 3300, Side = 60 },
		{ At = 5600, Side = 40 },
		{ At = 5900, Side = -40 },
		{ At = 7700, Side = 0 },
	},
	BarrierSize = Vector3.new(34, 8, 4),
	-- Onde um evento pode acontecer: em retas, longe das muretas e dos barris.
	EventZones = { 3750, 5150, 6450 },
	-- Barris que explodem, em trios: sempre sobra um lado livre, também ao lado das muretas.
	Barrels = {
		{ At = 1250, Side = 5 },
		{ At = 2200, Side = -45 },
		{ At = 2900, Side = -50 },
		{ At = 4300, Side = 40 },
		{ At = 5900, Side = -5 },
		{ At = 6900, Side = -40 },
		{ At = 7700, Side = -55 },
	},
}

return MatchConfig
