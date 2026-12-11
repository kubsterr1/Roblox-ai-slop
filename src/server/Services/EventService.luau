--!strict
-- Wydarzenia serwera: Deszcz planet (co pełną godzinę), Kosmiczna pogoda (losowo co ~20 min)
-- i Mega-Planeta (co 15 min). Stan trafia do atrybutów ReplicatedStorage.GameState,
-- więc UI klienta pokazuje prawdziwe czasy, także graczom, którzy dopiero weszli.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local BonusService = require(script.Parent.BonusService)
local SpawnService = require(script.Parent.SpawnService)
local PullService = require(script.Parent.PullService)

local EventService = {}

local E = Config.Events
local M = Config.Mega
local state: Configuration
local rng = Random.new()

local boughtRainUntil = 0 -- deszcz kupiony przez gracza (kamień 6)
local weatherUntil = 0
local nextWeather = 0
local nextMega = 0
local megaUntil = 0

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function announce(text: string)
	Remotes.event("Notify"):FireAllClients(text)
end

-- Deszcz planet: początek każdej godziny + ewentualnie kupiony.
local function updateRain(t: number)
	local hourStart = math.floor(t / 3600) * 3600
	local hourly = hourStart + E.RainDuration
	local untilT = math.max(if t < hourly then hourly else 0, boughtRainUntil)
	local was = (state:GetAttribute("RainUntil") :: number? or 0) > t
	state:SetAttribute("RainUntil", untilT)
	state:SetAttribute("NextRain", hourStart + 3600)
	BonusService.setEvent("Rain", if untilT > t then untilT else nil)
	if untilT > t and not was then
		announce(Strings.Events.Rain)
	end
end

-- Przedłuża deszcz planet (np. kupiony za Robux dla całego serwera).
function EventService.startRain(seconds: number, buyerName: string?)
	local t = now()
	boughtRainUntil = math.max(boughtRainUntil, t) + seconds
	if buyerName then
		announce(string.format(Strings.RainBoughtBy, buyerName))
	end
	updateRain(t)
end

function EventService.startWeather(kind: string)
	local t = now()
	weatherUntil = t + E.WeatherDuration
	for _, k in E.WeatherKinds do
		BonusService.setEvent(k, if k == kind then weatherUntil else nil)
	end
	state:SetAttribute("Weather", kind)
	state:SetAttribute("WeatherUntil", weatherUntil)
	if kind == "GoldenRain" then
		SpawnService.hurryGolden()
	end
	announce(Strings.Events[kind] or kind)
end

local function updateWeather(t: number)
	if weatherUntil > 0 and t >= weatherUntil then
		weatherUntil = 0
		state:SetAttribute("Weather", "")
		state:SetAttribute("WeatherUntil", 0)
	end
	if nextWeather == 0 then
		nextWeather = t + E.WeatherEvery + rng:NextNumber(-E.WeatherJitter, E.WeatherJitter)
	elseif t >= nextWeather then
		nextWeather = t + E.WeatherEvery + rng:NextNumber(-E.WeatherJitter, E.WeatherJitter)
		if #Players:GetPlayers() > 0 then
			EventService.startWeather(E.WeatherKinds[rng:NextInteger(1, #E.WeatherKinds)])
		end
	end
end

function EventService.startMega()
	local t = now()
	local body = SpawnService.spawnMega()
	PullService.megaStarted(body)
	megaUntil = t + M.Lifetime
	nextMega = t + M.Every
	state:SetAttribute("MegaUntil", megaUntil)
	state:SetAttribute("NextMega", nextMega)
	announce(Strings.Events.Mega)
end

local function updateMega(t: number)
	if nextMega == 0 then
		nextMega = t + M.FirstDelay
		state:SetAttribute("NextMega", nextMega)
	end
	if megaUntil > 0 then
		if not PullService.megaActive() then
			megaUntil = 0 -- ściągnięta przed czasem
		elseif t >= megaUntil then
			megaUntil = 0
			PullService.megaExpired()
		end
		if megaUntil == 0 then
			state:SetAttribute("MegaUntil", 0)
		end
	elseif t >= nextMega then
		if #Players:GetPlayers() > 0 then
			EventService.startMega()
		else
			nextMega = t + 30
			state:SetAttribute("NextMega", nextMega)
		end
	end
end

function EventService.start()
	state = Instance.new("Configuration")
	state.Name = "GameState"
	state:SetAttribute("RainUntil", 0)
	state:SetAttribute("NextRain", 0)
	state:SetAttribute("Weather", "")
	state:SetAttribute("WeatherUntil", 0)
	state:SetAttribute("MegaUntil", 0)
	state:SetAttribute("NextMega", 0)
	state.Parent = ReplicatedStorage

	-- tylko w Studio: ServerStorage.DebugEvent:Fire("Mega" | "Rain" | "Eclipse" | "GoldenRain" | "Supernova")
	if RunService:IsStudio() then
		local debug = Instance.new("BindableEvent")
		debug.Name = "DebugEvent"
		debug.Event:Connect(function(kind: string)
			if kind == "Mega" then
				EventService.startMega()
			elseif kind == "Rain" then
				EventService.startRain(E.RainDuration)
			elseif table.find(E.WeatherKinds, kind) then
				EventService.startWeather(kind)
			end
		end)
		debug.Parent = ServerStorage
	end

	task.spawn(function()
		while true do
			local t = now()
			updateRain(t)
			updateWeather(t)
			updateMega(t)
			task.wait(1)
		end
	end)
end

return EventService
