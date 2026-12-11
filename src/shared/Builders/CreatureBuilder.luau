--!strict
-- Składa model stworka z danych (Data/Creatures). Działa na serwerze (stojaki) i u klienta (ekran odkrycia).
-- Pivot modelu = stopy (y = 0), przód patrzy w -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Creatures = require(ReplicatedStorage.Shared.Data.Creatures)
local Parts = require(script.Parent.Parts)

local CreatureBuilder = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.fromRGB(25, 15, 40)

type Prim = Creatures.Prim

local MATERIALS: { [string]: Enum.Material } = {
	neon = Enum.Material.Neon,
	glass = Enum.Material.Glass,
	ff = Enum.Material.ForceField,
	metal = Enum.Material.Metal,
}

local function resolveColor(palette: { [string]: Color3 }, c: (string | Color3)?): Color3
	if typeof(c) == "Color3" then
		return c
	elseif typeof(c) == "string" then
		return palette[c] or (if c == "white" then WHITE elseif c == "dark" then BLACK else WHITE)
	end
	return palette.main or WHITE
end

local function orient(r: Vector3?): CFrame
	if not r then
		return CFrame.identity
	end
	return CFrame.fromOrientation(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
end

local function makePrim(model: Model, prim: Prim, palette: { [string]: Color3 }, pos: Vector3, rot: Vector3?): BasePart
	local cf = CFrame.new(pos) * orient(rot)
	local size = prim.s or Vector3.one
	local color = resolveColor(palette, prim.c)
	local part: BasePart
	if prim.t == "ball" then
		part = Parts.ball({ Size = size, CFrame = cf, Color = color })
	elseif prim.t == "ell" then
		part = Parts.ellipsoid({ Size = size, CFrame = cf, Color = color })
	elseif prim.t == "cyl" then
		part = Parts.cylinderY({ Size = size, CFrame = cf, Color = color })
	elseif prim.t == "wedge" then
		local w = Instance.new("WedgePart")
		w.Size = size
		w.CFrame = cf
		w.Color = color
		w.Anchored = true
		w.CanCollide = false
		w.CanTouch = false
		w.CanQuery = false
		w.CastShadow = false
		w.Material = Enum.Material.SmoothPlastic
		part = w
	else
		part = Parts.make({ Size = size, CFrame = cf, Color = color })
	end
	part.Name = prim.t
	if prim.mat then
		part.Material = MATERIALS[prim.mat] or part.Material
	end
	if prim.a then
		part.Transparency = prim.a
	end
	part.Parent = model
	return part
end

local function eyePart(model: Model, props: Parts.PartProps): Part
	local p = Parts.ball(props)
	p.Name = "Eye"
	p:SetAttribute("Eye", true)
	p.Parent = model
	return p
end

local function makeEyes(model: Model, prim: Prim, palette: { [string]: Color3 })
	local r = prim.size or 0.3
	local half = prim.x or 0.4
	local center = prim.p
	for _, side in { -1, 1 } do
		local base = center + Vector3.new(side * half, 0, 0)
		if prim.style == "glow" then
			local e = eyePart(model, {
				Size = Vector3.one * r * 2,
				CFrame = CFrame.new(base),
				Color = resolveColor(palette, prim.c or "glow"),
				Material = Enum.Material.Neon,
			})
			e.Name = "GlowEye"
		else
			eyePart(model, { Size = Vector3.one * r * 2, CFrame = CFrame.new(base), Color = WHITE })
			eyePart(model, {
				Size = Vector3.one * r * 1.3,
				CFrame = CFrame.new(base + Vector3.new(0, -r * 0.05, -r * 0.45)),
				Color = BLACK,
			})
			if prim.style == "angry" then
				local brow = Parts.make({
					Name = "Brow",
					Size = Vector3.new(r * 2.3, r * 0.45, r * 0.5),
					CFrame = CFrame.new(base + Vector3.new(0, r * 0.95, -r * 0.55))
						* CFrame.Angles(0, 0, math.rad(side * 22)),
					Color = BLACK,
				})
				brow:SetAttribute("Eye", true)
				brow.Parent = model
			else
				eyePart(model, {
					Size = Vector3.one * r * 0.45,
					CFrame = CFrame.new(base + Vector3.new(r * 0.2, r * 0.3, -r * 0.92)),
					Color = WHITE,
					Material = Enum.Material.Neon,
				})
			end
		end
	end
end

local function emitter(parent: BasePart, kind: string, color: Color3): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = "Fx_" .. kind
	e.LightEmission = 1
	e.LockedToPart = false
	if kind == "fire" then
		e.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 70, 30))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new(0.2, 1)
		e.Lifetime = NumberRange.new(0.4, 0.8)
		e.Rate = 14
		e.Speed = NumberRange.new(1.5, 3)
		e.Acceleration = Vector3.new(0, 4, 0)
		e.SpreadAngle = Vector2.new(25, 25)
	elseif kind == "embers" then
		e.Color = ColorSequence.new(Color3.fromRGB(255, 160, 60))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.8, 1.6)
		e.Rate = 6
		e.Speed = NumberRange.new(1, 2.5)
		e.Acceleration = Vector3.new(0, 2, 0)
		e.SpreadAngle = Vector2.new(60, 60)
	elseif kind == "snow" then
		e.Color = ColorSequence.new(Color3.fromRGB(220, 245, 255))
		e.Size = NumberSequence.new(0.18)
		e.Lifetime = NumberRange.new(1, 2)
		e.Rate = 6
		e.Speed = NumberRange.new(0.3, 0.8)
		e.Acceleration = Vector3.new(0, -1.5, 0)
		e.SpreadAngle = Vector2.new(180, 180)
	else
		e.Texture = SPARKLE
		e.Color = ColorSequence.new(color)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.6, 1.2)
		e.Rate = 4
		e.Speed = NumberRange.new(0.5, 1.5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rotation = NumberRange.new(0, 360)
	end
	e.Parent = parent
	return e
end

-- Mutacja: ten sam model, inny materiał/kolor/cząsteczki.
local function applyMutation(model: Model, core: BasePart, mutation: string)
	local index = 0
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") or d.Name == "Root" or d:GetAttribute("Eye") then
			continue
		end
		index += 1
		local neon = d.Material == Enum.Material.Neon
		if mutation == "Gold" then
			d.Color = d.Color:Lerp(Color3.fromRGB(255, 200, 50), 0.8)
			if not neon then
				d.Material = Enum.Material.Foil
				d.Reflectance = 0.15
			end
		elseif mutation == "Ice" then
			d.Color = d.Color:Lerp(Color3.fromRGB(170, 230, 255), 0.75)
			if not neon then
				d.Material = Enum.Material.Glass
				d.Transparency = math.max(d.Transparency, 0.12)
			end
		elseif mutation == "Rainbow" then
			d.Color = Color3.fromHSV((index * 0.13) % 1, 0.65, 1)
		elseif mutation == "Glitch" then
			local glitch = { Color3.fromRGB(255, 60, 220), Color3.fromRGB(60, 255, 230), Color3.fromRGB(30, 20, 50) }
			d.Color = glitch[(index % #glitch) + 1]
			if index % 2 == 0 then
				d.Material = Enum.Material.Neon
			end
		elseif mutation == "Eclipse" then
			d.Color = if neon then Color3.fromRGB(255, 140, 40) else d.Color:Lerp(Color3.fromRGB(20, 10, 30), 0.85)
		end
	end
	local info: { Id: string, Color: Color3 }? = nil
	for _, m in Config.Creatures.Mutations do
		if m.Id == mutation then
			info = m
		end
	end
	if info then
		emitter(core, if mutation == "Ice" then "snow" else "sparkle", info.Color).Rate = 8
		if mutation == "Glitch" then
			local h = Instance.new("Highlight")
			h.FillTransparency = 1
			h.OutlineColor = info.Color
			h.Parent = model
		end
	end
end

function CreatureBuilder.sizeScale(sizeId: string): number
	for _, s in Config.Creatures.Sizes do
		if s.Id == sizeId then
			return s.Scale
		end
	end
	return 1
end

-- id = Creatures.Id, sizeId = "Mini" | "Normal" | "Big" | "Huge", mutation = "" albo nazwa mutacji
function CreatureBuilder.build(id: string, sizeId: string?, mutation: string?): Model
	local def = Creatures.ById[id] or Creatures.List[1]
	local model = Instance.new("Model")
	model.Name = def.Id
	model:SetAttribute("CreatureId", def.Id)
	model:SetAttribute("Size", sizeId or "Normal")
	model:SetAttribute("Mutation", mutation or "")

	local root = Parts.make({
		Name = "Root",
		Size = Vector3.new(1, 0.2, 1),
		CFrame = CFrame.new(0, 0.1, 0),
		Transparency = 1,
		Parent = model,
	})
	model.PrimaryPart = root

	local core: BasePart? = nil
	for _, prim in def.Parts do
		if prim.t == "eyes" then
			makeEyes(model, prim, def.Palette)
			continue
		end
		local part = makePrim(model, prim, def.Palette, prim.p, prim.r)
		core = core or part
		if prim.m then
			local r = prim.r
			local mirrored = if r then Vector3.new(r.X, -r.Y, -r.Z) else nil
			makePrim(model, prim, def.Palette, Vector3.new(-prim.p.X, prim.p.Y, prim.p.Z), mirrored)
		end
	end
	local corePart = core or root
	corePart.Name = "Core"

	local rarityColor = Config.RarityColors[def.Rarity] or WHITE
	if def.Fx then
		for _, kind in def.Fx do
			emitter(corePart, kind, rarityColor)
		end
	end
	if def.Rarity == "Mythic" or def.Rarity == "Secret" then
		Parts.light(corePart, rarityColor, 10, 1.5)
	end
	if mutation and mutation ~= "" then
		applyMutation(model, corePart, mutation)
	end

	local scale = Config.Creatures.BaseScale * CreatureBuilder.sizeScale(sizeId or "Normal")
	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	return model
end

return CreatureBuilder
