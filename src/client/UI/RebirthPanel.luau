--!strict
-- Rebirth "Supernova": co tracisz, co zostaje, co zyskujesz. Przycisk trzeba nacisnąć dwa razy.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Strings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Progression = require(ReplicatedStorage.Shared.Util.Progression)
local Theme = require(script.Parent.Theme)
local Panel = require(script.Parent.Panel)

local RebirthPanel = {}

local player = Players.LocalPlayer
local panel: Panel.Panel
local nowLabel: TextLabel
local costLabel: TextLabel
local button: TextButton
local buttonLabel: TextLabel
local armed = false

local ACCENT = Color3.fromRGB(255, 110, 200)

local function refresh()
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	local lit = (player:GetAttribute("Constellations") :: number?) or 0
	local cash = (player:GetAttribute("Cash") :: number?) or 0
	local price = Progression.rebirthPrice(rebirths)
	local mult = Progression.cashMult(rebirths, lit)
	nowLabel.Text = string.format(Strings.RebirthNow, rebirths, string.format("%.2g", mult))
	costLabel.Text = string.format(Strings.RebirthCost, Format.short(price))
	local can = cash >= price
	costLabel.TextColor3 = if can then Theme.Colors.Green else Theme.Colors.Red
	button.BackgroundColor3 = if not can then Theme.Colors.PanelLight elseif armed then Theme.Colors.Red else ACCENT
	button.AutoButtonColor = can
	buttonLabel.Text = if armed then Strings.AreYouSure else Strings.DoRebirth
end

function RebirthPanel.init(gui: ScreenGui)
	panel = Panel.new(gui, "RebirthPanel", Strings.RebirthTitle, ACCENT, Vector2.new(0.5, 0.66))
	-- ikonka supernowej: koncentryczne kręgi
	for i, c in { Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 150, 60), ACCENT } do
		local size = 0.26 - (i - 1) * 0.07
		Theme.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.14, 0.2),
			Size = UDim2.fromScale(size, size),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = c,
			ZIndex = i,
			Parent = panel.Body,
		}, { Theme.corner(0.5) })
	end
	nowLabel = Theme.label({
		Position = UDim2.fromScale(0.3, 0.05),
		Size = UDim2.fromScale(0.68, 0.13),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel.Body,
	})
	costLabel = Theme.label({
		Position = UDim2.fromScale(0.3, 0.2),
		Size = UDim2.fromScale(0.68, 0.12),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel.Body,
	})
	local lines: { { Text: string, Color: Color3 } } = {
		{ Text = Strings.RebirthGain, Color = Theme.Colors.Green },
		{ Text = Strings.RebirthKeep, Color = Theme.Colors.Blue },
		{ Text = Strings.RebirthLose, Color = Theme.Colors.Red },
	}
	for i, line in lines do
		Theme.label({
			Position = UDim2.fromScale(0.03, 0.38 + (i - 1) * 0.12),
			Size = UDim2.fromScale(0.94, 0.1),
			Text = line.Text,
			TextColor3 = line.Color,
			Parent = panel.Body,
		})
	end
	button, buttonLabel = Panel.button(panel.Body, Strings.DoRebirth, ACCENT, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.98),
		Size = UDim2.fromScale(0.5, 0.17),
	})
	button.Activated:Connect(function()
		local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
		local cash = (player:GetAttribute("Cash") :: number?) or 0
		if cash < Progression.rebirthPrice(rebirths) then
			return
		end
		if not armed then
			-- drugie naciśnięcie potwierdza (żeby nie zresetować się przez przypadek)
			armed = true
			refresh()
			task.delay(3, function()
				armed = false
				if panel.IsOpen then
					refresh()
				end
			end)
			return
		end
		armed = false
		Remotes.event("Rebirth"):FireServer()
		Panel.close(panel)
	end)
	panel.OnOpen = function()
		armed = false
		refresh()
	end
	for _, attr in { "Cash", "Rebirths", "Constellations" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if panel.IsOpen then
				refresh()
			end
		end)
	end
end

function RebirthPanel.toggle()
	Panel.toggle(panel)
end

return RebirthPanel
