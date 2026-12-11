--!strict
-- Stworki u klienta: ekran odkrycia, lista stworków i "żywe" stworki na stojakach
-- (lekkie podskakiwanie i kołysanie, tylko te blisko kamery).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataController = require(script.Parent.DataController)
local RevealScreen = require(script.Parent.Parent.UI.RevealScreen)
local CreaturesPanel = require(script.Parent.Parent.UI.CreaturesPanel)
local Hud = require(script.Parent.Parent.UI.Hud)
local ShopPanel = require(script.Parent.Parent.UI.ShopPanel)

local CreatureController = {}

local ANIM_DISTANCE = 110

type Animated = { Home: CFrame, Phase: number, Scale: number }
local animated: { [Model]: Animated } = {}

local function track(model: Instance)
	if not model:IsA("Model") then
		return
	end
	-- poczekaj, aż model się wczyta (streaming)
	task.defer(function()
		if not model.Parent then
			return
		end
		local _, ext = model:GetBoundingBox()
		animated[model] = {
			Home = model:GetPivot(),
			Phase = math.random() * math.pi * 2,
			Scale = math.max(ext.Y, 1),
		}
	end)
end

local function animate()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local t = os.clock()
	for model, a in animated do
		if not model.Parent then
			animated[model] = nil
			continue
		end
		if (a.Home.Position - camPos).Magnitude > ANIM_DISTANCE then
			continue
		end
		local bob = math.abs(math.sin(t * 2.2 + a.Phase)) * 0.06 * a.Scale
		local sway = math.sin(t * 1.3 + a.Phase) * math.rad(6)
		model:PivotTo(a.Home * CFrame.new(0, bob, 0) * CFrame.Angles(0, sway, 0))
	end
end

local function sell(uid: string)
	Remotes.event("SellCreature"):FireServer(uid)
end

function CreatureController.init(gui: ScreenGui)
	DataController.init()
	RevealScreen.init(gui)
	CreaturesPanel.init(gui)
	Hud.init(gui, CreaturesPanel.toggle, ShopPanel.toggle)
	DataController.onChanged(CreaturesPanel.setData)

	Remotes.event("Reveal").OnClientEvent:Connect(function(uid: string, entry: Types.CreatureEntry, standIndex: number?)
		if typeof(uid) ~= "string" or typeof(entry) ~= "table" then
			return
		end
		-- chwila na efekt pęknięcia kuli
		task.delay(0.45, RevealScreen.show, uid, entry, standIndex, sell)
	end)

	CollectionService:GetInstanceAddedSignal("Creature"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("Creature"):Connect(function(inst)
		if inst:IsA("Model") then
			animated[inst] = nil
		end
	end)
	for _, inst in CollectionService:GetTagged("Creature") do
		track(inst)
	end
	RunService.PreRender:Connect(animate)
end

return CreatureController
