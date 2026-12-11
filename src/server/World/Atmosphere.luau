--!strict
-- Kolorowe, jasne oświetlenie kosmosu: skybox z mgławicą, Atmosphere, Bloom, ColorCorrection.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Atmosphere = {}

-- efekty z szablonu miejsca, które zastępujemy własnymi
local REPLACED = {
	Sky = true,
	Atmosphere = true,
	BloomEffect = true,
	ColorCorrectionEffect = true,
	SunRaysEffect = true,
	DepthOfFieldEffect = true,
}

function Atmosphere.apply()
	for _, child in Lighting:GetChildren() do
		if REPLACED[child.ClassName] then
			child:Destroy()
		end
	end

	-- dzień = skybox w pełnej jasności (w nocy Roblox go przyciemnia)
	Lighting.ClockTime = 14
	Lighting.GeographicLatitude = 0
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(120, 100, 170)
	Lighting.OutdoorAmbient = Color3.fromRGB(175, 155, 235)
	Lighting.EnvironmentDiffuseScale = 0.7
	Lighting.EnvironmentSpecularScale = 0.7
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 100000

	local s = Config.Sky
	local sky = Instance.new("Sky")
	sky.Name = "SpaceSky"
	sky.SkyboxBk = s.Bk
	sky.SkyboxDn = s.Dn
	sky.SkyboxFt = s.Ft
	sky.SkyboxLf = s.Lf
	sky.SkyboxRt = s.Rt
	sky.SkyboxUp = s.Up
	sky.StarCount = 3000
	sky.CelestialBodiesShown = false
	sky.Parent = Lighting

	local atmo = Instance.new("Atmosphere")
	atmo.Name = "SpaceAtmosphere"
	atmo.Density = 0.06
	atmo.Offset = 0
	atmo.Color = Color3.fromRGB(190, 130, 255)
	atmo.Decay = Color3.fromRGB(255, 140, 210)
	atmo.Glare = 0
	atmo.Haze = 0
	atmo.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "SpaceBloom"
	bloom.Intensity = 0.8
	bloom.Size = 26
	bloom.Threshold = 1.5
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "SpaceColor"
	cc.Saturation = 0.3
	cc.Contrast = 0.06
	cc.Brightness = 0.02
	cc.TintColor = Color3.fromRGB(255, 240, 255)
	cc.Parent = Lighting
end

return Atmosphere
