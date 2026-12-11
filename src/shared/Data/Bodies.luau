--!strict
-- Typy ciał niebieskich. Rozmiar w studs (średnica).

local Types = require(script.Parent.Parent.Types)

local Bodies: { [string]: Types.BodyKindDef } = {
	Asteroid = {
		Id = "Asteroid",
		MinSize = 10,
		MaxSize = 16,
		Palette = {
			Color3.fromRGB(150, 120, 255),
			Color3.fromRGB(255, 140, 190),
			Color3.fromRGB(110, 200, 255),
			Color3.fromRGB(255, 180, 110),
			Color3.fromRGB(140, 230, 170),
		},
		Material = Enum.Material.Slate,
	},
	Moon = {
		Id = "Moon",
		MinSize = 14,
		MaxSize = 22,
		Palette = {
			Color3.fromRGB(235, 235, 250),
			Color3.fromRGB(200, 220, 255),
			Color3.fromRGB(255, 230, 200),
		},
		Material = Enum.Material.Sand,
	},
	Planet = {
		Id = "Planet",
		MinSize = 26,
		MaxSize = 40,
		Palette = {
			Color3.fromRGB(80, 170, 255),
			Color3.fromRGB(255, 120, 90),
			Color3.fromRGB(120, 230, 140),
			Color3.fromRGB(255, 200, 90),
		},
		Material = Enum.Material.SmoothPlastic,
	},
	Star = {
		Id = "Star",
		MinSize = 34,
		MaxSize = 50,
		Palette = {
			Color3.fromRGB(255, 230, 120),
			Color3.fromRGB(255, 160, 80),
			Color3.fromRGB(150, 200, 255),
		},
		Material = Enum.Material.Neon,
	},
	BlackHole = {
		Id = "BlackHole",
		MinSize = 40,
		MaxSize = 60,
		Palette = {
			Color3.fromRGB(170, 80, 255),
			Color3.fromRGB(255, 90, 200),
		},
		Material = Enum.Material.Glass,
	},
}

return Bodies
