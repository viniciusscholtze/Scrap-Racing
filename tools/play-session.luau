-- Roda dentro do Studio, por tools/jogar.ps1: entra direto no jogo, sem precisar do F5.
local StudioTestService = game:GetService("StudioTestService")

-- Enquanto o Studio ainda abre o arquivo, a sessão volta sem ter começado, às vezes só
-- depois de alguns segundos; aí pede de novo. Uma que durou mais que isso foi jogada, e
-- quem jogou apertou Parar: o script termina e o Studio fecha.
local PLAYED_SECONDS = 15

for _ = 1, 80 do
	task.wait(1)
	local startedAt = os.clock()
	pcall(function()
		return StudioTestService:ExecutePlayModeAsync("Jogar")
	end)
	if os.clock() - startedAt > PLAYED_SECONDS then
		break
	end
end
