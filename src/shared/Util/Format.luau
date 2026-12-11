--!strict
-- Skracanie liczb: 1.2K, 3.4M, 5.6B, 7.8T.

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

function Format.short(n: number): string
	local neg = n < 0
	n = math.abs(n)
	local i = 1
	while n >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	local text
	if i == 1 then
		-- małe liczby z ułamkiem (np. 0.75/s) pokazuj z jednym miejscem po przecinku
		if n < 100 and n ~= math.floor(n) then
			text = string.format("%.1f", math.floor(n * 10) / 10)
		else
			text = tostring(math.floor(n))
		end
	elseif n >= 100 then
		text = string.format("%d%s", math.floor(n), SUFFIXES[i])
	else
		text = string.format("%.1f%s", math.floor(n * 10) / 10, SUFFIXES[i])
	end
	return if neg then "-" .. text else text
end

function Format.time(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local m = s // 60
	local h = m // 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m % 60, s % 60)
	end
	return string.format("%d:%02d", m, s % 60)
end

return Format
