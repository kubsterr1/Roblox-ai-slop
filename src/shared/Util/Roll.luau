--!strict
-- Losowanie ważone. Szczęście (luck >= 1) przesuwa szanse w stronę rzadszych wyników.

local Roll = {}

-- weights: { [klucz] = waga }, order: kolejność kluczy od najczęstszego do najrzadszego.
function Roll.weighted(weights: { [string]: number }, order: { string }, rng: Random?, luck: number?): string
	local r = rng or Random.new()
	local l = math.max(luck or 1, 1)
	local adjusted: { [string]: number } = {}
	local total = 0
	local rank = 0
	for _, key in order do
		local w = weights[key]
		if w and w > 0 then
			-- każdy kolejny (rzadszy) wynik dostaje mnożnik luck^rank
			adjusted[key] = w * (l ^ rank)
			total += adjusted[key]
			rank += 1
		end
	end
	local pick = r:NextNumber() * total
	local last = order[1]
	for _, key in order do
		local w = adjusted[key]
		if w then
			last = key
			if pick < w then
				return key
			end
			pick -= w
		end
	end
	return last
end

-- Szanse w procentach po uwzględnieniu szczęścia (do pokazania graczowi).
function Roll.percentages(weights: { [string]: number }, order: { string }, luck: number?): { [string]: number }
	local l = math.max(luck or 1, 1)
	local adjusted: { [string]: number } = {}
	local total = 0
	local rank = 0
	for _, key in order do
		local w = weights[key]
		if w and w > 0 then
			adjusted[key] = w * (l ^ rank)
			total += adjusted[key]
			rank += 1
		end
	end
	local result: { [string]: number } = {}
	for key, w in adjusted do
		result[key] = w / total * 100
	end
	return result
end

return Roll
