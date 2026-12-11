--!strict
-- Dane gracza. Na razie tylko w pamięci.
-- W kamieniu 3 dojdzie zapis przez ProfileStore z tym samym kształtem danych.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

export type Profile = {
	Cash: number,
	Shards: number,
	Strength: number,
	Gauntlet: string,
	OwnedGauntlets: { [string]: boolean },
	Inventory: { [string]: Types.CreatureEntry }, -- uid -> stworek
	Stands: { [string]: string }, -- indeks stojaka ("1".."20") -> uid
	StandCount: number,
	Uncollected: number, -- kasa czekająca na polu "Zbierz"
	NextUid: number,
}

local DataService = {}

local profiles: { [Player]: Profile } = {}

local function newProfile(): Profile
	return {
		Cash = 0,
		Shards = 0,
		Strength = Config.Player.StartStrength,
		Gauntlet = Config.Player.StartGauntlet,
		OwnedGauntlets = { [Config.Player.StartGauntlet] = true },
		Inventory = {},
		Stands = {},
		StandCount = Config.Stands.Start,
		Uncollected = 0,
		NextUid = 1,
	}
end

function DataService.get(player: Player): Profile?
	return profiles[player]
end

-- Wyślij klientowi aktualny ekwipunek i stojaki.
function DataService.sync(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local snapshot: Types.DataSnapshot = {
		Inventory = profile.Inventory,
		Stands = profile.Stands,
		StandCount = profile.StandCount,
	}
	Remotes.event("DataChanged"):FireClient(player, snapshot)
end

function DataService.addCash(player: Player, amount: number)
	local profile = profiles[player]
	if not profile then
		return
	end
	profile.Cash = math.max(0, profile.Cash + amount)
	player:SetAttribute("Cash", profile.Cash)
end

function DataService.newUid(profile: Profile): string
	local uid = "c" .. profile.NextUid
	profile.NextUid += 1
	return uid
end

function DataService.start()
	local function onAdded(player: Player)
		local profile = newProfile()
		profiles[player] = profile
		player:SetAttribute("Cash", profile.Cash)
		player:SetAttribute("Strength", profile.Strength)
		player:SetAttribute("Gauntlet", profile.Gauntlet)
		task.defer(DataService.sync, player)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, p in Players:GetPlayers() do
		onAdded(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		profiles[player] = nil
	end)
end

return DataService
