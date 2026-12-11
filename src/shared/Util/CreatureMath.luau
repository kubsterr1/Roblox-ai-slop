--!strict
-- Zarobek, cena sprzedaży i losowanie rozmiaru/mutacji stworka (wspólne dla serwera i UI).

local Config = require(script.Parent.Parent.Config)
local Creatures = require(script.Parent.Parent.Data.Creatures)
local Types = require(script.Parent.Parent.Types)

local CreatureMath = {}

local CC = Config.Creatures

function CreatureMath.sizeMult(sizeId: string): number
	for _, s in CC.Sizes do
		if s.Id == sizeId then
			return s.Mult
		end
	end
	return 1
end

function CreatureMath.mutationMult(mutation: string): number
	for _, m in CC.Mutations do
		if m.Id == mutation then
			return m.Mult
		end
	end
	return 1
end

function CreatureMath.mutationColor(mutation: string): Color3?
	for _, m in CC.Mutations do
		if m.Id == mutation then
			return m.Color
		end
	end
	return nil
end

-- Zarobek na sekundę (bez mnożników gracza: rebirth, gwiazdozbiory, wydarzenia, VIP).
function CreatureMath.earn(entry: Types.CreatureEntry): number
	local def = Creatures.ById[entry.Id]
	local base = if def then CC.BaseEarn[def.Rarity] or 1 else 1
	return base * CreatureMath.sizeMult(entry.Size) * CreatureMath.mutationMult(entry.Mutation)
end

function CreatureMath.sellPrice(entry: Types.CreatureEntry): number
	return math.floor(CreatureMath.earn(entry) * CC.SellMultiplier)
end

function CreatureMath.rollSize(rng: Random): string
	local total = 0
	for _, s in CC.Sizes do
		total += s.Weight
	end
	local pick = rng:NextNumber() * total
	for _, s in CC.Sizes do
		if pick < s.Weight then
			return s.Id
		end
		pick -= s.Weight
	end
	return "Normal"
end

-- Szansa na jakąkolwiek mutację (0..1).
function CreatureMath.mutationChance(luck: number, eclipse: boolean): number
	local mult = if eclipse then Config.Events.EclipseMutationMult else 1
	return math.min(1, CC.MutationChance * math.max(luck, 1) * mult)
end

-- luck >= 1 zwiększa szansę na mutację; eclipse = trwa wydarzenie Zaćmienie
function CreatureMath.rollMutation(rng: Random, luck: number, eclipse: boolean): string
	if rng:NextNumber() >= CreatureMath.mutationChance(luck, eclipse) then
		return ""
	end
	local total = 0
	for _, m in CC.Mutations do
		local w = if m.Id == "Eclipse" then (if eclipse then CC.EclipseWeight else 0) else m.Weight
		total += w
	end
	local pick = rng:NextNumber() * total
	for _, m in CC.Mutations do
		local w = if m.Id == "Eclipse" then (if eclipse then CC.EclipseWeight else 0) else m.Weight
		if pick < w then
			return m.Id
		end
		pick -= w
	end
	return ""
end

-- Losuje stworka danej rzadkości (równe szanse w obrębie rzadkości).
function CreatureMath.rollCreature(rng: Random, rarity: string): string
	local pool = Creatures.ByRarity[rarity] or Creatures.ByRarity.Common
	return pool[rng:NextInteger(1, #pool)].Id
end

return CreatureMath
