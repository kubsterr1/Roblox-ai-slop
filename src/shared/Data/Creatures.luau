--!strict
-- 21 stworków (20 + 1 sekretny). Każdy jest złożony z prostych części (do ~25).
-- Układ: stopy na y = 0, przód patrzy w -Z, oś X = lewo/prawo, jednostki = studs.
--
-- Część (Prim):
--   t  = "ball" | "ell" (elipsoida) | "box" | "wedge" | "cyl" (walec pionowy) | "eyes"
--   s  = rozmiar, p = pozycja, r = obrót w stopniach (X, Y, Z)
--   c  = kolor: klucz palety ("main", "accent", "belly", "dark", "glow", "white") albo Color3
--   m  = true -> lustrzana kopia po drugiej stronie (x -> -x)
--   mat = "neon" | "glass" | "ff" (ForceField) | "metal", a = przezroczystość
-- Oczy: t = "eyes", p = środek między oczami (z = przód twarzy), x = połowa rozstawu,
--   size = promień, style = "cute" | "angry" | "glow" (glow używa koloru c).
-- fx = efekty cząsteczkowe: "fire" | "embers" | "sparkle" | "snow"

export type Prim = {
	t: string,
	s: Vector3?,
	p: Vector3,
	r: Vector3?,
	c: (string | Color3)?,
	m: boolean?,
	mat: string?,
	a: number?,
	x: number?,
	size: number?,
	style: string?,
}

export type CreatureDef = {
	Id: string,
	Name: string,
	Rarity: string,
	Constellation: string,
	Palette: { [string]: Color3 },
	Parts: { Prim },
	Fx: { string }?,
}

local V = Vector3.new
local C = Color3.fromRGB

local function P(t: string, s: Vector3, p: Vector3, c: (string | Color3)?, opts: { [string]: any }?): Prim
	local prim: Prim = { t = t, s = s, p = p, c = c }
	if opts then
		prim.r = opts.r
		prim.m = opts.m
		prim.mat = opts.mat
		prim.a = opts.a
	end
	return prim
end

local function eyes(p: Vector3, x: number, size: number, style: string, c: (string | Color3)?): Prim
	return { t = "eyes", p = p, x = x, size = size, style = style, c = c }
end

local function ball(d: number, p: Vector3, c: (string | Color3)?, opts: { [string]: any }?): Prim
	return P("ball", V(d, d, d), p, c, opts)
end

-- 4 nogi dla czworonogów
local function legs(list: { Prim }, s: Vector3, x: number, y: number, zFront: number, zBack: number, c: string)
	table.insert(list, P("cyl", s, V(x, y, zFront), c, { m = true }))
	table.insert(list, P("cyl", s, V(x, y, zBack), c, { m = true }))
end

local list: { CreatureDef } = {}

local function add(def: CreatureDef)
	table.insert(list, def)
end

-- Cuties (Common) -------------------------------------------------------------

add({
	Id = "Fluffo",
	Name = "Fluffo",
	Rarity = "Common",
	Constellation = "Cuties",
	Palette = { main = C(255, 205, 232), accent = C(255, 140, 200), belly = C(255, 255, 255) },
	Parts = {
		ball(2.6, V(0, 1.4, 0), "main"),
		ball(1.0, V(0.8, 2.6, 0.1), "main", { m = true }),
		ball(0.55, V(0.8, 2.65, -0.25), "accent", { m = true }),
		eyes(V(0, 1.6, -1.15), 0.45, 0.42, "cute"),
		ball(0.4, V(0.85, 1.2, -1.0), "accent", { m = true, a = 0.3 }),
		P("ell", V(0.8, 0.4, 1.0), V(0.6, 0.2, -0.3), "main", { m = true }),
	},
	Fx = { "sparkle" },
})

add({
	Id = "Jellybop",
	Name = "Jellybop",
	Rarity = "Common",
	Constellation = "Cuties",
	Palette = { main = C(120, 255, 200), accent = C(255, 120, 200), belly = C(210, 255, 240) },
	Parts = {
		P("ell", V(2.8, 2.4, 2.8), V(0, 1.2, 0), "main", { mat = "glass", a = 0.25 }),
		ball(1.2, V(0, 1.3, 0), "belly", { a = 0.3 }),
		eyes(V(0, 1.7, -1.25), 0.5, 0.4, "cute"),
		P("ell", V(0.5, 0.8, 0.5), V(1.1, 0.35, -0.6), "main", { m = true, mat = "glass", a = 0.25 }),
		P("cyl", V(0.15, 0.8, 0.15), V(0, 2.7, 0), "main"),
		ball(0.45, V(0, 3.15, 0), "accent", { mat = "neon" }),
	},
})

add({
	Id = "StarKitty",
	Name = "Star Kitty",
	Rarity = "Common",
	Constellation = "Cuties",
	Palette = { main = C(255, 215, 150), accent = C(255, 160, 80), belly = C(255, 250, 240), glow = C(255, 230, 80) },
	Parts = {
		P("ell", V(1.8, 1.4, 2.0), V(0, 0.9, 0.2), "main"),
		ball(2.0, V(0, 2.1, -0.4), "main"),
		P("wedge", V(0.3, 0.8, 0.7), V(0.6, 3.0, -0.4), "main", { r = V(0, 90, -12), m = true }),
		P("box", V(0.45, 0.45, 0.15), V(0, 2.75, -1.32), "glow", { r = V(0, 0, 45), mat = "neon" }),
		P("box", V(0.42, 0.42, 0.14), V(0, 2.75, -1.33), "glow", { mat = "neon" }),
		eyes(V(0, 2.05, -1.35), 0.45, 0.38, "cute"),
		P("ell", V(0.8, 0.45, 0.3), V(0, 1.75, -1.33), "belly"),
		P("cyl", V(0.3, 1.6, 0.3), V(0, 1.4, 1.3), "main", { r = V(-35, 0, 0) }),
		ball(0.45, V(0, 2.1, 1.75), "accent"),
		P("ell", V(0.5, 0.35, 0.6), V(0.5, 0.18, -0.5), "belly", { m = true }),
	},
})

add({
	Id = "Bubblefin",
	Name = "Bubblefin",
	Rarity = "Common",
	Constellation = "Cuties",
	Palette = { main = C(90, 190, 255), accent = C(255, 170, 90), white = C(210, 245, 255) },
	Parts = {
		ball(3.0, V(0, 1.6, 0), "white", { mat = "glass", a = 0.65 }),
		P("ell", V(1.4, 1.2, 1.6), V(0, 1.6, 0), "main"),
		P("ell", V(0.2, 0.6, 0.5), V(0.75, 1.5, 0.1), "accent", { r = V(0, 0, 30), m = true }),
		P("ell", V(0.2, 1.0, 0.8), V(0, 1.6, 1.0), "accent"),
		P("ell", V(0.15, 0.6, 0.7), V(0, 2.25, 0.1), "accent"),
		eyes(V(0, 1.75, -0.75), 0.35, 0.32, "cute"),
		ball(0.3, V(0.5, 2.7, -0.8), "white", { mat = "glass", a = 0.4 }),
		ball(0.2, V(0.75, 3.1, -0.6), "white", { mat = "glass", a = 0.4 }),
	},
})

-- Space Farm (Uncommon) -------------------------------------------------------

local cowParts: { Prim } = {
	P("ell", V(2.0, 1.5, 2.4), V(0, 1.1, 0.3), "main"),
	ball(1.7, V(0, 2.1, -0.9), "main"),
	ball(2.4, V(0, 2.15, -0.9), "glow", { mat = "glass", a = 0.65 }),
	P("ell", V(0.1, 0.7, 0.9), V(1.0, 1.2, 0.4), "accent", { m = true }),
	P("ell", V(1.0, 0.6, 0.4), V(0, 1.8, -1.65), "belly"),
	P("ell", V(0.25, 0.5, 0.25), V(0.5, 2.9, -0.9), C(240, 230, 190), { r = V(0, 0, -25), m = true }),
	P("ell", V(0.6, 0.25, 0.35), V(0.85, 2.35, -0.8), "main", { r = V(0, 0, -20), m = true }),
	eyes(V(0, 2.3, -1.65), 0.4, 0.3, "cute"),
}
legs(cowParts, V(0.5, 0.7, 0.5), 0.6, 0.35, -0.3, 0.9, "accent")
add({
	Id = "MoonCow",
	Name = "Moo-n Cow",
	Rarity = "Uncommon",
	Constellation = "Space Farm",
	Palette = { main = C(250, 250, 250), accent = C(45, 45, 60), belly = C(255, 170, 190), glow = C(180, 240, 255) },
	Parts = cowParts,
})

add({
	Id = "CometChick",
	Name = "Comet Chick",
	Rarity = "Uncommon",
	Constellation = "Space Farm",
	Palette = { main = C(255, 225, 90), accent = C(255, 140, 40), glow = C(255, 100, 40), white = C(255, 240, 120) },
	Parts = {
		ball(2.2, V(0, 1.2, 0), "main"),
		P("ell", V(0.3, 0.6, 0.3), V(0, 2.45, -0.2), "main", { r = V(20, 0, 0) }),
		P("ell", V(0.55, 0.3, 0.5), V(0, 1.3, -1.1), "accent"),
		P("ell", V(0.3, 0.9, 1.0), V(1.1, 1.2, 0.1), "main", { r = V(0, 0, -20), m = true }),
		P("ell", V(0.6, 0.6, 1.2), V(0, 1.6, 1.2), "glow", { r = V(-35, 0, 0), mat = "neon" }),
		P("ell", V(0.4, 0.4, 0.9), V(0, 2.0, 1.6), "white", { r = V(-50, 0, 0), mat = "neon" }),
		P("ell", V(0.45, 0.2, 0.6), V(0.45, 0.1, -0.2), "accent", { m = true }),
		eyes(V(0, 1.6, -1.0), 0.4, 0.3, "cute"),
	},
	Fx = { "fire" },
})

add({
	Id = "OrbitSnail",
	Name = "Orbit Snail",
	Rarity = "Uncommon",
	Constellation = "Space Farm",
	Palette = { main = C(150, 255, 170), accent = C(190, 130, 255), glow = C(255, 220, 120) },
	Parts = {
		P("ell", V(1.4, 0.7, 3.0), V(0, 0.35, -0.2), "main"),
		P("ell", V(1.0, 1.4, 1.0), V(0, 1.0, -1.4), "main", { r = V(-15, 0, 0) }),
		P("cyl", V(0.15, 0.8, 0.15), V(0.3, 1.9, -1.5), "main", { r = V(0, 0, -15), m = true }),
		eyes(V(0, 2.35, -1.55), 0.42, 0.28, "cute"),
		ball(2.1, V(0, 1.6, 0.5), "accent"),
		P("cyl", V(3.2, 0.12, 3.2), V(0, 1.6, 0.5), "glow", { r = V(25, 0, 15), mat = "neon", a = 0.15 }),
	},
})

add({
	Id = "CrystalHedgehog",
	Name = "Crystal Hedgehog",
	Rarity = "Uncommon",
	Constellation = "Space Farm",
	Palette = { main = C(205, 165, 135), accent = C(120, 230, 255), belly = C(255, 232, 212), dark = C(70, 50, 60) },
	Parts = {
		P("ell", V(2.2, 1.6, 2.4), V(0, 0.95, 0.1), "main"),
		P("ell", V(1.3, 1.0, 0.6), V(0, 1.0, -1.0), "belly"),
		ball(0.3, V(0, 1.05, -1.35), "dark"),
		P("box", V(0.35, 1.0, 0.35), V(0, 1.9, 0.3), "accent", { r = V(20, 45, 0), mat = "glass", a = 0.1 }),
		P(
			"box",
			V(0.35, 1.0, 0.35),
			V(0.6, 1.7, 0.5),
			"accent",
			{ r = V(20, 0, -30), mat = "glass", a = 0.1, m = true }
		),
		P("box", V(0.35, 0.9, 0.35), V(0, 1.6, 1.0), "accent", { r = V(60, 45, 0), mat = "neon" }),
		P(
			"box",
			V(0.3, 0.8, 0.3),
			V(0.75, 1.3, 0.9),
			"accent",
			{ r = V(50, 0, -45), mat = "glass", a = 0.1, m = true }
		),
		P("box", V(0.3, 0.8, 0.3), V(0.3, 1.95, -0.25), "accent", { r = V(-10, 0, -15), mat = "neon", m = true }),
		eyes(V(0, 1.35, -1.05), 0.35, 0.25, "cute"),
		P("ell", V(0.4, 0.25, 0.5), V(0.55, 0.12, -0.6), "dark", { m = true }),
	},
	Fx = { "sparkle" },
})

-- Guardians (Rare / Epic) -----------------------------------------------------

local foxParts: { Prim } = {
	P("ell", V(1.6, 1.4, 2.4), V(0, 1.1, 0.3), "main"),
	ball(1.6, V(0, 2.1, -0.9), "main"),
	P("ell", V(0.7, 0.5, 0.9), V(0, 1.9, -1.7), "belly"),
	ball(0.25, V(0, 2.0, -2.15), "dark"),
	P("wedge", V(0.25, 0.9, 0.7), V(0.5, 3.0, -0.9), "main", { r = V(0, 90, -10), m = true }),
	P("ell", V(0.9, 0.9, 2.0), V(0, 1.9, 1.6), "accent", { r = V(-45, 0, 0), mat = "glass", a = 0.15 }),
	P("ell", V(0.6, 0.6, 0.7), V(0, 2.6, 2.2), "belly"),
	eyes(V(0, 2.3, -1.55), 0.38, 0.28, "cute"),
	P("box", V(0.35, 0.35, 0.1), V(0, 2.65, -1.62), "accent", { r = V(0, 0, 45), mat = "neon" }),
}
legs(foxParts, V(0.4, 0.8, 0.4), 0.45, 0.4, -0.4, 0.9, "main")
add({
	Id = "PrismFox",
	Name = "Prism Fox",
	Rarity = "Rare",
	Constellation = "Guardians",
	Palette = { main = C(140, 220, 255), accent = C(255, 150, 230), belly = C(255, 255, 255), dark = C(50, 40, 80) },
	Parts = foxParts,
	Fx = { "sparkle" },
})

local pupParts: { Prim } = {
	P("box", V(1.6, 1.2, 2.2), V(0, 1.1, 0.2), "main"),
	P("box", V(1.6, 1.4, 1.4), V(0, 2.2, -0.9), "main"),
	P("box", V(1.3, 0.6, 0.1), V(0, 2.25, -1.62), "dark"),
	eyes(V(0, 2.25, -1.68), 0.33, 0.24, "glow", "accent"),
	P("cyl", V(0.1, 0.8, 0.1), V(0.4, 3.25, -0.9), "dark"),
	ball(0.3, V(0.4, 3.7, -0.9), "accent", { mat = "neon" }),
	P("box", V(0.25, 0.6, 0.5), V(0.85, 2.6, -0.9), "dark", { r = V(0, 0, -15), m = true }),
	P("cyl", V(0.15, 0.7, 0.15), V(0, 1.8, 1.4), "dark", { r = V(-40, 0, 0) }),
	ball(0.25, V(0, 2.1, 1.65), "accent", { mat = "neon" }),
	ball(0.4, V(0, 1.2, -0.85), "accent", { mat = "neon" }),
}
legs(pupParts, V(0.45, 0.7, 0.45), 0.5, 0.35, -0.5, 0.9, "dark")
add({
	Id = "RoboPup",
	Name = "Robo Pup",
	Rarity = "Rare",
	Constellation = "Guardians",
	Palette = { main = C(175, 195, 225), accent = C(90, 190, 255), dark = C(60, 70, 95) },
	Parts = pupParts,
})

local turtleParts: { Prim } = {
	P("ell", V(2.6, 1.6, 2.8), V(0, 1.35, 0.2), "accent"),
	P("ell", V(2.9, 0.4, 3.1), V(0, 0.75, 0.2), "main"),
	ball(0.6, V(0, 2.12, 0.2), "glow", { mat = "neon" }),
	ball(0.45, V(0.7, 1.9, -0.3), "glow", { mat = "neon", m = true }),
	ball(0.45, V(0.7, 1.9, 0.8), "glow", { mat = "neon", m = true }),
	ball(1.2, V(0, 1.2, -1.65), "main"),
	eyes(V(0, 1.4, -2.2), 0.3, 0.25, "angry"),
	P("ell", V(0.7, 0.6, 0.7), V(1.0, 0.3, -0.7), "main", { m = true }),
	P("ell", V(0.7, 0.6, 0.7), V(1.0, 0.3, 1.0), "main", { m = true }),
}
add({
	Id = "MagmaTurtle",
	Name = "Magma Turtle",
	Rarity = "Epic",
	Constellation = "Guardians",
	Palette = { main = C(120, 200, 110), accent = C(75, 50, 50), glow = C(255, 120, 40) },
	Parts = turtleParts,
	Fx = { "embers" },
})

add({
	Id = "StormBat",
	Name = "Storm Bat",
	Rarity = "Epic",
	Constellation = "Guardians",
	Palette = {
		main = C(95, 70, 165),
		accent = C(255, 230, 90),
		belly = C(150, 125, 215),
		dark = C(45, 35, 80),
		white = C(255, 255, 255),
	},
	Parts = {
		ball(1.8, V(0, 1.8, 0), "main"),
		P("ell", V(1.1, 1.2, 0.4), V(0, 1.6, -0.75), "belly"),
		P("wedge", V(0.25, 1.0, 0.7), V(0.5, 2.9, 0), "main", { r = V(0, 90, -15), m = true }),
		P("ell", V(2.2, 1.4, 0.15), V(1.8, 2.0, 0.2), "dark", { r = V(0, 0, 20), m = true }),
		P("box", V(0.15, 0.9, 0.1), V(1.9, 2.0, 0.05), "accent", { r = V(0, 0, 35), mat = "neon", m = true }),
		P("box", V(0.15, 0.6, 0.1), V(2.3, 1.6, 0.05), "accent", { r = V(0, 0, -20), mat = "neon", m = true }),
		eyes(V(0, 2.0, -0.8), 0.35, 0.27, "angry"),
		P("box", V(0.12, 0.22, 0.1), V(0.15, 1.33, -0.84), "white", { r = V(0, 0, 0), m = true }),
		P("ell", V(0.3, 0.35, 0.3), V(0.4, 0.8, 0), "dark", { m = true }),
	},
	Fx = { "sparkle" },
})

-- Beasts (Legendary) ----------------------------------------------------------

local wolfParts: { Prim } = {
	P("ell", V(1.8, 1.6, 2.8), V(0, 1.4, 0.3), "main"),
	P("ell", V(1.4, 1.3, 0.9), V(0, 1.7, -0.8), "belly"),
	P("ell", V(1.5, 1.4, 1.6), V(0, 2.6, -1.2), "main"),
	P("ell", V(0.8, 0.6, 1.0), V(0, 2.35, -2.1), "main"),
	ball(0.25, V(0, 2.5, -2.6), "dark"),
	P("wedge", V(0.25, 0.9, 0.7), V(0.45, 3.5, -1.1), "main", { r = V(0, 90, -10), m = true }),
	P("ell", V(0.7, 0.7, 2.0), V(0, 2.0, 1.9), "accent", { r = V(-35, 0, 0), mat = "neon", a = 0.2 }),
	ball(0.35, V(0.6, 1.9, 0.5), "accent", { mat = "neon", m = true }),
	eyes(V(0, 2.75, -1.9), 0.35, 0.2, "glow", "glow"),
}
legs(wolfParts, V(0.45, 1.0, 0.45), 0.5, 0.5, -0.5, 1.1, "main")
add({
	Id = "ShadowWolf",
	Name = "Shadow Wolf",
	Rarity = "Legendary",
	Constellation = "Beasts",
	Palette = {
		main = C(45, 35, 90),
		accent = C(165, 95, 255),
		belly = C(95, 75, 160),
		dark = C(20, 15, 35),
		glow = C(110, 240, 255),
	},
	Parts = wolfParts,
	Fx = { "sparkle" },
})

add({
	Id = "VolcanoGolem",
	Name = "Volcano Golem",
	Rarity = "Legendary",
	Constellation = "Beasts",
	Palette = { main = C(95, 85, 95), accent = C(255, 110, 30), glow = C(255, 205, 60) },
	Parts = {
		P("box", V(2.2, 2.0, 1.6), V(0, 2.2, 0), "main"),
		P("box", V(1.3, 1.1, 1.2), V(0, 3.75, -0.1), "main"),
		ball(0.9, V(0, 2.3, -0.62), "accent", { mat = "neon" }),
		P("box", V(0.8, 1.8, 0.8), V(1.6, 2.0, 0), "main", { r = V(0, 0, 8), m = true }),
		P("box", V(1.0, 0.9, 1.0), V(1.75, 0.95, 0), "main", { m = true }),
		P("box", V(0.8, 1.2, 0.9), V(0.6, 0.6, 0), "main", { m = true }),
		P("box", V(0.15, 1.2, 0.1), V(0.6, 2.3, -0.81), "accent", { r = V(0, 0, 20), mat = "neon", m = true }),
		P("cyl", V(0.8, 0.3, 0.8), V(0, 4.42, -0.1), "accent", { mat = "neon" }),
		eyes(V(0, 3.8, -0.72), 0.3, 0.22, "glow", "glow"),
	},
	Fx = { "embers" },
})

local spiderParts: { Prim } = {
	ball(1.8, V(0, 1.5, 0.5), "main"),
	ball(1.3, V(0, 1.4, -0.8), "main"),
	ball(0.6, V(0, 2.3, 0.6), "accent", { mat = "neon" }),
	P("cyl", V(1.1, 0.1, 1.1), V(0, 2.32, 0.6), "accent", { mat = "neon", a = 0.3 }),
	eyes(V(0, 1.6, -1.4), 0.3, 0.25, "glow", "glow"),
	eyes(V(0, 1.95, -1.25), 0.2, 0.15, "glow", "glow"),
}
for _, z in { -0.5, 0.3, 1.1 } do
	table.insert(
		spiderParts,
		P("box", V(0.25, 1.9, 0.25), V(1.25, 0.85, z), "main", { r = V(z * 15, 0, 40), m = true })
	)
end
add({
	Id = "VoidStalker",
	Name = "Void Stalker",
	Rarity = "Legendary",
	Constellation = "Beasts",
	Palette = { main = C(35, 28, 60), accent = C(200, 80, 255), glow = C(255, 70, 200) },
	Parts = spiderParts,
	Fx = { "sparkle" },
})

local drakeParts: { Prim } = {
	P("ell", V(2.0, 1.8, 3.0), V(0, 1.6, 0.4), "main"),
	P("ell", V(1.3, 1.4, 0.8), V(0, 1.7, -0.9), "belly"),
	P("ell", V(1.4, 1.2, 1.8), V(0, 2.9, -1.5), "main"),
	P("ell", V(0.9, 0.7, 0.9), V(0, 2.7, -2.4), "main"),
	P("box", V(0.25, 1.0, 0.25), V(0.4, 3.7, -1.2), "white", { r = V(-30, 0, -15), m = true }),
	P("ell", V(2.6, 1.6, 0.15), V(2.0, 2.9, 0.6), "accent", { r = V(0, 25, 30), mat = "neon", a = 0.35, m = true }),
	P("ell", V(0.7, 0.7, 2.4), V(0, 1.4, 2.4), "main", { r = V(20, 0, 0) }),
	P("box", V(0.5, 0.5, 0.5), V(0, 1.0, 3.5), "accent", { r = V(45, 0, 45), mat = "neon" }),
	P("box", V(0.2, 0.5, 0.4), V(0, 2.55, 0.0), "accent", { r = V(45, 0, 0), mat = "neon" }),
	P("box", V(0.2, 0.5, 0.4), V(0, 2.5, 0.8), "accent", { r = V(45, 0, 0), mat = "neon" }),
	eyes(V(0, 3.1, -2.3), 0.38, 0.2, "glow", "glow"),
}
legs(drakeParts, V(0.55, 1.0, 0.55), 0.6, 0.5, -0.4, 1.2, "main")
add({
	Id = "NebulaDrake",
	Name = "Nebula Drake",
	Rarity = "Legendary",
	Constellation = "Beasts",
	Palette = {
		main = C(65, 45, 145),
		accent = C(255, 100, 220),
		belly = C(120, 200, 255),
		white = C(255, 240, 200),
		glow = C(255, 230, 90),
	},
	Parts = drakeParts,
	Fx = { "sparkle" },
})

-- Myths (Mythic) --------------------------------------------------------------

add({
	Id = "SunPhoenix",
	Name = "Sun Phoenix",
	Rarity = "Mythic",
	Constellation = "Myths",
	Palette = { main = C(255, 140, 40), accent = C(255, 230, 80), glow = C(255, 80, 40) },
	Parts = {
		P("ell", V(1.6, 2.0, 1.6), V(0, 1.8, 0), "main"),
		ball(1.2, V(0, 3.1, -0.4), "main"),
		P("ell", V(0.4, 0.3, 0.6), V(0, 3.0, -1.05), "accent"),
		P("ell", V(0.25, 0.9, 0.4), V(0, 3.85, -0.2), "glow", { r = V(-25, 0, 0), mat = "neon" }),
		P("ell", V(0.25, 0.8, 0.4), V(0.25, 3.75, 0), "glow", { r = V(-35, 0, -20), mat = "neon", m = true }),
		P("ell", V(2.4, 1.2, 0.2), V(1.8, 2.6, 0.3), "glow", { r = V(0, 0, 25), mat = "neon", a = 0.1, m = true }),
		P("ell", V(1.4, 0.6, 0.2), V(2.8, 3.2, 0.3), "accent", { r = V(0, 0, 40), mat = "neon", m = true }),
		P("ell", V(0.6, 0.4, 2.0), V(0, 1.2, 1.4), "glow", { r = V(-30, 0, 0), mat = "neon" }),
		P("ell", V(0.4, 0.3, 1.8), V(0.4, 1.1, 1.3), "accent", { r = V(-30, 20, 0), mat = "neon", m = true }),
		P("cyl", V(0.15, 0.8, 0.15), V(0.3, 0.4, 0), "accent", { m = true }),
		eyes(V(0, 3.2, -0.95), 0.28, 0.2, "angry"),
	},
	Fx = { "fire" },
})

add({
	Id = "CosmicWhale",
	Name = "Cosmic Whale",
	Rarity = "Mythic",
	Constellation = "Myths",
	Palette = { main = C(45, 65, 160), accent = C(120, 200, 255), belly = C(205, 232, 255), white = C(255, 255, 255) },
	Parts = {
		P("ell", V(3.0, 2.2, 4.0), V(0, 2.0, 0.2), "main"),
		P("ell", V(2.4, 1.4, 3.4), V(0, 1.5, -0.1), "belly"),
		P("ell", V(0.6, 0.6, 1.6), V(0, 2.3, 2.6), "main", { r = V(-20, 0, 0) }),
		P("ell", V(2.2, 0.2, 0.9), V(0, 2.8, 3.3), "accent"),
		P("ell", V(1.4, 0.2, 0.8), V(1.6, 1.4, -0.4), "accent", { r = V(0, 0, -30), m = true }),
		ball(0.25, V(0.8, 2.95, 0.3), "white", { mat = "neon", m = true }),
		ball(0.25, V(0, 3.1, 1.0), "white", { mat = "neon" }),
		ball(0.2, V(0.5, 2.7, 1.5), "white", { mat = "neon", m = true }),
		eyes(V(0, 2.0, -1.6), 0.9, 0.3, "cute"),
	},
	Fx = { "sparkle" },
})

local griffinParts: { Prim } = {
	P("ell", V(1.8, 1.6, 2.8), V(0, 1.5, 0.4), "main"),
	ball(1.5, V(0, 2.8, -1.1), "belly"),
	P("ell", V(0.45, 0.4, 0.7), V(0, 2.65, -1.95), "accent"),
	P("ell", V(2.6, 1.5, 0.2), V(1.9, 2.9, 0.5), "glow", { r = V(0, 20, 30), mat = "neon", a = 0.2, m = true }),
	P("box", V(0.4, 0.4, 0.15), V(3.0, 3.6, 0.6), "white", { r = V(0, 0, 45), mat = "neon", m = true }),
	P("cyl", V(0.2, 1.4, 0.2), V(0, 1.9, 1.9), "main", { r = V(-50, 0, 0) }),
	ball(0.45, V(0, 2.4, 2.4), "accent"),
	P("ell", V(0.25, 0.7, 0.4), V(0, 3.65, -0.9), "accent", { r = V(-30, 0, 0) }),
	eyes(V(0, 2.95, -1.75), 0.33, 0.2, "angry"),
}
legs(griffinParts, V(0.45, 0.9, 0.45), 0.5, 0.45, -0.4, 1.2, "main")
add({
	Id = "StarGriffin",
	Name = "Star Griffin",
	Rarity = "Mythic",
	Constellation = "Myths",
	Palette = {
		main = C(235, 195, 125),
		accent = C(255, 210, 90),
		belly = C(255, 252, 240),
		glow = C(150, 200, 255),
		white = C(255, 255, 255),
	},
	Parts = griffinParts,
	Fx = { "sparkle" },
})

add({
	Id = "EclipseHydra",
	Name = "Eclipse Hydra",
	Rarity = "Mythic",
	Constellation = "Myths",
	Palette = { main = C(55, 35, 100), accent = C(255, 170, 60), belly = C(115, 85, 175) },
	Parts = {
		P("ell", V(2.4, 1.8, 2.6), V(0, 1.3, 0.4), "main"),
		P("cyl", V(0.5, 1.6, 0.5), V(0, 2.6, -0.6), "belly", { r = V(-15, 0, 0) }),
		P("cyl", V(0.5, 1.5, 0.5), V(0.8, 2.4, -0.4), "belly", { r = V(-10, 0, -30), m = true }),
		ball(0.95, V(0, 3.5, -0.9), "main"),
		ball(0.95, V(1.35, 3.1, -0.6), "main", { m = true }),
		eyes(V(0, 3.6, -1.32), 0.22, 0.15, "glow", "accent"),
		eyes(V(1.35, 3.2, -1.03), 0.2, 0.14, "glow", "accent"),
		eyes(V(-1.35, 3.2, -1.03), 0.2, 0.14, "glow", "accent"),
		P("cyl", V(2.6, 0.15, 2.6), V(0, 3.0, 0.6), "accent", { r = V(90, 0, 0), mat = "neon", a = 0.2 }),
		P("ell", V(0.8, 0.7, 0.8), V(0.9, 0.35, -0.4), "main", { m = true }),
		P("ell", V(0.8, 0.7, 0.8), V(0.9, 0.35, 1.2), "main", { m = true }),
		P("ell", V(0.6, 0.6, 1.8), V(0, 1.0, 2.1), "main", { r = V(15, 0, 0) }),
	},
	Fx = { "sparkle" },
})

-- Sekret ----------------------------------------------------------------------

add({
	Id = "GalaxyDevourer",
	Name = "Galaxy Devourer",
	Rarity = "Secret",
	Constellation = "Secret",
	Palette = {
		main = C(12, 6, 24),
		accent = C(255, 120, 220),
		belly = C(180, 100, 255),
		glow = C(120, 200, 255),
		white = C(255, 255, 255),
	},
	Parts = {
		ball(2.6, V(0, 2.0, 0), "main"),
		ball(2.95, V(0, 2.0, 0), "belly", { mat = "ff", a = 0.2 }),
		P("cyl", V(5.0, 0.15, 5.0), V(0, 2.0, 0), "accent", { r = V(15, 0, 10), mat = "neon", a = 0.1 }),
		P("cyl", V(4.0, 0.1, 4.0), V(0, 2.0, 0), "glow", { r = V(15, 0, 10), mat = "neon" }),
		eyes(V(0, 2.3, -1.2), 0.5, 0.45, "cute"),
		P("ell", V(0.8, 0.25, 0.2), V(0, 1.6, -1.25), "accent", { mat = "neon" }),
		ball(0.3, V(2.2, 2.6, 0.6), "white", { mat = "neon" }),
		ball(0.3, V(-1.8, 1.3, -0.8), "white", { mat = "neon" }),
	},
	Fx = { "sparkle" },
})

-- Indeksy ---------------------------------------------------------------------

local byId: { [string]: CreatureDef } = {}
local byRarity: { [string]: { CreatureDef } } = {}
for _, def in list do
	byId[def.Id] = def
	byRarity[def.Rarity] = byRarity[def.Rarity] or {}
	table.insert(byRarity[def.Rarity], def)
end

return {
	List = list,
	ById = byId,
	ByRarity = byRarity,
}
