--!strict
-- Sklep za Robux: boosty, paczka startowa, game passy, skórki wiązki i efekty kuli.
-- Ceny bierzemy z Roblox (GetProductInfo). Produkty wpływające na losowanie są ukryte,
-- gdy PolicyService tego wymaga (atrybut NoPaidRandom). Teksty bez presji.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Theme = require(script.Parent.Theme)
local Panel = require(script.Parent.Panel)
local Toast = require(script.Parent.Toast)

local StorePanel = {}

local player = Players.LocalPlayer
local panel: Panel.Panel
local list: ScrollingFrame
local data: Types.DataSnapshot? = nil
local prices: { [string]: number } = {} -- "P123" / "G123" -> cena z Roblox
local openOdds: () -> () = function() end

local ACCENT = Color3.fromRGB(80, 230, 140)

local KIND_COLORS: { [string]: Color3 } = {
	Boost = Color3.fromRGB(255, 200, 60),
	Pack = Color3.fromRGB(80, 230, 140),
	Pass = Color3.fromRGB(90, 190, 255),
	Skin = Color3.fromRGB(255, 110, 200),
	OrbFx = Color3.fromRGB(190, 120, 255),
}

local function fetchPrice(kind: string, id: number)
	local key = kind .. id
	if prices[key] or id == 0 then
		return
	end
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(
				id,
				if kind == "G" then Enum.InfoType.GamePass else Enum.InfoType.Product
			)
		end)
		if ok and info and typeof((info :: any).PriceInRobux) == "number" then
			prices[key] = (info :: any).PriceInRobux
		end
	end)
end

local function priceText(kind: string, id: number, fallback: number): string
	return string.format(Strings.RobuxPrice, prices[kind .. id] or fallback)
end

local function header(text: string, order: number)
	Theme.label({
		Size = UDim2.new(1, -12, 0, 34),
		Text = text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.Colors.Yellow,
		LayoutOrder = order,
		Parent = list,
	})
end

type CardInfo = {
	Key: string,
	Color: Color3,
	Desc: string,
	Button: string,
	ButtonColor: Color3,
	Order: number,
	Action: (() -> ())?,
	Extra: string?,
	ExtraButton: { Text: string, Action: () -> () }?,
}

local function card(info: CardInfo)
	local names = Strings.Products[info.Key]
	local c = Theme.new("Frame", {
		Name = info.Key,
		Size = UDim2.new(1, -12, 0, 84),
		BackgroundColor3 = Theme.Colors.Panel:Lerp(info.Color, 0.2),
		LayoutOrder = info.Order,
		Parent = list,
	}, {
		Theme.corner(0.18),
		Theme.stroke(3, info.Color),
	})
	-- ikonka: kolorowy klejnot z kodu
	local gem = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.07, 0.5),
		Size = UDim2.fromScale(0.5, 0.5),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Rotation = 45,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = c,
	}, {
		Theme.corner(0.2),
		Theme.stroke(2),
		Theme.gradient(info.Color, info.Color:Lerp(Color3.new(0, 0, 0), 0.4), 90),
	})
	gem.ZIndex = 2
	Theme.label({
		Position = UDim2.fromScale(0.14, 0.08),
		Size = UDim2.fromScale(0.5, 0.4),
		Text = if names then names.Name else info.Key,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = c,
	})
	Theme.label({
		Position = UDim2.fromScale(0.14, 0.52),
		Size = UDim2.fromScale(0.55, 0.32),
		Text = info.Desc,
		TextColor3 = Color3.fromRGB(215, 205, 245),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = c,
	})
	if info.Extra then
		Theme.label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.97, 0.02),
			Size = UDim2.fromScale(0.25, 0.22),
			Text = info.Extra,
			TextColor3 = Theme.Colors.Green,
			Parent = c,
		})
	end
	local b = Panel.button(c, info.Button, info.ButtonColor, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(0.97, 0.92),
		Size = UDim2.fromScale(0.22, 0.58),
		AutoButtonColor = info.Action ~= nil,
	})
	if info.Action then
		b.Activated:Connect(info.Action)
	end
	if info.ExtraButton then
		local extra = info.ExtraButton
		local e = Panel.button(c, extra.Text, Theme.Colors.Blue, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(0.74, 0.92),
			Size = UDim2.fromScale(0.12, 0.5),
		})
		e.Activated:Connect(extra.Action)
	end
end

local function buyProduct(def: Config.ProductDef)
	if def.Id == 0 then
		Toast.show(Strings.NotForSaleYet)
		return
	end
	MarketplaceService:PromptProductPurchase(player, def.Id)
end

local function buyPass(def: Config.PassDef)
	if def.Id == 0 then
		Toast.show(Strings.NotForSaleYet)
		return
	end
	MarketplaceService:PromptGamePassPurchase(player, def.Id)
end

local function sortedProducts(kind: string): { Config.ProductDef }
	local out = {}
	for _, def in Config.Products do
		if def.Kind == kind then
			table.insert(out, def)
		end
	end
	table.sort(out, function(a, b)
		return a.Order < b.Order
	end)
	return out
end

local function cosmeticCards(kind: string, owned: { [string]: boolean }, equipped: string, base: number)
	for _, def in sortedProducts(kind) do
		local names = Strings.Products[def.Key]
		local has = owned[def.Key] == true
		local info: CardInfo = {
			Key = def.Key,
			Color = KIND_COLORS[kind],
			Desc = if names then names.Desc else "",
			Button = priceText("P", def.Id, def.Price),
			ButtonColor = Theme.Colors.GreenDark,
			Order = base + def.Order,
			Action = function()
				buyProduct(def)
			end,
		}
		if has then
			local on = equipped == def.Key
			info.Button = if on then Strings.Equipped else Strings.Equip
			info.ButtonColor = if on then Theme.Colors.PanelLight else Theme.Colors.Blue
			info.Action = function()
				Remotes.event("EquipCosmetic"):FireServer(kind, if on then "" else def.Key)
			end
		end
		card(info)
	end
end

local function rebuild()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local restricted = player:GetAttribute("NoPaidRandom") == true
	local snapshot = data
	local now = Workspace:GetServerTimeNow()

	header(Strings.StoreBoosts, 0)
	for _, def in sortedProducts("Boost") do
		if def.Random and restricted then
			continue -- PolicyService: płatne losowania niedozwolone dla tego gracza
		end
		local names = Strings.Products[def.Key]
		local desc = if names then names.Desc else ""
		local extra: string? = nil
		local extraButton = nil
		if def.Key == "Luck2x" then
			local base = Config.Creatures.MutationChance * 100
			desc = string.format(desc, string.format("%g", base), string.format("%g", base * Config.Boosts.LuckMult))
			local untilT = (player:GetAttribute("LuckUntil") :: number?) or 0
			if untilT > now then
				extra = string.format(Strings.ActiveFor, Format.time(untilT - now))
			end
			extraButton = { Text = Strings.Odds, Action = openOdds }
		end
		card({
			Key = def.Key,
			Color = KIND_COLORS.Boost,
			Desc = desc,
			Button = priceText("P", def.Id, def.Price),
			ButtonColor = Theme.Colors.GreenDark,
			Order = def.Order,
			Action = function()
				buyProduct(def)
			end,
			Extra = extra,
			ExtraButton = extraButton,
		})
	end

	header(Strings.StorePacks, 100)
	for _, def in sortedProducts("Pack") do
		local bought = snapshot ~= nil and snapshot.StarterPackBought == true
		local names = Strings.Products[def.Key]
		card({
			Key = def.Key,
			Color = KIND_COLORS.Pack,
			Desc = if names then names.Desc else "",
			Button = if bought then Strings.Owned else priceText("P", def.Id, def.Price),
			ButtonColor = if bought then Theme.Colors.PanelLight else Theme.Colors.GreenDark,
			Order = 100 + def.Order,
			Action = if bought
				then nil
				else function()
					buyProduct(def)
				end,
		})
	end

	header(Strings.StorePasses, 200)
	local passes = {}
	for _, def in Config.Passes do
		table.insert(passes, def)
	end
	table.sort(passes, function(a, b)
		return a.Order < b.Order
	end)
	for _, def in passes do
		local owned = player:GetAttribute("Pass_" .. def.Key) == true
		local names = Strings.Products[def.Key]
		card({
			Key = def.Key,
			Color = KIND_COLORS.Pass,
			Desc = if names then names.Desc else "",
			Button = if owned then Strings.Owned else priceText("G", def.Id, def.Price),
			ButtonColor = if owned then Theme.Colors.PanelLight else Theme.Colors.GreenDark,
			Order = 200 + def.Order,
			Action = if owned
				then nil
				else function()
					buyPass(def)
				end,
		})
	end

	header(Strings.StoreSkins, 300)
	cosmeticCards(
		"Skin",
		if snapshot and snapshot.OwnedSkins then snapshot.OwnedSkins else {},
		(player:GetAttribute("Skin") :: string?) or "",
		300
	)
	header(Strings.StoreOrbFx, 400)
	cosmeticCards(
		"OrbFx",
		if snapshot and snapshot.OwnedOrbFx then snapshot.OwnedOrbFx else {},
		(player:GetAttribute("OrbFx") :: string?) or "",
		400
	)
end

function StorePanel.init(gui: ScreenGui, onOdds: () -> ())
	openOdds = onOdds
	panel = Panel.new(gui, "StorePanel", Strings.StoreTitle, ACCENT)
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
	panel.OnOpen = function()
		for _, def in Config.Products do
			fetchPrice("P", def.Id)
		end
		for _, def in Config.Passes do
			fetchPrice("G", def.Id)
		end
		rebuild()
		-- ceny przychodzą z opóźnieniem: odśwież raz po chwili
		task.delay(1.5, function()
			if panel.IsOpen then
				rebuild()
			end
		end)
	end
	local function refreshIfOpen()
		if panel.IsOpen then
			rebuild()
		end
	end
	for _, attr in { "Skin", "OrbFx", "LuckUntil", "NoPaidRandom" } do
		player:GetAttributeChangedSignal(attr):Connect(refreshIfOpen)
	end
	player.AttributeChanged:Connect(function(name)
		if string.sub(name, 1, 5) == "Pass_" then
			refreshIfOpen()
		end
	end)
end

function StorePanel.setData(snapshot: Types.DataSnapshot)
	data = snapshot
	if panel.IsOpen then
		rebuild()
	end
end

function StorePanel.toggle()
	Panel.toggle(panel)
end

return StorePanel
