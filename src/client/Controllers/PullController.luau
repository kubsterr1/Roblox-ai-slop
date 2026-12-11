--!strict
-- Mini-gra przyciągania u klienta.
-- Wskaźnik liczy się z czasu (Util/PullSim), więc klient pokazuje go płynnie bez czekania na sieć.
-- Kliknięcie: klient od razu pokazuje wynik (przewidywanie) i wysyła czas kliknięcia;
-- serwer ocenia je sam i odsyła prawdziwy stan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PullSim = require(ReplicatedStorage.Shared.Util.PullSim)
local Strings = require(ReplicatedStorage.Shared.Strings)
local PullMeter = require(script.Parent.Parent.UI.PullMeter)
local Toast = require(script.Parent.Parent.UI.Toast)
local Theme = require(script.Parent.Parent.UI.Theme)

local PullController = {}

local IS_STUDIO = RunService:IsStudio()
local P = Config.Pull

local sim: Types.PullSimState? = nil
local bodyId: string? = nil
local displayProgress = 0
local pendingRequest: number? = nil
local successCount = 0
local sentTaps = 0 -- ile kliknięć wysłaliśmy w tym ciągnięciu
local lastTap = 0
-- ciała, których ciągnięcie już się skończyło (spóźnione pakiety są ignorowane)
local finished: { [string]: boolean } = {}

local endedListeners: { (reason: string, id: string) -> () } = {}
local tapListeners: { (result: string) -> () } = {}

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

function PullController.isActive(): boolean
	return sim ~= nil
end

function PullController.isBusy(): boolean
	return sim ~= nil or (pendingRequest ~= nil and os.clock() - pendingRequest < 0.6)
end

function PullController.getBodyId(): string?
	return bodyId
end

function PullController.getProgress(): number
	return displayProgress
end

-- false tuż po pudle (ciało się szarpie)
function PullController.inZone(): boolean
	return sim ~= nil and serverNow() >= sim.StunUntil
end

function PullController.onEnded(fn: (reason: string, id: string) -> ())
	table.insert(endedListeners, fn)
end

function PullController.onTap(fn: (result: string) -> ())
	table.insert(tapListeners, fn)
end

function PullController.request(id: string)
	if PullController.isBusy() then
		return
	end
	pendingRequest = os.clock()
	Remotes.event("RequestPull"):FireServer(id)
end

function PullController.cancel()
	if sim then
		Remotes.event("CancelPull"):FireServer()
	end
end

-- Kliknięcie w trakcie ciągnięcia.
function PullController.tap()
	local s = sim
	if not s then
		return
	end
	local t = serverNow()
	if t - lastTap < P.TapMinInterval then
		return
	end
	lastTap = t
	local result = PullSim.tap(s, t)
	if result == "Stunned" then
		PullMeter.feedback(result)
		return
	end
	sentTaps += 1
	Remotes.event("PullInput"):FireServer(t)
	PullMeter.feedback(result)
	for _, fn in tapListeners do
		task.spawn(fn, result)
	end
end

local function copyState(s: Types.PullSimState, packet: Types.PullStatePacket)
	s.ZoneCenter = packet.ZoneCenter
	s.ZoneWidth = packet.ZoneWidth
	s.PerfectWidth = packet.PerfectWidth
	s.Phase0 = packet.Phase0
	s.T0 = packet.T0
	s.Speed = packet.Speed
	s.Progress = packet.Progress
	s.StunUntil = packet.StunUntil
	s.Gain = packet.Gain
end

local function onState(packet: Types.PullStatePacket)
	if typeof(packet) ~= "table" or finished[packet.BodyId] then
		return
	end
	if not sim or bodyId ~= packet.BodyId then
		-- nowe ciągnięcie
		bodyId = packet.BodyId
		pendingRequest = nil
		sentTaps = 0
		lastTap = 0
		local s = {} :: any
		copyState(s, packet)
		sim = s
		displayProgress = packet.Progress
		PullMeter.show(successCount < 3)
		PullMeter.setMode(packet.Mode, packet.Rival)
		return
	end
	-- stan serwera, który nie zna jeszcze naszych ostatnich kliknięć, pomijamy
	-- (inaczej przewidywanie "cofałoby się")
	PullMeter.setMode(packet.Mode, packet.Rival)
	if packet.Seq < sentTaps then
		return
	end
	copyState(sim :: Types.PullSimState, packet)
end

local function onEnded(reason: string, id: string)
	if bodyId ~= id then
		return
	end
	finished[id] = true
	sim = nil
	bodyId = nil
	pendingRequest = nil
	local success = reason == "Success"
	if success then
		successCount += 1
		displayProgress = 1
		Toast.show(Strings.Pulled, Theme.Colors.Green)
	end
	PullMeter.hide(success)
	PullMeter.setMode(nil, nil)
	for _, fn in endedListeners do
		task.spawn(fn, reason, id)
	end
end

local function step(dt: number)
	local s = sim
	if not s then
		return
	end
	local t = serverNow()
	-- tylko w Studio: automatyczne klikanie (do testów i zrzutów ekranu)
	if IS_STUDIO and Players.LocalPlayer:GetAttribute("DebugAutoPull") then
		if PullSim.judge(s, t) == "Perfect" and t - lastTap > 0.3 then
			PullController.tap()
		end
	end
	displayProgress += (s.Progress - displayProgress) * math.min(1, dt * 12)
	PullMeter.update(
		dt,
		PullSim.markerAt(s, t),
		s.ZoneCenter,
		s.ZoneWidth,
		s.PerfectWidth,
		displayProgress,
		t < s.StunUntil
	)
end

function PullController.init(gui: ScreenGui)
	PullMeter.init(gui, PullController.cancel)
	Remotes.unreliable("PullState").OnClientEvent:Connect(onState)
	Remotes.event("PullEnded").OnClientEvent:Connect(onEnded)
	RunService.PreRender:Connect(step)
end

return PullController
