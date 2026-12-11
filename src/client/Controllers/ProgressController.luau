--!strict
-- Długi postęp po stronie klienta: pasek wydarzeń, Indeks, Dzienna skrzynka, Rebirth
-- i przyciski do nich w HUD.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Theme = require(script.Parent.Parent.UI.Theme)
local Hud = require(script.Parent.Parent.UI.Hud)
local EventBanner = require(script.Parent.Parent.UI.EventBanner)
local IndexPanel = require(script.Parent.Parent.UI.IndexPanel)
local DailyPanel = require(script.Parent.Parent.UI.DailyPanel)
local RebirthPanel = require(script.Parent.Parent.UI.RebirthPanel)
local DataController = require(script.Parent.DataController)

local ProgressController = {}

-- Ikonki z kształtów (bez obrazków i emoji) -------------------------------------------

local function indexIcon(f: Frame)
	-- 2x2 kafelki w kolorach rzadkości
	local colors = {
		Config.RarityColors.Uncommon,
		Config.RarityColors.Rare,
		Config.RarityColors.Epic,
		Config.RarityColors.Legendary,
	}
	for i, c in colors do
		local x = (i - 1) % 2
		local y = (i - 1) // 2
		Theme.new("Frame", {
			Position = UDim2.fromScale(x * 0.55, y * 0.55),
			Size = UDim2.fromScale(0.45, 0.45),
			BackgroundColor3 = c,
			Parent = f,
		}, { Theme.corner(0.3) })
	end
end

local function chestIcon(f: Frame)
	local box = Theme.new("Frame", {
		Position = UDim2.fromScale(0, 0.2),
		Size = UDim2.fromScale(1, 0.75),
		BackgroundColor3 = Color3.fromRGB(190, 110, 50),
		Parent = f,
	}, { Theme.corner(0.2), Theme.stroke(1.5, Color3.fromRGB(60, 30, 10)) })
	Theme.new("Frame", {
		Position = UDim2.fromScale(0, 0.3),
		Size = UDim2.fromScale(1, 0.15),
		BackgroundColor3 = Theme.Colors.Yellow,
		BorderSizePixel = 0,
		Parent = box,
	})
end

local function supernovaIcon(f: Frame)
	for i, c in { Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 150, 60), Color3.fromRGB(255, 80, 160) } do
		local s = 1 - (i - 1) * 0.3
		Theme.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(s, s),
			BackgroundColor3 = c,
			ZIndex = i,
			Parent = f,
		}, { Theme.corner(0.5) })
	end
end

function ProgressController.init(gui: ScreenGui)
	EventBanner.init(gui)
	IndexPanel.init(gui)
	DailyPanel.init(gui)
	RebirthPanel.init(gui)
	DataController.onChanged(IndexPanel.setData)
	DataController.onChanged(DailyPanel.setData)

	Hud.sideButton(Strings.Index, Theme.Colors.Yellow, Color3.fromRGB(255, 140, 40), 1, indexIcon, IndexPanel.toggle)
	local dailyDot = Hud.sideButton(
		Strings.Daily,
		Color3.fromRGB(255, 190, 90),
		Color3.fromRGB(200, 90, 40),
		2,
		chestIcon,
		DailyPanel.toggle
	)
	DailyPanel.onAvailable(dailyDot)
	Hud.sideButton(
		Strings.Rebirth,
		Color3.fromRGB(255, 110, 200),
		Theme.Colors.PanelLight,
		3,
		supernovaIcon,
		RebirthPanel.toggle
	)
end

return ProgressController
