--!strict
-- Dekoracje tła (tylko u klienta): duże kolorowe planety i mgławice daleko w kosmosie.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Parts = require(ReplicatedStorage.Shared.Builders.Parts)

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

	RunService.PreRender:Connect(function(dt)
		for _, d in decos do
			local pivot = d.Model:GetPivot()
			d.Model:PivotTo(pivot * CFrame.Angles(0, d.Spin * dt, 0))
		end
	end)
end

return SkyController
