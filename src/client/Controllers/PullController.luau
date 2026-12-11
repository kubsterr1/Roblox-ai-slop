--!strict
-- Pasek napięcia u klienta: lokalny podgląd (płynny) + korekta stanem z serwera.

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

local sim: Types.PullSimState? = nil
local bodyId: string? = nil
local serverProgress = 0
local displayProgress = 0
local holding = false
local pendingRequest: number? = nil
local successCount = 0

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
	if holding == value then
		return
	end
	holding = value
	if sim then
		sim.Holding = value
	end
	Remotes.event("PullInput"):FireServer(value)
end

function PullController.request(id: string, holdNow: boolean)
	if PullController.isBusy() then
		return
	end
	pendingRequest = os.clock()
	Remotes.event("RequestPull"):FireServer(id)
	holding = false
	if holdNow then
		PullController.setHolding(true)
	end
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
	if not sim or bodyId ~= packet.BodyId then
		-- nowe ciągnięcie
		bodyId = packet.BodyId
		pendingRequest = nil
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
	-- delikatna korekta w stronę serwera (serwer jest źródłem prawdy)
	s.Indicator += (packet.Indicator - s.Indicator) * 0.2
	s.ZoneCenter += (packet.ZoneCenter - s.ZoneCenter) * 0.5
	s.ZoneTarget = packet.ZoneTarget
	s.ZoneSpeed = packet.ZoneSpeed
	s.ZoneWidth = packet.ZoneWidth
	serverProgress = packet.Progress
end

local function onEnded(reason: string, id: string)
	if bodyId ~= id then
		return
	end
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
	PullSim.stepIndicator(s, dt)
	PullSim.stepZone(s, dt)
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
