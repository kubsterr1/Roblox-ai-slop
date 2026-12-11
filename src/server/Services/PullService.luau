--!strict
-- Przyciąganie: serwer prowadzi mini-grę "na wyczucie" i decyduje o wyniku.
-- Klient wysyła "chcę ciągnąć to ciało" i "kliknąłem w chwili t" (czas serwera).
-- Wskaźnik zależy tylko od czasu, więc serwer sam sprawdza, gdzie był w chwili kliknięcia.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gauntlets = require(ReplicatedStorage.Shared.Data.Gauntlets)
local PullSim = require(ReplicatedStorage.Shared.Util.PullSim)
local BodyMotion = require(ReplicatedStorage.Shared.Util.BodyMotion)
local DataService = require(script.Parent.DataService)
local BaseService = require(script.Parent.BaseService)
local SpawnService = require(script.Parent.SpawnService)
local RevealService = require(script.Parent.RevealService)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)

type Active = {
	BodyId: string,
	Body: Configuration,
	Sim: Types.PullSimState,
	Seq: number,
	SendTimer: number,
	AttrTimer: number,
	LastTap: number,
}

local PullService = {}

local P = Config.Pull
local active: { [Player]: Active } = {}
local landing: { [Player]: boolean } = {}
local lastRequest: { [Player]: number } = {}
local inputLimiter = RateLimiter.new(P.InputMaxPerSecond)

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function notify(player: Player, text: string)
	Remotes.event("Notify"):FireClient(player, text)
end

local function getRoot(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health <= 0 then
		return nil, nil
	end
	return root, humanoid
end

local function isPulling(player: Player): boolean
	return active[player] ~= nil
end
PullService.isPulling = isPulling

local function sendState(player: Player, a: Active, result: string?)
	local s = a.Sim
	local packet: Types.PullStatePacket = {
		BodyId = a.BodyId,
		Seq = a.Seq,
		Result = result,
		ZoneCenter = s.ZoneCenter,
		ZoneWidth = s.ZoneWidth,
		PerfectWidth = s.PerfectWidth,
		Phase0 = s.Phase0,
		T0 = s.T0,
		Speed = s.Speed,
		Progress = s.Progress,
		StunUntil = s.StunUntil,
		Gain = s.Gain,
	}
	Remotes.unreliable("PullState"):FireClient(player, packet)
end

local function restoreWalk(player: Player)
	local _, humanoid = getRoot(player)
	if humanoid then
		humanoid.WalkSpeed = Config.Player.WalkSpeed
	end
end

-- Kończy ciągnięcie. reason: "Success" | "Escaped" | "Cancelled"
local function finish(player: Player, reason: string)
	local a = active[player]
	if not a then
		return
	end
	active[player] = nil
	restoreWalk(player)
	local body = a.Body
	if reason == "Success" and body.Parent then
		local root = getRoot(player)
		local base = BaseService.getBase(player)
		if root and base then
			local hand = root.Position + Vector3.new(0, 2, 0)
			local frozen = body:GetAttribute("FrozenPos") :: Vector3
			body:SetAttribute("LandFrom", BodyMotion.pulledPosition(frozen, hand, 1))
			body:SetAttribute("LandTo", base.OrbSpot.Position)
			body:SetAttribute("LandT0", now())
			body:SetAttribute("Progress", 1)
			body:SetAttribute("State", "Landing")
			landing[player] = true
			local rarity = body:GetAttribute("Rarity") :: string
			local kind = body:GetAttribute("Kind") :: string
			local colorIndex = body:GetAttribute("ColorIndex") :: number
			task.delay(P.LandTime, function()
				SpawnService.removeBody(a.BodyId)
				landing[player] = nil
				if player.Parent then
					RevealService.placeOrb(player, rarity, kind, colorIndex)
				end
			end)
		else
			reason = "Cancelled"
		end
	end
	if reason ~= "Success" and body.Parent then
		-- ciało wraca na orbitę w tym samym miejscu i jest wolne dla wszystkich
		body:SetAttribute("T0", now())
		body:SetAttribute("State", "Free")
		body:SetAttribute("PullerId", 0)
		body:SetAttribute("Progress", 0)
		body:SetAttribute("OwnerUntil", 0)
		body:SetAttribute("SpawnTime", now())
	end
	Remotes.event("PullEnded"):FireClient(player, reason, a.BodyId)
	if reason == "Escaped" then
		notify(player, Strings.Escaped)
	end
end
PullService.cancel = function(player: Player)
	finish(player, "Cancelled")
end

local function onRequest(player: Player, bodyId: unknown)
	if typeof(bodyId) ~= "string" or #bodyId > 20 then
		return
	end
	local t = os.clock()
	if lastRequest[player] and t - lastRequest[player] < P.RequestCooldown then
		return
	end
	lastRequest[player] = t
	if active[player] then
		return
	end
	local root, humanoid = getRoot(player)
	if not root or not humanoid then
		return
	end
	if RevealService.hasOrb(player) or landing[player] then
		notify(player, Strings.CrackOrbFirst)
		return
	end
	local body = SpawnService.getBody(bodyId)
	if not body or body:GetAttribute("State") ~= "Free" then
		notify(player, Strings.NotYours)
		return
	end
	local tNow = now()
	local ownerId = body:GetAttribute("OwnerId") :: number
	local ownerUntil = body:GetAttribute("OwnerUntil") :: number
	if ownerId ~= 0 and ownerId ~= player.UserId and tNow < ownerUntil then
		notify(player, Strings.OwnerLocked)
		return
	end
	local profile = DataService.get(player)
	if not profile then
		return
	end
	local glove = Gauntlets[profile.Gauntlet] or Gauntlets.Starter
	local zoneIndex = body:GetAttribute("Zone") :: number
	local zone = Config.Zones[zoneIndex]
	if zoneIndex > glove.MaxZone then
		notify(player, Strings.TooFar)
		return
	end
	local pos = BodyMotion.orbitPosition(body, tNow)
	if (pos - root.Position).Magnitude > zone.MaxDist + P.MaxDistanceSlack then
		notify(player, Strings.TooFar)
		return
	end

	local rarity = body:GetAttribute("Rarity") :: string
	local weight = Config.RarityWeight[rarity] or 1
	local strength = profile.Strength
	local gain = (P.HitGain + P.HitGainPerStrength * (strength - 1)) * glove.SpeedMult / math.sqrt(weight)
	local sim = PullSim.new(strength, weight, gain, tNow, Random.new())

	-- zamroź ciało w miejscu i oznacz jako ciągnięte
	body:SetAttribute("Angle0", BodyMotion.angleAt(body, tNow))
	body:SetAttribute("T0", tNow)
	body:SetAttribute("FrozenPos", pos)
	body:SetAttribute("State", "Pulling")
	body:SetAttribute("PullerId", player.UserId)
	body:SetAttribute("Progress", sim.Progress)

	active[player] = {
		BodyId = bodyId,
		Body = body,
		Sim = sim,
		Seq = 0,
		SendTimer = 0,
		AttrTimer = 0,
		LastTap = tNow,
	}
	humanoid.WalkSpeed = P.PullerWalkSpeed
	sendState(player, active[player])
end

-- Kliknięcie. clientTime = czas serwera widziany przez klienta w chwili kliknięcia.
-- Serwer przyjmuje go tylko w małym oknie (kompensacja opóźnienia sieci).
local function onTap(player: Player, clientTime: unknown)
	if typeof(clientTime) ~= "number" or clientTime ~= clientTime then
		return
	end
	if not inputLimiter:check(player) then
		return
	end
	local a = active[player]
	if not a then
		return
	end
	local tNow = now()
	local lagComp = math.min(player:GetNetworkPing() + 0.1, P.MaxLagComp)
	local t = math.clamp(clientTime, tNow - lagComp, tNow)
	a.Seq += 1
	if t < a.LastTap + P.TapMinInterval then
		sendState(player, a)
		return
	end
	a.LastTap = t
	local result = PullSim.tap(a.Sim, t)
	sendState(player, a, result)
	if a.Sim.Progress >= 1 then
		finish(player, "Success")
	elseif a.Sim.Progress <= 0 then
		finish(player, "Escaped")
	end
end

local function step(dt: number)
	local tNow = now()
	for player, a in active do
		local root = getRoot(player)
		if not root or not a.Body.Parent then
			finish(player, "Cancelled")
			continue
		end
		local s = a.Sim
		-- nic nie klikasz = ciało powoli się wyrywa
		if tNow - a.LastTap > P.DecayDelay then
			s.Progress = math.max(0, s.Progress - P.Decay * dt)
			if s.Progress <= 0 then
				finish(player, "Escaped")
				continue
			end
		end

		-- gracz odszedł za daleko od ciała
		local frozen = a.Body:GetAttribute("FrozenPos") :: Vector3
		local zone = Config.Zones[a.Body:GetAttribute("Zone") :: number]
		if (frozen - root.Position).Magnitude > zone.MaxDist + P.MaxDistanceSlack + 20 then
			finish(player, "Cancelled")
			continue
		end

		a.SendTimer += dt
		if a.SendTimer >= 1 / P.StateRate then
			a.SendTimer = 0
			sendState(player, a)
		end
		a.AttrTimer += dt
		if a.AttrTimer >= 0.1 then
			a.AttrTimer = 0
			a.Body:SetAttribute("Progress", s.Progress)
		end
	end
end

function PullService.start()
	Remotes.event("RequestPull").OnServerEvent:Connect(onRequest)
	Remotes.event("PullInput").OnServerEvent:Connect(onTap)
	Remotes.event("CancelPull").OnServerEvent:Connect(function(player)
		finish(player, "Cancelled")
	end)
	RunService.Heartbeat:Connect(step)

	local function hookCharacter(player: Player)
		player.CharacterRemoving:Connect(function()
			finish(player, "Cancelled")
		end)
	end
	Players.PlayerAdded:Connect(hookCharacter)
	for _, p in Players:GetPlayers() do
		hookCharacter(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		finish(player, "Cancelled")
		landing[player] = nil
		lastRequest[player] = nil
		inputLimiter:remove(player)
	end)
end

return PullService
