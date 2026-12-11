--!strict
-- Kolorowe, jasne oświetlenie kosmosu: Atmosphere, Bloom, ColorCorrection.

local Lighting = game:GetService("Lighting")

local Atmosphere = {}

local function getOrCreate<T>(className: string, name: string): T
	local existing = Lighting:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing :: any
	end
	local inst = Instance.new(className :: any)
	inst.Name = name
	inst.Parent = Lighting
	return inst :: any
end

function Atmosphere.apply()
	Lighting.ClockTime = 0 -- noc = gwiazdy na niebie
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(120, 100, 170)
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 150, 230)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 100000

	-- usuń domyślne niebo (dzienne)
	for _, child in Lighting:GetChildren() do
		if child:IsA("Sky") then
			child:Destroy()
		end
	end
	local sky = Instance.new("Sky")
	sky.Name = "SpaceSky"
	sky.StarCount = 5000
	sky.CelestialBodiesShown = false
	sky.Parent = Lighting

	local atmo = getOrCreate("Atmosphere", "SpaceAtmosphere") :: Atmosphere
	atmo.Density = 0.32
	atmo.Offset = 0.1
	atmo.Color = Color3.fromRGB(170, 110, 255)
	atmo.Decay = Color3.fromRGB(255, 120, 200)
	atmo.Glare = 0.4
	atmo.Haze = 1.6

	local bloom = getOrCreate("BloomEffect", "SpaceBloom") :: BloomEffect
	bloom.Intensity = 0.9
	bloom.Size = 28
	bloom.Threshold = 1.6

	local cc = getOrCreate("ColorCorrectionEffect", "SpaceColor") :: ColorCorrectionEffect
	cc.Saturation = 0.25
	cc.Contrast = 0.08
	cc.Brightness = 0.03
	cc.TintColor = Color3.fromRGB(255, 248, 255)
end

return Atmosphere
