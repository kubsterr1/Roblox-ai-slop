--!strict
-- Długi postęp liczony tak samo u serwera i klienta: rebirth, dzienna skrzynka, gwiazdozbiory.

local Config = require(script.Parent.Parent.Config)
local Creatures = require(script.Parent.Parent.Data.Creatures)

local Progression = {}

-- Cena rebirthu numer n+1 (n = ile rebirthów gracz już ma).
function Progression.rebirthPrice(rebirths: number): number
	local R = Config.Rebirth
	return R.PriceBase * R.PriceGrowth ^ rebirths
end

-- Kolor wiązki za rebirth (nil = kolor rękawicy).
function Progression.rebirthBeamColor(rebirths: number): Color3?
	if rebirths <= 0 then
		return nil
	end
	local list = Config.Rebirth.BeamColors
	return list[(rebirths - 1) % #list + 1]
end

-- Numer dnia (UTC) dla czasu unix.
function Progression.dayNumber(t: number): number
	return math.floor(t / Config.Daily.DayLength)
end

export type DailyInfo = {
	CanClaim: boolean,
	Day: number, -- który dzień serii odbierzesz teraz / następnym razem (1..7)
	SecondsLeft: number, -- do kolejnej skrzynki (0 = już można)
}

-- Stan dziennej skrzynki. streak = ile dni z rzędu już odebrano (0..7).
function Progression.daily(lastClaim: number, streak: number, now: number): DailyInfo
	local today = Progression.dayNumber(now)
	local lastDay = if lastClaim > 0 then Progression.dayNumber(lastClaim) else -10
	local days = #Config.Daily.Rewards
	if today == lastDay then
		local nextStart = (today + 1) * Config.Daily.DayLength
		return { CanClaim = false, Day = streak % days + 1, SecondsLeft = math.max(0, nextStart - now) }
	end
	-- wczoraj odebrano = seria trwa; dłuższa przerwa = od nowa
	local continues = today == lastDay + 1
	local day = if continues then streak % days + 1 else 1
	return { CanClaim = true, Day = day, SecondsLeft = 0 }
end

-- Członkowie gwiazdozbioru (id stworków).
local members: { [string]: { string } } = {}
for _, def in Creatures.List do
	members[def.Constellation] = members[def.Constellation] or {}
	table.insert(members[def.Constellation], def.Id)
end

function Progression.members(constellation: string): { string }
	return members[constellation] or {}
end

-- Mnożnik kasy gracza (bez wydarzeń i płatnych bonusów).
function Progression.cashMult(rebirths: number, constellations: number): number
	return (1 + Config.Rebirth.CashBonus * rebirths) * (1 + Config.Constellations.CashBonus * constellations)
end

function Progression.countTrue(t: { [string]: boolean }?): number
	local n = 0
	if t then
		for _, v in t do
			if v then
				n += 1
			end
		end
	end
	return n
end

return Progression
