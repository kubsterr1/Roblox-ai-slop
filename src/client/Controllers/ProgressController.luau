--!strict
-- Długi postęp i sklep po stronie klienta: pasek wydarzeń, Indeks, Dzienna skrzynka, Rebirth,
-- Sklep Robux, Tabela szans i przyciski do nich w HUD.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Theme = require(script.Parent.Parent.UI.Theme)
local Hud = require(script.Parent.Parent.UI.Hud)
local EventBanner = require(script.Parent.Parent.UI.EventBanner)
local IndexPanel = require(script.Parent.Parent.UI.IndexPanel)
local DailyPanel = require(script.Parent.Parent.UI.DailyPanel)
local PlaytimePanel = require(script.Parent.Parent.UI.PlaytimePanel)
local StarterOffer = require(script.Parent.Parent.UI.StarterOffer)
local RebirthPanel = require(script.Parent.Parent.UI.RebirthPanel)
local StorePanel = require(script.Parent.Parent.UI.StorePanel)
local OddsPanel = require(script.Parent.Parent.UI.OddsPanel)
local SettingsPanel = require(script.Parent.Parent.UI.SettingsPanel)
local Panel = require(script.Parent.Parent.UI.Panel)
local SoundController = require(script.Parent.SoundController)
local EffectsController = require(script.Parent.EffectsController)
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

local function giftIcon(f: Frame)
	local box = Theme.new("Frame", {
		Position = UDim2.fromScale(0.05, 0.35),
		Size = UDim2.fromScale(0.9, 0.62),
		BackgroundColor3 = Theme.Colors.Pink,
		Parent = f,
	}, { Theme.corner(0.18), Theme.stroke(1.5, Color3.fromRGB(90, 20, 70)) })
	Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(0.2, 1),
		BackgroundColor3 = Theme.Colors.Yellow,
		BorderSizePixel = 0,
		Parent = box,
	})
	Theme.new("Frame", {
		Position = UDim2.fromScale(0, 0.12),
		Size = UDim2.fromScale(1, 0.14),
		BackgroundColor3 = Color3.fromRGB(255, 170, 225),
		BorderSizePixel = 0,
		Parent = f,
	})
	for i = 0, 1 do
		Theme.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.34 + i * 0.32, 0.22),
			Size = UDim2.fromScale(0.3, 0.26),
			Rotation = if i == 0 then -25 else 25,
			BackgroundColor3 = Theme.Colors.Yellow,
			Parent = f,
		}, { Theme.corner(0.5) })
	end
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

local function oddsIcon(f: Frame)
	-- trzy słupki (procenty)
	for i, h in { 0.45, 0.75, 1 } do
		Theme.new("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale((i - 1) * 0.36, 1),
			Size = UDim2.fromScale(0.26, h),
			BackgroundColor3 = Config.RarityColors[Config.RarityOrder[i + 1]],
			Parent = f,
		}, { Theme.corner(0.3) })
	end
end

local function gearIcon(f: Frame)
	-- koło z "zębami" (cztery obrócone prostokąty)
	for i = 0, 3 do
		Theme.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 0.22),
			Rotation = i * 45,
			BackgroundColor3 = Color3.fromRGB(220, 225, 240),
			Parent = f,
		}, { Theme.corner(0.3) })
	end
	Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.62),
		BackgroundColor3 = Color3.fromRGB(220, 225, 240),
		ZIndex = 2,
		Parent = f,
	}, { Theme.corner(0.5) })
	Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.26, 0.26),
		BackgroundColor3 = Theme.Colors.PanelLight,
		ZIndex = 3,
		Parent = f,
	}, { Theme.corner(0.5) })
end

local function gemIcon(f: Frame)
	Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.75, 0.75),
		Rotation = 45,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = f,
	}, {
		Theme.corner(0.2),
		Theme.stroke(2),
		Theme.gradient(Color3.fromRGB(120, 255, 170), Color3.fromRGB(20, 150, 90), 90),
	})
end

-- Duży przycisk sklepu Robux po prawej (nad przyciskiem PULL).
local function storeButton(gui: ScreenGui)
	local b = Theme.new("TextButton", {
		Name = "StoreButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(0.985, 0.455),
		Size = UDim2.fromScale(0.1, 0.1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Text = "",
		Parent = gui,
	}, {
		Theme.corner(0.3),
		Theme.stroke(3),
		Theme.gradient(Color3.fromRGB(80, 230, 140), Theme.Colors.PanelLight, 135),
		Theme.new("UISizeConstraint", { MinSize = Vector2.new(58, 58) }),
	})
	local holder = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Parent = b,
	})
	gemIcon(holder)
	Theme.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.96),
		Size = UDim2.fromScale(0.95, 0.26),
		Text = Strings.Store,
		Parent = b,
	})
	b.Activated:Connect(StorePanel.toggle)
end

function ProgressController.init(gui: ScreenGui)
	EventBanner.init(gui)
	IndexPanel.init(gui)
	DailyPanel.init(gui)
	PlaytimePanel.init(gui)
	StarterOffer.init(gui)
	RebirthPanel.init(gui)
	DataController.onChanged(IndexPanel.setData)
	DataController.onChanged(DailyPanel.setData)
	OddsPanel.init(gui)
	StorePanel.init(gui, OddsPanel.open)
	DataController.onChanged(StorePanel.setData)
	storeButton(gui)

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
	local giftDot = Hud.sideButton(
		Strings.Gifts,
		Color3.fromRGB(255, 120, 210),
		Color3.fromRGB(150, 60, 190),
		3,
		giftIcon,
		PlaytimePanel.toggle
	)
	PlaytimePanel.onAvailable(giftDot)
	Hud.sideButton(
		Strings.Rebirth,
		Color3.fromRGB(255, 110, 200),
		Theme.Colors.PanelLight,
		4,
		supernovaIcon,
		RebirthPanel.toggle
	)
	Hud.sideButton(Strings.Odds, Theme.Colors.Blue, Theme.Colors.PanelLight, 5, oddsIcon, OddsPanel.toggle)

	-- dźwięk i ustawienia
	SoundController.init()
	Panel.setOpenSound(function()
		SoundController.play("Button", 1.1, 0.6)
	end)
	SettingsPanel.init(gui, function(settings)
		SoundController.setEnabled(settings.Sound, settings.Music)
		EffectsController.setLowQuality(settings.LowFx)
	end)
	DataController.onChanged(SettingsPanel.setData)
	Hud.sideButton(
		Strings.Settings,
		Color3.fromRGB(150, 160, 190),
		Theme.Colors.PanelLight,
		6,
		gearIcon,
		SettingsPanel.toggle
	)
end

return ProgressController
