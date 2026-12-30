-- Só no arquivo de teste: recebe o resumo do cliente e encerra a sessão do Studio.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StudioTestService = game:GetService("StudioTestService")

local UnitTests = require(script.Parent.Tests.UnitTests)

local finish = Instance.new("RemoteEvent")
finish.Name = "FinishTest"
finish.Parent = ReplicatedStorage

-- Os testes escolhem o lugar da corrida e o evento. MatchService só lê isto dentro do Studio.
local setup = Instance.new("RemoteFunction")
setup.Name = "TestSetup"
setup.OnServerInvoke = function(_, values)
	for _, name in { "Course", "Seed", "Event" } do
		(ReplicatedStorage:WaitForChild("Match") :: any):SetAttribute(`Test{name}`, values[name])
	end
end
setup.Parent = ReplicatedStorage

local unitPassed, unitFailed = UnitTests.run()

-- O armazenamento de verdade só existe em jogo publicado: aqui, um falso que pode falhar.
local SaveProfile = require(script.Parent.Save.SaveProfile)
local SavedCars = require(script.Parent.Save.SavedCars)
local function fakeStore(failures: number): any
	local store = { Value = nil :: any, Writes = 0, Failures = failures }
	local function answer()
		task.wait(0.05)
		if store.Failures > 0 then
			store.Failures -= 1
			error("falha simulada")
		end
	end
	function store.GetAsync(_: any)
		answer()
		return store.Value
	end
	function store.UpdateAsync(_: any, _: string, change: any)
		answer()
		store.Value = change(store.Value)
		store.Writes += 1
	end
	return store
end
local ok, message = pcall(function()
	local project: any = { Pieces = { { Catalog = "Crate", At = { 0, 2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 } } }, Links = {} }
	local store = fakeStore(1)
	local profile = SaveProfile.open(store, 1, 3, 0.05)
	assert(profile:isKept(), "não tentou ler de novo")
	SavedCars.add(profile.cars, project, 5)
	profile:save()
	assert(store.Writes == 1 and #store.Value.Cars == 1, "não gravou")
	assert(#SaveProfile.open(store, 1, 3, 0.05).cars.Cars == 1, "não leu o que gravou")
	store.Failures = 3
	profile:save()
	assert(not profile:isKept(), "falha de gravação sem aviso")
	profile:save()
	assert(profile:isKept(), "não se recuperou")
	-- Leitura que falha, ou dados de um formato desconhecido: nunca gravar por cima.
	local writes = store.Writes
	store.Failures = 3
	local blind = SaveProfile.open(store, 1, 3, 0.05)
	SavedCars.add(blind.cars, project, 5)
	blind:save()
	store.Value = { Version = 99 }
	local unknown = SaveProfile.open(store, 1, 3, 0.05)
	unknown:save()
	assert(store.Writes == writes and not blind:isKept() and not unknown:isKept(), "gravou por cima")
	-- Mudanças seguidas não se perdem.
	local busy = fakeStore(0)
	local fast = SaveProfile.open(busy, 2, 1, 0)
	for _ = 1, 4 do
		SavedCars.add(fast.cars, project, 5)
		task.spawn(fast.save, fast)
	end
	fast:flush()
	assert(#busy.Value.Cars == 4 and busy.Writes <= 2, `{#busy.Value.Cars} carros em {busy.Writes} gravações`)
end)
print(`[TESTE] armazenamento: {if ok then "ok" else message}`)
unitPassed += if ok then 1 else 0
unitFailed += if ok then 0 else 1
local ended = false
local function endWith(passed: number, failed: number, report: string)
	if ended then
		return
	end
	ended = true
	StudioTestService:EndTest(`{report}\n[TESTE] fim: {passed + unitPassed} passaram, {failed + unitFailed} falharam`)
end

finish.OnServerEvent:Connect(function(_, passed, failed, report)
	endWith(passed, failed, report)
end)
task.delay(1550, endWith, 0, 1, "[FALHOU] o cliente não terminou em 1550 s")
