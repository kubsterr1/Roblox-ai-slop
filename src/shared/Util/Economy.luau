--!strict
-- Ceny i progi wspólne dla serwera i klienta (żeby UI pokazywało to samo, co liczy serwer).

local Config = require(script.Parent.Parent.Config)

local Economy = {}

-- Cena stojaka numer n (n > Config.Stands.Start).
function Economy.standPrice(n: number): number
	local S = Config.Stands
	local k = n - S.Start - 1
	local raw = S.PriceBase * S.PriceGrowth ^ k
	-- ładne zaokrąglenie: 2 cyfry znaczące
	local mag = 10 ^ math.max(0, math.floor(math.log10(raw)) - 1)
	return math.floor(raw / mag + 0.5) * mag
end

-- Ile powtórzeń treningu potrzeba, żeby z poziomu siły `level` wejść na następny.
function Economy.trainXPNeeded(level: number): number
	local T = Config.Training
	return math.floor(T.XPBase * level ^ T.XPExponent)
end

return Economy
