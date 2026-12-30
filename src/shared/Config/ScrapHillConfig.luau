--[[
	Configuração da descida do ferro-velho, para carrinhos sem motor. PROVISÓRIO: tudo aguarda aprovação (ver
	docs/PENDENCIAS.md). A inclinação é a mesma do morro (BuildConfig.TestHill). Distâncias em studs.
]]
local ScrapHillConfig = {}

-- A borda de cima. Os carrinhos descem no sentido +X.
ScrapHillConfig.Top = { X = -3500, Z = 3000 }
ScrapHillConfig.Width = 820
ScrapHillConfig.WallHeight = 26
ScrapHillConfig.WallFrom = 900 -- distância da largada, bem depois do fim da curva

-- Fileiras de obstáculos, já no plano. A largura é dividida em Cells faixas, e cada faixa tem PerCell
-- obstáculos na descida inteira: largar no meio ou na ponta dá no mesmo. Nunca há dois lado a lado.
ScrapHillConfig.Rows = { First = 1000, Spacing = 380, Jitter = 30, Count = 7, Cells = 12, PerCell = 2 }

ScrapHillConfig.Hammer = { Reach = 22, Speed = 2 }

-- Os eventos daqui: a corrida é curta, e o lugar fica mais adiante, onde os carrinhos ainda vão passar.
ScrapHillConfig.EventZones = { 2300, 2700 }
ScrapHillConfig.EventFirstSeconds = 9
ScrapHillConfig.EventLastSeconds = 12

return ScrapHillConfig
