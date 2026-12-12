--!strict
-- Duży baner na cały serwer, gdy ktoś wyciągnie coś bardzo rzadkiego (Legendary+, Glitch, Eclipse).
-- Ta sama wiadomość trafia też do czatu, żeby została na dłużej.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Creatures = require(ReplicatedStorage.Shared.Data.Creatures)
local Theme = require(script.Parent.Theme)
local SoundController = require(script.Parent.Parent.Controllers.SoundController)

local Announcement = {}

local SECRET_TEXT = Color3.fromRGB(235, 225, 255)

local banner: Frame
local label: TextLabel
local scale: UIScale
local token = 0

local function textColor(rarity: string): Color3
	if rarity == "Secret" then
		return SECRET_TEXT
	end
	return Config.RarityColors[rarity] or Theme.Colors.Text
end

local function describe(rarity: string, id: string, size: string, mutation: string): string
	local def = Creatures.ById[id]
	local name = if def then def.Name else id
	local parts = {}
	if size == "Huge" then
		table.insert(parts, Strings.Sizes.Huge)
	end
	if mutation ~= "" then
		table.insert(parts, Strings.Mutations[mutation] or mutation)
	end
	table.insert(parts, name)
	return string.upper(Strings.Rarity[rarity] or rarity), table.concat(parts, " ")
end

local function toChat(text: string, color: Color3)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if general and general:IsA("TextChannel") then
		pcall(function()
			general:DisplaySystemMessage(`<font color="#{color:ToHex()}"><b>{text}</b></font>`)
		end)
	end
end

local function show(name: string, rarity: string, id: string, size: string, mutation: string)
	local rarityText, creatureText = describe(rarity, id, size, mutation)
	local text = string.format(Strings.BigPull, name, rarityText, creatureText)
	local color = textColor(rarity)
	label.Text = text
	label.TextColor3 = color
	banner.BackgroundColor3 = if rarity == "Secret" then Color3.fromRGB(20, 10, 35) else Theme.Colors.Panel
	banner.Visible = true
	scale.Scale = 0.5
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local high = rarity == "Mythic" or rarity == "Secret"
	SoundController.play("Reveal", if high then 0.7 else 0.9, 1.2)
	toChat(text, color)
	token += 1
	local mine = token
	task.delay(Config.Announce.ShowSeconds, function()
		if mine == token then
			banner.Visible = false
		end
	end)
end

function Announcement.init(gui: ScreenGui)
	banner = Theme.new("Frame", {
		Name = "BigPullBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.fromScale(0.6, 0.075),
		BackgroundColor3 = Theme.Colors.Panel,
		BackgroundTransparency = 0.15,
		Visible = false,
		ZIndex = 55,
		Parent = gui,
	}, { Theme.corner(0.4), Theme.stroke(3) })
	scale = Theme.new("UIScale", { Parent = banner })
	label = Theme.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.94, 0.72),
		Text = "",
		ZIndex = 56,
		Parent = banner,
	})
	Remotes.event("BigPull").OnClientEvent
		:Connect(
			function(name: unknown, _userId: unknown, rarity: unknown, id: unknown, size: unknown, mutation: unknown)
				if
					typeof(name) == "string"
					and typeof(rarity) == "string"
					and typeof(id) == "string"
					and typeof(size) == "string"
					and typeof(mutation) == "string"
				then
					show(name, rarity, id, size, mutation)
				end
			end
		)
end

return Announcement
