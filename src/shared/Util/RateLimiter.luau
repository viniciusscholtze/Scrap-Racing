-- Limita a frequência de uma ação ("balde de fichas"): cada ação gasta uma ficha e as fichas voltam com o tempo.
local RateLimiter = {}
RateLimiter.__index = RateLimiter

type Data = { rate: number, burst: number, tokens: number, last: number }
export type RateLimiter = typeof(setmetatable({} :: Data, RateLimiter))

function RateLimiter.new(rate: number, burst: number, now: number): RateLimiter
	return setmetatable({ rate = rate, burst = burst, tokens = burst, last = now }, RateLimiter)
end

function RateLimiter.allow(self: RateLimiter, now: number): boolean
	self.tokens = math.min(self.burst, self.tokens + (now - self.last) * self.rate)
	self.last = now
	if self.tokens < 1 then
		return false
	end
	self.tokens -= 1
	return true
end

return RateLimiter
