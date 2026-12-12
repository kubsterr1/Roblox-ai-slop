--!strict
-- Lewa strona: kasa (animowany licznik) i zarobek na sekundę.
-- Prawa dolna: przycisk "Stworki" (otwiera listę).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SocialService = game:GetService("SocialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Economy = require(ReplicatedStorage.Shared.Util.Economy)
local Theme = require(script.Parent.Theme)

local Hud = {}

local player = Players.LocalPlayer
local sideRow: Frame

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

function Hud.init(gui: ScreenGui, onCreatures: () -> (), onShop: () -> ())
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

	-- przycisk "Sklep" nad "Stworkami"
	local shop = Theme.new("TextButton", {
		Name = "ShopButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(0.985, 0.865),
		Size = UDim2.fromScale(0.09, 0.09),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Text = "",
		Parent = gui,
	}, {
		Theme.corner(0.3),
		Theme.stroke(3),
		Theme.gradient(Theme.Colors.Blue, Theme.Colors.PanelLight, 135),
		Theme.new("UISizeConstraint", { MinSize = Vector2.new(56, 56) }),
	})
	local icon = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Parent = shop,
	})
	coin(icon)
	Theme.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.96),
		Size = UDim2.fromScale(0.95, 0.26),
		Text = Strings.Shop,
		Parent = shop,
	})
	shop.Activated:Connect(onShop)

	-- Na telefonie prawy dolny róg zajmuje przycisk skoku Robloxa: stawiamy oba przyciski
	-- obok niego (na lewo), większe, żeby łatwo było w nie trafić palcem.
	if UserInputService.TouchEnabled then
		local function place()
			local size = math.max(54, math.floor(gui.AbsoluteSize.Y * 0.09))
			for i, b in { button, shop } do
				b.SizeConstraint = Enum.SizeConstraint.RelativeXY
				b.Size = UDim2.fromOffset(size, size)
				b.Position = UDim2.new(1, -112 - (i - 1) * (size + 10), 1, -14)
			end
		end
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
		place()
	end

	-- siła z paskiem postępu treningu (pod zarobkiem)
	local strength = Theme.new("Frame", {
		Name = "Strength",
		Position = UDim2.fromScale(0.03, 1.6),
		Size = UDim2.fromScale(0.75, 0.62),
		BackgroundTransparency = 1,
		Parent = left,
	})
	local strengthLabel = Theme.label({
		Size = UDim2.fromScale(1, 0.62),
		Text = "",
		TextColor3 = Theme.Colors.Yellow,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = strength,
	})
	local barBack = Theme.new("Frame", {
		Position = UDim2.fromScale(0, 0.7),
		Size = UDim2.fromScale(0.85, 0.24),
		BackgroundColor3 = Theme.Colors.Panel,
		Parent = strength,
	}, { Theme.corner(0.5), Theme.stroke(1.5) })
	local barFill = Theme.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.Colors.Yellow,
		Parent = barBack,
	}, { Theme.corner(0.5) })
	local function onStrength()
		local level = (player:GetAttribute("Strength") :: number?) or 1
		local xp = (player:GetAttribute("TrainXP") :: number?) or 0
		strengthLabel.Text = string.format(Strings.Strength, level)
		local need = Economy.trainXPNeeded(level)
		barFill.Size = UDim2.fromScale(math.clamp(xp / need, 0, 1), 1)
	end
	player:GetAttributeChangedSignal("Strength"):Connect(onStrength)
	player:GetAttributeChangedSignal("TrainXP"):Connect(onStrength)
	onStrength()

	-- odłamki (nagroda za pojedynki i pomoc)
	local shardsLabel = Theme.label({
		Name = "Shards",
		Position = UDim2.fromScale(0.03, 2.3),
		Size = UDim2.fromScale(0.75, 0.42),
		Text = "",
		TextColor3 = Color3.fromRGB(190, 150, 255),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = left,
	})
	local function onShards()
		local n = (player:GetAttribute("Shards") :: number?) or 0
		shardsLabel.Text = if n > 0 then string.format(Strings.Shards, Format.short(n)) else ""
	end
	player:GetAttributeChangedSignal("Shards"):Connect(onShards)
	onShards()

	-- rząd małych przycisków pod statystykami (Indeks, Skrzynka, Rebirth, ...)
	sideRow = Theme.new("Frame", {
		Name = "SideButtons",
		Position = UDim2.fromScale(0.02, 2.95),
		Size = UDim2.fromScale(1.8, 1.2),
		BackgroundTransparency = 1,
		Parent = left,
	}, {
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0.03, 0),
		}),
	})

	-- zaproś znajomych + bonus za znajomych na serwerze
	local invite = Theme.new("TextButton", {
		Name = "InviteButton",
		Position = UDim2.fromScale(0.02, 4.3),
		Size = UDim2.fromScale(1.35, 0.55),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Text = "",
		Parent = left,
	}, {
		Theme.corner(0.4),
		Theme.stroke(2.5),
		Theme.gradient(Color3.fromRGB(90, 255, 140), Color3.fromRGB(20, 160, 120), 90),
	})
	local inviteLabel = Theme.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.7),
		Text = Strings.Invite,
		Parent = invite,
	})
	local function onFriends()
		local n = (player:GetAttribute("FriendCount") :: number?) or 0
		local pct = math.floor(n * Config.Friends.CashPerFriend * 100 + 0.5)
		inviteLabel.Text = if n > 0 then string.format(Strings.FriendsBonus, pct) else Strings.Invite
	end
	player:GetAttributeChangedSignal("FriendCount"):Connect(onFriends)
	onFriends()
	invite.Activated:Connect(function()
		local ok, can = pcall(function()
			return SocialService:CanSendGameInviteAsync(player)
		end)
		if ok and can then
			pcall(function()
				SocialService:PromptGameInvite(player)
			end)
		end
	end)
end

-- Mały kwadratowy przycisk w rzędzie pod statystykami. icon(frame) rysuje ikonkę z kształtów.
-- Zwraca funkcję, która pokazuje/chowa czerwoną kropkę ("coś czeka").
function Hud.sideButton(
	text: string,
	colorA: Color3,
	colorB: Color3,
	order: number,
	icon: (Frame) -> (),
	onClick: () -> ()
): (boolean) -> ()
	local b = Theme.new("TextButton", {
		Name = text,
		Size = UDim2.fromScale(1, 1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.new(1, 1, 1),
		LayoutOrder = order,
		Text = "",
		Parent = sideRow,
	}, {
		Theme.corner(0.3),
		Theme.stroke(2.5),
		Theme.gradient(colorA, colorB, 135),
	})
	local holder = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Parent = b,
	})
	icon(holder)
	Theme.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.97),
		Size = UDim2.fromScale(0.95, 0.27),
		Text = text,
		Parent = b,
	})
	local dot = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.9, 0.1),
		Size = UDim2.fromScale(0.28, 0.28),
		BackgroundColor3 = Theme.Colors.Red,
		Visible = false,
		ZIndex = 3,
		Parent = b,
	}, { Theme.corner(0.5), Theme.stroke(2) })
	b.Activated:Connect(onClick)
	return function(on: boolean)
		dot.Visible = on
	end
end

-- Okienko "Witaj z powrotem" z kasą zarobioną offline.
function Hud.welcomeBack(gui: ScreenGui, amount: number, seconds: number)
	local back = Theme.new("TextButton", {
		Name = "WelcomeBack",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(15, 5, 35),
		BackgroundTransparency = 0.35,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 40,
		Parent = gui,
	})
	local box = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.42, 0.42),
		BackgroundColor3 = Theme.Colors.Panel,
		Parent = back,
	}, {
		Theme.corner(0.08),
		Theme.stroke(4),
		Theme.new("UIAspectRatioConstraint", { AspectRatio = 1.5 }),
	})
	local scale = Theme.new("UIScale", { Scale = 0.3, Parent = box })
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	Theme.label({
		Position = UDim2.fromScale(0.05, 0.05),
		Size = UDim2.fromScale(0.9, 0.18),
		Text = Strings.WelcomeBack,
		Parent = box,
	})
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	Theme.label({
		Position = UDim2.fromScale(0.08, 0.26),
		Size = UDim2.fromScale(0.84, 0.12),
		Text = Strings.WhileAway .. string.format(" (%dh %02dm)", hours, minutes),
		TextColor3 = Color3.fromRGB(210, 200, 240),
		Parent = box,
	})
	Theme.label({
		Position = UDim2.fromScale(0.1, 0.4),
		Size = UDim2.fromScale(0.8, 0.25),
		Text = "+$" .. Format.short(amount),
		TextColor3 = Theme.Colors.Green,
		Parent = box,
	})
	local ok = Theme.new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.92),
		Size = UDim2.fromScale(0.5, 0.18),
		BackgroundColor3 = Theme.Colors.GreenDark,
		Text = "",
		Parent = box,
	}, {
		Theme.corner(0.35),
		Theme.stroke(3),
	})
	Theme.label({
		Size = UDim2.fromScale(0.9, 0.7),
		Position = UDim2.fromScale(0.05, 0.15),
		Text = Strings.Awesome,
		Parent = ok,
	})
	local function close()
		back:Destroy()
	end
	ok.Activated:Connect(close)
	back.Activated:Connect(close)
end

return Hud
