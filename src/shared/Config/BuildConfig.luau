--[[
	Configuração central da construção.
	ATENÇÃO: todo valor marcado com PROVISÓRIO existe só para o protótipo funcionar e
	aguarda aprovação (ver docs/PENDENCIAS.md). Ajuste aqui, nunca dentro dos sistemas.
]]
local BuildConfig = {}

-- PROVISÓRIO: limites por veículo (seção 32 do documento mestre).
BuildConfig.Limits = {
	MaxPieces = 60,
	MaxMass = 3000,
	MaxConnections = 120,
	MaxMotors = 4,
	MaxLights = 8,
	MaxExplosives = 6, -- cilindros, barris de combustível e fogos; motores não contam
}

-- PROVISÓRIO: quantas ações dá para desfazer.
BuildConfig.HistorySize = 50

-- Quantos carros cada jogador pode salvar (seção 7.1 do documento mestre).
BuildConfig.MaxSavedCars = 5

-- Uma vaga por jogador da partida (máximo de 12, seção 3).
BuildConfig.PlotCount = 12
-- PROVISÓRIO: área útil de cada vaga, em studs.
BuildConfig.PlotSize = Vector3.new(40, 30, 40)
BuildConfig.PlotSpacing = 50

-- Posicionamento.
BuildConfig.GridStep = 0.5
BuildConfig.LiftStep = 0.25
BuildConfig.RotationSteps = { 90, 45, 15, 5, 1 }
BuildConfig.PointerDistance = 300
-- PROVISÓRIO: girar a peça arrastando com o botão direito. Com o encaixe ligado, ela para de Step em
-- Step graus e, a menos de Magnet graus de ficar reta, fica reta.
BuildConfig.DragTurn = { DegreesPerPixel = 0.5, Step = 15, Magnet = 20 }

-- Distância máxima entre duas peças para que possam ser conectadas, em studs.
BuildConfig.ConnectionTolerance = 0.15
-- PROVISÓRIO: até que distância o botão UNIR TUDO puxa uma peça solta para o veículo.
BuildConfig.UnifyReach = 2
-- PROVISÓRIO: quanto as rodas ficam abaixo da carroceria, para ela não arrastar no chão.
BuildConfig.GroundClearance = 1
-- Folga aceita na borda da vaga, para erros de arredondamento.
BuildConfig.BoundsTolerance = 0.05

-- PROVISÓRIO: rampa de teste. Começa no nível da oficina e desce, no sentido -Z. No fim, vai
-- ficando plana aos poucos: um canto seco danificaria qualquer veículo. Os trechos da curva crescem
-- do primeiro ao último, porque quanto mais rápido o veículo, mais suave ela precisa ser.
BuildConfig.TestRamp = {
	StartZ = -60,
	Angle = 60, -- graus
	Length = 34, -- da parte reta, medida sobre a rampa
	CurveSteps = 120,
	CurveFirstLength = 0.3,
	CurveLastLength = 1.6,
	FlatLength = 1700, -- com a descida, não pode passar de 2048, o maior tamanho de uma Part
	WallHeight = 24,
	-- Distância do topo da rampa até o centro do veículo na largada.
	SpawnDistance = 24,
	SpawnClearance = 0.5,
	-- Muretas para bater de propósito, entre as pistas das vagas, a esta distância do fim da descida.
	BarrierDistance = 700,
	BarrierSize = Vector3.new(14, 8, 4),
}

-- PROVISÓRIO: lago de teste, atrás das vagas. A largada é no fundo, e o veículo anda no sentido -Z,
-- em direção à praia.
BuildConfig.TestLake = {
	NearZ = 160,
	BeachLength = 40,
	SlopeRun = 90,
	Length = 700,
	WaterY = -4,
	Depth = 14,
	BeachHeight = 3, -- acima da água
	WallHeight = 14, -- acima da água
	StartMargin = 60,
	-- Quanto o ponto mais baixo do veículo começa dentro da água.
	StartDepth = 1,
}

-- PROVISÓRIO: mapa da descida, ao lado da oficina, para carrinhos sem motor. Nele, motores, hélices e
-- propulsores não funcionam. Começa no alto de um morro, muito inclinada, fica plana aos poucos e
-- termina no campo, sem muro no fim.
BuildConfig.TestHill = {
	OffsetX = 960, -- do centro da oficina ao centro do mapa
	-- Espaço livre dos dois lados. Um carrinho torto desvia bastante, e não pode bater na rampa vizinha.
	Margin = 150,
	StartZ = -60,
	TopY = 170, -- altura da largada; a oficina fica em 0 e o campo, em Field.Y
	Angle = 60, -- graus
	-- A curva do fim: quanto maior o raio, mais suave. Cresce porque a velocidade também cresce.
	CurveSteps = 60,
	CurveFirstRadius = 300,
	CurveLastRadius = 600,
	PlatformDepth = 60,
	SpawnDistance = 16,
	SpawnClearance = 0.3,
	LineEvery = 100, -- faixas no chão, para ver a distância
	Lines = 40,
}

-- Campo em volta de tudo. A rampa precisa terminar acima dele.
BuildConfig.Field = { Y = -80, PlateSize = 2048, Plates = 4 }

return BuildConfig
