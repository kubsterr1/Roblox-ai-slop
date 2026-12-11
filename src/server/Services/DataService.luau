--!strict
-- Dane gracza. Na razie tylko w pamięci (kamień milowy 1).
-- W kamieniu 3 dojdzie zapis przez ProfileStore z tym samym kształtem danych.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Profile = {
	Cash: number,
	Shards: number,
	Strength: number,
	Gauntlet: string,
	OwnedGauntlets: { [string]: boolean },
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
	}
end

function DataService.get(player: Player): Profile?
	return profiles[player]
end

function DataService.start()
	local function onAdded(player: Player)
		profiles[player] = newProfile()
		player:SetAttribute("Strength", profiles[player].Strength)
		player:SetAttribute("Gauntlet", profiles[player].Gauntlet)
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
