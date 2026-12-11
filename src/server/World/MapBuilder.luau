--!strict
-- Buduje mapę z kodu przy starcie serwera: platforma w kosmosie, bariera, bazy z piedestałami.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Parts = require(ReplicatedStorage.Shared.Builders.Parts)
local Strings = require(ReplicatedStorage.Shared.Strings)
local GauntletBuilder = require(ReplicatedStorage.Shared.Builders.GauntletBuilder)

local MapBuilder = {}

local M = Config.Map

-- pastelowe kolory podłóg baz
local BASE_COLORS = {
	Color3.fromRGB(255, 170, 210),
	Color3.fromRGB(170, 210, 255),
	Color3.fromRGB(180, 245, 200),
	Color3.fromRGB(255, 225, 150),
	Color3.fromRGB(210, 180, 255),
	Color3.fromRGB(150, 240, 240),
	Color3.fromRGB(255, 190, 160),
	Color3.fromRGB(220, 240, 160),
}

local function collidable(p: Part): Part
	p.CanCollide = true
	p.CanQuery = true
	p.CastShadow = true
	return p
end

local function buildPlatform(parent: Instance)
	local top = M.PlatformTopY
	local platform = collidable(Parts.cylinderY({
		Name = "Platform",
		Size = Vector3.new(M.PlatformRadius * 2, M.PlatformThickness, M.PlatformRadius * 2),
		CFrame = CFrame.new(0, top - M.PlatformThickness / 2, 0),
		Color = Color3.fromRGB(235, 228, 255),
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	}))
	platform.CastShadow = false

	-- świecąca obwódka krawędzi
	Parts.cylinderY({
		Name = "EdgeGlow",
		Size = Vector3.new(M.PlatformRadius * 2 + 3, 2, M.PlatformRadius * 2 + 3),
		CFrame = CFrame.new(0, top - 1.5, 0),
		Color = Color3.fromRGB(120, 230, 255),
		Material = Enum.Material.Neon,
		Parent = parent,
	})

	-- skalny "spód" wyspy
	local rock = Color3.fromRGB(130, 100, 190)
	Parts.cylinderY({
		Name = "Underside",
		Size = Vector3.new(M.PlatformRadius * 1.9, 14, M.PlatformRadius * 1.9),
		CFrame = CFrame.new(0, top - M.PlatformThickness - 6, 0),
		Color = rock,
		Material = Enum.Material.Slate,
		Parent = parent,
	})
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2
		local r = M.PlatformRadius * 0.45
		Parts.ball({
			Name = "UnderRock",
			Size = Vector3.one * (M.PlatformRadius * 0.85),
			CFrame = CFrame.new(math.cos(a) * r, top - 64, math.sin(a) * r),
			Color = rock,
			Material = Enum.Material.Slate,
			Parent = parent,
		})
	end
	Parts.ball({
		Name = "UnderCore",
		Size = Vector3.one * (M.PlatformRadius * 1.1),
		CFrame = CFrame.new(0, top - 100, 0),
		Color = Color3.fromRGB(110, 80, 170),
		Material = Enum.Material.Slate,
		Parent = parent,
	})
end

local function buildBarrier(parent: Instance)
	local segments = 48
	local r = M.PlatformRadius + 0.5
	local segLen = 2 * math.pi * r / segments + 0.6
	for i = 0, segments - 1 do
		local a = (i + 0.5) / segments * math.pi * 2
		local pos = Vector3.new(math.cos(a) * r, M.PlatformTopY + M.BarrierHeight / 2, math.sin(a) * r)
		local wall = Parts.make({
			Name = "Barrier",
			Size = Vector3.new(1, M.BarrierHeight, segLen),
			CFrame = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)) * CFrame.Angles(0, math.rad(90), 0),
			Transparency = 1,
			CanCollide = true,
			Parent = parent,
		})
		wall.CanQuery = false
		-- niski świecący płotek co drugi segment
		if i % 2 == 0 then
			Parts.cylinderY({
				Name = "Post",
				Size = Vector3.new(1.2, 3, 1.2),
				CFrame = CFrame.new(pos.X, M.PlatformTopY + 1.5, pos.Z),
				Color = Color3.fromRGB(255, 255, 255),
				Material = Enum.Material.Neon,
				Parent = parent,
			})
		end
	end
end

local function buildCenter(parent: Instance)
	local top = M.PlatformTopY
	Parts.cylinderY({
		Name = "HubFloor",
		Size = Vector3.new(36, 0.6, 36),
		CFrame = CFrame.new(0, top + 0.3, 0),
		Color = Color3.fromRGB(255, 255, 255),
		Parent = parent,
	})
	collidable(Parts.cylinderY({
		Name = "HubPillar",
		Size = Vector3.new(6, 10, 6),
		CFrame = CFrame.new(0, top + 5, 0),
		Color = Color3.fromRGB(200, 170, 255),
		Parent = parent,
	}))
	Parts.ball({
		Name = "HubGem",
		Size = Vector3.one * 7,
		CFrame = CFrame.new(0, top + 14, 0),
		Color = Color3.fromRGB(255, 140, 220),
		Material = Enum.Material.Neon,
		Parent = parent,
	})
end

-- Podpis nad obiektem (billboard z dużym napisem).
local function sign(parent: BasePart, text: string, height: number, color: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(8, 2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = Color3.fromRGB(40, 20, 70)
	stroke.Parent = label
end

-- Stanowisko treningu: podest i hantla z dwóch asteroid (klient ją podnosi przy treningu).
local function buildTrainStation(base: Model, frame: CFrame)
	local station = Instance.new("Model")
	station.Name = "TrainStation"
	local at = frame * CFrame.new(Config.Training.StationOffset)
	local pad = Parts.cylinderY({
		Name = "Pad",
		Size = Vector3.new(9, 0.5, 9),
		CFrame = at * CFrame.new(0, 0.3, 0),
		Color = Color3.fromRGB(120, 90, 200),
		Parent = station,
	})
	Parts.cylinderY({
		Name = "PadRim",
		Size = Vector3.new(9.6, 0.3, 9.6),
		CFrame = at * CFrame.new(0, 0.2, 0),
		Color = Color3.fromRGB(255, 200, 90),
		Material = Enum.Material.Neon,
		Parent = station,
	})
	-- stojak na hantlę
	for _, x in { -2.2, 2.2 } do
		Parts.make({
			Name = "Rack",
			Size = Vector3.new(0.5, 2.2, 0.5),
			CFrame = at * CFrame.new(x, 1.6, 0),
			Color = Color3.fromRGB(230, 230, 255),
			Parent = station,
		})
	end
	local dumbbell = Instance.new("Model")
	dumbbell.Name = "Dumbbell"
	local bar = Parts.make({
		Name = "Bar",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(6.4, 0.45, 0.45),
		CFrame = at * CFrame.new(0, 2.9, 0),
		Color = Color3.fromRGB(200, 200, 220),
		Material = Enum.Material.Metal,
		Parent = dumbbell,
	})
	dumbbell.PrimaryPart = bar
	for _, x in { -3.2, 3.2 } do
		Parts.ball({
			Name = "Rock",
			Size = Vector3.one * 2.6,
			CFrame = at * CFrame.new(x, 2.9, 0),
			Color = Color3.fromRGB(150, 120, 170),
			Material = Enum.Material.Slate,
			Parent = dumbbell,
		})
		Parts.ball({
			Name = "Crater",
			Size = Vector3.one * 0.9,
			CFrame = at * CFrame.new(x + (if x > 0 then 0.6 else -0.6), 3.5, -0.9),
			Color = Color3.fromRGB(110, 85, 130),
			Material = Enum.Material.Slate,
			Parent = dumbbell,
		})
	end
	dumbbell.Parent = station
	sign(pad, Strings.Train, 7, Color3.fromRGB(255, 220, 110))
	station.PrimaryPart = pad
	station.Parent = base
end

-- Sklep rękawic w hubie: lada z daszkiem, wielka rękawica na wystawie i podpowiedź "Otwórz".
local function buildGloveKiosk(parent: Instance)
	local top = M.PlatformTopY
	local pos = Vector3.new(0, top, 0) + Config.Shop.KioskOffset
	local at = CFrame.lookAt(pos, pos + Config.Shop.KioskOffset.Unit)
	local kiosk = Instance.new("Model")
	kiosk.Name = "GloveKiosk"
	local counter = collidable(Parts.make({
		Name = "Counter",
		Size = Vector3.new(9, 3, 3),
		CFrame = at * CFrame.new(0, 1.5, 0),
		Color = Color3.fromRGB(110, 180, 255),
		Parent = kiosk,
	}))
	Parts.make({
		Name = "CounterTop",
		Size = Vector3.new(9.6, 0.4, 3.6),
		CFrame = at * CFrame.new(0, 3.2, 0),
		Color = Color3.fromRGB(255, 255, 255),
		Parent = kiosk,
	})
	for _, x in { -4.2, 4.2 } do
		Parts.make({
			Name = "Post",
			Size = Vector3.new(0.5, 5, 0.5),
			CFrame = at * CFrame.new(x, 5.7, 1.2),
			Color = Color3.fromRGB(255, 255, 255),
			Parent = kiosk,
		})
	end
	for i = 0, 4 do
		Parts.make({
			Name = "Awning",
			Size = Vector3.new(1.95, 0.4, 4),
			CFrame = at * CFrame.new(-3.9 + i * 1.95, 8.3, 0.4) * CFrame.Angles(math.rad(-12), 0, 0),
			Color = if i % 2 == 0 then Color3.fromRGB(255, 120, 190) else Color3.fromRGB(255, 255, 255),
			Parent = kiosk,
		})
	end
	-- wielka rękawica na wystawie (klient ją obraca)
	local glove = GauntletBuilder.build("Crystal")
	for _, d in glove:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	glove:ScaleTo(3)
	glove:PivotTo(at * CFrame.new(0, 11.5, 0) * CFrame.Angles(math.pi, 0, 0))
	glove.Name = "Display"
	glove:SetAttribute("Spin", true)
	glove.Parent = kiosk
	sign(counter, Strings.GloveShop, 13.5, Color3.fromRGB(150, 230, 255))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ShopPrompt"
	prompt.ActionText = Strings.Open
	prompt.ObjectText = Strings.GloveShop
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	kiosk.PrimaryPart = counter
	kiosk.Parent = parent
end

local function buildBase(parent: Instance, index: number): Model
	local angle = (index - 1) / M.BaseCount * math.pi * 2
	local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local top = M.PlatformTopY
	local center = dir * M.BaseRingRadius + Vector3.new(0, top, 0)
	-- układ bazy: patrzy na zewnątrz (w stronę nieba ze strefami)
	local frame = CFrame.lookAt(center, center + dir)

	local base = Instance.new("Model")
	base.Name = "Base" .. index
	base:SetAttribute("Index", index)
	base:SetAttribute("Angle", angle)
	base:SetAttribute("OwnerId", 0)

	local color = BASE_COLORS[((index - 1) % #BASE_COLORS) + 1]
	local floor = Parts.cylinderY({
		Name = "Floor",
		Size = Vector3.new(M.BaseRadius * 2, 0.4, M.BaseRadius * 2),
		CFrame = frame * CFrame.new(0, 0.2, 0),
		Color = color,
		Parent = base,
	})
	base.PrimaryPart = floor
	Parts.cylinderY({
		Name = "FloorRim",
		Size = Vector3.new(M.BaseRadius * 2 + 1.2, 0.3, M.BaseRadius * 2 + 1.2),
		CFrame = frame * CFrame.new(0, 0.12, 0),
		Color = Color3.new(1, 1, 1),
		Material = Enum.Material.Neon,
		Parent = base,
	})

	-- piedestał na lądowanie kuli (bliżej krawędzi)
	local pedFrame = frame * CFrame.new(0, 0, -M.PedestalOffset)
	collidable(Parts.cylinderY({
		Name = "PedestalBase",
		Size = Vector3.new(8, 1.2, 8),
		CFrame = pedFrame * CFrame.new(0, 0.6, 0),
		Color = Color3.fromRGB(255, 255, 255),
		Parent = base,
	}))
	collidable(Parts.cylinderY({
		Name = "PedestalColumn",
		Size = Vector3.new(4.5, 3.5, 4.5),
		CFrame = pedFrame * CFrame.new(0, 2.9, 0),
		Color = color,
		Parent = base,
	}))
	Parts.cylinderY({
		Name = "PedestalTop",
		Size = Vector3.new(6, 0.6, 6),
		CFrame = pedFrame * CFrame.new(0, 4.9, 0),
		Color = Color3.fromRGB(120, 230, 255),
		Material = Enum.Material.Neon,
		Parent = base,
	})
	local orbSpot = Instance.new("Part")
	orbSpot.Name = "OrbSpot"
	orbSpot.Anchored = true
	orbSpot.CanCollide = false
	orbSpot.CanQuery = false
	orbSpot.CanTouch = false
	orbSpot.Transparency = 1
	orbSpot.Size = Vector3.one
	orbSpot.CFrame = pedFrame * CFrame.new(0, 5.2 + Config.Orb.Size / 2, 0)
	orbSpot.Parent = base

	-- tablica z nickiem (z tyłu bazy)
	local signPart = Parts.make({
		Name = "Sign",
		Size = Vector3.new(12, 4, 0.6),
		CFrame = frame * CFrame.new(0, 9, M.BaseRadius - 3) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(60, 40, 110),
		Parent = base,
	})
	collidable(Parts.cylinderY({
		Name = "SignPole",
		Size = Vector3.new(0.8, 7, 0.8),
		CFrame = frame * CFrame.new(0, 3.5, M.BaseRadius - 3),
		Color = Color3.new(1, 1, 1),
		Parent = base,
	}))
	-- napis z obu stron tablicy
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Name = "SignGui" .. face.Name
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.Parent = signPart
		local label = Instance.new("TextLabel")
		label.Name = "Title"
		label.Size = UDim2.fromScale(0.94, 0.9)
		label.Position = UDim2.fromScale(0.03, 0.05)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Text = ""
		label.Parent = gui
	end

	-- stojaki na stworki: łuk wokół środka bazy, pierwsze po bokach piedestału
	local S = Config.Stands
	local stands = Instance.new("Folder")
	stands.Name = "Stands"
	stands.Parent = base
	for i = 1, S.Max do
		local k = math.ceil(i / 2)
		local side = if i % 2 == 1 then 1 else -1
		local deg = side * (S.FirstAngle + (k - 1) * S.AngleStep)
		local pos = (frame * CFrame.Angles(0, math.rad(deg), 0) * CFrame.new(0, 0, -S.RingRadius)).Position
		-- stworek patrzy w stronę środka bazy
		local standFrame = CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
		local stand = Instance.new("Model")
		stand.Name = "Stand" .. i
		stand:SetAttribute("Index", i)
		local pad = Parts.cylinderY({
			Name = "Pad",
			Size = Vector3.new(4, 0.8, 4),
			CFrame = standFrame * CFrame.new(0, 0.4, 0),
			Color = Color3.fromRGB(255, 255, 255),
			Parent = stand,
		})
		Parts.cylinderY({
			Name = "Rim",
			Size = Vector3.new(4.4, 0.3, 4.4),
			CFrame = standFrame * CFrame.new(0, 0.15, 0),
			Color = color,
			Material = Enum.Material.Neon,
			Parent = stand,
		})
		-- niewidzialny znacznik: tu stoi stworek (stopy), przodem do środka bazy
		local spot = Parts.make({
			Name = "Spot",
			Size = Vector3.one,
			CFrame = standFrame * CFrame.new(0, 0.8, 0),
			Transparency = 1,
			Parent = stand,
		})
		spot:SetAttribute("Spot", true)
		stand.PrimaryPart = pad
		stand.Parent = stands
	end

	-- pole "Zbierz" za miejscem spawnu (dotknij = zbierasz kasę)
	local collect = Parts.cylinderY({
		Name = "CollectPad",
		Size = Vector3.new(6, 0.5, 6),
		CFrame = frame * CFrame.new(0, 0.3, S.CollectOffset),
		Color = Color3.fromRGB(90, 255, 140),
		Material = Enum.Material.Neon,
		Parent = base,
	})
	collect.CanTouch = true
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "CollectGui"
	billboard.Size = UDim2.fromScale(7, 3)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	billboard.MaxDistance = 90
	billboard.LightInfluence = 0
	billboard.Parent = collect
	local amount = Instance.new("TextLabel")
	amount.Name = "Amount"
	amount.Size = UDim2.fromScale(1, 0.6)
	amount.BackgroundTransparency = 1
	amount.Font = Enum.Font.FredokaOne
	amount.TextScaled = true
	amount.TextColor3 = Color3.fromRGB(120, 255, 150)
	amount.Text = "$0"
	amount.Parent = billboard
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = Color3.fromRGB(20, 60, 30)
	stroke.Parent = amount
	local caption = amount:Clone()
	caption.Name = "Caption"
	caption.Position = UDim2.fromScale(0, 0.6)
	caption.Size = UDim2.fromScale(1, 0.4)
	caption.TextColor3 = Color3.new(1, 1, 1)
	caption.Text = Strings.Collect
	caption.Parent = billboard

	buildTrainStation(base, frame)

	-- miejsce pojawiania się gracza
	local spawnPart = Instance.new("Part")
	spawnPart.Name = "SpawnPoint"
	spawnPart.Anchored = true
	spawnPart.CanCollide = false
	spawnPart.CanQuery = false
	spawnPart.CanTouch = false
	spawnPart.Transparency = 1
	spawnPart.Size = Vector3.one
	spawnPart.CFrame = frame * CFrame.new(0, 4, 4)
	spawnPart.Parent = base

	base.Parent = parent
	return base
end

function MapBuilder.build(): Folder
	-- usuń elementy szablonu Baseplate
	for _, name in { "Baseplate", "SpawnLocation", "Map" } do
		local old = Workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local map = Instance.new("Folder")
	map.Name = "Map"
	local world = Instance.new("Model")
	world.Name = "World"
	world.Parent = map
	buildPlatform(world)
	buildBarrier(world)
	buildCenter(world)
	buildGloveKiosk(world)
	local bases = Instance.new("Folder")
	bases.Name = "Bases"
	bases.Parent = map
	for i = 1, M.BaseCount do
		buildBase(bases, i)
	end
	map.Parent = Workspace
	return map
end

return MapBuilder
