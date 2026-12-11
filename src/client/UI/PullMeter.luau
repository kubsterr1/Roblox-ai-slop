--!strict
-- Poziomy pasek mini-gry: wskaźnik jeździ lewo-prawo, zielone pole stoi w miejscu,
-- złoty środek = "Perfect". Nad nim pasek postępu, pod nim podpowiedź.

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Strings = require(game:GetService("ReplicatedStorage").Shared.Strings)
local Theme = require(script.Parent.Theme)

local PullMeter = {}

local GOLD = Color3.fromRGB(255, 215, 70)
local GREY = Color3.fromRGB(150, 140, 170)

local root: Frame
local zone: Frame
local perfect: Frame
local marker: Frame
local progressFill: Frame
local percent: TextLabel
local hint: TextLabel
local popup: TextLabel
local popupScale: UIScale
local modeLabel: TextLabel
local currentMode: string? = nil
local rootScale: UIScale
local visible = false
local shakeT = 0

local function isTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

function PullMeter.init(gui: ScreenGui, onCancel: () -> ())
	root = Theme.new("Frame", {
		Name = "PullMeter",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.86),
		Size = UDim2.fromScale(0.46, 0.2),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	}, {
		Theme.new("UIAspectRatioConstraint", { AspectRatio = 4.2 }),
		Theme.new("UISizeConstraint", { MaxSize = Vector2.new(640, 160) }),
	})
	rootScale = Theme.new("UIScale", { Scale = 1, Parent = root })

	-- pasek postępu (góra)
	local progressBg = Theme.new("Frame", {
		Name = "Progress",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.04),
		Size = UDim2.fromScale(0.8, 0.16),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.15,
		ClipsDescendants = true,
		Parent = root,
	}, {
		Theme.corner(0.5),
		Theme.stroke(3),
	})
	progressFill = Theme.new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0.15, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = progressBg,
	}, {
		Theme.corner(0.5),
		Theme.gradient(Theme.Colors.Pink, Theme.Colors.Yellow, 0),
	})
	percent = Theme.label({
		Name = "Percent",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.3, 0.9),
		Text = "15%",
		ZIndex = 3,
		Parent = progressBg,
	})

	-- tor wskaźnika
	local track = Theme.new("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromScale(1, 0.4),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.1,
		Parent = root,
	}, {
		Theme.corner(0.35),
		Theme.stroke(4),
	})
	local inner = Theme.new("Frame", {
		Name = "Inner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.96, 0.72),
		BackgroundTransparency = 1,
		Parent = track,
	})
	zone = Theme.new("Frame", {
		Name = "Zone",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.26, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = inner,
	}, {
		Theme.corner(0.3),
		Theme.gradient(Theme.Colors.Green, Theme.Colors.GreenDark, 90),
		Theme.stroke(2, Color3.new(1, 1, 1)),
	})
	perfect = Theme.new("Frame", {
		Name = "Perfect",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.32, 1),
		BackgroundColor3 = GOLD,
		ZIndex = 2,
		Parent = zone,
	}, {
		Theme.corner(0.3),
	})
	marker = Theme.new("Frame", {
		Name = "Marker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(0.025, 1.6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 4,
		Parent = inner,
	}, {
		Theme.corner(0.5),
		Theme.stroke(2, Color3.fromRGB(30, 10, 60)),
	})

	hint = Theme.label({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.76),
		Size = UDim2.fromScale(1, 0.18),
		Text = Strings.ClickInGreen,
		Parent = root,
	})

	-- "PERFECT!" / "NICE!" / "MISS!"
	popup = Theme.label({
		Name = "Popup",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, -0.02),
		Size = UDim2.fromScale(0.5, 0.3),
		Text = "",
		TextTransparency = 1,
		ZIndex = 5,
		Parent = root,
	})
	popupScale = Theme.new("UIScale", { Scale = 1, Parent = popup })

	-- "POJEDYNEK z X" / "Pomagasz X"
	modeLabel = Theme.label({
		Name = "Mode",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, -0.34),
		Size = UDim2.fromScale(0.8, 0.24),
		Text = "",
		Visible = false,
		Parent = root,
	})

	local cancelButton = Theme.new("TextButton", {
		Name = "Cancel",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(1.03, 0.5),
		Size = UDim2.fromScale(0.16, 0.26),
		BackgroundColor3 = Theme.Colors.Red,
		Font = Theme.Font,
		Text = Strings.Cancel,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Parent = root,
	}, {
		Theme.corner(0.4),
		Theme.stroke(2),
		Theme.new("UIPadding", {
			PaddingTop = UDim.new(0.15, 0),
			PaddingBottom = UDim.new(0.15, 0),
		}),
	})
	cancelButton.Activated:Connect(onCancel)
end

function PullMeter.show(showHint: boolean)
	if visible then
		return
	end
	visible = true
	root.Visible = true
	hint.Visible = showHint
	hint.Text = if isTouch() then Strings.TapInGreen else Strings.ClickInGreen
	popup.TextTransparency = 1
	rootScale.Scale = 0.3
	TweenService:Create(rootScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function PullMeter.hide(success: boolean)
	if not visible then
		return
	end
	visible = false
	local tween = TweenService:Create(
		rootScale,
		TweenInfo.new(if success then 0.35 else 0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In),
		{ Scale = 0 }
	)
	tween:Play()
	tween.Completed:Once(function()
		if not visible then
			root.Visible = false
		end
	end)
end

local FEEDBACK = {
	Perfect = { Text = "Perfect", Color = GOLD },
	Hit = { Text = "Nice", Color = Theme.Colors.Green },
	Miss = { Text = "Miss", Color = Theme.Colors.Red },
}

-- Krótki napis po kliknięciu.
function PullMeter.feedback(result: string)
	if result == "Miss" or result == "Stunned" then
		shakeT = 0.3
	end
	local f = FEEDBACK[result]
	if not f then
		return
	end
	popup.Text = Strings.TapResult[f.Text]
	popup.TextColor3 = f.Color
	popup.TextTransparency = 0
	popupScale.Scale = if result == "Perfect" then 1.5 else 1.2
	TweenService:Create(popupScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(popup, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.35), {
		TextTransparency = 1,
	}):Play()
	if result == "Perfect" or result == "Hit" then
		hint.Visible = false -- gracz już wie, o co chodzi
	end
end

-- Napis nad paskiem: pojedynek albo pomoc (nil = zwykłe ciągnięcie).
function PullMeter.setMode(mode: string?, rival: string?)
	if mode == currentMode and (mode == nil or modeLabel.Text ~= "") then
		return
	end
	currentMode = mode
	if mode == "Duel" then
		modeLabel.Text = string.format(Strings.DuelVs, rival or "?")
		modeLabel.TextColor3 = Theme.Colors.Red
	elseif mode == "Help" then
		modeLabel.Text = string.format(Strings.Helping, rival or "?")
		modeLabel.TextColor3 = Theme.Colors.Blue
	elseif mode == "Helped" then
		modeLabel.Text = string.format(Strings.HelpedBy, rival or "?")
		modeLabel.TextColor3 = Theme.Colors.Blue
	elseif mode == "Mega" then
		modeLabel.Text = Strings.EventNames.Mega
		modeLabel.TextColor3 = Theme.Colors.Yellow
	else
		modeLabel.Text = ""
	end
	modeLabel.Visible = mode ~= nil
	if mode then
		local s = modeLabel:FindFirstChildOfClass("UIScale") or Theme.new("UIScale", { Parent = modeLabel })
		s.Scale = 1.6
		TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

-- Wywoływane co klatkę w trakcie ciągnięcia.
function PullMeter.update(
	dt: number,
	markerPos: number,
	zoneCenter: number,
	zoneWidth: number,
	perfectWidth: number,
	progress: number,
	stunned: boolean
)
	if not visible then
		return
	end
	zone.Position = UDim2.fromScale(zoneCenter, 0.5)
	zone.Size = UDim2.fromScale(zoneWidth, 1)
	perfect.Size = UDim2.fromScale(perfectWidth / zoneWidth, 1)
	marker.Position = UDim2.fromScale(markerPos, 0.5)
	local d = math.abs(markerPos - zoneCenter)
	marker.BackgroundColor3 = if stunned
		then GREY
		elseif d <= perfectWidth / 2 then GOLD
		elseif d <= zoneWidth / 2 then Theme.Colors.Green
		else Color3.new(1, 1, 1)
	progressFill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
	percent.Text = string.format("%d%%", math.floor(progress * 100))
	-- po pudle pasek drży
	if shakeT > 0 then
		shakeT -= dt
		root.Rotation = math.sin(shakeT * 60) * 2
	else
		root.Rotation = 0
	end
end

return PullMeter
