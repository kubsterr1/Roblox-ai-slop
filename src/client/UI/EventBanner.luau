--!strict
-- Pasek wydarzeń na górze ekranu: Deszcz planet, Kosmiczna pogoda i Mega-Planeta
-- z prawdziwym odliczaniem (czasy z ReplicatedStorage.GameState).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Theme = require(script.Parent.Theme)

local EventBanner = {}

local COLORS: { [string]: Color3 } = {
	Rain = Color3.fromRGB(90, 190, 255),
	Eclipse = Color3.fromRGB(255, 140, 40),
	GoldenRain = Config.Golden.Color,
	Supernova = Color3.fromRGB(255, 110, 200),
	Mega = Color3.fromRGB(255, 220, 70),
	Luck = Color3.fromRGB(120, 255, 160),
	MegaWait = Color3.fromRGB(200, 190, 240),
}

type Chip = { Frame: Frame, Label: TextLabel, Shown: boolean }

local holder: Frame
local chips: { [string]: Chip } = {}

local function chip(id: string, order: number): Chip
	local color = COLORS[id] or Color3.new(1, 1, 1)
	local f = Theme.new("Frame", {
		Name = id,
		Size = UDim2.fromScale(0.32, 1),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.15,
		LayoutOrder = order,
		Visible = false,
		Parent = holder,
	}, {
		Theme.corner(0.45),
		Theme.stroke(2.5, color),
	})
	local label = Theme.label({
		Position = UDim2.fromScale(0.05, 0.12),
		Size = UDim2.fromScale(0.9, 0.76),
		Text = "",
		TextColor3 = color,
		Parent = f,
	})
	return { Frame = f, Label = label, Shown = false }
end

local function set(c: Chip, visible: boolean, text: string?)
	if visible and text then
		c.Label.Text = text
	end
	if visible ~= c.Shown then
		c.Shown = visible
		c.Frame.Visible = visible
		if visible then
			local s = c.Frame:FindFirstChildOfClass("UIScale") or Theme.new("UIScale", { Parent = c.Frame })
			s.Scale = 0.5
			TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
end

local function update(state: Instance)
	local t = Workspace:GetServerTimeNow()
	local function num(name: string): number
		local v = state:GetAttribute(name)
		return if typeof(v) == "number" then v else 0
	end
	local rainUntil = num("RainUntil")
	set(chips.Rain, rainUntil > t, Strings.EventNames.Rain .. "  " .. Format.time(rainUntil - t))

	local weather = state:GetAttribute("Weather")
	local weatherUntil = num("WeatherUntil")
	for _, kind in Config.Events.WeatherKinds do
		local on = weather == kind and weatherUntil > t
		set(chips[kind], on, Strings.EventNames[kind] .. "  " .. Format.time(weatherUntil - t))
	end

	-- twój Luck x2 (prawdziwy czas do końca)
	local luckUntil = (Players.LocalPlayer:GetAttribute("LuckUntil") :: number?) or 0
	set(chips.Luck, luckUntil > t, Strings.EventNames.Luck .. "  " .. Format.time(luckUntil - t))

	local megaUntil = num("MegaUntil")
	local nextMega = num("NextMega")
	if megaUntil > t then
		set(chips.Mega, true, string.format(Strings.MegaNow, Format.time(megaUntil - t)))
		set(chips.MegaWait, false)
	else
		set(chips.Mega, false)
		set(chips.MegaWait, nextMega > t, string.format(Strings.NextMega, Format.time(nextMega - t)))
	end
end

function EventBanner.init(gui: ScreenGui)
	holder = Theme.new("Frame", {
		Name = "EventBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.065),
		Size = UDim2.fromScale(0.62, 0.045),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0.01, 0),
		}),
		Theme.new("UISizeConstraint", { MinSize = Vector2.new(320, 22) }),
	})
	local order = { "Mega", "Luck", "Rain", "Eclipse", "GoldenRain", "Supernova", "MegaWait" }
	for i, id in order do
		chips[id] = chip(id, i)
	end
	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild("GameState")
		while true do
			update(state)
			task.wait(0.25)
		end
	end)
end

return EventBanner
