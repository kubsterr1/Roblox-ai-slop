--!strict
-- Sklep rękawic: lista rękawic z podglądem 3D, zasięgiem, szybkością i ceną.
-- Kupujesz po kolei; kupioną możesz założyć w każdej chwili.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gauntlets = require(ReplicatedStorage.Shared.Data.Gauntlets)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local GauntletBuilder = require(ReplicatedStorage.Shared.Builders.GauntletBuilder)
local Theme = require(script.Parent.Theme)

local ShopPanel = {}

local player = Players.LocalPlayer

local root: Frame
local list: ScrollingFrame
local scale: UIScale
local isOpen = false
local owned: { [string]: boolean } = {}
local spinners: { Model } = {}

local function sorted(): { Types.GauntletDef }
	local defs = {}
	for _, def in Gauntlets do
		table.insert(defs, def)
	end
	table.sort(defs, function(a, b)
		return a.Order < b.Order
	end)
	return defs
end

local function preview(parent: GuiObject, id: string)
	local vp = Theme.new("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(200, 190, 230),
		LightDirection = Vector3.new(-0.4, -1, -0.6),
		Parent = parent,
	})
	local model = GauntletBuilder.build(id)
	model:PivotTo(CFrame.Angles(math.pi, 0, 0))
	model.Parent = vp
	local cf, ext = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame =
		CFrame.lookAt(cf.Position + Vector3.new(0, 0.3, -1) * math.max(ext.X, ext.Y, ext.Z) * 2.6, cf.Position)
	camera.Parent = vp
	vp.CurrentCamera = camera
	table.insert(spinners, model)
end

local function row(def: Types.GauntletDef, previousOwned: boolean)
	local equipped = player:GetAttribute("Gauntlet") == def.Id
	local has = owned[def.Id] == true
	local cash = (player:GetAttribute("Cash") :: number?) or 0
	local r = Theme.new("Frame", {
		Name = def.Id,
		Size = UDim2.new(1, -12, 0, 96),
		BackgroundColor3 = Theme.Colors.Panel:Lerp(def.BeamColor, 0.22),
		LayoutOrder = def.Order,
		Parent = list,
	}, {
		Theme.corner(0.18),
		Theme.stroke(3, if equipped then Theme.Colors.Yellow else def.BeamColor),
	})
	local holder = Theme.new("Frame", {
		Position = UDim2.fromScale(0.01, 0.05),
		Size = UDim2.fromScale(0.9, 0.9),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1,
		Parent = r,
	})
	preview(holder, def.Id)
	Theme.label({
		Position = UDim2.fromScale(0.17, 0.08),
		Size = UDim2.fromScale(0.5, 0.36),
		Text = def.Name,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = r,
	})
	local info = string.format(Strings.ReachZone, def.MaxZone)
		.. "   ·   "
		.. string.format(Strings.PullSpeed, tostring(def.SpeedMult))
	Theme.label({
		Position = UDim2.fromScale(0.17, 0.52),
		Size = UDim2.fromScale(0.5, 0.28),
		Text = info,
		TextColor3 = def.BeamColor:Lerp(Color3.new(1, 1, 1), 0.5),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = r,
	})

	local text, color, action: (() -> ())?
	if equipped then
		text, color = Strings.Equipped, Theme.Colors.PanelLight
	elseif has then
		text, color = Strings.Equip, Theme.Colors.Blue
		action = function()
			Remotes.event("EquipGauntlet"):FireServer(def.Id)
		end
	elseif def.Price <= 0 then
		local G = Config.GravityGauntlet
		text, color = string.format(Strings.GravityNeeds, G.Rebirths), Theme.Colors.PanelLight
	elseif not previousOwned then
		text, color = "$" .. Format.short(def.Price), Theme.Colors.PanelLight
	else
		text = "$" .. Format.short(def.Price)
		color = if cash >= def.Price then Theme.Colors.GreenDark else Theme.Colors.PanelLight
		action = function()
			Remotes.event("BuyGauntlet"):FireServer(def.Id)
		end
	end
	local b = Theme.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.97, 0.5),
		Size = UDim2.fromScale(0.27, 0.6),
		BackgroundColor3 = color,
		AutoButtonColor = action ~= nil,
		Text = "",
		Parent = r,
	}, {
		Theme.corner(0.35),
		Theme.stroke(2),
	})
	Theme.label({
		Size = UDim2.fromScale(0.9, 0.7),
		Position = UDim2.fromScale(0.05, 0.15),
		Text = text,
		Parent = b,
	})
	if action then
		b.Activated:Connect(action)
	end
end

local function rebuild()
	table.clear(spinners)
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local prev = true
	for _, def in sorted() do
		row(def, prev)
		prev = owned[def.Id] == true
	end
end

function ShopPanel.init(gui: ScreenGui)
	root = Theme.new("Frame", {
		Name = "ShopPanel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.78),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	}, {
		Theme.corner(0.05),
		Theme.stroke(4),
		Theme.new("UISizeConstraint", { MaxSize = Vector2.new(820, 720) }),
	})
	scale = Theme.new("UIScale", { Scale = 1, Parent = root })
	Theme.label({
		Position = UDim2.fromScale(0.04, 0.02),
		Size = UDim2.fromScale(0.6, 0.085),
		Text = Strings.GloveShop,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = root,
	})
	local closeBtn = Theme.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.97, 0.022),
		Size = UDim2.fromScale(0.085, 0.085),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Theme.Colors.Red,
		Text = "",
		Parent = root,
	}, {
		Theme.corner(0.3),
		Theme.stroke(2),
	})
	Theme.label({ Size = UDim2.fromScale(1, 1), Text = "X", Parent = closeBtn })
	closeBtn.Activated:Connect(ShopPanel.close)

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
		Theme.new("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Theme.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }),
	})

	-- odśwież, gdy zmieni się kasa albo rękawica
	local function refreshIfOpen()
		if isOpen then
			rebuild()
		end
	end
	player:GetAttributeChangedSignal("Gauntlet"):Connect(refreshIfOpen)
	local lastCash = 0
	player:GetAttributeChangedSignal("Cash"):Connect(function()
		-- przebuduj tylko, gdy przekroczymy próg ceny (bez migania co sekundę)
		local cash = (player:GetAttribute("Cash") :: number?) or 0
		for _, def in Gauntlets do
			if def.Price > 0 and (lastCash < def.Price) ~= (cash < def.Price) then
				lastCash = cash
				refreshIfOpen()
				return
			end
		end
		lastCash = cash
	end)
	RunService.RenderStepped:Connect(function()
		if not isOpen then
			return
		end
		local cf = CFrame.Angles(math.pi, os.clock() * 1.2, 0)
		for _, m in spinners do
			m:PivotTo(cf)
		end
	end)
end

function ShopPanel.setData(snapshot: Types.DataSnapshot)
	owned = snapshot.OwnedGauntlets or {}
	if isOpen then
		rebuild()
	end
end

function ShopPanel.open()
	isOpen = true
	rebuild()
	root.Visible = true
	scale.Scale = 0.6
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function ShopPanel.close()
	isOpen = false
	root.Visible = false
end

function ShopPanel.toggle()
	if isOpen then
		ShopPanel.close()
	else
		ShopPanel.open()
	end
end

function ShopPanel.isOpen(): boolean
	return isOpen
end

return ShopPanel
