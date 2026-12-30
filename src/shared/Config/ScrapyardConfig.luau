--[[
	Configuração do ferro-velho, o lugar de testar destruindo. PROVISÓRIO: tudo aguarda aprovação (ver
	docs/PENDENCIAS.md). At é a distância da largada, em studs, no sentido em que os carros andam; X é o
	deslocamento para a direita. As vagas largam lado a lado, a cada 50 studs.
]]
local ScrapyardConfig = {}

ScrapyardConfig.Center = { X = 1000, StartZ = 2000 }
ScrapyardConfig.Height = 1 -- acima do campo
ScrapyardConfig.Width = 660
ScrapyardConfig.Length = 1150
ScrapyardConfig.WallHeight = 40
ScrapyardConfig.SpawnAt = 40
ScrapyardConfig.SpawnClearance = 0.5

-- Faixas de impulso, entre uma vaga e outra.
ScrapyardConfig.Boosts = { At = 130, Length = 90, Width = 18, Spacing = 50, Count = 11 }

-- Pilhas de caixas, na frente de uma vaga sim, outra não. As outras têm uma rampa de salto.
ScrapyardConfig.Piles = { At = 320, Spacing = 100, Count = 6, FirstX = -275, Rows = 4 }
ScrapyardConfig.Kickers = { At = 330, Spacing = 100, Count = 6, FirstX = -225, Width = 34, Length = 44, Angle = 24 }

-- Barris de combustível, espalhados onde caem os saltos. Vão de muro a muro: não sobra corredor nas beiradas.
ScrapyardConfig.Barrels = { At = 480, Rows = 4, RowSpacing = 34, Columns = 10, ColumnSpacing = 68 }

-- Martelos que giram rente ao chão.
ScrapyardConfig.Hammers = { At = 710, Spacing = 160, Count = 4, Reach = 62, Speed = 2.4 }

-- Prensas: descem de tempos em tempos e destroem o que estiver embaixo.
ScrapyardConfig.Presses = {
	At = 890,
	Spacing = 200,
	Count = 3,
	Size = Vector3.new(90, 10, 60),
	Height = 46,
	OpenSeconds = 3.5,
	ClosedSeconds = 0.8,
	Power = 220,
}

-- O muro do fim, com barris encostados nele.
ScrapyardConfig.WallBarrels = { FromEnd = 14, Spacing = 50, Count = 12 }

ScrapyardConfig.Props = {
	-- Um barril estoura com uma pancada acima desta velocidade.
	TouchSpeed = 18,
	RespawnSeconds = 12,
	-- Uma pilha desmontada volta depois deste tempo, se não houver veículo por perto.
	RebuildSeconds = 20,
	ClearDistance = 45,
}

return ScrapyardConfig
