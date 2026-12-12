--!strict
-- Sklep rękawic (kupno i zakładanie) i trening siły przy hantli-asteroidzie w bazie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gauntlets = require(ReplicatedStorage.Shared.Data.Gauntlets)
local Economy = require(ReplicatedStorage.Shared.Util.Economy)
local GauntletBuilder = require(ReplicatedStorage.Shared.Builders.GauntletBuilder)
local DataService = require(script.Parent.DataService)
local BaseService = require(script.Parent.BaseService)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)
local Funnel = require(script.Parent.Parent.Util.Funnel)

local ShopService = {}

local T = Config.Training
local shopLimiter = RateLimiter.new(4)
local trainLimiter = RateLimiter.new(T.MaxPerSecond)

local function notify(player: Player, text: string)
	Remotes.event("Notify"):FireClient(player, text)
end

local function wear(player: Player, id: string)
	local character = player.Character
	if character and character:FindFirstChild("RightHand") then
		GauntletBuilder.attach(character, id)
	end
end

local function previousOwned(profile: DataService.Profile, order: number): boolean
	for _, def in Gauntlets do
		if def.Order == order - 1 then
			return profile.OwnedGauntlets[def.Id] == true
		end
	end
	return true
end

local function equip(player: Player, profile: DataService.Profile, id: string)
	profile.Gauntlet = id
	player:SetAttribute("Gauntlet", id)
	wear(player, id)
end

-- Zakłada rękawicę (np. po rebirthie albo po zdobyciu mitycznej).
function ShopService.equip(player: Player, id: string)
	local profile = DataService.get(player)
	if profile and Gauntlets[id] then
		equip(player, profile, id)
	end
end

local function onBuy(player: Player, id: unknown)
	if not shopLimiter:check(player) or typeof(id) ~= "string" then
		return
	end
	local profile = DataService.get(player)
	local def = Gauntlets[id]
	if not profile or not def or def.Price <= 0 or profile.OwnedGauntlets[id] then
		return
	end
	if not previousOwned(profile, def.Order) then
		notify(player, Strings.NeedPrevious)
		return
	end
	if not DataService.spend(player, def.Price) then
		notify(player, Strings.NotEnoughCash)
		return
	end
	profile.OwnedGauntlets[id] = true
	equip(player, profile, id)
	DataService.sync(player)
	notify(player, string.format(Strings.GloveUnlocked, def.Name))
	if id == "Magnet" or id == "Crystal" or id == "Lava" or id == "Storm" then
		Funnel.step(player, id .. "Glove")
	end
end

local function onEquip(player: Player, id: unknown)
	if not shopLimiter:check(player) or typeof(id) ~= "string" then
		return
	end
	local profile = DataService.get(player)
	if not profile or not Gauntlets[id] or not profile.OwnedGauntlets[id] or profile.Gauntlet == id then
		return
	end
	equip(player, profile, id)
	DataService.sync(player)
end

-- Jedno powtórzenie podnoszenia hantli. Gracz musi stać przy stanowisku we własnej bazie.
local function onTrain(player: Player)
	if not trainLimiter:check(player) then
		return
	end
	local profile = DataService.get(player)
	local base = BaseService.getBase(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not profile or not base or not root then
		return
	end
	local station = base.Model:FindFirstChild("TrainStation")
	local pad = station and station:FindFirstChild("Pad") :: BasePart?
	if not pad or (pad.Position - root.Position).Magnitude > T.StationRadius + 4 then
		return
	end
	profile.TrainXP += 1
	local need = Economy.trainXPNeeded(profile.Strength)
	if profile.TrainXP >= need then
		profile.TrainXP -= need
		profile.Strength += 1
		player:SetAttribute("Strength", profile.Strength)
		notify(player, string.format(Strings.StrengthUp, profile.Strength))
	end
	player:SetAttribute("TrainXP", profile.TrainXP)
end

function ShopService.start()
	Remotes.event("BuyGauntlet").OnServerEvent:Connect(onBuy)
	Remotes.event("EquipGauntlet").OnServerEvent:Connect(onEquip)
	Remotes.event("Train").OnServerEvent:Connect(onTrain)
	-- rękawica z zapisu (postać mogła powstać, zanim dane się wczytały)
	DataService.onLoaded(function(player, profile)
		wear(player, profile.Gauntlet)
	end)
	Players.PlayerRemoving:Connect(function(player)
		shopLimiter:remove(player)
		trainLimiter:remove(player)
	end)
end

return ShopService
