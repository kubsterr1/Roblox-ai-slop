--!strict
-- Buduje magiczną rękawicę z części i przypina ją do dłoni postaci.

local Gauntlets = require(script.Parent.Parent.Data.Gauntlets)
local Parts = require(script.Parent.Parts)

local GauntletBuilder = {}

local function darker(c: Color3, k: number): Color3
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

-- Model rękawicy w układzie dłoni: +Y = nadgarstek, -Y = palce, -Z = wnętrze dłoni (przód).
function GauntletBuilder.build(id: string): Model
	local def = Gauntlets[id] or Gauntlets.Starter
	local model = Instance.new("Model")
	model.Name = "Gauntlet"
	model:SetAttribute("GauntletId", def.Id)

	local palm = Parts.ellipsoid({
		Name = "Palm",
		Size = Vector3.new(1.15, 1.05, 0.85),
		Color = def.GloveColor,
		Material = Enum.Material.SmoothPlastic,
		Anchored = false,
		Parent = model,
	})
	model.PrimaryPart = palm

	-- mankiet
	Parts.cylinderY({
		Name = "Cuff",
		Size = Vector3.new(1.05, 0.55, 1.05),
		CFrame = CFrame.new(0, 0.62, 0),
		Color = darker(def.GloveColor, 0.8),
		Anchored = false,
		Parent = model,
	})
	Parts.cylinderY({
		Name = "CuffGlow",
		Size = Vector3.new(1.1, 0.14, 1.1),
		CFrame = CFrame.new(0, 0.42, 0),
		Color = def.CoreColor,
		Material = Enum.Material.Neon,
		Anchored = false,
		Parent = model,
	})

	-- palce (krótkie, zaokrąglone)
	for i = 1, 4 do
		local x = -0.39 + (i - 1) * 0.26
		Parts.ellipsoid({
			Name = "Finger" .. i,
			Size = Vector3.new(0.24, 0.5, 0.3),
			CFrame = CFrame.new(x, -0.62, -0.05),
			Color = def.GloveColor,
			Anchored = false,
			Parent = model,
		})
	end
	Parts.ellipsoid({
		Name = "Thumb",
		Size = Vector3.new(0.26, 0.45, 0.3),
		CFrame = CFrame.new(-0.6, -0.15, -0.12) * CFrame.Angles(0, 0, math.rad(-35)),
		Color = def.GloveColor,
		Anchored = false,
		Parent = model,
	})

	-- świecący rdzeń na grzbiecie dłoni (jeden, w kolorze rękawicy)
	local core = Parts.ball({
		Name = "Core",
		Size = Vector3.one * 0.42,
		CFrame = CFrame.new(0, 0.05, 0.38),
		Color = def.CoreColor,
		Material = Enum.Material.Neon,
		Anchored = false,
		Parent = model,
	})
	Parts.light(core, def.CoreColor, 8, 1.2)

	-- punkt startu wiązki: przed wnętrzem dłoni
	local origin = Instance.new("Attachment")
	origin.Name = "BeamOrigin"
	origin.Position = Vector3.new(0, -0.3, -0.55)
	origin.Parent = palm

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Massless = true
		end
	end
	Parts.weldAll(model, palm)
	return model
end

-- Przypina rękawicę do prawej dłoni (R15: RightHand, R6: Right Arm).
function GauntletBuilder.attach(character: Model, id: string): Model?
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return nil
	end
	local old = character:FindFirstChild("Gauntlet")
	if old then
		old:Destroy()
	end
	local model = GauntletBuilder.build(id)
	local palm = model.PrimaryPart :: BasePart
	-- dopasuj wielkość do dłoni (rękawica jest trochę większa niż dłoń = kreskówkowo)
	local scale = math.max(hand.Size.X, hand.Size.Z) / 0.75
	if hand.Name == "Right Arm" then
		scale = 1.1
	end
	model:ScaleTo(math.clamp(scale, 0.6, 2))
	local offset = if hand.Name == "Right Arm" then CFrame.new(0, -0.8, 0) else CFrame.new(0, -0.05, 0)
	model:PivotTo(hand.CFrame * offset)
	local weld = Instance.new("Weld")
	weld.Part0 = hand
	weld.Part1 = palm
	weld.C0 = offset
	weld.Parent = palm
	model.Parent = character
	return model
end

return GauntletBuilder
