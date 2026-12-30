--[[
	Versão do jogo e histórico. A versão atual é sempre a última linha.
	Regra: cada atualização soma 1 ao segundo número (0.1, 0.2 ... 0.9, 0.10).
	Cada módulo concluído soma 1 ao primeiro e zera o segundo (1.0, 2.0, 3.0).
]]
export type Entry = { Major: number, Minor: number, Summary: string }

local Version = {}

Version.History = {
	{ Major = 0, Minor = 1, Summary = "Definição do projeto e protótipo de construção" },
	{ Major = 0, Minor = 2, Summary = "Movimento com WASD e setas; câmera no botão direito do mouse" },
	{ Major = 0, Minor = 3, Summary = "Controle de versão com o número no canto da tela" },
	{ Major = 1, Minor = 0, Summary = "Módulo de construção aprovado" },
	{ Major = 1, Minor = 1, Summary = "Duplicar, seleção múltipla, grupos, desfazer e refazer" },
	{ Major = 1, Minor = 2, Summary = "Motores, direção, freio e danos" },
	{ Major = 1, Minor = 3, Summary = "Comandos simples: unir tudo, subir e descer, banco do motorista" },
	{ Major = 1, Minor = 4, Summary = "Combustível, bateria, hélices, propulsores e barcos" },
	{ Major = 1, Minor = 5, Summary = "Catálogo na tecla P, comandos no mouse, uma tecla para unir e motores sem combustível" },
	{ Major = 1, Minor = 6, Summary = "Tela de itens em 3D, 62 peças com forma de objeto e giro com Ctrl + botão direito" },
	{ Major = 1, Minor = 7, Summary = "Aviões, descida sem motor, rodas por tipo de chão, 32 peças novas e hélices sem limite" },
	{ Major = 1, Minor = 8, Summary = "Rampa mais inclinada; aviões removidos por enquanto" },
	{ Major = 1, Minor = 9, Summary = "Carros salvos, catálogo na tecla B e rampa de 60 graus" },
	{ Major = 1, Minor = 10, Summary = "Descida sem motor muito mais inclinada e partidas com corrida" },
	{ Major = 1, Minor = 11, Summary = "Atalho que abre o jogo direto, com dois cliques" },
	{ Major = 1, Minor = 12, Summary = "Modo sem motor: descida com duas tentativas, valendo a melhor distância" },
	{ Major = 1, Minor = 13, Summary = "Explosões, piloto ejetado, replay em câmera lenta e ferro-velho" },
	{ Major = 1, Minor = 14, Summary = "Destruição mais dramática, dinamite, balões e 80 peças novas" },
	{ Major = 1, Minor = 15, Summary = "Corrida no ferro-velho, com circuito sorteado, três voltas, atalho e eventos" },
	{ Major = 1, Minor = 16, Summary = "Ladeira do ferro-velho e eventos no modo sem motor" },
} :: { Entry }

local current = Version.History[#Version.History]
Version.Text = `v{current.Major}.{current.Minor}`

return Version
