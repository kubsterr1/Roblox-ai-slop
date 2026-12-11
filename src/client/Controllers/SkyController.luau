--!strict
-- Dekoracje tła (tylko u klienta): duże kolorowe planety i mgławice daleko w kosmosie.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Gauntlets = require(ReplicatedStorage.Shared.Data.Gauntlets)
local Parts = require(ReplicatedStorage.Shared.Builders.Parts)
local Theme = require(script.Parent.Parent.UI.Theme)

local SkyController = {}

type Deco = { Model: Model, Spin: number }

local PLANETS = {
	{ dir = Vector3.new(1, 0.35, 0.4), dist = 1400, size = 420, color = Color3.fromRGB(255, 140, 200), ring = true },
	{ dir = Vector3.new(-0.8, 0.5, 0.6), dist = 1600, size = 300, color = Color3.fromRGB(110, 200, 255), ring = false },
	{ dir = Vector3.new(-0.3, 0.25, -1), dist = 1300, size = 220, color = Color3.fromRGB(255, 210, 110), ring = true },
	{ dir = Vector3.new(0.6, 0.7, -0.7), dist = 1700, size = 160, color = Color3.fromRGB(150, 255, 190), ring = false },
	{ dir = Vector3.new(0.2, -0.4, 1), dist = 1500, size = 260, color = Color3.fromRGB(190, 130, 255), ring = false },
}

local decos: { Deco } = {}

local player = Players.LocalPlayer
local RING_SEGMENTS = 72
local ringBeams: { [number]: { Beam } } = {}
local zoneLabels: { [number]: BillboardGui } = {}

local function myMaxZone(): number
	local id = player:GetAttribute("Gauntlet") :: string?
	local glove = if id then Gauntlets[id] else nil
	return if glove then glove.MaxZone else 1
end

-- Świecące pierścienie stref pod ciałami (kolor strefy, przygaszone, gdy jeszcze nie sięgasz).
local function buildRings(folder: Folder)
	local M = Config.Map
	local anchor = Parts.make({
		Name = "ZoneRings",
		Size = Vector3.one,
		Transparency = 1,
		Parent = folder,
	})
	for i, zone in Config.Zones do
		local radius = M.PlatformRadius + (zone.MinDist + zone.MaxDist) / 2
		local y = M.PlatformTopY - 8 - i * 3
		local points = {}
		for k = 0, RING_SEGMENTS - 1 do
			local a = k / RING_SEGMENTS * math.pi * 2
			local att = Instance.new("Attachment")
			att.Position = Vector3.new(math.cos(a) * radius, y, math.sin(a) * radius)
			att.Parent = anchor
			table.insert(points, att)
		end
		local list = {}
		for k = 1, RING_SEGMENTS do
			local beam = Instance.new("Beam")
			beam.Attachment0 = points[k]
			beam.Attachment1 = points[k % RING_SEGMENTS + 1]
			beam.Color = ColorSequence.new(zone.Color)
			beam.Width0 = 3 + i * 1.5
			beam.Width1 = 3 + i * 1.5
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.FaceCamera = true
			beam.Segments = 1
			beam.Parent = anchor
			table.insert(list, beam)
		end
		ringBeams[i] = list
	end
end

local function findMyBaseAngle(): number?
	local map = Workspace:FindFirstChild("Map")
	local bases = map and map:FindFirstChild("Bases")
	if not bases then
		return nil
	end
	for _, b in bases:GetChildren() do
		if b:GetAttribute("OwnerId") == player.UserId then
			return b:GetAttribute("Angle") :: number?
		end
	end
	return nil
end

-- Podpisy stref na niebie przed twoją bazą.
local function buildLabels(folder: Folder, angle: number)
	local M = Config.Map
	local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
	for i, zone in Config.Zones do
		local radius = M.PlatformRadius + zone.MinDist + 10
		local holder = Parts.make({
			Name = "ZoneLabel" .. i,
			Size = Vector3.one,
			CFrame = CFrame.new(dir * radius + Vector3.new(0, M.PlatformTopY + 2 + i * 22, 0)),
			Transparency = 1,
			Parent = folder,
		})
		local gui = Theme.new("BillboardGui", {
			Size = UDim2.fromOffset(230 - i * 18, 50 - i * 3),
			LightInfluence = 0,
			MaxDistance = 1000,
			Parent = holder,
		})
		Theme.label({
			Name = "Title",
			Size = UDim2.fromScale(1, 0.6),
			Text = string.format(Strings.ZoneLabel, i, zone.Name),
			TextColor3 = zone.Color,
			Parent = gui,
		})
		Theme.label({
			Name = "Locked",
			Position = UDim2.fromScale(0.1, 0.62),
			Size = UDim2.fromScale(0.8, 0.36),
			Text = Strings.ZoneLocked,
			TextColor3 = Color3.fromRGB(255, 170, 190),
			Parent = gui,
		})
		zoneLabels[i] = gui
	end
end

-- Strefy poza zasięgiem rękawicy: przygaszony pierścień i napis "potrzebna lepsza rękawica".
local function refreshReach()
	local maxZone = myMaxZone()
	for i, list in ringBeams do
		local t = if i <= maxZone then 0.45 else 0.85
		for _, beam in list do
			beam.Transparency = NumberSequence.new(t)
		end
	end
	for i, gui in zoneLabels do
		-- pokazuj strefy w zasięgu i jedną następną (żeby napisy się nie nakładały)
		gui.Enabled = i <= maxZone + 1
		local locked = gui:FindFirstChild("Locked")
		if locked and locked:IsA("TextLabel") then
			locked.Visible = i > maxZone
		end
		local title = gui:FindFirstChild("Title")
		if title and title:IsA("TextLabel") then
			title.TextTransparency = if i <= maxZone then 0 else 0.4
		end
	end
end

function SkyController.init()
	local folder = Instance.new("Folder")
	folder.Name = "SkyDecor"
	folder.Parent = Workspace

	for _, info in PLANETS do
		local model = Instance.new("Model")
		model.Name = "DecoPlanet"
		local pos = info.dir.Unit * info.dist
		local core = Parts.ball({
			Name = "Core",
			Size = Vector3.one * info.size,
			CFrame = CFrame.new(pos),
			Color = info.color,
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		Parts.ball({
			Name = "Glow",
			Size = Vector3.one * info.size * 1.08,
			CFrame = CFrame.new(pos),
			Color = info.color,
			Material = Enum.Material.Neon,
			Transparency = 0.8,
			Parent = model,
		})
		if info.ring then
			Parts.cylinderY({
				Name = "Ring",
				Size = Vector3.new(info.size * 2, 4, info.size * 2),
				CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(20), 0, math.rad(15)),
				Color = Color3.new(1, 1, 1):Lerp(info.color, 0.3),
				Material = Enum.Material.Neon,
				Transparency = 0.4,
				Parent = model,
			})
		end
		model.PrimaryPart = core
		model.Parent = folder
		table.insert(decos, { Model = model, Spin = 0.01 })
	end

	buildRings(folder)
	refreshReach()
	player:GetAttributeChangedSignal("Gauntlet"):Connect(refreshReach)
	task.spawn(function()
		-- podpisy stref dopiero, gdy wiemy, która baza jest nasza
		local angle = findMyBaseAngle()
		while not angle do
			task.wait(0.5)
			angle = findMyBaseAngle()
		end
		buildLabels(folder, angle)
		refreshReach()
	end)

	RunService.PreRender:Connect(function(dt)
		for _, d in decos do
			local pivot = d.Model:GetPivot()
			d.Model:PivotTo(pivot * CFrame.Angles(0, d.Spin * dt, 0))
		end
	end)
end

return SkyController
