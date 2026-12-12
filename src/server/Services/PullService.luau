--!strict
-- Przyciąganie: serwer prowadzi mini-grę "na wyczucie" i decyduje o wyniku.
-- Klient wysyła "chcę ciągnąć to ciało" i "kliknąłem w chwili t" (czas serwera).
-- Wskaźnik zależy tylko od czasu, więc serwer sam sprawdza, gdzie był w chwili kliknięcia.
--
-- Drugi gracz na tym samym ciele:
-- * znajomy  -> POMOC: jego trafienia dodają 50% jego siły do wspólnego postępu,
-- * ktoś inny -> POJEDYNEK: wspólna lina, twoje trafienie przesuwa ją do ciebie.
--   W pojedynku liczy się tylko siła z treningu (bez rękawicy i płatnych bonusów).
-- Mega-Planeta: ciągnie ją cały serwer naraz. Każdy gra w swoją mini-grę, a trafienia
-- dodają się do wspólnego postępu. Kto trafił min. kilka razy, dostaje stworka (min. Rare).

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
local BonusService = require(script.Parent.BonusService)
local Roll = require(ReplicatedStorage.Shared.Util.Roll)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)
local Funnel = require(script.Parent.Parent.Util.Funnel)

type Active = {
	BodyId: string,
	Body: Configuration,
	Sim: Types.PullSimState,
	Seq: number,
	SendTimer: number,
	LastTap: number,
	Mode: string?, -- nil | "Duel" | "Help" | "Mega"
	Partner: Player?, -- drugi gracz na tym ciele
	Lead: boolean, -- true = ciało należy do tego gracza (pierwszy ciągnący)
}

local PullService = {}

local P = Config.Pull
local B = Config.Boosts

-- Gamepass Super Glove: szybsze przyciąganie (nie w pojedynkach).
local function superGlove(player: Player): number
	return if player:GetAttribute("Pass_SuperGlove") then B.SuperGloveSpeed else 1
end
local active: { [Player]: Active } = {}
local landing: { [Player]: boolean } = {}
local lastRequest: { [Player]: number } = {}
local inputLimiter = RateLimiter.new(P.InputMaxPerSecond)
local friendCache: { [string]: boolean } = {}
-- Mega-Planeta (naraz najwyżej jedna)
type MegaState = { Body: Configuration, Progress: number, Hits: { [Player]: number } }
local mega: MegaState? = nil
-- gracze z rękawicą Gravity unoszą się w trakcie ciągnięcia: oryginalna wysokość bioder
local floating: { [Player]: number } = {}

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

local function areFriends(a: Player, b: Player): boolean
	local key = if a.UserId < b.UserId then a.UserId .. ":" .. b.UserId else b.UserId .. ":" .. a.UserId
	local cached = friendCache[key]
	if cached ~= nil then
		return cached
	end
	local ok, result = pcall(function()
		return a:IsFriendsWith(b.UserId)
	end)
	local friends = ok and result == true
	friendCache[key] = friends
	return friends
end

local function tierOf(rarity: string): number
	return table.find(Config.RarityOrder, rarity) or 1
end

local function giveShards(player: Player, amount: number)
	local profile = DataService.get(player)
	if not profile then
		return
	end
	profile.Shards += amount
	player:SetAttribute("Shards", profile.Shards)
end

local function sendState(player: Player, a: Active, result: string?)
	local s = a.Sim
	local packet: Types.PullStatePacket = {
		BodyId = a.BodyId,
		Seq = a.Seq,
		Result = result,
		Mode = if a.Mode == "Help" and a.Lead then "Helped" else a.Mode,
		Rival = if a.Partner then a.Partner.DisplayName else nil,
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
		local hip = floating[player]
		if hip then
			humanoid.HipHeight = hip
		end
	end
	floating[player] = nil
end

-- Spowolnij gracza na czas ciągnięcia; mityczna rękawica unosi go nad ziemię.
local function startPullPose(player: Player, humanoid: Humanoid)
	humanoid.WalkSpeed = P.PullerWalkSpeed
	if player:GetAttribute("Gauntlet") == "Gravity" and not floating[player] then
		floating[player] = humanoid.HipHeight
		humanoid.HipHeight += 2.5
	end
end

-- Postęp ciała widoczny dla wszystkich (z punktu widzenia właściciela).
local function publishProgress(a: Active)
	local lead = if a.Lead then a else (a.Partner and active[a.Partner])
	if lead then
		a.Body:SetAttribute("Progress", lead.Sim.Progress)
	end
end

-- Kończy udział gracza bez ruszania ciała (dla drugiego gracza w parze).
local function release(player: Player, reason: string)
	local a = active[player]
	if not a then
		return
	end
	active[player] = nil
	restoreWalk(player)
	Remotes.event("PullEnded"):FireClient(player, reason, a.BodyId)
end

-- Kończy ciągnięcie. reason: "Success" | "Escaped" | "Cancelled"
-- Wywoływane dla gracza, do którego trafi ciało (albo który je trzyma).
local function finish(player: Player, reason: string)
	local a = active[player]
	if not a then
		return
	end
	active[player] = nil
	restoreWalk(player)
	local body = a.Body
	local partner = a.Partner
	local rarity = body:GetAttribute("Rarity") :: string

	-- drugi gracz w parze
	if partner and active[partner] and active[partner].BodyId == a.BodyId then
		local p = active[partner]
		if p.Mode == "Help" then
			if reason == "Success" then
				local shards = Config.Coop.HelperShardsBase + Config.Coop.HelperShardsPerTier * tierOf(rarity)
				giveShards(partner, shards)
				notify(partner, string.format(Strings.HelpDone, shards))
			end
			release(partner, if reason == "Success" then "Helped" else "Cancelled")
		elseif p.Mode == "Duel" then
			-- ten, kto zostaje, gdy rywal się poddał, przejmuje ciało i ciągnie dalej sam
			if reason ~= "Success" then
				p.Mode = nil
				p.Partner = nil
				p.Lead = true
				p.Sim.Progress = math.max(p.Sim.Progress, P.ProgressStart)
				body:SetAttribute("PullerId", partner.UserId)
				body:SetAttribute("Puller2Id", 0)
				body:SetAttribute("Mode", "")
				sendState(partner, p)
				Remotes.event("PullEnded"):FireClient(player, reason, a.BodyId)
				return
			end
		end
	end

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
			body:SetAttribute("PullerId", player.UserId)
			body:SetAttribute("Puller2Id", 0)
			body:SetAttribute("Mode", "")
			body:SetAttribute("State", "Landing")
			landing[player] = true
			Funnel.step(player, "BodyPulled")
			local kind = body:GetAttribute("Kind") :: string
			local colorIndex = body:GetAttribute("ColorIndex") :: number
			local golden = body:GetAttribute("Golden") == true
			task.delay(P.LandTime, function()
				SpawnService.removeBody(a.BodyId)
				landing[player] = nil
				if player.Parent then
					RevealService.placeOrb(player, rarity, kind, colorIndex, golden)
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
		body:SetAttribute("Puller2Id", 0)
		body:SetAttribute("Mode", "")
		body:SetAttribute("Progress", 0)
		body:SetAttribute("OwnerUntil", 0)
		body:SetAttribute("SpawnTime", now())
	end
	Remotes.event("PullEnded"):FireClient(player, reason, a.BodyId)
	if reason == "Escaped" then
		notify(player, Strings.Escaped)
	end
end

-- Koniec pojedynku: zwycięzca dostaje ciało, przegrany odłamki.
local function endDuel(winner: Player, loser: Player)
	local a = active[winner]
	if not a then
		return
	end
	local rarity = a.Body:GetAttribute("Rarity") :: string
	local shards = Config.Duel.LoserShardsBase + Config.Duel.LoserShardsPerTier * tierOf(rarity)
	a.Partner = nil
	a.Mode = nil
	release(loser, "DuelLost")
	giveShards(loser, shards)
	notify(loser, string.format(Strings.DuelLost, shards))
	notify(winner, Strings.DuelWon)
	finish(winner, "Success")
end

PullService.cancel = function(player: Player)
	finish(player, "Cancelled")
end

-- Czy gracz może sięgnąć tego ciała (rękawica i odległość)?
local function canReach(player: Player, body: Configuration, root: BasePart, pos: Vector3): boolean
	local profile = DataService.get(player)
	if not profile then
		return false
	end
	local glove = Gauntlets[profile.Gauntlet] or Gauntlets.Starter
	local zoneIndex = body:GetAttribute("Zone") :: number
	local zone = Config.Zones[zoneIndex]
	local slack = P.MaxDistanceSlack * (if player:GetAttribute("Pass_SuperGlove") then B.SuperGloveRange else 1)
	if zoneIndex > glove.MaxZone or (pos - root.Position).Magnitude > zone.MaxDist + slack then
		notify(player, Strings.TooFar)
		return false
	end
	return true
end

local function duelGain(player: Player): number
	local profile = DataService.get(player)
	local strength = if profile then profile.Strength else 1
	return Config.Duel.GainBase + Config.Duel.GainPerStrength * (strength - 1)
end

-- Drugi gracz dołącza do ciała, które ktoś już ciągnie.
local function join(player: Player, body: Configuration, humanoid: Humanoid)
	local leaderId = body:GetAttribute("PullerId") :: number
	local leader = Players:GetPlayerByUserId(leaderId)
	local la = leader and active[leader]
	if not leader or not la or la.BodyId ~= body.Name then
		return
	end
	if la.Partner then
		notify(player, Strings.AlreadyDuel)
		return
	end
	local tNow = now()
	local weight = Config.RarityWeight[body:GetAttribute("Rarity") :: string] or 1
	local profile = DataService.get(player)
	if not profile then
		return
	end

	local mode: string
	local sim: Types.PullSimState
	if areFriends(player, leader) then
		mode = "Help"
		local glove = Gauntlets[profile.Gauntlet] or Gauntlets.Starter
		local gain = (P.HitGain + P.HitGainPerStrength * (profile.Strength - 1))
			* glove.SpeedMult
			/ math.sqrt(weight)
			* Config.Coop.HelpShare
		sim = PullSim.new(profile.Strength, weight, gain, tNow, Random.new())
		sim.Progress = la.Sim.Progress
		notify(leader, string.format(Strings.HelpedBy, player.DisplayName))
	else
		-- cudze ciało w czasie ochrony: nie wolno
		local ownerId = body:GetAttribute("OwnerId") :: number
		if ownerId ~= 0 and ownerId ~= player.UserId and tNow < (body:GetAttribute("OwnerUntil") :: number) then
			notify(player, Strings.OwnerLocked)
			return
		end
		mode = "Duel"
		local leaderProfile = DataService.get(leader)
		local leaderStrength = if leaderProfile then leaderProfile.Strength else 1
		-- obaj zaczynają blisko środka liny
		local start = math.clamp(la.Sim.Progress, 0.5 - Config.Duel.StartRange, 0.5 + Config.Duel.StartRange)
		la.Sim.Progress = start
		la.Sim.Gain = duelGain(leader)
		la.Sim.ZoneWidth = PullSim.zoneWidth(leaderStrength)
		la.Sim.PerfectWidth = la.Sim.ZoneWidth * P.PerfectFraction
		sim = PullSim.new(profile.Strength, weight, duelGain(player), tNow, Random.new())
		sim.Progress = 1 - start
		notify(leader, string.format(Strings.DuelStarted, player.DisplayName))
	end

	la.Mode = mode
	la.Partner = player
	active[player] = {
		BodyId = body.Name,
		Body = body,
		Sim = sim,
		Seq = 0,
		SendTimer = 0,
		LastTap = tNow,
		Mode = mode,
		Partner = leader,
		Lead = false,
	}
	body:SetAttribute("Puller2Id", player.UserId)
	body:SetAttribute("Mode", mode)
	startPullPose(player, humanoid)
	sendState(player, active[player])
	Funnel.step(player, "PullStarted")
	sendState(leader, la)
end

-- Mega-Planeta ---------------------------------------------------------------------

local function megaPullers(): string
	local ids = {}
	for p, a in active do
		if a.Mode == "Mega" then
			table.insert(ids, tostring(p.UserId))
		end
	end
	return table.concat(ids, ",")
end

local function megaSync()
	local m = mega
	if not m then
		return
	end
	m.Body:SetAttribute("Progress", m.Progress)
	m.Body:SetAttribute("Pullers", megaPullers())
	for p, a in active do
		if a.Mode == "Mega" then
			a.Sim.Progress = m.Progress
			sendState(p, a)
		end
	end
end

-- Zabiera wszystkich z Mega-Planety. reason: "Success" | "Escaped"
local function megaEnd(reason: string)
	local m = mega
	if not m then
		return
	end
	mega = nil
	for p, a in active do
		if a.Mode == "Mega" then
			active[p] = nil
			restoreWalk(p)
			Remotes.event("PullEnded"):FireClient(p, reason, a.BodyId)
		end
	end
	local body = m.Body
	if not body.Parent then
		return
	end
	if reason == "Success" then
		local pos = BodyMotion.orbitPosition(body, now())
		Remotes.event("OrbCracked"):FireAllClients(pos, "Legendary", 0)
		Remotes.event("Notify"):FireAllClients(Strings.MegaDone)
		local M = Config.Mega
		for p, hits in m.Hits do
			if p.Parent and hits >= M.MinHitsForReward then
				local rarity = Roll.weighted(M.RewardChances, Config.RarityOrder, nil, BonusService.luck(p))
				RevealService.giveCreature(p, rarity)
			elseif p.Parent then
				notify(p, Strings.MegaTooFewHits)
			end
		end
	else
		Remotes.event("Notify"):FireAllClients(Strings.MegaEscaped)
	end
	body:Destroy()
end

-- EventService: nowa Mega-Planeta na niebie.
function PullService.megaStarted(body: Configuration)
	if mega then
		megaEnd("Escaped")
	end
	body:SetAttribute("FrozenPos", BodyMotion.orbitPosition(body, now()))
	mega = { Body = body, Progress = 0, Hits = {} }
end

-- EventService: czas minął.
function PullService.megaExpired()
	megaEnd("Escaped")
end

function PullService.megaActive(): boolean
	return mega ~= nil
end

local function megaJoin(player: Player, body: Configuration, root: BasePart, humanoid: Humanoid)
	local m = mega
	if not m or m.Body ~= body then
		return
	end
	local flat = Vector3.new(root.Position.X, 0, root.Position.Z)
	if flat.Magnitude > Config.Mega.MaxDistance then
		notify(player, Strings.TooFar)
		return
	end
	local profile = DataService.get(player)
	if not profile then
		return
	end
	local M = Config.Mega
	local tNow = now()
	-- wymagana siła rośnie z liczbą graczy na serwerze
	local needed = M.HitsPerPlayer * math.max(M.MinPlayersFactor, #Players:GetPlayers())
	local gain = (1 + M.StrengthBonus * (profile.Strength - 1)) / needed
	local sim = PullSim.new(profile.Strength, Config.RarityWeight.Rare, gain, tNow, Random.new())
	sim.Progress = m.Progress
	active[player] = {
		BodyId = body.Name,
		Body = body,
		Sim = sim,
		Seq = 0,
		SendTimer = 0,
		LastTap = tNow,
		Mode = "Mega",
		Partner = nil,
		Lead = false,
	}
	m.Hits[player] = m.Hits[player] or 0
	startPullPose(player, humanoid)
	megaSync()
end

local function megaTap(player: Player, a: Active, t: number)
	local m = mega
	if not m then
		return
	end
	local before = a.Sim.Progress
	local baseSpeed = a.Sim.Speed
	local result = PullSim.tap(a.Sim, t)
	-- wskaźnik nie przyspiesza w nieskończoność (dużo trafień w jednym ciągnięciu)
	a.Sim.Speed = math.min(a.Sim.Speed, PullSim.markerSpeed(Config.RarityWeight.Rare) * 1.6)
	if a.Sim.Speed < baseSpeed then
		a.Sim.Speed = baseSpeed
	end
	local delta = a.Sim.Progress - before
	if delta > 0 then
		m.Hits[player] = (m.Hits[player] or 0) + 1
		m.Progress = math.min(1, m.Progress + delta)
	end
	a.Sim.Progress = m.Progress -- pudło nie zabiera wspólnego postępu
	sendState(player, a, result)
	if m.Progress >= 1 then
		megaEnd("Success")
	else
		megaSync()
	end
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
	-- Mega-Planeta: można dołączyć zawsze (nagroda trafia od razu do stworków)
	local maybeMega = SpawnService.getBody(bodyId)
	if maybeMega and maybeMega:GetAttribute("Mega") then
		megaJoin(player, maybeMega, root, humanoid)
		return
	end
	if RevealService.hasOrb(player) or landing[player] then
		notify(player, Strings.CrackOrbFirst)
		return
	end
	local body = SpawnService.getBody(bodyId)
	if not body then
		return
	end
	local tNow = now()
	local state = body:GetAttribute("State")
	if state == "Pulling" then
		local frozen = body:GetAttribute("FrozenPos") :: Vector3
		if canReach(player, body, root, frozen) then
			join(player, body, humanoid)
		end
		return
	end
	if state ~= "Free" then
		notify(player, Strings.NotYours)
		return
	end
	local ownerId = body:GetAttribute("OwnerId") :: number
	local ownerUntil = body:GetAttribute("OwnerUntil") :: number
	if ownerId ~= 0 and ownerId ~= player.UserId and tNow < ownerUntil then
		notify(player, Strings.OwnerLocked)
		return
	end
	local pos = BodyMotion.orbitPosition(body, tNow)
	if not canReach(player, body, root, pos) then
		return
	end
	local profile = DataService.get(player) :: DataService.Profile
	local glove = Gauntlets[profile.Gauntlet] or Gauntlets.Starter

	local rarity = body:GetAttribute("Rarity") :: string
	local weight = Config.RarityWeight[rarity] or 1
	local strength = profile.Strength
	local gain = (P.HitGain + P.HitGainPerStrength * (strength - 1))
		* glove.SpeedMult
		* superGlove(player)
		/ math.sqrt(weight)
	local sim = PullSim.new(strength, weight, gain, tNow, Random.new())

	-- zamroź ciało w miejscu i oznacz jako ciągnięte
	body:SetAttribute("Angle0", BodyMotion.angleAt(body, tNow))
	body:SetAttribute("T0", tNow)
	body:SetAttribute("FrozenPos", pos)
	body:SetAttribute("State", "Pulling")
	body:SetAttribute("PullerId", player.UserId)
	body:SetAttribute("Puller2Id", 0)
	body:SetAttribute("Mode", "")
	body:SetAttribute("Progress", sim.Progress)

	active[player] = {
		BodyId = bodyId,
		Body = body,
		Sim = sim,
		Seq = 0,
		SendTimer = 0,
		LastTap = tNow,
		Mode = nil,
		Partner = nil,
		Lead = true,
	}
	startPullPose(player, humanoid)
	sendState(player, active[player])
	Funnel.step(player, "PullStarted")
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
	if a.Mode == "Mega" then
		megaTap(player, a, t)
		return
	end
	local before = a.Sim.Progress
	local result = PullSim.tap(a.Sim, t)
	local delta = a.Sim.Progress - before
	local partner = a.Partner
	local pa = partner and active[partner]

	if a.Mode == "Duel" and partner and pa then
		-- lina: ile ty zyskasz, tyle traci rywal
		pa.Sim.Progress = math.clamp(1 - a.Sim.Progress, 0, 1)
		sendState(player, a, result)
		sendState(partner, pa)
		publishProgress(a)
		if a.Sim.Progress >= 1 then
			endDuel(player, partner)
		elseif pa.Sim.Progress >= 1 then
			endDuel(partner, player)
		end
		return
	elseif a.Mode == "Help" and not a.Lead and partner and pa then
		-- pomocnik: trafienia dodają postęp właścicielowi, pudła nic mu nie zabierają
		local add = if delta > 0 then delta else 0
		pa.Sim.Progress = math.min(1, pa.Sim.Progress + add)
		a.Sim.Progress = pa.Sim.Progress
		pa.LastTap = math.max(pa.LastTap, t) -- pomoc też powstrzymuje wyrywanie się
		sendState(player, a, result)
		sendState(partner, pa)
		publishProgress(a)
		if pa.Sim.Progress >= 1 then
			finish(partner, "Success")
		end
		return
	end

	-- zwykłe ciągnięcie (albo właściciel, któremu ktoś pomaga)
	if pa and a.Mode == "Help" then
		pa.Sim.Progress = a.Sim.Progress
		sendState(partner :: Player, pa)
	end
	sendState(player, a, result)
	publishProgress(a)
	if a.Sim.Progress >= 1 then
		finish(player, "Success")
	elseif a.Sim.Progress <= 0 then
		finish(player, "Escaped")
	end
end

local function step(dt: number)
	local tNow = now()
	for player, a in active do
		if active[player] ~= a then
			continue -- zakończone w tej samej klatce
		end
		local root = getRoot(player)
		if not root or not a.Body.Parent then
			finish(player, "Cancelled")
			continue
		end
		local s = a.Sim
		-- nic nie klikasz = ciało powoli się wyrywa (nie w pojedynku i nie u pomocnika)
		if a.Lead and a.Mode ~= "Duel" and tNow - a.LastTap > P.DecayDelay then
			s.Progress = math.max(0, s.Progress - P.Decay * dt)
			local partner = a.Partner
			local pa = partner and active[partner]
			if pa then
				pa.Sim.Progress = s.Progress
			end
			if s.Progress <= 0 then
				finish(player, "Escaped")
				continue
			end
		end

		-- gracz odszedł za daleko od ciała
		local frozen = a.Body:GetAttribute("FrozenPos") :: Vector3
		local zone = Config.Zones[a.Body:GetAttribute("Zone") :: number]
		local slack = P.MaxDistanceSlack * (if player:GetAttribute("Pass_SuperGlove") then B.SuperGloveRange else 1)
		if (frozen - root.Position).Magnitude > zone.MaxDist + slack + 20 then
			if a.Lead then
				finish(player, "Cancelled")
			else
				PullService.leave(player)
			end
			continue
		end

		a.SendTimer += dt
		if a.SendTimer >= 1 / P.StateRate then
			a.SendTimer = 0
			sendState(player, a)
			if a.Lead then
				publishProgress(a)
			end
		end
	end
end

-- Gracz przerywa (Anuluj, wyjście, śmierć). Właściciel kończy ciągnięcie,
-- drugi gracz w parze tylko się odłącza.
function PullService.leave(player: Player)
	local a = active[player]
	if not a then
		return
	end
	if a.Mode == "Mega" then
		-- trafienia zostają policzone (nagroda, jeśli Mega-Planeta spadnie)
		release(player, "Cancelled")
		megaSync()
		return
	end
	if a.Lead then
		finish(player, "Cancelled")
		return
	end
	local partner = a.Partner
	local pa = partner and active[partner]
	if partner and pa then
		pa.Partner = nil
		pa.Mode = nil
		-- po pojedynku z linią w połowie właściciel ciągnie dalej zwyczajnie
		local profile = DataService.get(partner)
		local glove = Gauntlets[if profile then profile.Gauntlet else "Starter"] or Gauntlets.Starter
		local weight = Config.RarityWeight[a.Body:GetAttribute("Rarity") :: string] or 1
		local strength = if profile then profile.Strength else 1
		pa.Sim.Gain = (P.HitGain + P.HitGainPerStrength * (strength - 1))
			* glove.SpeedMult
			* superGlove(partner)
			/ math.sqrt(weight)
		a.Body:SetAttribute("Puller2Id", 0)
		a.Body:SetAttribute("Mode", "")
		sendState(partner, pa)
	end
	release(player, "Cancelled")
end

function PullService.start()
	Remotes.event("RequestPull").OnServerEvent:Connect(onRequest)
	Remotes.event("PullInput").OnServerEvent:Connect(onTap)
	Remotes.event("CancelPull").OnServerEvent:Connect(PullService.leave)
	RunService.Heartbeat:Connect(step)
	DataService.onLoaded(function(player, profile)
		player:SetAttribute("Shards", profile.Shards)
	end)

	local function hookCharacter(player: Player)
		player.CharacterRemoving:Connect(function()
			PullService.leave(player)
		end)
	end
	Players.PlayerAdded:Connect(hookCharacter)
	for _, p in Players:GetPlayers() do
		hookCharacter(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		PullService.leave(player)
		landing[player] = nil
		floating[player] = nil
		lastRequest[player] = nil
		if mega then
			mega.Hits[player] = nil
		end
		inputLimiter:remove(player)
		for key in friendCache do
			if string.find(key, tostring(player.UserId), 1, true) then
				friendCache[key] = nil
			end
		end
	end)
end

return PullService
