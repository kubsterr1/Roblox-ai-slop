--!strict
-- Kody do wpisania w Ustawieniach (do rozdawania na YouTube/TikTok).
-- Lista kodów i nagród: Config.Codes. Każdy kod działa raz na gracza.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataService = require(script.Parent.DataService)
local StandService = require(script.Parent.StandService)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)
local Funnel = require(script.Parent.Parent.Util.Funnel)

local CodesService = {}

local limiter = RateLimiter.new(1)

local function notify(player: Player, text: string, rarity: string?)
	Remotes.event("Notify"):FireClient(player, text, rarity)
end

local function onRedeem(player: Player, raw: unknown)
	if not limiter:check(player) or typeof(raw) ~= "string" or #raw > 30 then
		return
	end
	local profile = DataService.get(player)
	if not profile then
		return
	end
	local code = string.upper((string.gsub(raw, "%s", "")))
	local def = Config.Codes[code]
	if not def then
		notify(player, Strings.CodeInvalid)
		return
	end
	if def.Expires > 0 and os.time() > def.Expires then
		notify(player, Strings.CodeExpired)
		return
	end
	if profile.RedeemedCodes[code] then
		notify(player, Strings.CodeUsed)
		return
	end
	profile.RedeemedCodes[code] = true
	if def.CashSeconds then
		local amount = math.max(def.MinCash or 0, StandService.incomeOf(player, profile) * def.CashSeconds)
		DataService.addCash(player, math.floor(amount))
	end
	if def.Shards then
		DataService.addShards(player, def.Shards)
	end
	if def.LuckMinutes then
		profile.LuckUntil = math.max(profile.LuckUntil, os.time()) + def.LuckMinutes * 60
		player:SetAttribute("LuckUntil", profile.LuckUntil)
	end
	DataService.sync(player)
	notify(player, Strings.CodeOk, "Legendary")
	Funnel.custom(player, "CodeRedeemed", { Code = code })
end

function CodesService.start()
	Remotes.event("RedeemCode").OnServerEvent:Connect(onRedeem)
end

return CodesService
