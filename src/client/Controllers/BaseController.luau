--!strict
-- Rzeczy w bazie i w hubie po stronie klienta:
-- * kupno następnego stojaka (podpowiedź przy zablokowanym stojaku, tylko we własnej bazie),
-- * trening siły (przycisk PODNIEŚ przy hantli, animacja hantli),
-- * sklep rękawic w hubie (lada otwiera okno sklepu),
-- * okienko "Witaj z powrotem" z kasą offline.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Economy = require(ReplicatedStorage.Shared.Util.Economy)
local Theme = require(script.Parent.Parent.UI.Theme)
local ShopPanel = require(script.Parent.Parent.UI.ShopPanel)
local Hud = require(script.Parent.Parent.UI.Hud)
local DataController = require(script.Parent.DataController)

local BaseController = {}

local player = Players.LocalPlayer
local T = Config.Training

local myBase: Model? = nil
local standPrompt: ProximityPrompt? = nil
local liftButton: TextButton
local holding = false
local lastRep = 0
local dumbbellHome: CFrame? = nil
local lift = 0 -- 0..1, wysokość podniesionej hantli
local displayHome: CFrame? = nil

local function findMyBase(): Model?
	local bases = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Bases")
	if not bases then
		return nil
	end
	for _, b in bases:GetChildren() do
		if b:GetAttribute("OwnerId") == player.UserId then
			return b :: Model
		end
	end
	return nil
end

-- Podpowiedź "Kup stojak" przy pierwszym zablokowanym stojaku.
local function updateStandPrompt()
	if standPrompt then
		standPrompt:Destroy()
		standPrompt = nil
	end
	local base = myBase
	local count = (player:GetAttribute("StandCount") :: number?) or Config.Stands.Start
	if not base or count >= Config.Stands.Max then
		return
	end
	local stands = base:FindFirstChild("Stands")
	local stand = stands and stands:FindFirstChild("Stand" .. (count + 1))
	local pad = stand and stand:FindFirstChild("Pad")
	if not pad then
		return
	end
	local price = Economy.standPrice(count + 1)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyStandPrompt"
	prompt.ActionText = Strings.BuyStand
	prompt.ObjectText = "$" .. Format.short(price)
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		Remotes.event("BuyStand"):FireServer()
	end)
	prompt.Parent = pad
	standPrompt = prompt
end

local function station(): (BasePart?, Model?)
	local base = myBase
	local st = base and base:FindFirstChild("TrainStation")
	local pad = st and st:FindFirstChild("Pad") :: BasePart?
	local dumbbell = st and st:FindFirstChild("Dumbbell") :: Model?
	return pad, dumbbell
end

local function nearStation(): boolean
	local pad = station()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return pad ~= nil and root ~= nil and (pad.Position - root.Position).Magnitude <= T.StationRadius
end

local function popPlusOne()
	local label = Theme.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.4, 0),
		Size = UDim2.fromScale(0.6, 0.45),
		Text = "+1",
		TextColor3 = Theme.Colors.Yellow,
		Parent = liftButton,
	})
	TweenService:Create(label, TweenInfo.new(0.6), {
		Position = label.Position - UDim2.fromScale(0, 0.6),
		TextTransparency = 1,
	}):Play()
	task.delay(0.6, label.Destroy, label)
end

local function rep()
	local now = os.clock()
	if now - lastRep < 1 / T.MaxPerSecond or not nearStation() then
		return
	end
	lastRep = now
	Remotes.event("Train"):FireServer()
	lift = 1
	popPlusOne()
	local s = liftButton:FindFirstChildOfClass("UIScale")
	if s then
		s.Scale = 0.9
		TweenService:Create(s, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end
end

local function buildLiftButton(gui: ScreenGui)
	liftButton = Theme.new("TextButton", {
		Name = "LiftButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.88),
		Size = UDim2.fromScale(0.16, 0.16),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		Parent = gui,
	}, {
		Theme.corner(0.5),
		Theme.stroke(4),
		Theme.gradient(Theme.Colors.Yellow, Color3.fromRGB(255, 140, 40), 90),
		Theme.new("UIScale", { Scale = 1 }),
		Theme.new("UISizeConstraint", { MinSize = Vector2.new(84, 84) }),
	})
	Theme.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.36),
		Text = Strings.Lift,
		Parent = liftButton,
	})
	liftButton.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			holding = true
			rep()
		end
	end)
	liftButton.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			holding = false
		end
	end)
	-- klawiatura / pad: F albo przycisk X (przytrzymanie = powtórki)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonX then
			if liftButton.Visible then
				holding = true
				rep()
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonX then
			holding = false
		end
	end)
end

local function onFrame(dt: number)
	local near = nearStation()
	liftButton.Visible = near
	if not near then
		holding = false
	end
	-- przytrzymanie = powtórki w stałym tempie
	if holding and os.clock() - lastRep >= 1 / T.HoldRate then
		rep()
	end
	-- hantla: szybko w górę, powoli w dół (tylko u ciebie)
	local _, dumbbell = station()
	if dumbbell and dumbbell.PrimaryPart then
		if not dumbbellHome then
			dumbbellHome = dumbbell:GetPivot()
		end
		lift = math.max(0, lift - dt * 3)
		local h = math.sin(lift * math.pi * 0.5) * 2.2
		dumbbell:PivotTo((dumbbellHome :: CFrame) * CFrame.new(0, h, 0) * CFrame.Angles(lift * 0.15, 0, 0))
	end
	-- wystawowa rękawica w hubie się obraca
	local kiosk = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("World")
	local display = kiosk and kiosk:FindFirstChild("GloveKiosk") and kiosk.GloveKiosk:FindFirstChild("Display")
	if display and display:IsA("Model") then
		if not displayHome then
			displayHome = display:GetPivot()
		end
		local t = os.clock()
		display:PivotTo(
			(displayHome :: CFrame) * CFrame.new(0, math.sin(t * 1.5) * 0.6, 0) * CFrame.Angles(0, t * 0.8, 0)
		)
	end
end

local function watchBase()
	local function check()
		local base = findMyBase()
		if base ~= myBase then
			myBase = base
			dumbbellHome = nil
			updateStandPrompt()
		elseif base and not (standPrompt and standPrompt.Parent) then
			-- stojak mógł się jeszcze nie wczytać (streaming): spróbuj ponownie
			updateStandPrompt()
		end
	end
	task.spawn(function()
		while true do
			check()
			task.wait(if myBase and standPrompt then 3 else 0.5)
		end
	end)
end

function BaseController.init(gui: ScreenGui)
	ShopPanel.init(gui)
	DataController.onChanged(ShopPanel.setData)
	buildLiftButton(gui)
	watchBase()
	player:GetAttributeChangedSignal("StandCount"):Connect(updateStandPrompt)

	-- lada sklepu w hubie (ProximityPrompt wywołuje Triggered też u klienta)
	task.spawn(function()
		local map = Workspace:WaitForChild("Map")
		local world = map:WaitForChild("World")
		local kiosk = world:WaitForChild("GloveKiosk")
		local prompt = kiosk:WaitForChild("Counter"):WaitForChild("ShopPrompt") :: ProximityPrompt
		prompt.Triggered:Connect(function()
			ShopPanel.open()
		end)
	end)

	Remotes.event("OfflineEarnings").OnClientEvent:Connect(function(amount: number, seconds: number)
		if typeof(amount) == "number" and typeof(seconds) == "number" then
			Hud.welcomeBack(gui, amount, seconds)
		end
	end)
	RunService.PreRender:Connect(onFrame)
end

return BaseController
