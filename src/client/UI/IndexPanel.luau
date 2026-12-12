--!strict
-- Indeks stworków: wszystkie stworki pogrupowane w gwiazdozbiory. Odkryte mają podgląd 3D
-- i kropki odkrytych mutacji, nieodkryte to "???". Zapalony gwiazdozbiór = +10% kasy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Creatures = require(ReplicatedStorage.Shared.Data.Creatures)
local Progression = require(ReplicatedStorage.Shared.Util.Progression)
local Theme = require(script.Parent.Theme)
local Panel = require(script.Parent.Panel)
local CreatureView = require(script.Parent.CreatureView)

local IndexPanel = {}

local panel: Panel.Panel
local list: ScrollingFrame
local countLabel: TextLabel
local data: Types.DataSnapshot? = nil

local function card(parent: Instance, id: string, found: { [string]: boolean }?, order: number)
	local def = Creatures.ById[id]
	if not def then
		return
	end
	local color = Config.RarityColors[def.Rarity] or Color3.new(1, 1, 1)
	local c = Theme.new("Frame", {
		Name = id,
		BackgroundColor3 = if found then Theme.Colors.Panel:Lerp(color, 0.25) else Color3.fromRGB(25, 15, 45),
		LayoutOrder = order,
		Parent = parent,
	}, {
		Theme.corner(0.12),
		Theme.stroke(3, if found then color else Color3.fromRGB(90, 80, 120)),
	})
	local holder = Theme.new("Frame", {
		Position = UDim2.fromScale(0.05, 0.05),
		Size = UDim2.fromScale(0.9, 0.6),
		BackgroundTransparency = 1,
		Parent = c,
	})
	if found then
		CreatureView.new(holder, id, "Normal", "")
	else
		Theme.label({ Size = UDim2.fromScale(1, 0.6), Position = UDim2.fromScale(0, 0.2), Text = "?", Parent = holder })
	end
	Theme.label({
		Position = UDim2.fromScale(0.05, 0.66),
		Size = UDim2.fromScale(0.9, 0.15),
		Text = if found then def.Name else Strings.Unknown,
		TextColor3 = if found then Color3.new(1, 1, 1) else Color3.fromRGB(150, 140, 180),
		Parent = c,
	})
	-- kropki mutacji (kolorowe = odkryte)
	local dots = Theme.new("Frame", {
		Position = UDim2.fromScale(0.1, 0.83),
		Size = UDim2.fromScale(0.8, 0.1),
		BackgroundTransparency = 1,
		Parent = c,
	}, {
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0.04, 0),
		}),
	})
	for _, m in Config.Creatures.Mutations do
		local has = found ~= nil and found[m.Id] == true
		Theme.new("Frame", {
			Size = UDim2.fromScale(1, 1),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = if has then m.Color else Color3.fromRGB(60, 50, 90),
			Parent = dots,
		}, { Theme.corner(0.5) })
	end
end

local GAP = 6

local function section(name: string, members: { string }, order: number)
	-- szerokość listy minus marginesy sekcji, pasek przewijania i odstępy: 4 karty w rzędzie
	local inner = list.AbsoluteSize.X - 4 - 12 - 16 - 10
	local cellW = math.max(40, math.floor((inner - GAP * 3) / 4))
	local index = if data then data.Index else {}
	local lit = data ~= nil and data.Constellations ~= nil and (data.Constellations :: any)[name] == true
	local color = Config.Constellations.Colors[name] or Config.RarityColors.Secret
	local sec = Theme.new("Frame", {
		Name = name,
		Size = UDim2.new(1, -12, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Colors.PanelLight,
		BackgroundTransparency = if lit then 0.4 else 0.75,
		LayoutOrder = order,
		Parent = list,
	}, {
		Theme.corner(0.06),
		Theme.new("UIPadding", {
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 8),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		}),
		Theme.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }),
	})
	local found = 0
	for _, id in members do
		if index[id] then
			found += 1
		end
	end
	local header = Theme.new("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = sec,
	})
	Theme.label({
		Size = UDim2.fromScale(0.45, 1),
		Text = string.format("%s  %d/%d", name, found, #members),
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})
	if #members == 4 then
		Theme.label({
			Position = UDim2.fromScale(0.47, 0.15),
			Size = UDim2.fromScale(0.53, 0.7),
			Text = if lit then Strings.ConstellationDone else Strings.ConstellationBonus,
			TextColor3 = if lit then Theme.Colors.Yellow else Color3.fromRGB(200, 190, 240),
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = header,
		})
	end
	local grid = Theme.new("Frame", {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = sec,
	}, {
		Theme.new("UIGridLayout", {
			-- piksele, bo procentowa wysokość w ramce z AutomaticSize spada do 0
			CellSize = UDim2.fromOffset(cellW, math.floor(cellW / 0.8)),
			CellPadding = UDim2.fromOffset(GAP, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, id in members do
		card(grid, id, index[id], i)
	end
end

local function rebuild()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local index = if data then data.Index else {}
	local found = 0
	for _, def in Creatures.List do
		if index[def.Id] then
			found += 1
		end
	end
	countLabel.Text = string.format(Strings.Discovered, found, #Creatures.List)
	local order = table.clone(Config.Constellations.Order)
	table.insert(order, "Secret")
	for i, name in order do
		section(name, Progression.members(name), i)
	end
end

function IndexPanel.init(gui: ScreenGui)
	panel = Panel.new(gui, "IndexPanel", Strings.IndexTitle, Theme.Colors.Yellow)
	list = Theme.new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel.Body,
	}, {
		Theme.new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
		Theme.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }),
	})
	countLabel = Theme.label({
		Name = "Count",
		Size = UDim2.new(1, -12, 0, 26),
		Text = "",
		TextColor3 = Theme.Colors.Green,
		LayoutOrder = 0,
		Parent = list,
	})
	panel.OnOpen = rebuild
	panel.OnClose = function()
		-- podglądy 3D kosztują: czyścimy po zamknięciu
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
	end
end

function IndexPanel.setData(snapshot: Types.DataSnapshot)
	data = snapshot
	if panel.IsOpen then
		rebuild()
	end
end

function IndexPanel.toggle()
	Panel.toggle(panel)
end

return IndexPanel
