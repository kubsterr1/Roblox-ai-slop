--!strict
-- Krótkie komunikaty na górze ekranu.

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local Toast = {}

local holder: Frame

function Toast.init(gui: ScreenGui)
	holder = Theme.new("Frame", {
		Name = "Toasts",
		ZIndex = 60,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.12),
		Size = UDim2.fromScale(0.5, 0.2),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Theme.new("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0.04, 0),
		}),
	})
end

function Toast.show(text: string, color: Color3?)
	if not holder then
		return
	end
	local label = Theme.label({
		Name = "Toast",
		Size = UDim2.fromScale(1, 0.3),
		Text = text,
		TextColor3 = color or Theme.Colors.Text,
		Parent = holder,
	})
	local scale = Theme.new("UIScale", { Scale = 0.6, Parent = label })
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(1.8, function()
		TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			TweenService:Create(stroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end
		task.wait(0.45)
		label:Destroy()
	end)
	-- maks. 3 naraz
	local items = holder:GetChildren()
	local labels = {}
	for _, c in items do
		if c:IsA("TextLabel") then
			table.insert(labels, c)
		end
	end
	if #labels > 3 then
		labels[1]:Destroy()
	end
end

return Toast
