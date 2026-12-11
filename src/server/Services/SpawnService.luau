--!strict
-- Ciała niebieskie na niebie. Serwer trzyma tylko DANE (atrybuty w ReplicatedStorage.SkyBodies),
-- a każdy klient sam buduje i animuje ich wygląd. Dzięki temu ruch jest płynny i tani dla sieci.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Bodies = require(ReplicatedStorage.Shared.Data.Bodies)
local Gauntlets = require(ReplicatedStorage.Shared.Data.Gauntlets)
local Roll = require(ReplicatedStorage.Shared.Util.Roll)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local BaseService = require(script.Parent.BaseService)
local DataService = require(script.Parent.DataService)
local BonusService = require(script.Parent.BonusService)

local SpawnService = {}

local folder: Folder
local rng = Random.new()
local nextId = 0

local function now(): number
	return Workspace:GetServerTimeNow()
end

function SpawnService.getBody(id: string): Configuration?
	local b = folder:FindFirstChild(id)
	if b and b:IsA("Configuration") then
		return b
	end
	return nil
end

function SpawnService.removeBody(id: string)
	local b = folder:FindFirstChild(id)
	if b then
		b:Destroy()
	end
end

local function countFor(player: Player): number
	local n = 0
	for _, b in folder:GetChildren() do
		if b:GetAttribute("SpawnedFor") == player.UserId then
			n += 1
		end
	end
	return n
end

-- Tworzy nowe ciało w sektorze nieba przed bazą gracza.
function SpawnService.spawnFor(player: Player, zoneIndex: number): Configuration?
	local base = BaseService.getBase(player)
	if not base then
		return nil
	end
	local zone = Config.Zones[zoneIndex]
	local kind = Bodies[zone.Body]
	local rarity = Roll.weighted(zone.Chances, Config.RarityOrder, rng, BonusService.luck(player))
	-- samouczek: zanim gracz znajdzie pierwszego stworka, dostaje gwarantowany Uncommon
	local profile = DataService.get(player)
	if profile and not profile.TutorialDone and next(profile.Index) == nil then
		rarity = "Uncommon"
	end

	nextId += 1
	local body = Instance.new("Configuration")
	body.Name = "B" .. nextId
	local half = math.rad(Config.Map.SectorHalfAngle)
	local angle = base.Angle + rng:NextNumber(-half, half)
	local radius = Config.Map.PlatformRadius + rng:NextNumber(zone.MinDist, zone.MaxDist)
	local t = now()
	body:SetAttribute("Kind", kind.Id)
	body:SetAttribute("Zone", zoneIndex)
	body:SetAttribute("Rarity", rarity)
	body:SetAttribute("Size", rng:NextNumber(kind.MinSize, kind.MaxSize))
	body:SetAttribute("ColorIndex", rng:NextInteger(1, #kind.Palette))
	body:SetAttribute("Seed", rng:NextInteger(1, 2 ^ 30))
	body:SetAttribute("Radius", radius)
	body:SetAttribute("Height", rng:NextNumber(zone.MinHeight, zone.MaxHeight))
	body:SetAttribute("Angle0", angle)
	body:SetAttribute("T0", t)
	-- dryf po okręgu w lewo lub w prawo
	local dirSign = if rng:NextNumber() < 0.5 then -1 else 1
	body:SetAttribute("AngSpeed", math.rad(Config.Spawn.OrbitSpeedDeg) * dirSign * (radius / 200) ^ -0.5)
	body:SetAttribute("BobPhase", rng:NextNumber(0, math.pi * 2))
	body:SetAttribute("SpawnTime", t)
	body:SetAttribute("SpawnedFor", player.UserId)
	body:SetAttribute("OwnerId", player.UserId)
	body:SetAttribute("OwnerUntil", t + Config.Spawn.OwnerLockTime)
	body:SetAttribute("State", "Free")
	body:SetAttribute("PullerId", 0)
	body:SetAttribute("Puller2Id", 0)
	body:SetAttribute("Progress", 0)
	body.Parent = folder
	return body
end

-- Złote ciało: rzadkie, otwarte dla wszystkich od razu, o poziom lepsza rzadkość.
-- Pojawia się w losowym miejscu nieba, więc często o nie toczą się pojedynki.
function SpawnService.spawnGolden(): Configuration?
	local G = Config.Golden
	local zoneIndex = rng:NextInteger(1, G.MaxZone)
	local zone = Config.Zones[zoneIndex]
	local kind = Bodies[zone.Body]
	local rolled = Roll.weighted(zone.Chances, Config.RarityOrder, rng, 1)
	local tier = table.find(Config.RarityOrder, rolled) or 1
	-- bez "awansu" do Sekretnego: ten zostaje wyjątkowy
	local maxTier = #Config.RarityOrder - 1
	local rarity = Config.RarityOrder[math.min(tier + G.RarityBonus, math.max(maxTier, tier))]

	nextId += 1
	local body = Instance.new("Configuration")
	body.Name = "G" .. nextId
	local radius = Config.Map.PlatformRadius + rng:NextNumber(zone.MinDist, zone.MaxDist)
	local t = now()
	body:SetAttribute("Kind", kind.Id)
	body:SetAttribute("Zone", zoneIndex)
	body:SetAttribute("Rarity", rarity)
	body:SetAttribute("Golden", true)
	body:SetAttribute("Size", kind.MaxSize * 1.15)
	body:SetAttribute("ColorIndex", 1)
	body:SetAttribute("Seed", rng:NextInteger(1, 2 ^ 30))
	body:SetAttribute("Radius", radius)
	body:SetAttribute("Height", rng:NextNumber(zone.MinHeight, zone.MaxHeight))
	body:SetAttribute("Angle0", rng:NextNumber(0, math.pi * 2))
	body:SetAttribute("T0", t)
	local dirSign = if rng:NextNumber() < 0.5 then -1 else 1
	-- złote dryfuje szybciej, żeby odwiedziło kilka baz
	body:SetAttribute("AngSpeed", math.rad(Config.Spawn.OrbitSpeedDeg) * 6 * dirSign)
	body:SetAttribute("BobPhase", rng:NextNumber(0, math.pi * 2))
	body:SetAttribute("SpawnTime", t)
	body:SetAttribute("Lifetime", G.Lifetime)
	body:SetAttribute("SpawnedFor", 0)
	body:SetAttribute("OwnerId", 0)
	body:SetAttribute("OwnerUntil", 0)
	body:SetAttribute("State", "Free")
	body:SetAttribute("PullerId", 0)
	body:SetAttribute("Puller2Id", 0)
	body:SetAttribute("Progress", 0)
	body.Parent = folder
	Remotes.event("Notify"):FireAllClients(Strings.GoldenAppeared)
	return body
end

-- Mega-Planeta: gigantyczna planeta nad hubem, ciągnie ją cały serwer (EventService).
function SpawnService.spawnMega(): Configuration
	local M = Config.Mega
	nextId += 1
	local body = Instance.new("Configuration")
	body.Name = "M" .. nextId
	local t = now()
	body:SetAttribute("Kind", "Planet")
	body:SetAttribute("Zone", 1) -- każda rękawica sięga
	body:SetAttribute("Rarity", "Legendary") -- tylko wygląd (złota poświata)
	body:SetAttribute("Mega", true)
	body:SetAttribute("Size", M.Size)
	body:SetAttribute("ColorIndex", rng:NextInteger(1, #Bodies.Planet.Palette))
	body:SetAttribute("Seed", rng:NextInteger(1, 2 ^ 30))
	body:SetAttribute("Radius", 0)
	body:SetAttribute("Height", M.Height)
	body:SetAttribute("Angle0", 0)
	body:SetAttribute("T0", t)
	body:SetAttribute("AngSpeed", 0)
	body:SetAttribute("BobPhase", 0)
	body:SetAttribute("SpawnTime", t)
	body:SetAttribute("Lifetime", M.Lifetime)
	body:SetAttribute("SpawnedFor", 0)
	body:SetAttribute("OwnerId", 0)
	body:SetAttribute("OwnerUntil", 0)
	body:SetAttribute("State", "Mega")
	body:SetAttribute("PullerId", 0)
	body:SetAttribute("Puller2Id", 0)
	body:SetAttribute("Pullers", "")
	body:SetAttribute("Progress", 0)
	body.Parent = folder
	return body
end

local function goldenCount(): number
	local n = 0
	for _, b in folder:GetChildren() do
		if b:GetAttribute("Golden") then
			n += 1
		end
	end
	return n
end

local nextGolden = 0

-- Złoty deszcz: pierwsze złote ciało za chwilę.
function SpawnService.hurryGolden()
	nextGolden = if nextGolden == 0 then now() + 5 else math.min(nextGolden, now() + 5)
end

local function tick()
	local t = now()
	-- usuń stare, nieruszane ciała
	for _, b in folder:GetChildren() do
		local spawnTime = b:GetAttribute("SpawnTime") :: number
		local lifetime = (b:GetAttribute("Lifetime") :: number?) or Config.Spawn.Lifetime
		if b:GetAttribute("State") == "Free" and t - spawnTime > lifetime then
			b:Destroy()
		end
	end
	-- złote ciało co jakiś czas (gdy są gracze i nie ma już innego złotego)
	if nextGolden == 0 then
		nextGolden = t + Config.Golden.Interval * rng:NextNumber(0.5, 1)
	elseif t >= nextGolden then
		local mult = if BonusService.isActive("GoldenRain") then Config.Events.GoldenRainIntervalMult else 1
		nextGolden = t + Config.Golden.Interval * mult * rng:NextNumber(0.75, 1.25)
		local maxGolden = if BonusService.isActive("GoldenRain") then 3 else 1
		if #Players:GetPlayers() > 0 and goldenCount() < maxGolden then
			SpawnService.spawnGolden()
		end
	end
	-- dorzuć nowe ciała graczom, którym brakuje (w deszczu planet więcej naraz)
	local perPlayer = Config.Spawn.PerPlayer
	if BonusService.isActive("Rain") then
		perPlayer += Config.Events.RainPerPlayerBonus
	end
	for _, player in Players:GetPlayers() do
		if BaseService.getBase(player) and countFor(player) < perPlayer then
			local profile = DataService.get(player)
			local glove = Gauntlets[if profile then profile.Gauntlet else "Starter"]
			local maxZone = if glove then glove.MaxZone else 1
			SpawnService.spawnFor(player, rng:NextInteger(1, maxZone))
		end
	end
end

function SpawnService.start()
	folder = Instance.new("Folder")
	folder.Name = "SkyBodies"
	folder.Parent = ReplicatedStorage
	-- tylko w Studio: ServerStorage.DebugSpawnGolden:Fire() tworzy złote ciało od razu
	if RunService:IsStudio() then
		local debugGolden = Instance.new("BindableEvent")
		debugGolden.Name = "DebugSpawnGolden"
		debugGolden.Event:Connect(function()
			SpawnService.spawnGolden()
		end)
		debugGolden.Parent = ServerStorage
	end

	Players.PlayerRemoving:Connect(function(player)
		-- ciała gracza, który wyszedł, stają się wspólne
		for _, b in folder:GetChildren() do
			if b:GetAttribute("SpawnedFor") == player.UserId then
				b:SetAttribute("SpawnedFor", 0)
				b:SetAttribute("OwnerId", 0)
			end
		end
	end)

	task.spawn(function()
		while true do
			tick()
			task.wait(Config.Spawn.Interval / BonusService.spawnMult())
		end
	end)
end

return SpawnService
