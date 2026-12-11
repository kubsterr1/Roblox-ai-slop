--!strict
-- Pasek napięcia u klienta.
-- Wskaźnik liczy klient (reaguje od razu, bez opóźnienia sieci) i wysyła jego pozycję 20×/s.
-- Serwer sprawdza, czy wskaźnik nie ruszył się szybciej niż pozwala fizyka, i sam liczy
-- zielone pole oraz postęp (serwer decyduje o wyniku).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PullSim = require(ReplicatedStorage.Shared.Util.PullSim)
local Strings = require(ReplicatedStorage.Shared.Strings)
local TensionBar = require(script.Parent.Parent.UI.TensionBar)
local Toast = require(script.Parent.Parent.UI.Toast)
local Theme = require(script.Parent.Parent.UI.Theme)

local PullController = {}

local IS_STUDIO = RunService:IsStudio()
local SEND_INTERVAL = 1 / 20

local sim: Types.PullSimState? = nil
local bodyId: string? = nil
local serverProgress = 0
local displayProgress = 0
local holding = false
local pendingRequest: number? = nil
local successCount = 0
local sendTimer = 0
-- ciała, których ciągnięcie już się skończyło (spóźnione pakiety PullState są ignorowane)
local finished: { [string]: boolean } = {}

local endedListeners: { (reason: string, id: string) -> () } = {}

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

function PullController.inZone(): boolean
	return sim ~= nil and PullSim.inZone(sim)
end

function PullController.onEnded(fn: (reason: string, id: string) -> ())
	table.insert(endedListeners, fn)
end

function PullController.setHolding(value: boolean)
	holding = value
	if sim then
		sim.Holding = value
	end
end

function PullController.request(id: string, holdNow: boolean)
	if PullController.isBusy() then
		return
	end
	pendingRequest = os.clock()
	holding = holdNow
	Remotes.event("RequestPull"):FireServer(id)
end

function PullController.cancel()
	if sim then
		Remotes.event("CancelPull"):FireServer()
	end
end

local function onState(packet: Types.PullStatePacket)
	if typeof(packet) ~= "table" then
		return
	end
	if finished[packet.BodyId] then
		return
	end
	if not sim or bodyId ~= packet.BodyId then
		-- nowe ciągnięcie
		bodyId = packet.BodyId
		pendingRequest = nil
		sendTimer = 0
		sim = {
			Indicator = packet.Indicator,
			Velocity = packet.Velocity,
			ZoneCenter = packet.ZoneCenter,
			ZoneTarget = packet.ZoneTarget,
			ZoneWidth = packet.ZoneWidth,
			ZoneSpeed = packet.ZoneSpeed,
			Progress = packet.Progress,
			Holding = holding,
		}
		serverProgress = packet.Progress
		displayProgress = packet.Progress
		TensionBar.show(successCount < 3)
		return
	end
	local s = sim :: Types.PullSimState
	-- zielone pole należy do serwera: delikatna korekta
	s.ZoneCenter += (packet.ZoneCenter - s.ZoneCenter) * 0.5
	s.ZoneTarget = packet.ZoneTarget
	s.ZoneSpeed = packet.ZoneSpeed
	s.ZoneWidth = packet.ZoneWidth
	-- serwer przyciął wskaźnik (np. po lagu): przyjmij jego wartość
	if math.abs(packet.Indicator - s.Indicator) > 0.25 then
		s.Indicator = packet.Indicator
		s.Velocity = 0
	end
	serverProgress = packet.Progress
end

local function onEnded(reason: string, id: string)
	if bodyId ~= id then
		return
	end
	finished[id] = true
	sim = nil
	bodyId = nil
	pendingRequest = nil
	holding = false
	local success = reason == "Success"
	if success then
		successCount += 1
		displayProgress = 1
		Toast.show(Strings.Pulled, Theme.Colors.Green)
	end
	TensionBar.hide(success)
	for _, fn in endedListeners do
		task.spawn(fn, reason, id)
	end
end

local function step(dt: number)
	local s = sim
	if not s then
		return
	end
	-- tylko w Studio: automatyczne granie paskiem (do testów i zrzutów ekranu)
	if IS_STUDIO and Players.LocalPlayer:GetAttribute("DebugAutoPull") then
		local aim = s.ZoneCenter - s.Velocity * 0.25
		PullController.setHolding(s.Indicator < aim)
	end
	PullSim.stepIndicator(s, dt)
	PullSim.stepZone(s, dt)

	sendTimer += dt
	if sendTimer >= SEND_INTERVAL then
		sendTimer = 0
		Remotes.event("PullInput"):FireServer(s.Indicator)
	end

	displayProgress += (serverProgress - displayProgress) * math.min(1, dt * 10)
	TensionBar.update(dt, s.Indicator, s.ZoneCenter, s.ZoneWidth, displayProgress)
end

function PullController.init(gui: ScreenGui)
	TensionBar.init(gui, PullController.cancel)
	Remotes.unreliable("PullState").OnClientEvent:Connect(onState)
	Remotes.event("PullEnded").OnClientEvent:Connect(onEnded)
	RunService.PreRender:Connect(step)
end

return PullController
