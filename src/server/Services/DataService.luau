--!strict
-- Dane gracza zapisywane przez ProfileStore (blokada sesji, autozapis, zapis przy wyjściu).
-- Klucz "User_<UserId>" pozwala Roblox automatycznie usunąć dane na prośbę gracza (RTBF).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Strings = require(ReplicatedStorage.Shared.Strings)
local ProfileStore = require(script.Parent.Parent.Packages.ProfileStore)

export type Profile = {
	Cash: number,
	Shards: number,
	Strength: number,
	TrainXP: number, -- postęp do następnego poziomu siły
	Gauntlet: string,
	OwnedGauntlets: { [string]: boolean },
	OwnedSkins: { [string]: boolean },
	EquippedSkin: string,
	Inventory: { [string]: Types.CreatureEntry }, -- uid -> stworek
	Stands: { [string]: string }, -- indeks stojaka ("1".."20") -> uid
	StandCount: number,
	Uncollected: number, -- kasa czekająca na polu "Zbierz"
	NextUid: number,
	Index: { [string]: { [string]: boolean } }, -- odkryte stworki -> odkryte mutacje ("" = zwykły)
	Constellations: { [string]: boolean },
	Rebirths: number,
	DailyStreak: number,
	LastDailyClaim: number,
	LastOnline: number,
	ProcessedReceipts: { [string]: number }, -- PurchaseId -> kiedy nadano (os.time)
	OwnedOrbFx: { [string]: boolean },
	EquippedOrbFx: string,
	LuckUntil: number, -- Luck x2 działa do (os.time)
	StarterPackBought: boolean,
	ExtraStandsGiven: boolean,
	Settings: { [string]: any },
	TutorialDone: boolean,
	RedeemedCodes: { [string]: boolean },
	StarterOffersShown: number,
}

local TEMPLATE: Profile = {
	Cash = 0,
	Shards = 0,
	Strength = Config.Player.StartStrength,
	TrainXP = 0,
	Gauntlet = Config.Player.StartGauntlet,
	OwnedGauntlets = { [Config.Player.StartGauntlet] = true },
	OwnedSkins = {},
	EquippedSkin = "",
	Inventory = {},
	Stands = {},
	StandCount = Config.Stands.Start,
	Uncollected = 0,
	NextUid = 1,
	Index = {},
	Constellations = {},
	Rebirths = 0,
	DailyStreak = 0,
	LastDailyClaim = 0,
	LastOnline = 0,
	ProcessedReceipts = {},
	OwnedOrbFx = {},
	EquippedOrbFx = "",
	LuckUntil = 0,
	StarterPackBought = false,
	ExtraStandsGiven = false,
	Settings = {},
	TutorialDone = false,
	RedeemedCodes = {},
	StarterOffersShown = 0,
}

local DataService = {}

local store = ProfileStore.New(Config.Data.StoreName, TEMPLATE)
local sessions: { [Player]: any } = {}
local profiles: { [Player]: Profile } = {}
local loadedListeners: { (player: Player, profile: Profile, offlineSeconds: number) -> () } = {}

function DataService.get(player: Player): Profile?
	return profiles[player]
end

-- Wywoła fn dla każdego gracza, którego dane się wczytały (także już wczytanych).
-- offlineSeconds = ile sekund gracza nie było (0 dla nowego gracza).
function DataService.onLoaded(fn: (player: Player, profile: Profile, offlineSeconds: number) -> ())
	table.insert(loadedListeners, fn)
	for player, profile in profiles do
		task.spawn(fn, player, profile, 0)
	end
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
		OwnedGauntlets = profile.OwnedGauntlets,
		Index = profile.Index,
		Constellations = profile.Constellations,
		Rebirths = profile.Rebirths,
		DailyStreak = profile.DailyStreak,
		LastDailyClaim = profile.LastDailyClaim,
		OwnedSkins = profile.OwnedSkins,
		OwnedOrbFx = profile.OwnedOrbFx,
		StarterPackBought = profile.StarterPackBought,
		Settings = profile.Settings,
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

-- Odejmuje kasę, jeśli gracza na nią stać. Zwraca true przy sukcesie.
function DataService.spend(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or amount < 0 or profile.Cash < amount then
		return false
	end
	profile.Cash -= amount
	player:SetAttribute("Cash", profile.Cash)
	return true
end

-- Przyspiesz zapis (po zakupie za Robux), bez czekania na autozapis.
function DataService.saveSoon(player: Player)
	local session = sessions[player]
	if session then
		pcall(function()
			session:Save()
		end)
	end
end

function DataService.newUid(profile: Profile): string
	local uid = "c" .. profile.NextUid
	profile.NextUid += 1
	return uid
end

-- Atrybuty gracza czytane przez UI klienta.
function DataService.publish(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	player:SetAttribute("Cash", profile.Cash)
	player:SetAttribute("Strength", profile.Strength)
	player:SetAttribute("TrainXP", profile.TrainXP)
	player:SetAttribute("Gauntlet", profile.Gauntlet)
	player:SetAttribute("StandCount", profile.StandCount)
	player:SetAttribute("Rebirths", profile.Rebirths)
	player:SetAttribute("Shards", profile.Shards)
	local lit = 0
	for _, on in profile.Constellations do
		if on then
			lit += 1
		end
	end
	player:SetAttribute("Constellations", lit)
	player:SetAttribute("Skin", profile.EquippedSkin)
	player:SetAttribute("OrbFx", profile.EquippedOrbFx)
	player:SetAttribute("LuckUntil", profile.LuckUntil)
	player:SetAttribute("TutorialDone", profile.TutorialDone)
end

function DataService.addShards(player: Player, amount: number)
	local profile = profiles[player]
	if not profile then
		return
	end
	profile.Shards = math.max(0, profile.Shards + amount)
	player:SetAttribute("Shards", profile.Shards)
end

local function onAdded(player: Player)
	local session = store:StartSessionAsync("User_" .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not session then
		-- inny serwer trzyma dane albo Roblox ma awarię: lepiej wyrzucić niż zgubić postęp
		player:Kick(Strings.DataLoadFailed)
		return
	end
	session:AddUserId(player.UserId)
	session:Reconcile()
	session.OnSessionEnd:Connect(function()
		sessions[player] = nil
		profiles[player] = nil
		if player.Parent == Players then
			player:Kick(Strings.DataSessionEnded)
		end
	end)
	if player.Parent ~= Players then
		session:EndSession()
		return
	end
	local profile = session.Data :: Profile
	sessions[player] = session
	profiles[player] = profile

	local now = os.time()
	local offline = if profile.LastOnline > 0 then math.max(0, now - profile.LastOnline) else 0
	profile.LastOnline = now
	DataService.publish(player)
	player:SetAttribute("DataLoaded", true)
	for _, fn in loadedListeners do
		task.spawn(fn, player, profile, offline)
	end
	task.defer(DataService.sync, player)
end

function DataService.start()
	-- tylko w Studio: dodawanie kasy do testów (ServerStorage.DebugGiveCash:Fire(player, kwota))
	if RunService:IsStudio() then
		local debugCash = Instance.new("BindableEvent")
		debugCash.Name = "DebugGiveCash"
		debugCash.Event:Connect(function(player: Player, amount: number)
			DataService.addCash(player, amount)
		end)
		debugCash.Parent = ServerStorage
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, p in Players:GetPlayers() do
		task.spawn(onAdded, p)
	end
	-- ustawienia gracza (dźwięk, muzyka, słabsze efekty): tylko znane klucze typu boolean
	local SETTING_KEYS = { Sound = true, Music = true, LowFx = true }
	Remotes.event("SaveSettings").OnServerEvent:Connect(function(player: Player, key: unknown, value: unknown)
		local profile = profiles[player]
		if profile and typeof(key) == "string" and SETTING_KEYS[key] and typeof(value) == "boolean" then
			profile.Settings[key] = value
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		local session = sessions[player]
		local profile = profiles[player]
		if profile then
			profile.LastOnline = os.time()
		end
		if session then
			session:EndSession()
		end
	end)
	-- czas ostatniej obecności co minutę (na wypadek awarii serwera)
	task.spawn(function()
		while true do
			task.wait(60)
			local now = os.time()
			for _, profile in profiles do
				profile.LastOnline = now
			end
		end
	end)
end

return DataService
