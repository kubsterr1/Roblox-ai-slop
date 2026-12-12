--!strict
-- Ustawienia: dźwięk, muzyka, słabsze efekty (dla słabych telefonów). Zapisywane w profilu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(script.Parent.Theme)
local Panel = require(script.Parent.Panel)

local SettingsPanel = {}

export type Settings = { Sound: boolean, Music: boolean, LowFx: boolean }

local panel: Panel.Panel
local current: Settings = {
	Sound = true,
	Music = true,
	-- domyślnie słabsze efekty na samym dotyku (telefony), pełne na komputerze
	LowFx = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,
}
local applyFn: (Settings) -> () = function(_: Settings) end
local buttons: { [string]: { Button: TextButton, Label: TextLabel } } = {}
local loaded = false

local ROWS: { { Key: string, Text: string } } = {
	{ Key = "Sound", Text = Strings.SettingSound },
	{ Key = "Music", Text = Strings.SettingMusic },
	{ Key = "LowFx", Text = Strings.SettingLowFx },
}

local function refresh()
	for key, b in buttons do
		local on = (current :: any)[key] == true
		b.Button.BackgroundColor3 = if on then Theme.Colors.GreenDark else Theme.Colors.PanelLight
		b.Label.Text = if on then Strings.On else Strings.Off
	end
end

function SettingsPanel.init(gui: ScreenGui, apply: (Settings) -> ())
	applyFn = apply
	panel = Panel.new(gui, "SettingsPanel", Strings.Settings, Theme.Colors.Blue, Vector2.new(0.42, 0.5))
	for i, row in ROWS do
		local y = 0.05 + (i - 1) * 0.23
		local rowLabel = Theme.label({
			Position = UDim2.fromScale(0.04, y),
			Size = UDim2.fromScale(0.6, 0.16),
			Text = row.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = panel.Body,
		})
		-- jednakowa wielkość napisów w każdym wierszu
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = 24
		cap.Parent = rowLabel
		local b, label = Panel.button(panel.Body, Strings.On, Theme.Colors.GreenDark, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.96, y - 0.02),
			Size = UDim2.fromScale(0.28, 0.19),
		})
		buttons[row.Key] = { Button = b, Label = label }
		b.Activated:Connect(function()
			local value = not (current :: any)[row.Key];
			(current :: any)[row.Key] = value
			Remotes.event("SaveSettings"):FireServer(row.Key, value)
			refresh()
			applyFn(current)
		end)
	end
	-- kody (np. z filmów na YouTube/TikTok)
	local codeY = 0.05 + #ROWS * 0.23 + 0.02
	local box = Theme.new("TextBox", {
		Name = "CodeBox",
		Position = UDim2.fromScale(0.04, codeY),
		Size = UDim2.fromScale(0.6, 0.19),
		BackgroundColor3 = Theme.Colors.PanelLight,
		Font = Theme.Font,
		PlaceholderText = Strings.CodePlaceholder,
		PlaceholderColor3 = Color3.fromRGB(190, 180, 230),
		Text = "",
		TextColor3 = Theme.Colors.Text,
		TextScaled = true,
		ClearTextOnFocus = false,
		Parent = panel.Body,
	}, { Theme.corner(0.3), Theme.stroke(2) })
	local boxCap = Instance.new("UITextSizeConstraint")
	boxCap.MaxTextSize = 24
	boxCap.Parent = box
	local redeem = Panel.button(panel.Body, Strings.Redeem, Theme.Colors.GreenDark, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.96, codeY),
		Size = UDim2.fromScale(0.28, 0.19),
	})
	local function send()
		if box.Text ~= "" then
			Remotes.event("RedeemCode"):FireServer(box.Text)
			box.Text = ""
		end
	end
	redeem.Activated:Connect(send)
	box.FocusLost:Connect(function(enter)
		if enter then
			send()
		end
	end)
	panel.OnOpen = refresh
	applyFn(current)
end

function SettingsPanel.setData(snapshot: Types.DataSnapshot)
	if loaded or not snapshot.Settings then
		return
	end
	loaded = true
	for _, row in ROWS do
		local v = (snapshot.Settings :: any)[row.Key]
		if typeof(v) == "boolean" then
			(current :: any)[row.Key] = v
		end
	end
	applyFn(current)
	if panel.IsOpen then
		refresh()
	end
end

function SettingsPanel.toggle()
	Panel.toggle(panel)
end

return SettingsPanel
