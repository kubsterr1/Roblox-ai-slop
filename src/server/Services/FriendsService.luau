--!strict
-- Granie ze znajomymi: +10% kasy za każdego znajomego na serwerze (maks. 3).
-- Liczba znajomych trafia do atrybutu gracza "FriendCount" (HUD pokazuje bonus).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Strings = require(ReplicatedStorage.Shared.Strings)
local BonusService = require(script.Parent.BonusService)

local FriendsService = {}

-- friends[a][b] = true, gdy a i b są znajomymi na Roblox
local friends: { [Player]: { [Player]: boolean } } = {}

local function count(player: Player): number
	local n = 0
	for other in friends[player] or {} do
		if other.Parent then
			n += 1
		end
	end
	return math.min(n, Config.Friends.MaxFriends)
end

local function update(player: Player)
	if player.Parent then
		player:SetAttribute("FriendCount", count(player))
	end
end

local function percent(): number
	return math.floor(Config.Friends.CashPerFriend * 100 + 0.5)
end

local function onAdded(player: Player)
	friends[player] = friends[player] or {}
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local ok, isFriend = pcall(function()
				return player:IsFriendsWith(other.UserId)
			end)
			if ok and isFriend and player.Parent and other.Parent then
				friends[player][other] = true
				friends[other] = friends[other] or {}
				friends[other][player] = true
				update(other)
				Remotes.event("Notify")
					:FireClient(other, string.format(Strings.FriendJoined, player.DisplayName, percent()), "Uncommon")
			end
		end
	end
	update(player)
end

function FriendsService.start()
	BonusService.addCashProvider("Friends", function(player)
		return 1 + Config.Friends.CashPerFriend * count(player)
	end)
	Players.PlayerAdded:Connect(onAdded)
	for _, p in Players:GetPlayers() do
		task.spawn(onAdded, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		for other in friends[player] or {} do
			local set = friends[other]
			if set then
				set[player] = nil
			end
			task.defer(update, other)
		end
		friends[player] = nil
	end)
end

return FriendsService
