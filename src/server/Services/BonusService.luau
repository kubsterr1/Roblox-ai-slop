--!strict
-- Wszystkie mnożniki w jednym miejscu: rebirth, gwiazdozbiory, wydarzenia (i później płatne bonusy).
-- Inne serwisy pytają tutaj, zamiast liczyć same, więc łatwo dodać nowy bonus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Util.Progression)
local DataService = require(script.Parent.DataService)

local BonusService = {}

-- aktywne wydarzenia serwera: nazwa -> do kiedy (czas serwera)
local events: { [string]: number } = {}

-- dodatkowe mnożniki od innych serwisów (np. płatne): nazwa -> fn(player) -> mnożnik
type Provider = (player: Player) -> number
local cashProviders: { [string]: Provider } = {}
local luckProviders: { [string]: Provider } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

function BonusService.setEvent(name: string, untilTime: number?)
	(events :: any)[name] = untilTime
end

function BonusService.isActive(name: string): boolean
	local t = events[name]
	return t ~= nil and now() < t
end

function BonusService.addCashProvider(name: string, fn: Provider)
	cashProviders[name] = fn
end

function BonusService.addLuckProvider(name: string, fn: Provider)
	luckProviders[name] = fn
end

-- Mnożnik zarobku stworków gracza.
function BonusService.cashMult(player: Player): number
	local profile = DataService.get(player)
	if not profile then
		return 1
	end
	local mult = Progression.cashMult(profile.Rebirths, Progression.countTrue(profile.Constellations))
	if BonusService.isActive("Supernova") then
		mult *= Config.Events.SupernovaCashMult
	end
	for _, fn in cashProviders do
		mult *= fn(player)
	end
	return mult
end

-- Szczęście gracza (1 = brak bonusu): przesuwa szanse rzadkości i mutacji.
function BonusService.luck(player: Player): number
	local profile = DataService.get(player)
	local luck = 1
	if profile then
		luck += Config.Rebirth.LuckBonus * profile.Rebirths
	end
	for _, fn in luckProviders do
		luck *= fn(player)
	end
	return luck
end

function BonusService.eclipse(): boolean
	return BonusService.isActive("Eclipse")
end

-- Jak często pojawiają się ciała (deszcz planet = 3x).
function BonusService.spawnMult(): number
	return if BonusService.isActive("Rain") then Config.Events.RainSpawnMult else 1
end

return BonusService
