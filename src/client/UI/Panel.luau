--!strict
-- Wspólne okno (tytuł, X, treść) dla nowych paneli: Indeks, Skrzynka, Rebirth, Sklep Robux...
-- Otwarcie jednego zamyka pozostałe.

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local Panel = {}
Panel.__index = Panel

export type Panel = {
	Root: Frame,
	Body: Frame,
	Title: TextLabel,
	IsOpen: boolean,
	OnOpen: (() -> ())?,
	OnClose: (() -> ())?,
	Scale: UIScale,
}

local all: { Panel } = {}
local openSound: () -> () = function() end

-- Dźwięk przy otwieraniu okna (ustawia SoundController przez ProgressController).
function Panel.setOpenSound(fn: () -> ())
	openSound = fn
end

function Panel.new(gui: ScreenGui, name: string, title: string, accent: Color3, size: Vector2?): Panel
	local s = size or Vector2.new(0.62, 0.78)
	local root = Theme.new("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(s.X, s.Y),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	}, {
		Theme.corner(0.05),
		Theme.stroke(4, accent),
		Theme.new("UISizeConstraint", { MaxSize = Vector2.new(820, 720) }),
	})
	local scale = Theme.new("UIScale", { Scale = 1, Parent = root })
	local titleLabel = Theme.label({
		Position = UDim2.fromScale(0.04, 0.02),
		Size = UDim2.fromScale(0.75, 0.085),
		Text = title,
		TextColor3 = accent:Lerp(Color3.new(1, 1, 1), 0.4),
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
	local body = Theme.new("Frame", {
		Name = "Body",
		Position = UDim2.fromScale(0.03, 0.13),
		Size = UDim2.fromScale(0.94, 0.84),
		BackgroundTransparency = 1,
		Parent = root,
	})
	local self: Panel = {
		Root = root,
		Body = body,
		Title = titleLabel,
		IsOpen = false,
		OnOpen = nil,
		OnClose = nil,
		Scale = scale,
	}
	closeBtn.Activated:Connect(function()
		Panel.close(self)
	end)
	table.insert(all, self)
	return self
end

function Panel.open(self: Panel)
	for _, other in all do
		if other ~= self and other.IsOpen then
			Panel.close(other)
		end
	end
	self.IsOpen = true
	openSound()
	if self.OnOpen then
		self.OnOpen()
	end
	self.Root.Visible = true
	self.Scale.Scale = 0.6
	TweenService:Create(self.Scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function Panel.close(self: Panel)
	if not self.IsOpen then
		return
	end
	self.IsOpen = false
	self.Root.Visible = false
	if self.OnClose then
		self.OnClose()
	end
end

function Panel.toggle(self: Panel)
	if self.IsOpen then
		Panel.close(self)
	else
		Panel.open(self)
	end
end

-- Duży przycisk z napisem (zwraca przycisk i etykietę).
function Panel.button(parent: Instance, text: string, color: Color3, props: Theme.Props?): (TextButton, TextLabel)
	local p: Theme.Props = {
		BackgroundColor3 = color,
		Text = "",
		Parent = parent,
	}
	if props then
		for k, v in props do
			p[k] = v
		end
	end
	local b = Theme.new("TextButton", p, { Theme.corner(0.35), Theme.stroke(3) })
	local label = Theme.label({
		Size = UDim2.fromScale(0.9, 0.7),
		Position = UDim2.fromScale(0.05, 0.15),
		Text = text,
		Parent = b,
	})
	return b, label
end

return Panel
