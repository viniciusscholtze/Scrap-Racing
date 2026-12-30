-- Gerador de números com seed, igual no servidor, no aparelho do jogador e nos testes fora do Roblox.
local Dice = {}
Dice.__index = Dice

type Data = { state: number }
export type Dice = typeof(setmetatable({} :: Data, Dice))

local MODULUS = 2147483647

function Dice.new(seed: number): Dice
	local self = setmetatable({ state = seed % (MODULUS - 1) + 1 }, Dice)
	for _ = 1, 5 do
		self:number(0, 1)
	end
	return self
end

function Dice.number(self: Dice, min: number, max: number): number
	self.state = self.state * 48271 % MODULUS
	return min + (max - min) * self.state / MODULUS
end

-- De 1 a count.
function Dice.pick(self: Dice, count: number): number
	return math.min(count, 1 + math.floor(self:number(0, 1) * count))
end

function Dice.shuffle(self: Dice, list: { any })
	for index = #list, 2, -1 do
		local other = self:pick(index)
		list[index], list[other] = list[other], list[index]
	end
end

return Dice
