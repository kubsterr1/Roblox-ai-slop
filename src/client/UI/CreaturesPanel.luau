--!strict
-- Lista stworków gracza: karta z podglądem 3D, zarobek, "Postaw"/"Zdejmij" i "Sprzedaj" (z potwierdzeniem).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Creatures = require(ReplicatedStorage.Shared.Data.Creatures)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local CreatureMath = require(ReplicatedStorage.Shared.Util.CreatureMath)
local Theme = require(script.Parent.Theme)
local CreatureView = require(script.Parent.CreatureView)

local CreaturesPanel = {}

local root: Frame
local list: ScrollingFrame
local empty: TextLabel
local scale: UIScale
local isOpen = false
local data: Types.DataSnapshot = { Inventory = {}, Stands = {}, StandCount = 0, OwnedGauntlets = {}, Index = {} }

local function standOf(uid: string): number?
	for key, u in data.Stands do
		if u == uid then
			return tonumber(key)
		end
	end
	return nil
end

local function smallButton(parent: Instance, text: string, color: Color3, x: number): (TextButton, TextLabel)
	local b = Theme.new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(x, 0.97),
		Size = UDim2.fromScale(0.44, 0.15),
		BackgroundColor3 = color,
		Text = "",
		Parent = parent,
	}, {
		Theme.corner(0.35),
		Theme.stroke(2),
	})
	local label = Theme.label({
		Size = UDim2.fromScale(0.9, 0.75),
		Position = UDim2.fromScale(0.05, 0.12),
		Text = text,
		Parent = b,
	})
	return b, label
end

local function card(uid: string, entry: Types.CreatureEntry, order: number)
	local def = Creatures.ById[entry.Id]
	if not def then
		return
	end
	local rarityColor = Config.RarityColors[def.Rarity] or Color3.new(1, 1, 1)
	local placed = standOf(uid)
	local c = Theme.new("Frame", {
		Name = uid,
		BackgroundColor3 = Theme.Colors.Panel:Lerp(rarityColor, 0.25),
		LayoutOrder = order,
		Parent = list,
	}, {
		Theme.corner(0.12),
		Theme.stroke(3, rarityColor),
	})
	local holder = Theme.new("Frame", {
		Position = UDim2.fromScale(0.05, 0.12),
		Size = UDim2.fromScale(0.9, 0.42),
		BackgroundTransparency = 1,
		Parent = c,
	})
	CreatureView.new(holder, entry.Id, entry.Size, entry.Mutation)
	Theme.label({
		Position = UDim2.fromScale(0.05, 0.02),
		Size = UDim2.fromScale(0.9, 0.11),
		Text = def.Name,
		Parent = c,
	})
	local extra = Strings.Sizes[entry.Size] or entry.Size
	if entry.Mutation ~= "" then
		extra ..= " · " .. (Strings.Mutations[entry.Mutation] or entry.Mutation)
	end
	Theme.label({
		Position = UDim2.fromScale(0.05, 0.55),
		Size = UDim2.fromScale(0.9, 0.08),
		Text = extra,
		TextColor3 = rarityColor:Lerp(Color3.new(1, 1, 1), 0.4),
		Parent = c,
	})
	Theme.label({
		Position = UDim2.fromScale(0.05, 0.64),
		Size = UDim2.fromScale(0.9, 0.09),
		Text = string.format(Strings.PerSecond, "$" .. Format.short(CreatureMath.earn(entry))),
		TextColor3 = Theme.Colors.Green,
		Parent = c,
	})
	if placed then
		Theme.label({
			Position = UDim2.fromScale(0.05, 0.73),
			Size = UDim2.fromScale(0.9, 0.07),
			Text = Strings.Placed,
			TextColor3 = Theme.Colors.Yellow,
			Parent = c,
		})
	end

	local placeBtn = smallButton(
		c,
		if placed then Strings.Remove else Strings.Place,
		if placed then Theme.Colors.PanelLight else Theme.Colors.GreenDark,
		0.26
	)
	placeBtn.Activated:Connect(function()
		if placed then
			Remotes.event("RemoveCreature"):FireServer(uid)
		else
			Remotes.event("PlaceCreature"):FireServer(uid)
		end
	end)
	local price = "$" .. Format.short(CreatureMath.sellPrice(entry))
	local sellBtn, sellLabel = smallButton(c, price, Theme.Colors.Red, 0.74)
	local armed = false
	sellBtn.Activated:Connect(function()
		if armed then
			Remotes.event("SellCreature"):FireServer(uid)
			return
		end
		-- pierwsze kliknięcie = "na pewno?"
		armed = true
		sellLabel.Text = string.format(Strings.Sell, "?")
		task.delay(2.5, function()
			armed = false
			if sellLabel.Parent then
				sellLabel.Text = price
			end
		end)
	end)
end

local function rebuild()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	-- sortuj: najpierw najlepiej zarabiające
	local uids = {}
	for uid in data.Inventory do
		table.insert(uids, uid)
	end
	table.sort(uids, function(a, b)
		return CreatureMath.earn(data.Inventory[a]) > CreatureMath.earn(data.Inventory[b])
	end)
	for i, uid in uids do
		card(uid, data.Inventory[uid], i)
	end
	empty.Visible = #uids == 0
end

function CreaturesPanel.init(gui: ScreenGui)
	root = Theme.new("Frame", {
		Name = "CreaturesPanel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.75),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	}, {
		Theme.corner(0.05),
		Theme.stroke(4),
		Theme.new("UISizeConstraint", { MaxSize = Vector2.new(900, 700) }),
	})
	scale = Theme.new("UIScale", { Scale = 1, Parent = root })
	Theme.label({
		Position = UDim2.fromScale(0.04, 0.02),
		Size = UDim2.fromScale(0.6, 0.09),
		Text = Strings.Creatures,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = root,
	})
	local closeBtn = Theme.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.97, 0.025),
		Size = UDim2.fromScale(0.09, 0.09),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Theme.Colors.Red,
		Text = "",
		Parent = root,
	}, {
		Theme.corner(0.3),
		Theme.stroke(2),
	})
	Theme.label({ Size = UDim2.fromScale(1, 1), Text = "X", Parent = closeBtn })
	closeBtn.Activated:Connect(CreaturesPanel.close)

	list = Theme.new("ScrollingFrame", {
		Name = "List",
		Position = UDim2.fromScale(0.03, 0.13),
		Size = UDim2.fromScale(0.94, 0.84),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = root,
	}, {
		Theme.new("UIGridLayout", {
			Name = "Grid",
			CellSize = UDim2.fromOffset(120, 176),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Theme.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }),
	})
	-- karty: 4 w rzędzie, wymiary w pikselach liczone z szerokości listy
	local grid = list:FindFirstChild("Grid") :: UIGridLayout
	local function resize()
		local w = math.floor((list.AbsoluteSize.X - 12 - 3 * 10) / 4)
		grid.CellSize = UDim2.fromOffset(w, math.floor(w / 0.68))
	end
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	empty = Theme.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.1),
		Text = Strings.NoCreatures,
		Parent = root,
	})
end

function CreaturesPanel.setData(snapshot: Types.DataSnapshot)
	data = snapshot
	if isOpen then
		rebuild()
	end
end

function CreaturesPanel.open()
	isOpen = true
	rebuild()
	root.Visible = true
	scale.Scale = 0.6
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function CreaturesPanel.close()
	isOpen = false
	root.Visible = false
end

function CreaturesPanel.toggle()
	if isOpen then
		CreaturesPanel.close()
	else
		CreaturesPanel.open()
	end
end

return CreaturesPanel
