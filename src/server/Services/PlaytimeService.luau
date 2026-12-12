--!strict
-- Prezenty za czas gry. Czas liczymy od wejścia na serwer (atrybut PlayStart), a odebrane
-- prezenty to PlayClaimed. Klient tylko pokazuje odliczanie, serwer sprawdza czas przy odbiorze.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local DataService = require(script.Parent.DataService)
local StandService = require(script.Parent.StandService)
local RevealService = require(script.Parent.RevealService)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)
local Funnel = require(script.Parent.Parent.Util.Funnel)

local PlaytimeService = {}

local limiter = RateLimiter.new(2)

local function onClaim(player: Player)
	if not limiter:check(player) then
		return
	end
	local profile = DataService.get(player)
	local start = player:GetAttribute("PlayStart")
	if not profile or typeof(start) ~= "number" then
		return
	end
	local claimed = (player:GetAttribute("PlayClaimed") :: number?) or 0
	local gift = Config.Playtime.Rewards[claimed + 1]
	if not gift then
		return
	end
	if Workspace:GetServerTimeNow() - start < gift.Minutes * 60 - 1 then
		return
	end
	-- najpierw zapisujemy odbiór (bez yield), żeby szybki podwójny klik nie dał dwóch nagród
	player:SetAttribute("PlayClaimed", claimed + 1)

	local parts = {}
	if gift.CashSeconds then
		local cash = math.floor(math.max(gift.MinCash or 0, StandService.incomeOf(player, profile) * gift.CashSeconds))
		DataService.addCash(player, cash)
		table.insert(parts, string.format(Strings.GiftCash, Format.short(cash)))
	end
	if gift.Shards then
		DataService.addShards(player, gift.Shards)
		table.insert(parts, string.format(Strings.GiftShards, gift.Shards))
	end
	if gift.LuckMinutes then
		profile.LuckUntil = math.max(profile.LuckUntil, os.time()) + gift.LuckMinutes * 60
		player:SetAttribute("LuckUntil", profile.LuckUntil)
		table.insert(parts, string.format(Strings.GiftLuck, gift.LuckMinutes))
	end
	local creature = gift.Creature
	if creature then
		table.insert(parts, string.format(Strings.GiftCreature, Strings.Rarity[creature] or creature))
	end
	DataService.sync(player)
	Remotes.event("Notify"):FireClient(player, string.format(Strings.GiftGot, table.concat(parts, " + ")), creature)
	if creature then
		task.delay(1.2, function()
			if player.Parent then
				RevealService.giveCreature(player, creature)
			end
		end)
	end
	Funnel.custom(player, "PlaytimeGift", { Index = tostring(claimed + 1) })
end

function PlaytimeService.start()
	Remotes.event("ClaimPlaytime").OnServerEvent:Connect(onClaim)
	DataService.onLoaded(function(player)
		player:SetAttribute("PlayClaimed", 0)
		player:SetAttribute("PlayStart", Workspace:GetServerTimeNow())
	end)
	Players.PlayerRemoving:Connect(function(player)
		limiter:remove(player)
	end)
end

return PlaytimeService
