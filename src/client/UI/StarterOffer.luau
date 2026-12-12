--!strict
-- Mała karta z paczką startową po samouczku. Nie zasłania gry, zamyka się sama i przyciskiem X.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Theme = require(script.Parent.Theme)
local Panel = require(script.Parent.Panel)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local StarterOffer = {}

local player = Players.LocalPlayer
local card: Frame
local token = 0
local shown = false

local function hide()
	token += 1
	card.Visible = false
end

local function show()
	if shown then
		return
	end
	local def = Config.Products.StarterPack
	if def.Id == 0 then
		return
	end
	shown = true
	card.Visible = true
	token += 1
	local mine = token
	task.delay(Config.StarterOffer.ShowSeconds, function()
		if mine == token then
			hide()
		end
	end)
end

function StarterOffer.init(gui: ScreenGui)
	local def = Config.Products.StarterPack
	local B = Config.Boosts
	card = Theme.new("Frame", {
		Name = "StarterOffer",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.985, 0.5),
		Size = UDim2.fromScale(0.23, 0.2),
		BackgroundColor3 = Theme.Colors.Panel,
		Visible = false,
		ZIndex = 15,
		Parent = gui,
	}, {
		Theme.corner(0.12),
		Theme.stroke(3.5, Color3.fromRGB(80, 230, 140)),
		Theme.new("UISizeConstraint", { MinSize = Vector2.new(190, 100), MaxSize = Vector2.new(360, 170) }),
	})
	Theme.label({
		Position = UDim2.fromScale(0.05, 0.05),
		Size = UDim2.fromScale(0.7, 0.24),
		Text = Strings.Products.StarterPack.Name,
		TextColor3 = Theme.Colors.Green,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 16,
		Parent = card,
	})
	Theme.label({
		Position = UDim2.fromScale(0.05, 0.31),
		Size = UDim2.fromScale(0.9, 0.27),
		Text = string.format(Strings.StarterOfferDesc, Format.short(B.StarterCash), B.StarterShards),
		TextColor3 = Color3.fromRGB(215, 205, 245),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 16,
		Parent = card,
	})
	local buy, buyLabel = Panel.button(card, string.format(Strings.RobuxPrice, def.Price), Theme.Colors.GreenDark, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(0.96, 0.93),
		Size = UDim2.fromScale(0.42, 0.34),
		ZIndex = 16,
	})
	buy.Activated:Connect(function()
		MarketplaceService:PromptProductPurchase(player, def.Id)
	end)
	local close = Theme.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.97, 0.05),
		Size = UDim2.fromScale(0.16, 0.2),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Theme.Colors.Red,
		Text = "",
		ZIndex = 16,
		Parent = card,
	}, { Theme.corner(0.3), Theme.stroke(2) })
	Theme.label({ Size = UDim2.fromScale(1, 1), Text = "X", ZIndex = 17, Parent = close })
	close.Activated:Connect(hide)

	-- cena z Roblox (jeśli już dostępna)
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(def.Id, Enum.InfoType.Product)
		end)
		if ok and info and typeof((info :: any).PriceInRobux) == "number" then
			buyLabel.Text = string.format(Strings.RobuxPrice, (info :: any).PriceInRobux)
		end
	end)

	player:GetAttributeChangedSignal("StarterOffer"):Connect(function()
		if player:GetAttribute("StarterOffer") == true then
			show()
		end
	end)
	if player:GetAttribute("StarterOffer") == true then
		show()
	end
	DataController.onChanged(function(snapshot: Types.DataSnapshot)
		if snapshot.StarterPackBought then
			hide()
		end
	end)
end

return StarterOffer
