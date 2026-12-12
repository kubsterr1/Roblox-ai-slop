--!strict
-- Długi postęp: indeks odkryć (nagrody), gwiazdozbiory (+10% kasy i konstelacja nad bazą),
-- dzienna skrzynka z serią 7 dni, rebirth "Supernova" i mityczna Gravity Gauntlet.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local CreatureMath = require(ReplicatedStorage.Shared.Util.CreatureMath)
local Progression = require(ReplicatedStorage.Shared.Util.Progression)
local Creatures = require(ReplicatedStorage.Shared.Data.Creatures)
local Parts = require(ReplicatedStorage.Shared.Builders.Parts)
local DataService = require(script.Parent.DataService)
local BaseService = require(script.Parent.BaseService)
local BonusService = require(script.Parent.BonusService)
local StandService = require(script.Parent.StandService)
local ShopService = require(script.Parent.ShopService)
local RevealService = require(script.Parent.RevealService)
local PullService = require(script.Parent.PullService)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)
local Funnel = require(script.Parent.Parent.Util.Funnel)

local ProgressService = {}

local limiter = RateLimiter.new(2)
local lastBase: { [Player]: Model } = {}

local function notify(player: Player, text: string, color: string?)
	Remotes.event("Notify"):FireClient(player, text, color)
end

-- Konstelacje na niebie nad bazą ----------------------------------------------------

-- Kształty gwiazdozbiorów (punkty w płaszczyźnie, jednostki = studs).
local SHAPES: { [string]: { Vector2 } } = {
	Cuties = { Vector2.new(-4, 0), Vector2.new(-1.5, 3), Vector2.new(1.5, 3), Vector2.new(4, 0), Vector2.new(0, -3.5) },
	["Space Farm"] = {
		Vector2.new(-4, -2),
		Vector2.new(-2, 2),
		Vector2.new(1, 0),
		Vector2.new(3, 3.5),
		Vector2.new(4.5, -1),
	},
	Guardians = {
		Vector2.new(-3.5, -3),
		Vector2.new(-3.5, 3),
		Vector2.new(0, 4.5),
		Vector2.new(3.5, 3),
		Vector2.new(3.5, -3),
	},
	Beasts = {
		Vector2.new(-4.5, 1),
		Vector2.new(-1.5, -2.5),
		Vector2.new(0.5, 2.5),
		Vector2.new(3, -1.5),
		Vector2.new(4.5, 3),
	},
	Myths = {
		Vector2.new(0, 5),
		Vector2.new(-4, 1.5),
		Vector2.new(-2.5, -3.5),
		Vector2.new(2.5, -3.5),
		Vector2.new(4, 1.5),
	},
}

local function buildConstellations(player: Player, profile: DataService.Profile)
	local base = BaseService.getBase(player)
	if not base then
		return
	end
	lastBase[player] = base.Model
	local old = base.Model:FindFirstChild("Constellations")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Constellations"
	local floor = base.Model.PrimaryPart
	if not floor then
		return
	end
	-- płaszczyzna nad bazą, przodem do huba (widać ją z bazy i z innych baz)
	local frame = floor.CFrame * CFrame.new(0, 34, -6) * CFrame.Angles(0, math.pi, 0)
	local order = Config.Constellations.Order
	for i, name in order do
		if not profile.Constellations[name] then
			continue
		end
		local color = Config.Constellations.Colors[name] or Color3.new(1, 1, 1)
		local center = frame * CFrame.new((i - (#order + 1) / 2) * 12, if i % 2 == 0 then 4 else 0, 0)
		local prev: Attachment? = nil
		local shape = SHAPES[name]
		if not shape then
			continue
		end
		for j, pt in shape do
			local star = Parts.ball({
				Name = "Star",
				Size = Vector3.one * (if j == 1 then 1.6 else 1.1),
				CFrame = center * CFrame.new(pt.X, pt.Y, 0),
				Color = color,
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
				Parent = folder,
			})
			local att = Instance.new("Attachment")
			att.Parent = star
			if prev then
				local beam = Instance.new("Beam")
				beam.Attachment0 = prev
				beam.Attachment1 = att
				beam.Color = ColorSequence.new(color)
				beam.LightEmission = 1
				beam.LightInfluence = 0
				beam.Width0 = 0.25
				beam.Width1 = 0.25
				beam.FaceCamera = true
				beam.Transparency = NumberSequence.new(0.3)
				beam.Parent = star
			end
			prev = att
		end
	end
	folder.Parent = base.Model
end

local function clearConstellations(player: Player)
	local base = lastBase[player]
	local old = base and base:FindFirstChild("Constellations")
	if old then
		old:Destroy()
	end
	lastBase[player] = nil
end

-- Mityczna rękawica: po 3 rebirthach i z zapalonym gwiazdozbiorem Myths.
local function checkGravity(player: Player, profile: DataService.Profile)
	local G = Config.GravityGauntlet
	if profile.OwnedGauntlets.Gravity then
		return
	end
	if profile.Rebirths >= G.Rebirths and profile.Constellations[G.Constellation] then
		profile.OwnedGauntlets.Gravity = true
		ShopService.equip(player, "Gravity")
		notify(player, Strings.GravityUnlocked, "Mythic")
		DataService.sync(player)
	end
end

-- Po każdej zmianie stojaków: czy któryś gwiazdozbiór jest kompletny?
local function checkConstellations(player: Player)
	local profile = DataService.get(player)
	if not profile then
		return
	end
	local placed: { [string]: boolean } = {}
	for key, uid in profile.Stands do
		local entry = profile.Inventory[uid]
		if entry and (tonumber(key) or 99) <= profile.StandCount then
			placed[entry.Id] = true
		end
	end
	local changed = false
	for _, name in Config.Constellations.Order do
		if profile.Constellations[name] then
			continue
		end
		local members = Progression.members(name)
		local complete = #members > 0
		for _, id in members do
			if not placed[id] then
				complete = false
				break
			end
		end
		if complete then
			profile.Constellations[name] = true
			changed = true
			notify(player, string.format(Strings.ConstellationLit, name), "Legendary")
		end
	end
	if changed then
		DataService.publish(player)
		buildConstellations(player, profile)
		checkGravity(player, profile)
		DataService.sync(player)
	end
end

-- Indeks: nagroda za nowe odkrycie --------------------------------------------------

local function onDiscover(player: Player, entry: Types.CreatureEntry, newCreature: boolean)
	local I = Config.Index
	if newCreature then
		local cash = math.max(
			I.NewCreatureMinCash,
			math.floor(CreatureMath.earn(entry) * BonusService.cashMult(player) * I.NewCreatureCashSeconds)
		)
		DataService.addCash(player, cash)
		DataService.addShards(player, I.NewCreatureShards)
		local def = Creatures.ById[entry.Id]
		task.delay(
			2,
			notify,
			player,
			string.format(Strings.NewDiscovery, if def then def.Name else entry.Id, Format.short(cash))
		)
	elseif entry.Mutation ~= "" then
		DataService.addShards(player, I.NewMutationShards)
		task.delay(2, notify, player, string.format(Strings.NewMutation, I.NewMutationShards))
	end
end

-- Dzienna skrzynka -------------------------------------------------------------------

local function onClaimDaily(player: Player)
	if not limiter:check(player) then
		return
	end
	local profile = DataService.get(player)
	if not profile then
		return
	end
	local t = os.time()
	local info = Progression.daily(profile.LastDailyClaim, profile.DailyStreak, t)
	if not info.CanClaim then
		return
	end
	local reward = Config.Daily.Rewards[info.Day]
	profile.DailyStreak = info.Day
	profile.LastDailyClaim = t
	local income = StandService.incomeOf(player, profile)
	local cash = math.floor(math.max(reward.Min, income * reward.Seconds))
	DataService.addCash(player, cash)
	DataService.addShards(player, reward.Shards)
	Remotes.event("DailyClaimed"):FireClient(player, info.Day, cash, reward.Shards, reward.Creature)
	if reward.Creature then
		task.delay(1.2, function()
			if player.Parent then
				RevealService.giveCreature(player, reward.Creature :: string)
			end
		end)
	end
	DataService.sync(player)
end

-- Rebirth "Supernova" ---------------------------------------------------------------

local function onRebirth(player: Player)
	if not limiter:check(player) then
		return
	end
	local profile = DataService.get(player)
	if not profile then
		return
	end
	local price = Progression.rebirthPrice(profile.Rebirths)
	if profile.Cash < price then
		notify(player, Strings.NotEnoughCash)
		return
	end
	PullService.leave(player)
	profile.Rebirths += 1
	profile.Cash = 0
	profile.Uncollected = 0
	profile.Inventory = {}
	profile.Stands = {}
	profile.StandCount = Config.Stands.Start
	if player:GetAttribute("Pass_ExtraStands") then
		profile.StandCount += Config.Boosts.ExtraStands
	end
	-- rękawice od nowa; mityczna zostaje na zawsze
	local keepGravity = profile.OwnedGauntlets.Gravity == true
	profile.OwnedGauntlets = { [Config.Player.StartGauntlet] = true }
	if keepGravity then
		profile.OwnedGauntlets.Gravity = true
	end
	ShopService.equip(player, if keepGravity then "Gravity" else Config.Player.StartGauntlet)
	DataService.publish(player)
	StandService.refresh(player)
	DataService.sync(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		Remotes.event("OrbCracked"):FireAllClients(root.Position, "Mythic", 0)
	end
	notify(player, string.format(Strings.RebirthDone, profile.Rebirths), "Mythic")
	Remotes.event("Notify"):FireAllClients(string.format(Strings.RebirthAnnounce, player.DisplayName))
	Funnel.step(player, "FirstRebirth")
	checkGravity(player, profile)
end

function ProgressService.start()
	StandService.onDiscover(onDiscover)
	StandService.onStandsChanged(checkConstellations)
	Remotes.event("ClaimDaily").OnServerEvent:Connect(onClaimDaily)
	Remotes.event("Rebirth").OnServerEvent:Connect(onRebirth)
	DataService.onLoaded(function(player, profile)
		local t0 = os.clock()
		while not BaseService.getBase(player) and player.Parent == Players and os.clock() - t0 < 10 do
			task.wait(0.2)
		end
		buildConstellations(player, profile)
		checkGravity(player, profile)
	end)
	Players.PlayerRemoving:Connect(function(player)
		clearConstellations(player)
		limiter:remove(player)
	end)
end

return ProgressService
