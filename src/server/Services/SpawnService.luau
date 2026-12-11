--!strict
-- Ciała niebieskie na niebie. Serwer trzyma tylko DANE (atrybuty w ReplicatedStorage.SkyBodies),
-- a każdy klient sam buduje i animuje ich wygląd. Dzięki temu ruch jest płynny i tani dla sieci.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Bodies = require(ReplicatedStorage.Shared.Data.Bodies)
local Gauntlets = require(ReplicatedStorage.Shared.Data.Gauntlets)
local Roll = require(ReplicatedStorage.Shared.Util.Roll)
local BaseService = require(script.Parent.BaseService)
local DataService = require(script.Parent.DataService)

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
	local rarity = Roll.weighted(zone.Chances, Config.RarityOrder, rng, 1)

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
	body:SetAttribute("Progress", 0)
	body.Parent = folder
	return body
end

local function tick()
	local t = now()
	-- usuń stare, nieruszane ciała
	for _, b in folder:GetChildren() do
		local spawnTime = b:GetAttribute("SpawnTime") :: number
		if b:GetAttribute("State") == "Free" and t - spawnTime > Config.Spawn.Lifetime then
			b:Destroy()
		end
	end
	-- dorzuć nowe ciała graczom, którym brakuje
	for _, player in Players:GetPlayers() do
		if BaseService.getBase(player) and countFor(player) < Config.Spawn.PerPlayer then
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
			task.wait(Config.Spawn.Interval)
		end
	end)
end

return SpawnService
