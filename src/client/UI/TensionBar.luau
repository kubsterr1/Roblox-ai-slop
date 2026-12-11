--!strict
-- Pionowy pasek napięcia: zielone pole, wskaźnik i postęp przyciągania.

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Strings = require(game:GetService("ReplicatedStorage").Shared.Strings)
local Theme = require(script.Parent.Theme)

local TensionBar = {}

local root: Frame
local zone: Frame
local zoneStroke: UIStroke
local marker: Frame
local progressFill: Frame
local percent: TextLabel
local hint: TextLabel
local cancelButton: TextButton
local rootScale: UIScale
local visible = false
local shakeT = 0

function TensionBar.init(gui: ScreenGui, onCancel: () -> ())
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	root = Theme.new("Frame", {
		Name = "TensionBar",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = if touch then UDim2.fromScale(0.8, 0.42) else UDim2.fromScale(0.9, 0.5),
		Size = UDim2.fromScale(0.16, 0.56),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	}, {
		Theme.new("UIAspectRatioConstraint", { AspectRatio = 0.42 }),
	})
	rootScale = Theme.new("UIScale", { Scale = 1, Parent = root })

	-- tło paska
	local bar = Theme.new("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(0.55, 0.86),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.15,
		ClipsDescendants = false,
		Parent = root,
	}, {
		Theme.corner(0.25),
		Theme.stroke(4),
	})
	local inner = Theme.new("Frame", {
		Name = "Inner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.95),
		BackgroundTransparency = 1,
		Parent = bar,
	})

	zone = Theme.new("Frame", {
		Name = "Zone",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 0.22),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = inner,
	}, {
		Theme.corner(0.3),
		Theme.gradient(Theme.Colors.Green, Theme.Colors.GreenDark, 90),
	})
	zoneStroke = Theme.stroke(2, Color3.new(1, 1, 1))
	zoneStroke.Parent = zone

	marker = Theme.new("Frame", {
		Name = "Marker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.35, 0.045),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
		Parent = inner,
	}, {
		Theme.corner(0.5),
		Theme.stroke(2, Color3.fromRGB(30, 10, 60)),
	})

	-- pasek postępu obok
	local progressBg = Theme.new("Frame", {
		Name = "Progress",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.28, 0.86),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.15,
		ClipsDescendants = true,
		Parent = root,
	}, {
		Theme.corner(0.4),
		Theme.stroke(3),
	})
	progressFill = Theme.new("Frame", {
		Name = "Fill",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.25),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = progressBg,
	}, {
		Theme.corner(0.4),
		Theme.gradient(Theme.Colors.Yellow, Theme.Colors.Pink, 90),
	})

	percent = Theme.label({
		Name = "Percent",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.06),
		Size = UDim2.fromScale(1.3, 0.07),
		Text = "25%",
		Parent = root,
	})
	hint = Theme.label({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, -0.01),
		Size = UDim2.fromScale(2.6, 0.07),
		Text = Strings.KeepInGreen,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = root,
	})

	cancelButton = Theme.new("TextButton", {
		Name = "Cancel",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromScale(0.7, 0.07),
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

function TensionBar.show(showHint: boolean)
	if visible then
		return
	end
	visible = true
	root.Visible = true
	hint.Visible = showHint
	rootScale.Scale = 0.3
	TweenService:Create(rootScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function TensionBar.hide(success: boolean)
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

-- Wywoływane co klatkę w trakcie ciągnięcia.
function TensionBar.update(dt: number, indicator: number, zoneCenter: number, zoneWidth: number, progress: number)
	if not visible then
		return
	end
	local inZone = math.abs(indicator - zoneCenter) <= zoneWidth / 2
	zone.Position = UDim2.fromScale(0.5, 1 - zoneCenter)
	zone.Size = UDim2.fromScale(1, zoneWidth)
	marker.Position = UDim2.fromScale(0.5, 1 - indicator)
	marker.BackgroundColor3 = if inZone then Theme.Colors.Green else Theme.Colors.Red
	zoneStroke.Thickness = if inZone then 4 else 2
	progressFill.Size = UDim2.fromScale(1, math.clamp(progress, 0, 1))
	percent.Text = string.format("%d%%", math.floor(progress * 100))
	-- poza polem pasek lekko drży
	if inZone then
		shakeT = 0
		root.Rotation = 0
	else
		shakeT += dt
		root.Rotation = math.sin(shakeT * 50) * 1.5
	end
end

return TensionBar
