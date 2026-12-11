--!strict
-- Prosty limiter: maks. N wywołań na sekundę na gracza (ochrona przed spamem remote'ów).

local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type RateLimiter = typeof(setmetatable(
	{} :: { perSecond: number, buckets: { [Player]: { tokens: number, last: number } } },
	RateLimiter
))

function RateLimiter.new(perSecond: number): RateLimiter
	return setmetatable({ perSecond = perSecond, buckets = {} }, RateLimiter)
end

-- true = wolno, false = za często
function RateLimiter.check(self: RateLimiter, player: Player): boolean
	local now = os.clock()
	local b = self.buckets[player]
	if not b then
		b = { tokens = self.perSecond, last = now }
		self.buckets[player] = b
	end
	b.tokens = math.min(self.perSecond, b.tokens + (now - b.last) * self.perSecond)
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function RateLimiter.remove(self: RateLimiter, player: Player)
	self.buckets[player] = nil
end

return RateLimiter
