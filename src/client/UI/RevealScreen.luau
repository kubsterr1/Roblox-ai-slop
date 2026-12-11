--!strict
-- Ekran odkrycia stworka: pełny ekran, obracający się stworek, nazwa, rzadkość, rozmiar,
-- mutacja i zarobek. Tap w tło = zostaw. Przycisk "Sprzedaj" sprzedaje od razu.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Creatures = require(ReplicatedStorage.Shared.Data.Creatures)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local CreatureMath = require(ReplicatedStorage.Shared.Util.CreatureMath)
local Theme = require(script.Parent.Theme)
local CreatureView = require(script.Parent.CreatureView)

local RevealScreen = {}

local AUTO_CLOSE = 6

local gui: ScreenGui
local current: Frame? = nil
local queue: { () -> () } = {}

local function close(frame: Frame)
	if current ~= frame then
		return
	end
	current = nil
	local scale = frame:FindFirstChildOfClass("UIScale")
	if scale then
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
			:Play()
	end
	task.delay(0.22, function()
		frame:Destroy()
		local nextShow = table.remove(queue, 1)
		if nextShow then
			nextShow()
		end
	end)
end

local function tag(parent: Instance, text: string, color: Color3, order: number)
	local box = Theme.new("Frame", {
		Name = "Tag",
		Size = UDim2.fromScale(0.3, 1),
		BackgroundColor3 = color,
		LayoutOrder = order,
		Parent = parent,
	}, {
		Theme.corner(0.4),
		Theme.stroke(2),
	})
	Theme.label({
		Size = UDim2.fromScale(0.9, 0.8),
		Position = UDim2.fromScale(0.05, 0.1),
		Text = text,
		Parent = box,
	})
end

local function show(uid: string, entry: Types.CreatureEntry, standIndex: number?, onSell: (uid: string) -> ())
	local def = Creatures.ById[entry.Id]
	if not def then
		return
	end
	local rarityColor = Config.RarityColors[def.Rarity] or Color3.new(1, 1, 1)

	local root = Theme.new("TextButton", {
		Name = "Reveal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(15, 5, 35),
		BackgroundTransparency = 0.25,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 50,
		Parent = gui,
	})
	local frame = Theme.new("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.9),
		BackgroundTransparency = 1,
		ZIndex = 51,
		Parent = root,
	}, {
		Theme.new("UIAspectRatioConstraint", { AspectRatio = 0.85 }),
	})
	local scale = Theme.new("UIScale", { Scale = 0.2, Parent = root })
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	current = root :: any

	-- promienie za stworkiem
	local rays = Theme.new("Frame", {
		Name = "Rays",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(1.1, 1.1),
		BackgroundTransparency = 1,
		Parent = frame,
	}, {
		Theme.new("UIAspectRatioConstraint", { AspectRatio = 1 }),
	})
	for i = 1, 8 do
		Theme.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.09, 1),
			Rotation = i * 22.5,
			BackgroundColor3 = rarityColor,
			BackgroundTransparency = 0.72,
			BorderSizePixel = 0,
			Parent = rays,
		}, {
			Theme.new("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Rotation = 90,
			}),
		})
	end

	-- stworek 3D
	local viewHolder = Theme.new("Frame", {
		Name = "ViewHolder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(0.75, 0.55),
		BackgroundTransparency = 1,
		Parent = frame,
	})
	local view = CreatureView.new(viewHolder, entry.Id, entry.Size, entry.Mutation)

	-- napisy
	local rarityLabel = Theme.label({
		Name = "Rarity",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.02),
		Size = UDim2.fromScale(0.8, 0.08),
		Text = string.upper(Strings.Rarity[def.Rarity] or def.Rarity),
		TextColor3 = rarityColor,
		Parent = frame,
	})
	if def.Rarity == "Mythic" or def.Rarity == "Secret" then
		Theme.new("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 160)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 220, 90)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 200, 255)),
			}),
			Parent = rarityLabel,
		})
		rarityLabel.TextColor3 = Color3.new(1, 1, 1)
	end
	Theme.label({
		Name = "Name",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.1),
		Size = UDim2.fromScale(0.95, 0.11),
		Text = def.Name,
		Parent = frame,
	})

	local tags = Theme.new("Frame", {
		Name = "Tags",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.72),
		Size = UDim2.fromScale(0.9, 0.06),
		BackgroundTransparency = 1,
		Parent = frame,
	}, {
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0.03, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	tag(tags, Strings.Sizes[entry.Size] or entry.Size, Theme.Colors.PanelLight, 1)
	if entry.Mutation ~= "" then
		tag(
			tags,
			Strings.Mutations[entry.Mutation] or entry.Mutation,
			CreatureMath.mutationColor(entry.Mutation) or Theme.Colors.Pink,
			2
		)
	end
	Theme.label({
		Name = "Earn",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.79),
		Size = UDim2.fromScale(0.7, 0.07),
		Text = string.format(Strings.PerSecond, "$" .. Format.short(CreatureMath.earn(entry))),
		TextColor3 = Theme.Colors.Green,
		Parent = frame,
	})
	if not standIndex then
		Theme.label({
			Name = "Full",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.665),
			Size = UDim2.fromScale(0.95, 0.045),
			Text = Strings.StandsFull,
			TextColor3 = Theme.Colors.Yellow,
			Parent = frame,
		})
	end

	-- przyciski
	local function button(text: string, color: Color3, x: number): TextButton
		local b = Theme.new("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(x, 0.88),
			Size = UDim2.fromScale(0.4, 0.09),
			BackgroundColor3 = color,
			Text = "",
			Parent = frame,
		}, {
			Theme.corner(0.35),
			Theme.stroke(3),
		})
		Theme.label({
			Size = UDim2.fromScale(0.9, 0.7),
			Position = UDim2.fromScale(0.05, 0.15),
			Text = text,
			Parent = b,
		})
		return b
	end
	local keep = button(Strings.Keep, Theme.Colors.GreenDark, 0.27)
	local sell =
		button(string.format(Strings.Sell, "$" .. Format.short(CreatureMath.sellPrice(entry))), Theme.Colors.Red, 0.73)

	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		rays.Rotation = t * 25
		CreatureView.setAngle(view, math.sin(t * 0.9) * 0.6)
	end)
	root.Destroying:Once(function()
		conn:Disconnect()
	end)

	local done = false
	local function finish(sold: boolean)
		if done then
			return
		end
		done = true
		if sold then
			onSell(uid)
		end
		close(root :: any)
	end
	keep.Activated:Connect(function()
		finish(false)
	end)
	sell.Activated:Connect(function()
		finish(true)
	end)
	root.Activated:Connect(function()
		-- tap w tło dopiero po chwili (żeby nie zamknąć przypadkiem klikaniem kuli)
		if os.clock() - t0 > 0.6 then
			finish(false)
		end
	end)
	task.delay(AUTO_CLOSE, finish, false)
end

function RevealScreen.init(screen: ScreenGui)
	gui = screen
end

function RevealScreen.show(uid: string, entry: Types.CreatureEntry, standIndex: number?, onSell: (uid: string) -> ())
	if current then
		table.insert(queue, function()
			show(uid, entry, standIndex, onSell)
		end)
		return
	end
	show(uid, entry, standIndex, onSell)
end

function RevealScreen.isOpen(): boolean
	return current ~= nil
end

return RevealScreen
