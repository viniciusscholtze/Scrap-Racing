-- Roda dentro do Studio, por tools/studio-test.ps1: joga o arquivo de teste e espera o resultado.
local StudioTestService = game:GetService("StudioTestService")

-- Enquanto o Studio ainda abre o arquivo, a sessão volta na hora e sem resultado.
local ok, result
for _ = 1, 80 do
	task.wait(1)
	ok, result = pcall(function()
		return StudioTestService:ExecutePlayModeAsync("ScrapRacing")
	end)
	if result ~= nil then
		break
	end
end
print(`[RESULTADO] {ok}\n{result}`)
