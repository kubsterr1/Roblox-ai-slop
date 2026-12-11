--!strict
-- Duży przycisk PULL na telefonie/tablecie (przytrzymaj = ciągnij).

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Strings = require(game:GetService("ReplicatedStorage").Shared.Strings)
local Theme = require(script.Parent.Theme)

local PullButton = {}

function PullButton.init(gui: ScreenGui, onDown: () -> (), onUp: () -> ())
	local button = Theme.new("TextButton", {
		Name = "PullButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(0.97, 0.68),
		Size = UDim2.fromScale(0.2, 0.2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Text = "",
		Visible = UserInputService.TouchEnabled,
		Parent = gui,
	}, {
		Theme.new("UIAspectRatioConstraint", { AspectRatio = 1 }),
		Theme.corner(0.5),
		Theme.stroke(5),
		Theme.gradient(Theme.Colors.Pink, Theme.Colors.Blue, 135),
	})
	Theme.label({
		Name = "Label",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.4),
		Text = Strings.Pull,
		Parent = button,
	})
	local scale = Theme.new("UIScale", { Scale = 1, Parent = button })

	local down = false
	button.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			down = true
			TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 0.88 }):Play()
			onDown()
		end
	end)
	button.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			if down then
				down = false
				TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				onUp()
			end
		end
	end)
	UserInputService.LastInputTypeChanged:Connect(function(t)
		if t == Enum.UserInputType.Touch then
			button.Visible = true
		elseif t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Keyboard then
			button.Visible = false
		end
	end)
	return button
end

return PullButton
