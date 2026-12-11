--!strict
-- Lewa strona: kasa (animowany licznik) i zarobek na sekundę.
-- Prawa dolna: przycisk "Stworki" (otwiera listę).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Strings)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Theme = require(script.Parent.Theme)

local Hud = {}

local player = Players.LocalPlayer

-- Okrągła "moneta" z kodu (bez obrazków).
local function coin(parent: Instance): Frame
	local c = Theme.new("Frame", {
		Name = "Coin",
		Size = UDim2.fromScale(1, 1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = parent,
	}, {
		Theme.corner(0.5),
		Theme.stroke(3, Color3.fromRGB(150, 100, 10)),
		Theme.gradient(Color3.fromRGB(255, 235, 110), Color3.fromRGB(255, 170, 30), 90),
	})
	Theme.label({
		Size = UDim2.fromScale(0.8, 0.8),
		Position = UDim2.fromScale(0.1, 0.1),
		Text = "$",
		Parent = c,
	})
	return c
end

function Hud.init(gui: ScreenGui, onCreatures: () -> ())
	local left = Theme.new("Frame", {
		Name = "HudLeft",
		Position = UDim2.fromScale(0.015, 0.3),
		Size = UDim2.fromScale(0.22, 0.075),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Theme.new("UISizeConstraint", { MaxSize = Vector2.new(330, 70), MinSize = Vector2.new(150, 34) }),
		Theme.new("UIAspectRatioConstraint", { AspectRatio = 4.4 }),
	})
	local cashBox = Theme.new("Frame", {
		Name = "Cash",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.1,
		Parent = left,
	}, {
		Theme.corner(0.45),
		Theme.stroke(3),
		Theme.new("UIPadding", {
			PaddingLeft = UDim.new(0.03, 0),
			PaddingTop = UDim.new(0.1, 0),
			PaddingBottom = UDim.new(0.1, 0),
		}),
	})
	coin(cashBox)
	local cashLabel = Theme.label({
		Name = "Amount",
		Position = UDim2.fromScale(0.27, 0),
		Size = UDim2.fromScale(0.7, 1),
		Text = "$0",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = cashBox,
	})
	local cashScale = Theme.new("UIScale", { Scale = 1, Parent = cashBox })
	local incomeLabel = Theme.label({
		Name = "Income",
		Position = UDim2.fromScale(0.08, 1.05),
		Size = UDim2.fromScale(0.85, 0.5),
		Text = "",
		TextColor3 = Theme.Colors.Green,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = left,
	})

	-- licznik kasy "dojeżdża" do prawdziwej wartości
	local shown = 0
	local target = 0
	local function onCash()
		local value = (player:GetAttribute("Cash") :: number?) or 0
		if value > target then
			cashScale.Scale = 1.12
			TweenService:Create(cashScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		target = value
	end
	player:GetAttributeChangedSignal("Cash"):Connect(onCash)
	onCash()
	RunService.RenderStepped:Connect(function(dt)
		if shown ~= target then
			local diff = target - shown
			shown += diff * math.min(1, dt * 8)
			if math.abs(target - shown) < 1 then
				shown = target
			end
			cashLabel.Text = "$" .. Format.short(math.floor(shown))
		end
	end)
	local function onIncome()
		local v = (player:GetAttribute("Income") :: number?) or 0
		incomeLabel.Text = if v > 0 then "+" .. string.format(Strings.PerSecond, "$" .. Format.short(v)) else ""
	end
	player:GetAttributeChangedSignal("Income"):Connect(onIncome)
	onIncome()

	-- przycisk "Stworki" (prawy dół, nad PULL na telefonie)
	local button = Theme.new("TextButton", {
		Name = "CreaturesButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(0.985, 0.97),
		Size = UDim2.fromScale(0.09, 0.09),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Text = "",
		Parent = gui,
	}, {
		Theme.corner(0.3),
		Theme.stroke(3),
		Theme.gradient(Theme.Colors.Pink, Theme.Colors.PanelLight, 135),
		Theme.new("UISizeConstraint", { MinSize = Vector2.new(56, 56) }),
	})
	-- ikonka: dwa oczka na kulce
	local face = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 220, 240),
		Parent = button,
	}, { Theme.corner(0.5) })
	for _, x in { 0.32, 0.68 } do
		Theme.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.45),
			Size = UDim2.fromScale(0.2, 0.26),
			BackgroundColor3 = Color3.fromRGB(30, 15, 50),
			Parent = face,
		}, { Theme.corner(0.5) })
	end
	Theme.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.96),
		Size = UDim2.fromScale(0.95, 0.26),
		Text = Strings.Creatures,
		Parent = button,
	})
	button.Activated:Connect(onCreatures)
end

return Hud
