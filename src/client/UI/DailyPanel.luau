--!strict
-- Dzienna skrzynka: 7 dni z rzędu, dzień 7 = gwarantowany Epic. Prawdziwe odliczanie do następnej.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Progression = require(ReplicatedStorage.Shared.Util.Progression)
local Theme = require(script.Parent.Theme)
local Panel = require(script.Parent.Panel)
local Toast = require(script.Parent.Toast)

local DailyPanel = {}

local player = Players.LocalPlayer
local panel: Panel.Panel
local tiles: { Frame } = {}
local claimButton: TextButton
local claimLabel: TextLabel
local timerLabel: TextLabel
local streak = 0
local lastClaim = 0
local loaded = false
local listeners: { (canClaim: boolean) -> () } = {}

local function info(): Progression.DailyInfo
	return Progression.daily(lastClaim, streak, Workspace:GetServerTimeNow())
end

local function rewardText(i: number): string
	local r = Config.Daily.Rewards[i]
	if r.Creature then
		return Strings.EpicCreature
	end
	local income = (player:GetAttribute("Income") :: number?) or 0
	return "$" .. Format.short(math.max(r.Min, income * r.Seconds))
end

local function refresh()
	local d = info()
	for i, tile in tiles do
		-- odebrane w tej serii: dni przed tym, który odbierzesz teraz / następnym razem
		local done = i < d.Day
		local today = i == d.Day
		local stroke = tile:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if today then Theme.Colors.Yellow else Color3.fromRGB(120, 100, 170)
			stroke.Thickness = if today then 4 else 2
		end
		tile.BackgroundColor3 = if done
			then Theme.Colors.GreenDark
			elseif today then Theme.Colors.PanelLight
			else Theme.Colors.Panel
		local reward = tile:FindFirstChild("Reward")
		if reward and reward:IsA("TextLabel") then
			reward.Text = if done then Strings.Claimed else rewardText(i)
		end
	end
	claimButton.BackgroundColor3 = if d.CanClaim then Theme.Colors.GreenDark else Theme.Colors.PanelLight
	claimButton.AutoButtonColor = d.CanClaim
	claimLabel.Text = if d.CanClaim then Strings.Claim else Strings.Claimed
	timerLabel.Text = if d.CanClaim
		then Strings.DailyStreakInfo
		else string.format(Strings.NextChestIn, Format.time(d.SecondsLeft))
end

function DailyPanel.init(gui: ScreenGui)
	panel = Panel.new(gui, "DailyPanel", Strings.DailyTitle, Color3.fromRGB(255, 170, 60), Vector2.new(0.62, 0.6))
	local row = Theme.new("Frame", {
		Size = UDim2.fromScale(1, 0.5),
		BackgroundTransparency = 1,
		Parent = panel.Body,
	}, {
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0.012, 0),
		}),
	})
	for i = 1, #Config.Daily.Rewards do
		local epic = Config.Daily.Rewards[i].Creature ~= nil
		local tile = Theme.new("Frame", {
			Name = "Day" .. i,
			Size = UDim2.fromScale(0.13, 0.95),
			BackgroundColor3 = Theme.Colors.Panel,
			LayoutOrder = i,
			Parent = row,
		}, {
			Theme.corner(0.15),
			Theme.stroke(2),
		})
		Theme.label({
			Position = UDim2.fromScale(0.05, 0.05),
			Size = UDim2.fromScale(0.9, 0.2),
			Text = string.format(Strings.DayN, i),
			Parent = tile,
		})
		-- ikonka skrzynki (z kodu)
		local chest = Theme.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.62, 0.62),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			BackgroundColor3 = if epic then Config.RarityColors.Epic else Color3.fromRGB(190, 110, 50),
			Parent = tile,
		}, { Theme.corner(0.2), Theme.stroke(2, Color3.fromRGB(60, 30, 10)) })
		Theme.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromScale(1, 0.14),
			BackgroundColor3 = Theme.Colors.Yellow,
			BorderSizePixel = 0,
			Parent = chest,
		})
		Theme.label({
			Name = "Reward",
			Position = UDim2.fromScale(0.05, 0.75),
			Size = UDim2.fromScale(0.9, 0.18),
			Text = "",
			TextColor3 = if epic then Config.RarityColors.Epic else Theme.Colors.Green,
			Parent = tile,
		})
		tiles[i] = tile
	end
	timerLabel = Theme.label({
		Position = UDim2.fromScale(0.05, 0.56),
		Size = UDim2.fromScale(0.9, 0.12),
		Text = "",
		TextColor3 = Color3.fromRGB(210, 200, 240),
		Parent = panel.Body,
	})
	claimButton, claimLabel = Panel.button(panel.Body, Strings.Claim, Theme.Colors.GreenDark, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.97),
		Size = UDim2.fromScale(0.36, 0.22),
	})
	claimButton.Activated:Connect(function()
		if info().CanClaim then
			Remotes.event("ClaimDaily"):FireServer()
		end
	end)
	panel.OnOpen = refresh

	Remotes.event("DailyClaimed").OnClientEvent
		:Connect(function(day: number, cash: number, shards: number, creature: string?)
			if typeof(day) ~= "number" or typeof(cash) ~= "number" or typeof(shards) ~= "number" then
				return
			end
			Toast.show(string.format(Strings.DailyGot, day, Format.short(cash), shards), Theme.Colors.Yellow)
			if creature then
				Toast.show(Strings.EpicCreature, Config.RarityColors.Epic)
			end
			task.delay(0.6, Panel.close, panel)
		end)

	-- odliczanie na żywo + powiadomienie przycisku w HUD
	task.spawn(function()
		local last: boolean? = nil
		while true do
			task.wait(1)
			if loaded then
				local can = info().CanClaim
				if can ~= last then
					last = can
					for _, fn in listeners do
						task.spawn(fn, can)
					end
				end
				if panel.IsOpen then
					refresh()
				end
			end
		end
	end)
end

function DailyPanel.setData(snapshot: Types.DataSnapshot)
	streak = snapshot.DailyStreak or 0
	lastClaim = snapshot.LastDailyClaim or 0
	local first = not loaded
	loaded = true
	if panel.IsOpen then
		refresh()
	end
	-- przy wejściu: sama się otwiera, jeśli czeka skrzynka,
	-- ale nowy gracz najpierw przechodzi samouczek (kropka na przycisku i tak świeci)
	if first and info().CanClaim then
		task.spawn(function()
			task.wait(4)
			while not player:GetAttribute("TutorialDone") do
				player:GetAttributeChangedSignal("TutorialDone"):Wait()
				task.wait(2)
			end
			if info().CanClaim and not panel.IsOpen then
				Panel.open(panel)
			end
		end)
	end
end

-- fn(canClaim) wołane, gdy zmienia się dostępność skrzynki (kropka na przycisku).
function DailyPanel.onAvailable(fn: (canClaim: boolean) -> ())
	table.insert(listeners, fn)
end

function DailyPanel.toggle()
	Panel.toggle(panel)
end

return DailyPanel
