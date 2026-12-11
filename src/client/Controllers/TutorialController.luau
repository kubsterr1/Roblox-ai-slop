--!strict
-- Samouczek w pierwszej minucie, prawie bez tekstu: skaczący znacznik nad celem
-- i jedno krótkie zdanie. Kroki: przyciągnij skałę -> rozbij kulę -> zbierz kasę
-- -> kup Magnet Glove. Kolejny krok wynika ze stanu gry, więc nic się nie "gubi".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Strings = require(ReplicatedStorage.Shared.Strings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gauntlets = require(ReplicatedStorage.Shared.Data.Gauntlets)
local Theme = require(script.Parent.Parent.UI.Theme)
local Panel = require(script.Parent.Parent.UI.Panel)
local BodyController = require(script.Parent.BodyController)
local PullController = require(script.Parent.PullController)
local DataController = require(script.Parent.DataController)

local TutorialController = {}

local player = Players.LocalPlayer
local marker: Part
local hint: TextLabel
local hintBox: Frame
local target: Vector3? = nil
local lift = 4
local finished = false
local lastText = ""

local function myBase(): Model?
	local map = Workspace:FindFirstChild("Map")
	local bases = map and map:FindFirstChild("Bases")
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

local function myOrb(base: Model?): Model?
	if not base then
		return nil
	end
	for _, c in base:GetChildren() do
		if c:IsA("Model") and c.Name == "Orb" and c:GetAttribute("OwnerId") == player.UserId then
			return c
		end
	end
	return nil
end

local function nearestBody(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local best: Vector3? = nil
	local bestDist = math.huge
	for _, v in BodyController.all() do
		if v.Data:GetAttribute("OwnerId") == player.UserId and v.Data:GetAttribute("State") == "Free" then
			local pos = v.Model:GetPivot().Position
			local d = if root then (pos - root.Position).Magnitude else 0
			if d < bestDist then
				bestDist = d
				best = pos
			end
		end
	end
	return best
end

local function setHint(text: string?)
	local t = text or ""
	hintBox.Visible = t ~= ""
	if t ~= lastText then
		lastText = t
		hint.Text = t
		if t ~= "" then
			local s = hintBox:FindFirstChildOfClass("UIScale") or Theme.new("UIScale", { Parent = hintBox })
			s.Scale = 0.6
			TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
end

local function finish()
	if finished then
		return
	end
	finished = true
	Remotes.event("TutorialDone"):FireServer()
	setHint(nil)
	target = nil
	marker:Destroy()
end

-- Co teraz pokazać? Zwraca tekst i cel (albo nil = nic).
local function currentStep(): (string?, Vector3?, number)
	local base = myBase()
	local orb = myOrb(base)
	if orb then
		return Strings.TutCrack, orb:GetPivot().Position, 5
	end
	if PullController.isActive() then
		return nil, nil, 0 -- w trakcie ciągnięcia gracz patrzy na pasek
	end
	local data = DataController.get()
	if next(data.Index) == nil then
		return Strings.TutPull, nearestBody(), 0
	end
	local cash = (player:GetAttribute("Cash") :: number?) or 0
	local owned: { [string]: boolean } = data.OwnedGauntlets
	local hasMagnet = false
	for id in owned do
		local def = Gauntlets[id]
		if def and def.Order >= Gauntlets.Magnet.Order then
			hasMagnet = true
		end
	end
	if hasMagnet then
		return "done", nil, 0
	end
	local pad = base and base:FindFirstChild("CollectPad") :: BasePart?
	if cash < Gauntlets.Magnet.Price then
		return Strings.TutCollect, if pad then pad.Position else nil, 3
	end
	local map = Workspace:FindFirstChild("Map")
	local world = map and map:FindFirstChild("World")
	local kiosk = world and world:FindFirstChild("GloveKiosk")
	local counter = kiosk and kiosk:FindFirstChild("Counter") :: BasePart?
	return Strings.TutGlove, if counter then counter.Position else nil, 6
end

local function build(gui: ScreenGui)
	marker = Instance.new("Part")
	marker.Name = "TutorialMarker"
	marker.Size = Vector3.one
	marker.Transparency = 1
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanQuery = false
	marker.CanTouch = false
	marker.Parent = Workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(70, 90)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = marker
	-- "strzałka": romb + kropka pod nim (z kształtów)
	Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.35),
		Size = UDim2.fromScale(0.6, 0.6),
		SizeConstraint = Enum.SizeConstraint.RelativeXX,
		Rotation = 45,
		BackgroundColor3 = Theme.Colors.Yellow,
		Parent = bb,
	}, { Theme.corner(0.15), Theme.stroke(3, Color3.fromRGB(120, 60, 0)) })
	Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.88),
		Size = UDim2.fromScale(0.22, 0.22),
		SizeConstraint = Enum.SizeConstraint.RelativeXX,
		BackgroundColor3 = Theme.Colors.Yellow,
		Parent = bb,
	}, { Theme.corner(0.5), Theme.stroke(2, Color3.fromRGB(120, 60, 0)) })

	hintBox = Theme.new("Frame", {
		Name = "TutorialHint",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.fromScale(0.42, 0.07),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.1,
		Visible = false,
		Parent = gui,
	}, {
		Theme.corner(0.4),
		Theme.stroke(3, Theme.Colors.Yellow),
		Theme.new("UISizeConstraint", { MinSize = Vector2.new(260, 34) }),
	})
	hint = Theme.label({
		Position = UDim2.fromScale(0.04, 0.12),
		Size = UDim2.fromScale(0.74, 0.76),
		Text = "",
		TextColor3 = Theme.Colors.Yellow,
		Parent = hintBox,
	})
	local skip = Panel.button(hintBox, Strings.TutSkip, Theme.Colors.PanelLight, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.97, 0.5),
		Size = UDim2.fromScale(0.18, 0.7),
	})
	skip.Activated:Connect(finish)
end

function TutorialController.init(gui: ScreenGui)
	task.spawn(function()
		if not player:GetAttribute("DataLoaded") then
			player:GetAttributeChangedSignal("DataLoaded"):Wait()
		end
		task.wait(1)
		if player:GetAttribute("TutorialDone") then
			return
		end
		build(gui)
		RunService.PreRender:Connect(function()
			if finished then
				return
			end
			if target then
				marker.Position = target + Vector3.new(0, lift + math.abs(math.sin(os.clock() * 4)) * 2, 0)
				marker.Transparency = 1
			end
			local bb = marker:FindFirstChildOfClass("BillboardGui")
			if bb then
				bb.Enabled = target ~= nil
			end
		end)
		while not finished do
			local text, pos, height = currentStep()
			if text == "done" then
				finish()
				break
			end
			setHint(text)
			target = pos
			-- nad ciałem na niebie znacznik musi być wyżej (ciała są duże)
			lift = if text == Strings.TutPull then 14 else height + 3
			task.wait(0.4)
		end
	end)
end

return TutorialController
