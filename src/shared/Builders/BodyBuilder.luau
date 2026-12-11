--!strict
-- Buduje wygląd ciał niebieskich (asteroidy, księżyce, planety, gwiazdy, czarne dziury)
-- oraz kulę na piedestale. Wszystko z prostych części, bez plików modeli.

local Config = require(script.Parent.Parent.Config)
local Bodies = require(script.Parent.Parent.Data.Bodies)
local Parts = require(script.Parent.Parts)

local BodyBuilder = {}

local function darker(c: Color3, k: number): Color3
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

local function sparkles(parent: Instance, color: Color3, rate: number, size: number)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Sparkles"
	e.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	e.LightEmission = 1
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new(0.1)
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Rate = rate
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Parent = parent
	return e
end

-- Wspólna "otoczka" rzadkości: poświata w kolorze rzadkości.
local function addRarityGlow(model: Model, core: BasePart, size: number, rarity: string)
	local color = Config.RarityColors[rarity] or Color3.new(1, 1, 1)
	local shell = Parts.ball({
		Name = "Shell",
		Size = Vector3.one * size * 1.22,
		CFrame = core.CFrame,
		Color = color,
		Material = Enum.Material.ForceField,
		Transparency = 0,
		Parent = model,
	})
	shell:SetAttribute("BaseSize", shell.Size)
	Parts.light(core, color, size * 2.2, 1.5)
	local index = table.find(Config.RarityOrder, rarity) or 1
	if index >= 3 then
		sparkles(core, color, 4 + index * 3, size * 0.08)
	end
end

local function addHitbox(model: Model, core: BasePart, size: number)
	-- niewidzialna, większa kula: łatwiej trafić palcem na telefonie
	local hit = Parts.ball({
		Name = "Hitbox",
		Size = Vector3.one * math.max(size * 1.7, 10),
		CFrame = core.CFrame,
		Transparency = 1,
		CanQuery = true,
		Parent = model,
	})
	return hit
end

local function buildAsteroid(model: Model, size: number, color: Color3, rng: Random)
	local core = Parts.ball({
		Name = "Core",
		Size = Vector3.one * size,
		Color = color,
		Material = Enum.Material.Slate,
		Parent = model,
	})
	-- grudki, żeby nie była idealną kulą
	for i = 1, 4 do
		local dir = rng:NextUnitVector()
		local s = size * rng:NextNumber(0.45, 0.62)
		Parts.ball({
			Name = "Lump" .. i,
			Size = Vector3.one * s,
			CFrame = CFrame.new(dir * size * 0.32),
			Color = darker(color, rng:NextNumber(0.85, 1)),
			Material = Enum.Material.Slate,
			Parent = model,
		})
	end
	-- kratery (ciemniejsze kropki)
	for i = 1, 3 do
		local dir = rng:NextUnitVector()
		Parts.ball({
			Name = "Crater" .. i,
			Size = Vector3.one * size * rng:NextNumber(0.18, 0.28),
			CFrame = CFrame.new(dir * size * 0.47),
			Color = darker(color, 0.55),
			Material = Enum.Material.Slate,
			Parent = model,
		})
	end
	return core
end

local function buildMoon(model: Model, size: number, color: Color3, rng: Random)
	local core = Parts.ball({
		Name = "Core",
		Size = Vector3.one * size,
		Color = color,
		Material = Enum.Material.Sand,
		Parent = model,
	})
	for i = 1, 6 do
		local dir = rng:NextUnitVector()
		Parts.ball({
			Name = "Crater" .. i,
			Size = Vector3.one * size * rng:NextNumber(0.15, 0.3),
			CFrame = CFrame.new(dir * size * 0.44),
			Color = darker(color, 0.75),
			Material = Enum.Material.Sand,
			Parent = model,
		})
	end
	return core
end

local function buildPlanet(model: Model, size: number, color: Color3, rng: Random)
	local core = Parts.ball({
		Name = "Core",
		Size = Vector3.one * size,
		Color = color,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	-- pasy
	Parts.cylinderY({
		Name = "Band",
		Size = Vector3.new(size * 1.01, size * 0.16, size * 1.01),
		CFrame = CFrame.new(0, size * 0.12, 0),
		Color = darker(color, 0.8),
		Parent = model,
	})
	-- pierścień
	local tilt = CFrame.Angles(math.rad(rng:NextNumber(10, 30)), 0, math.rad(rng:NextNumber(-20, 20)))
	Parts.cylinderY({
		Name = "Ring",
		Size = Vector3.new(size * 1.9, 0.4, size * 1.9),
		CFrame = tilt,
		Color = Color3.new(1, 1, 1):Lerp(color, 0.4),
		Material = Enum.Material.Neon,
		Transparency = 0.35,
		Parent = model,
	})
	return core
end

local function buildStar(model: Model, size: number, color: Color3, _rng: Random)
	local core = Parts.ball({
		Name = "Core",
		Size = Vector3.one * size,
		Color = color,
		Material = Enum.Material.Neon,
		Parent = model,
	})
	Parts.ball({
		Name = "Corona",
		Size = Vector3.one * size * 1.35,
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.75,
		Parent = model,
	})
	return core
end

local function buildBlackHole(model: Model, size: number, color: Color3, _rng: Random)
	local core = Parts.ball({
		Name = "Core",
		Size = Vector3.one * size * 0.7,
		Color = Color3.new(0, 0, 0),
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	Parts.cylinderY({
		Name = "Disc",
		Size = Vector3.new(size * 1.8, 0.6, size * 1.8),
		CFrame = CFrame.Angles(math.rad(18), 0, 0),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.25,
		Parent = model,
	})
	return core
end

local BUILDERS = {
	Asteroid = buildAsteroid,
	Moon = buildMoon,
	Planet = buildPlanet,
	Star = buildStar,
	BlackHole = buildBlackHole,
}

-- Ciało na niebie (model lokalny u klienta). Pozycja (0,0,0); ustaw PivotTo.
function BodyBuilder.build(kind: string, size: number, rarity: string, colorIndex: number, seed: number): Model
	local def = Bodies[kind] or Bodies.Asteroid
	local rng = Random.new(seed)
	local color = def.Palette[((colorIndex - 1) % #def.Palette) + 1]
	local model = Instance.new("Model")
	model.Name = kind
	local builder = BUILDERS[kind] or buildAsteroid
	local core = builder(model, size, color, rng)
	model.PrimaryPart = core
	addRarityGlow(model, core, size, rarity)
	addHitbox(model, core, size)
	local target = Instance.new("Attachment")
	target.Name = "BeamTarget"
	target.Parent = core
	return model
end

-- Kula na piedestale (tworzy ją serwer). Szklana kula w kolorze rzadkości z ciałem w środku.
function BodyBuilder.buildOrb(rarity: string, kind: string, colorIndex: number): Model
	local def = Bodies[kind] or Bodies.Asteroid
	local inner = def.Palette[((colorIndex - 1) % #def.Palette) + 1]
	local color = Config.RarityColors[rarity] or Color3.new(1, 1, 1)
	local size = Config.Orb.Size
	local model = Instance.new("Model")
	model.Name = "Orb"
	local glass = Parts.ball({
		Name = "Glass",
		Size = Vector3.one * size,
		Color = color,
		Material = Enum.Material.Glass,
		Transparency = 0.35,
		Reflectance = 0.15,
		CanQuery = true,
		Parent = model,
	})
	Parts.ball({
		Name = "Inner",
		Size = Vector3.one * size * 0.55,
		Color = inner,
		Material = def.Material,
		Parent = model,
	})
	Parts.ball({
		Name = "Glow",
		Size = Vector3.one * size * 1.15,
		Color = color,
		Material = Enum.Material.ForceField,
		Parent = model,
	})
	Parts.light(glass, color, 14, 2)
	sparkles(glass, color, 6, 0.35)
	model.PrimaryPart = glass
	return model
end

return BodyBuilder
