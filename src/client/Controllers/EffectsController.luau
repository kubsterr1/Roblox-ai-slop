--!strict
-- Efekty: wiązka z rękawicy do ciała, ręka celuje w ciało, kula ląduje i pęka, drgania kamery.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Gauntlets = require(ReplicatedStorage.Shared.Data.Gauntlets)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Parts = require(ReplicatedStorage.Shared.Builders.Parts)
local Progression = require(ReplicatedStorage.Shared.Util.Progression)
local BodyController = require(script.Parent.BodyController)
local PullController = require(script.Parent.PullController)
local Theme = require(script.Parent.Parent.UI.Theme)
local Toast = require(script.Parent.Parent.UI.Toast)

local EffectsController = {}

local localPlayer = Players.LocalPlayer

type BeamFx = {
	Beams: { Beam },
	Emitter: ParticleEmitter?,
	Origin: Attachment,
}
local beams: { [string]: BeamFx } = {}
local fxFolder: Folder
local lowQuality = false -- ustawienie "słabsze efekty" (telefony)

function EffectsController.setLowQuality(on: boolean)
	lowQuality = on
end

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

-- Drgania kamery --------------------------------------------------------------
local shakeUntil = 0
local shakePower = 0
function EffectsController.shake(power: number, duration: number)
	shakePower = math.max(shakePower, power)
	shakeUntil = math.max(shakeUntil, os.clock() + duration)
end

local function getOrigin(userId: number): Attachment?
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local glove = character and character:FindFirstChild("Gauntlet")
	local palm = glove and glove:FindFirstChild("Palm")
	local origin = palm and palm:FindFirstChild("BeamOrigin")
	if origin and origin:IsA("Attachment") then
		return origin
	end
	return nil
end

-- Kto ciągnie to ciało (1–2 graczy, przy Mega-Planecie cały serwer).
local function pullersOf(data: Configuration): { number }
	local state = data:GetAttribute("State")
	local ids: { number } = {}
	if state == "Pulling" then
		for _, attr in { "PullerId", "Puller2Id" } do
			local id = (data:GetAttribute(attr) :: number?) or 0
			if id ~= 0 then
				table.insert(ids, id)
			end
		end
	elseif state == "Mega" then
		local list = (data:GetAttribute("Pullers") :: string?) or ""
		for _, part in string.split(list, ",") do
			local id = tonumber(part)
			if id then
				table.insert(ids, id)
			end
		end
	end
	return ids
end

local function makeBeam(
	origin: Attachment,
	target: Attachment,
	gloveId: string,
	rebirths: number,
	skinId: string
): BeamFx
	local def = Gauntlets[gloveId] or Gauntlets.Starter
	-- każdy rebirth daje nowy kolor wiązki (mityczna rękawica zostaje przy swoim)
	local color1 = def.BeamColor
	local color2 = if gloveId ~= "Gravity"
		then Progression.rebirthBeamColor(rebirths) or def.BeamColor2
		else def.BeamColor2
	-- kupiona skórka wiązki (albo złota wiązka VIP) ma pierwszeństwo
	local skin = if skinId ~= "" then Config.Skins[skinId] else nil
	if skin then
		color1, color2 = skin.Color, skin.Color2
	end
	local outer = Instance.new("Beam")
	outer.Name = "PullBeamOuter"
	outer.Attachment0 = origin
	outer.Attachment1 = target
	outer.Color = ColorSequence.new(color2, color1)
	outer.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	outer.Width0 = 1.6
	outer.Width1 = 4
	outer.LightEmission = 1
	outer.LightInfluence = 0
	outer.FaceCamera = true
	outer.Segments = 24
	outer.Texture = SPARKLE
	outer.TextureMode = Enum.TextureMode.Wrap
	outer.TextureLength = 3
	outer.TextureSpeed = -2.5
	outer.Parent = fxFolder

	local core = Instance.new("Beam")
	core.Name = "PullBeamCore"
	core.Attachment0 = origin
	core.Attachment1 = target
	core.Color = ColorSequence.new(Color3.new(1, 1, 1), color1)
	core.Transparency = NumberSequence.new(0)
	core.Width0 = 0.4
	core.Width1 = 1.2
	core.LightEmission = 1
	core.LightInfluence = 0
	core.FaceCamera = true
	core.Segments = 24
	core.Parent = fxFolder

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "HandSparkles"
	emitter.Texture = SPARKLE
	emitter.Color = ColorSequence.new(color1, color2)
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(0.3, 0.6)
	emitter.Rate = 40
	emitter.Speed = NumberRange.new(3, 6)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Parent = origin

	return { Beams = { outer, core }, Emitter = emitter, Origin = origin }
end

local function removeBeam(id: string)
	local fx = beams[id]
	if fx then
		for _, b in fx.Beams do
			b:Destroy()
		end
		if fx.Emitter then
			fx.Emitter:Destroy()
		end
		beams[id] = nil
	end
end

local function updateBeams()
	local clock = os.clock()
	local seen: { [string]: boolean } = {}
	for id, v in BodyController.all() do
		do
			-- wiązka od każdego ciągnącego (właściciel i ewentualnie drugi gracz)
			for _, pullerId in pullersOf(v.Data) do
				local key = id .. ":" .. pullerId
				local origin = getOrigin(pullerId)
				local core = v.Model.PrimaryPart
				local target = core and core:FindFirstChild("BeamTarget") :: Attachment?
				if origin and target then
					seen[key] = true
					local fx = beams[key]
					if fx and fx.Origin ~= origin then
						removeBeam(key)
						fx = nil
					end
					if not fx then
						local puller = Players:GetPlayerByUserId(pullerId)
						local gloveId = puller and puller:GetAttribute("Gauntlet") :: string? or "Starter"
						local rebirths = puller and puller:GetAttribute("Rebirths") :: number? or 0
						local skin = puller and puller:GetAttribute("Skin") :: string? or ""
						if skin == "" and puller and puller:GetAttribute("Pass_VIP") then
							skin = "VIP"
						end
						fx = makeBeam(origin, target, gloveId or "Starter", rebirths or 0, skin or "")
						beams[key] = fx
					end
					-- "żywa" wiązka: faluje
					local f = fx :: BeamFx
					local mine = pullerId == localPlayer.UserId
					local wobble = if mine and not PullController.inZone() then 4 else 1.5
					for _, b in f.Beams do
						b.CurveSize0 = math.sin(clock * 7 + pullerId % 7) * wobble
						b.CurveSize1 = math.cos(clock * 5.3 + pullerId % 5) * wobble
					end
				end
			end
		end
	end
	for id in beams do
		if not seen[id] then
			removeBeam(id)
		end
	end
end

-- Ręka celuje w ciało (IKControl działa z nowymi stawami AnimationConstraint) --------
local aimed: { [Model]: IKControl } = {}

local function setAim(character: Model, target: Attachment?)
	local ik = aimed[character]
	if not target then
		if ik then
			ik:Destroy()
			aimed[character] = nil
		end
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local upperArm = character:FindFirstChild("RightUpperArm")
	local hand = character:FindFirstChild("RightHand")
	if not humanoid or not upperArm or not hand then
		return -- R6: bez celowania
	end
	if not ik or not ik.Parent then
		ik = Instance.new("IKControl")
		ik.Name = "PullAim"
		ik.Type = Enum.IKControlType.Position
		ik.ChainRoot = upperArm
		ik.EndEffector = hand
		ik.SmoothTime = 0.08
		ik.Weight = 1
		ik.Parent = humanoid
		aimed[character] = ik
	end
	local current = ik :: IKControl
	if current.Target ~= target then
		current.Target = target
	end
end

local function updateArms()
	local wanted: { [Model]: Attachment } = {}
	for _, v in BodyController.all() do
		do
			for _, pullerId in pullersOf(v.Data) do
				local puller = Players:GetPlayerByUserId(pullerId)
				local character = puller and puller.Character
				local core = v.Model.PrimaryPart
				local target = core and core:FindFirstChild("BeamTarget") :: Attachment?
				if character and target then
					wanted[character] = target
				end
			end
		end
	end
	for character in aimed do
		if not wanted[character] then
			setAim(character, nil)
		end
	end
	for character, target in wanted do
		setAim(character, target)
	end
end

-- Postać obraca się do ciągniętego ciała
local function faceTarget(dt: number)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then
		return
	end
	local id = PullController.getBodyId()
	local v = if id then BodyController.get(id) else nil
	if not v then
		humanoid.AutoRotate = true
		return
	end
	humanoid.AutoRotate = false
	local target = v.Model:GetPivot().Position
	local flat = Vector3.new(target.X, root.Position.Y, target.Z)
	if (flat - root.Position).Magnitude > 0.5 then
		local goal = CFrame.lookAt(root.Position, flat)
		root.CFrame = root.CFrame:Lerp(goal, math.min(1, dt * 10))
	end
end

-- Kula: lądowanie, klikanie, pęknięcie -------------------------------------------
local function burst(pos: Vector3, color: Color3, count: number, speed: number, size: number)
	local holder = Parts.make({
		Name = "Burst",
		Size = Vector3.one,
		CFrame = CFrame.new(pos),
		Transparency = 1,
		Parent = fxFolder,
	})
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARKLE
	e.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	e.LightEmission = 1
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Rate = 0
	e.Parent = holder
	e:Emit(count)
	task.delay(1.5, function()
		holder:Destroy()
	end)
end

local CONFETTI_COLORS = {
	Color3.fromRGB(255, 90, 160),
	Color3.fromRGB(90, 200, 255),
	Color3.fromRGB(255, 230, 80),
	Color3.fromRGB(120, 255, 140),
	Color3.fromRGB(200, 120, 255),
}

local function confetti(pos: Vector3, count: number, colors: { Color3 }?)
	local rng = Random.new()
	local palette = colors or CONFETTI_COLORS
	for _ = 1, count do
		local c = palette[rng:NextInteger(1, #palette)]
		local p = Parts.make({
			Name = "Confetti",
			Size = Vector3.new(0.5, 0.08, 0.3),
			CFrame = CFrame.new(pos) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0),
			Color = c,
			Material = Enum.Material.Neon,
			Parent = fxFolder,
		})
		local vel = rng:NextUnitVector() * rng:NextNumber(10, 22) + Vector3.new(0, 14, 0)
		local spin = rng:NextUnitVector() * 8
		local t0 = os.clock()
		local conn
		conn = RunService.PreRender:Connect(function(dt)
			local age = os.clock() - t0
			if age > 1.6 then
				conn:Disconnect()
				p:Destroy()
				return
			end
			vel += Vector3.new(0, -30, 0) * dt
			vel *= 1 - math.min(1, dt * 1.5)
			p.CFrame = (p.CFrame + vel * dt) * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
			p.Transparency = math.clamp((age - 1.1) / 0.5, 0, 1)
		end)
	end
end

local function shockwave(pos: Vector3, color: Color3, maxSize: number)
	local ring = Parts.cylinderY({
		Name = "Shockwave",
		Size = Vector3.new(1, 0.3, 1),
		CFrame = CFrame.new(pos),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.2,
		Parent = fxFolder,
	})
	local goal = { Size = Vector3.new(0.3, maxSize, maxSize), Transparency = 1 }
	local tween = TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad), goal)
	tween:Play()
	tween.Completed:Once(function()
		ring:Destroy()
	end)
end

local function flash(pos: Vector3, color: Color3, size: number)
	local ball = Parts.ball({
		Name = "Flash",
		Size = Vector3.one * size * 0.5,
		CFrame = CFrame.new(pos),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.1,
		Parent = fxFolder,
	})
	local tween = TweenService:Create(
		ball,
		TweenInfo.new(0.4, Enum.EasingStyle.Quad),
		{ Size = Vector3.one * size * 2, Transparency = 1 }
	)
	tween:Play()
	tween.Completed:Once(function()
		ball:Destroy()
	end)
end

local function orbLabel(orb: Model): BillboardGui?
	local glass = orb:FindFirstChild("Glass") :: BasePart?
	if not glass then
		return nil
	end
	local gui = Theme.new("BillboardGui", {
		Name = "CrackLabel",
		Size = UDim2.fromOffset(200, 70),
		StudsOffsetWorldSpace = Vector3.new(0, Config.Orb.Size * 0.9, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Adornee = glass,
		Parent = orb,
	})
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	Theme.label({
		Name = "Text",
		Size = UDim2.fromScale(1, 0.55),
		Text = if touch then Strings.TapToCrack else Strings.ClickToCrack,
		Parent = gui,
	})
	Theme.label({
		Name = "Dots",
		Position = UDim2.fromScale(0, 0.55),
		Size = UDim2.fromScale(1, 0.45),
		Text = "",
		TextColor3 = Theme.Colors.Yellow,
		Parent = gui,
	})
	return gui
end

local function dotsText(cracks: number, needed: number): string
	return string.rep("●", cracks) .. string.rep("○", math.max(0, needed - cracks))
end

local function watchOrb(orb: Model)
	local rarity = orb:GetAttribute("Rarity") :: string? or "Common"
	local color = Config.RarityColors[rarity] or Color3.new(1, 1, 1)
	local pos = orb:GetPivot().Position
	-- lądowanie
	burst(pos, color, 30, 18, 1)
	shockwave(pos - Vector3.new(0, Config.Orb.Size / 2, 0), color, 22)
	local mine = orb:GetAttribute("OwnerId") == localPlayer.UserId
	if mine then
		EffectsController.shake(0.35, 0.25)
	end
	local label = if mine then orbLabel(orb) else nil
	local function refresh()
		local cracks = orb:GetAttribute("Cracks") :: number? or 0
		local needed = orb:GetAttribute("Needed") :: number? or 3
		if label then
			local dots = label:FindFirstChild("Dots") :: TextLabel?
			if dots then
				dots.Text = dotsText(cracks, needed)
			end
		end
	end
	refresh()
	-- każde kliknięcie: kula się ściska i sypie iskrami
	local current = 1
	orb:GetAttributeChangedSignal("Cracks"):Connect(function()
		refresh()
		burst(orb:GetPivot().Position, color, 10, 12, 0.6)
		local t0 = os.clock()
		local conn
		conn = RunService.PreRender:Connect(function()
			if not orb.Parent then
				conn:Disconnect()
				return
			end
			local a = (os.clock() - t0) / 0.18
			local s = if a >= 1 then 1 else 1 - math.sin(a * math.pi) * 0.18
			if math.abs(s - current) > 0.001 then
				orb:ScaleTo(s)
				current = s
			end
			if a >= 1 then
				conn:Disconnect()
			end
		end)
	end)
end

local function onOrbCracked(pos: Vector3, rarity: string, userId: number)
	local color = Config.RarityColors[rarity] or Color3.new(1, 1, 1)
	-- kupiony efekt pęknięcia kuli (widzą go wszyscy)
	local owner = Players:GetPlayerByUserId(userId)
	local fxId = owner and owner:GetAttribute("OrbFx")
	local fxColors = if typeof(fxId) == "string" then Config.OrbFx[fxId] else nil
	-- cudze efekty daleko od kamery pomijamy (wydajność)
	local cam = Workspace.CurrentCamera
	local mine = userId == localPlayer.UserId
	if not mine and cam and (cam.CFrame.Position - pos).Magnitude > Config.Quality.FarEffectsDistance then
		return
	end
	local Q = Config.Quality
	local burstMult = if lowQuality then Q.LowBurstMult else 1
	local confettiMult = if lowQuality then Q.LowConfettiMult else 1
	flash(pos, color, 8)
	burst(pos, if fxColors then fxColors[1] else color, math.floor(70 * burstMult), 30, 1.4)
	confetti(pos, math.floor((if fxColors then 80 else 40) * confettiMult), fxColors)
	shockwave(pos, color, 30)
	if userId == localPlayer.UserId then
		EffectsController.shake(0.6, 0.35)
		Toast.show(Strings.Rarity[rarity] .. "!", color)
	end
end

function EffectsController.init()
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "ClientFx"
	fxFolder.Parent = Workspace

	RunService.PreRender:Connect(function(dt)
		updateBeams()
		faceTarget(dt)
		-- drgania kamery
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			if os.clock() < shakeUntil then
				local r = Random.new()
				humanoid.CameraOffset = r:NextUnitVector() * shakePower
			else
				shakePower = 0
				humanoid.CameraOffset = Vector3.zero
			end
		end
	end)
	RunService.PreRender:Connect(updateArms)

	PullController.onTap(function(result)
		if result == "Perfect" then
			EffectsController.shake(0.22, 0.12)
		elseif result == "Hit" then
			EffectsController.shake(0.12, 0.08)
		end
	end)
	PullController.onEnded(function(reason)
		if reason == "Success" then
			EffectsController.shake(0.25, 0.2)
			-- mityczna rękawica: fala uderzeniowa wokół gracza
			local character = localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and localPlayer:GetAttribute("Gauntlet") == "Gravity" then
				local color = Gauntlets.Gravity.BeamColor2
				task.delay(Config.Pull.LandTime, function()
					shockwave(root.Position - Vector3.new(0, 2.5, 0), color, 40)
					EffectsController.shake(0.5, 0.3)
				end)
			end
		end
	end)

	Workspace.DescendantAdded:Connect(function(inst)
		if inst:IsA("Model") and inst.Name == "Orb" then
			task.defer(watchOrb, inst)
		end
	end)
	Remotes.event("OrbCracked").OnClientEvent:Connect(onOrbCracked)
	Remotes.event("Notify").OnClientEvent:Connect(function(text: string, rarity: string?)
		if typeof(text) == "string" then
			local color = if typeof(rarity) == "string" then Config.RarityColors[rarity] else nil
			Toast.show(text, color)
		end
	end)
end

return EffectsController
