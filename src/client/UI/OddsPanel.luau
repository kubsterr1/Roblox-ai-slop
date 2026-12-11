--!strict
-- Tabela szans: dla każdej strefy procent każdej rzadkości (sumują się do 100),
-- liczone z TWOIM aktualnym szczęściem (rebirth, Luck x2), plus szansa na mutację.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Roll = require(ReplicatedStorage.Shared.Util.Roll)
local CreatureMath = require(ReplicatedStorage.Shared.Util.CreatureMath)
local Theme = require(script.Parent.Theme)
local Panel = require(script.Parent.Panel)

local OddsPanel = {}

local player = Players.LocalPlayer
local panel: Panel.Panel
local list: ScrollingFrame

local function pct(v: number): string
	if v >= 10 then
		return string.format("%.1f%%", v)
	elseif v >= 0.1 then
		return string.format("%.2f%%", v)
	end
	return string.format("%.3f%%", v)
end

local function oddsRow(title: string, color: Color3, chances: { [string]: number }, luck: number, order: number)
	local row = Theme.new("Frame", {
		Size = UDim2.new(1, -12, 0, 70),
		BackgroundColor3 = Theme.Colors.Panel:Lerp(color, 0.18),
		LayoutOrder = order,
		Parent = list,
	}, {
		Theme.corner(0.15),
		Theme.stroke(2, color),
	})
	Theme.label({
		Position = UDim2.fromScale(0.02, 0.05),
		Size = UDim2.fromScale(0.96, 0.38),
		Text = title,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	local chips = Theme.new("Frame", {
		Position = UDim2.fromScale(0.02, 0.5),
		Size = UDim2.fromScale(0.96, 0.42),
		BackgroundTransparency = 1,
		Parent = row,
	}, {
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0.01, 0),
		}),
	})
	local percents = Roll.percentages(chances, Config.RarityOrder, luck)
	for i, rarity in Config.RarityOrder do
		local v = percents[rarity]
		if not v then
			continue
		end
		Theme.label({
			Size = UDim2.fromScale(0.19, 1),
			Text = (Strings.Rarity[rarity] or rarity) .. " " .. pct(v),
			TextColor3 = Config.RarityColors[rarity] or Color3.new(1, 1, 1),
			LayoutOrder = i,
			Parent = chips,
		})
	end
end

local function line(text: string, color: Color3, order: number)
	Theme.label({
		Size = UDim2.new(1, -12, 0, 28),
		Text = text,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
		Parent = list,
	})
end

local function rebuild()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local luck = (player:GetAttribute("Luck") :: number?) or 1
	line(string.format(Strings.YourLuck, string.format("%.2f", luck)), Theme.Colors.Green, 1)
	local state = ReplicatedStorage:FindFirstChild("GameState")
	local eclipse = state ~= nil and state:GetAttribute("Weather") == "Eclipse"
	local mutation = CreatureMath.mutationChance(luck, eclipse) * 100
	line(string.format(Strings.MutationOdds, string.format("%.2f", mutation)), Color3.fromRGB(200, 190, 255), 2)
	for i, zone in Config.Zones do
		oddsRow(string.format(Strings.ZoneLabel, i, zone.Name), zone.Color, zone.Chances, luck, 10 + i)
	end
	oddsRow(Strings.MegaOdds, Theme.Colors.Yellow, Config.Mega.RewardChances, luck, 30)
	line(Strings.GoldenOdds, Config.Golden.Color, 40)
	line(Strings.DailyOdds, Config.RarityColors.Epic, 41)
end

function OddsPanel.init(gui: ScreenGui)
	panel = Panel.new(gui, "OddsPanel", Strings.OddsTitle, Theme.Colors.Blue)
	list = Theme.new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel.Body,
	}, {
		Theme.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		Theme.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }),
	})
	panel.OnOpen = rebuild
	player:GetAttributeChangedSignal("Luck"):Connect(function()
		if panel.IsOpen then
			rebuild()
		end
	end)
end

function OddsPanel.open()
	Panel.open(panel)
end

function OddsPanel.toggle()
	Panel.toggle(panel)
end

return OddsPanel
