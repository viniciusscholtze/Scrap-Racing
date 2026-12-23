--[[
	Configuração de direção e danos. PROVISÓRIO: todos os valores aguardam aprovação
	(ver docs/PENDENCIAS.md). A força de cada motor e a resistência de cada peça ficam no catálogo.
	Velocidades em studs por segundo; 1 stud/s é cerca de 1 km/h.
]]
local VehicleConfig = {}

VehicleConfig.Drive = {
	SteerAngle = 14, -- graus, no máximo do volante
	SteerPerSecond = 2.5, -- 1 = do centro ao máximo em um segundo
	ThrottlePerSecond = 4,
	-- O freio aperta aos poucos enquanto a tecla está pressionada: um toque freia de leve.
	BrakePerSecond = 2,
	BrakeDeceleration = 100,
	ReverseSpeed = 0.35, -- fração da velocidade máxima
	-- Abaixo desta velocidade, S deixa de frear e passa a dar ré.
	ReverseBelow = 3,
}

VehicleConfig.Water = {
	-- Quanto a água segura o veículo em cada direção; maior segura mais.
	ForwardDrag = 0.6,
	SideDrag = 1.3,
	VerticalDrag = 8,
}

-- Na descida sem motor, o ar segura o carrinho: quanto da velocidade ele perde por segundo. Sem isto,
-- um carrinho no plano quase não perde velocidade e só pararia fora do mapa.
VehicleConfig.HillDrag = 0.1

VehicleConfig.Thrust = {
	SteerAngle = 14, -- graus que a hélice vira, no máximo do volante
	ReverseForce = 0.5, -- fração da força ao dar ré ou frear
	-- Abaixo desta velocidade, frear com a hélice perde força aos poucos, para não virar ré.
	SoftBrakeSpeed = 8,
}

-- Aderência de cada tipo de roda em cada chão. Hard: asfalto, concreto, metal e madeira.
VehicleConfig.WheelGrip = {
	Street = { Hard = 1, Dirt = 0.85, Sand = 0.6 },
	OffRoad = { Hard = 0.9, Dirt = 1.15, Sand = 1 },
	Narrow = { Hard = 0.85, Dirt = 0.7, Sand = 0.4 },
} :: { [string]: { [string]: number } }

VehicleConfig.Damage = {
	-- Mudança brusca de velocidade que não causa dano nenhum.
	SafeImpact = 30,
	DamagePerSpeed = 0.7,
	-- Até que distância do ponto da batida as peças sofrem dano, em studs.
	Reach = 4,
	-- Com esta fração de vida ou menos, a peça se solta. Em zero, ela some.
	DetachHealth = 0.4,
	-- Tempo em que a mudança de velocidade é medida.
	Window = 0.1,
	-- Aderência que resta a uma roda quase destruída.
	MinGrip = 0.4,
}

return VehicleConfig
