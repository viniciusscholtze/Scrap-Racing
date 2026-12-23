--[[
	Os dados salvos de um jogador enquanto ele está no servidor: lê uma vez e grava a cada mudança.
	Se a leitura falhar, nada é gravado, para nunca apagar o que o jogador já tinha.
	Os dados só valem durante a sessão enquanto isKept for falso.
]]
local SavedCars = require(script.Parent.SavedCars)

-- O DataStore do Roblox, ou um falso nos testes.
export type Source = {
	GetAsync: (any, key: string) -> any,
	UpdateAsync: (any, key: string, change: (any) -> (any, { number }?)) -> any,
}
type Data = {
	cars: SavedCars.Data,
	source: Source?,
	userId: number,
	attempts: number,
	wait: number,
	isDirty: boolean,
	isWriting: boolean,
	didFail: boolean,
}

local SaveProfile = {}
SaveProfile.__index = SaveProfile
export type SaveProfile = typeof(setmetatable({} :: Data, SaveProfile))

local function keyOf(userId: number): string
	return `player_{userId}`
end

local function retry(attempts: number, seconds: number, what: string, action: () -> any): (boolean, any)
	local ok, result
	for attempt = 1, attempts do
		ok, result = pcall(action)
		if ok then
			return true, result
		end
		if attempt < attempts then
			task.wait(seconds * attempt)
		end
	end
	warn(`[SaveProfile] {what}: {result}`)
	return false, nil
end

-- Demora: espera o armazenamento responder. Sem source, os dados só valem durante a sessão.
function SaveProfile.open(source: Source?, userId: number, attempts: number, wait: number): SaveProfile
	local cars: SavedCars.Data? = nil
	if source then
		local ok, raw = retry(attempts, wait, `leitura de {userId}`, function()
			return source:GetAsync(keyOf(userId))
		end)
		cars = if ok then SavedCars.parse(raw) else nil
		if ok and not cars then
			warn(`[SaveProfile] dados de {userId} em formato desconhecido; não serão alterados`)
		end
	end
	return setmetatable({
		cars = cars or SavedCars.new(),
		source = if cars then source else nil,
		userId = userId,
		attempts = attempts,
		wait = wait,
		isDirty = false,
		isWriting = false,
		didFail = false,
	} :: Data, SaveProfile)
end

function SaveProfile.isKept(self: SaveProfile): boolean
	return self.source ~= nil and not self.didFail
end

-- Grava o estado atual e espera terminar. Mudanças feitas durante a gravação entram na seguinte.
function SaveProfile.save(self: SaveProfile)
	local source = self.source
	if not source then
		return
	end
	self.isDirty = true
	if self.isWriting then
		self:flush()
		return
	end
	self.isWriting = true
	while self.isDirty do
		self.isDirty = false
		local ok = retry(self.attempts, self.wait, `gravação de {self.userId}`, function()
			return source:UpdateAsync(keyOf(self.userId), function()
				return self.cars, { self.userId }
			end)
		end)
		self.didFail = not ok
	end
	self.isWriting = false
end

function SaveProfile.flush(self: SaveProfile)
	while self.isWriting do
		task.wait()
	end
end

return SaveProfile
