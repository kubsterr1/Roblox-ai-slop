--!strict
-- Prezenty za czas gry: lista nagród, odliczanie na żywo i odbiór po kolei.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Theme = require(script.Parent.Theme)
local Panel = require(script.Parent.Panel)
local Toast = require(script.Parent.Toast)

local PlaytimePanel = {}

local player = Players.LocalPlayer
local panel: Panel.Panel
local listeners: { (ready: boolean) -> () } = {}

type Row = { Frame: Frame, Button: TextButton, Label: TextLabel, Reward: TextLabel }
local rows: { Row } = {}

local GIFT_COLOR = Color3.fromRGB(255, 110, 200)

local function rewardText(i: number): string
	local g = Config.Playtime.Rewards[i]
	local parts = {}
	if g.CashSeconds then
		local income = (player:GetAttribute("Income") :: number?) or 0
		table.insert(
			parts,
			string.format(Strings.GiftCash, Format.short(math.max(g.MinCash or 0, income * g.CashSeconds)))
		)
	end
	if g.Shards then
		table.insert(parts, string.format(Strings.GiftShards, g.Shards))
	end
	if g.LuckMinutes then
		table.insert(parts, string.format(Strings.GiftLuck, g.LuckMinutes))
	end
	if g.Creature then
		table.insert(parts, string.format(Strings.GiftCreature, Strings.Rarity[g.Creature] or g.Creature))
	end
	return table.concat(parts, " + ")
end

-- Ile odebrano, ile sekund minęło, czy następny prezent jest gotowy.
local function status(): (number, number, boolean)
	local start = player:GetAttribute("PlayStart")
	local elapsed = if typeof(start) == "number" then Workspace:GetServerTimeNow() - start else 0
	local claimed = (player:GetAttribute("PlayClaimed") :: number?) or 0
	local gift = Config.Playtime.Rewards[claimed + 1]
	return claimed, elapsed, gift ~= nil and typeof(start) == "number" and elapsed >= gift.Minutes * 60
end

local function refresh()
	local claimed, elapsed, ready = status()
	for i, row in rows do
		local minutes = Config.Playtime.Rewards[i].Minutes
		local done = i <= claimed
		local canClaim = ready and i == claimed + 1
		row.Reward.Text = rewardText(i)
		row.Frame.BackgroundColor3 = if done
			then Theme.Colors.GreenDark:Lerp(Theme.Colors.Panel, 0.5)
			else Theme.Colors.Panel:Lerp(GIFT_COLOR, if canClaim then 0.35 else 0.08)
		local stroke = row.Frame:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if canClaim then Theme.Colors.Yellow else Color3.fromRGB(120, 100, 170)
		end
		row.Button.BackgroundColor3 = if canClaim then Theme.Colors.GreenDark else Theme.Colors.PanelLight
		row.Button.AutoButtonColor = canClaim
		row.Label.Text = if done
			then Strings.GiftClaimed
			elseif canClaim or minutes * 60 <= elapsed then Strings.GiftClaim
			else Format.time(minutes * 60 - elapsed)
	end
end

function PlaytimePanel.init(gui: ScreenGui)
	panel = Panel.new(gui, "GiftsPanel", Strings.GiftsTitle, GIFT_COLOR, Vector2.new(0.55, 0.76))
	local n = #Config.Playtime.Rewards
	local rowH = 1 / n
	for i, gift in Config.Playtime.Rewards do
		local frame = Theme.new("Frame", {
			Name = "Gift" .. i,
			Position = UDim2.fromScale(0, (i - 1) * rowH),
			Size = UDim2.fromScale(1, rowH - 0.02),
			BackgroundColor3 = Theme.Colors.Panel,
			Parent = panel.Body,
		}, { Theme.corner(0.2), Theme.stroke(2.5, Color3.fromRGB(120, 100, 170)) })
		Theme.label({
			Position = UDim2.fromScale(0.03, 0.14),
			Size = UDim2.fromScale(0.2, 0.72),
			Text = string.format(Strings.GiftMinutes, gift.Minutes),
			TextColor3 = Theme.Colors.Yellow,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		})
		local reward = Theme.label({
			Position = UDim2.fromScale(0.25, 0.14),
			Size = UDim2.fromScale(0.45, 0.72),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		})
		local button, label = Panel.button(frame, Strings.GiftClaim, Theme.Colors.PanelLight, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(0.97, 0.5),
			Size = UDim2.fromScale(0.26, 0.76),
		})
		button.Activated:Connect(function()
			local claimed, _, ready = status()
			if ready and i == claimed + 1 then
				Remotes.event("ClaimPlaytime"):FireServer()
			end
		end)
		rows[i] = { Frame = frame, Button = button, Label = label, Reward = reward }
	end
	panel.OnOpen = refresh

	-- odliczanie na żywo + kropka na przycisku + krótka wiadomość, gdy prezent jest gotowy
	task.spawn(function()
		local last: boolean? = nil
		while true do
			task.wait(1)
			if typeof(player:GetAttribute("PlayStart")) == "number" then
				local _, _, ready = status()
				if ready ~= last then
					if ready and last ~= nil then
						Toast.show(Strings.GiftReadyToast, GIFT_COLOR)
					end
					last = ready
					for _, fn in listeners do
						task.spawn(fn, ready)
					end
				end
				if panel.IsOpen then
					refresh()
				end
			end
		end
	end)
end

function PlaytimePanel.onAvailable(fn: (ready: boolean) -> ())
	table.insert(listeners, fn)
end

function PlaytimePanel.toggle()
	Panel.toggle(panel)
end

return PlaytimePanel
