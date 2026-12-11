--!strict
-- Wygląd i ruch ciał na niebie u klienta (budowane lokalnie z danych serwera).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local BodyBuilder = require(ReplicatedStorage.Shared.Builders.BodyBuilder)
local BodyMotion = require(ReplicatedStorage.Shared.Util.BodyMotion)
local PullController = require(script.Parent.PullController)
local Theme = require(script.Parent.Parent.UI.Theme)

type Visual = {
	Id: string,
	Data: Configuration,
	Model: Model,
	Size: number,
	BornAt: number,
	Scale: number,
	Spin: Vector3,
	Progress: number,
	Tag: BillboardGui?,
}

local BodyController = {}

local localPlayer = Players.LocalPlayer
local visuals: { [string]: Visual } = {}
local folder: Folder
local highlight: Highlight
local hoverId: string? = nil

function BodyController.getFolder(): Folder
	return folder
end

function BodyController.get(id: string): Visual?
	return visuals[id]
end

function BodyController.all(): { [string]: Visual }
	return visuals
end

-- Z trafionej części (raycast) zwraca id ciała.
function BodyController.idFromPart(part: Instance): string?
	local model = part:FindFirstAncestorOfClass("Model")
	if model and model.Parent == folder then
		return model:GetAttribute("BodyId") :: string?
	end
	return nil
end

function BodyController.setHover(id: string?)
	if hoverId == id then
		return
	end
	hoverId = id
	local v = if id then visuals[id] else nil
	highlight.Adornee = if v then v.Model else nil
end

-- Pozycja dłoni (wiązki) gracza o danym UserId.
function BodyController.handPosition(userId: number): Vector3?
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	if not character then
		return nil
	end
	local glove = character:FindFirstChild("Gauntlet")
	local palm = glove and glove:FindFirstChild("Palm")
	local origin = palm and palm:FindFirstChild("BeamOrigin")
	if origin and origin:IsA("Attachment") then
		return origin.WorldPosition
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then root.Position + Vector3.new(0, 2, 0) else nil
end

local function makeTag(v: Visual)
	local tag = Theme.new("BillboardGui", {
		Name = "YoursTag",
		Size = UDim2.fromOffset(110, 36),
		StudsOffsetWorldSpace = Vector3.new(0, v.Size * 0.9 + 2, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Adornee = v.Model.PrimaryPart,
		Parent = v.Model,
	})
	Theme.label({
		Size = UDim2.fromScale(1, 1),
		Text = Strings.Yours,
		TextColor3 = Theme.Colors.Yellow,
		Parent = tag,
	})
	v.Tag = tag
end

-- Złote ciało: złota powierzchnia, iskry, światło i napis widoczny z daleka.
local function makeGolden(v: Visual)
	local gold = Config.Golden.Color
	for _, d in v.Model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			d.Color = d.Color:Lerp(gold, 0.75)
			if d.Material ~= Enum.Material.ForceField and d.Material ~= Enum.Material.Neon then
				d.Material = Enum.Material.Foil
			end
		end
	end
	local core = v.Model.PrimaryPart
	if not core then
		return
	end
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "GoldSparkles"
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 240, 150), gold)
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, v.Size * 0.25),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Lifetime = NumberRange.new(0.8, 1.4)
	sparkles.Rate = 18
	sparkles.Speed = NumberRange.new(v.Size * 0.3, v.Size * 0.6)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = core
	local light = Instance.new("PointLight")
	light.Color = gold
	light.Range = v.Size * 3
	light.Brightness = 3
	light.Parent = core
	local tag = Theme.new("BillboardGui", {
		Name = "GoldenTag",
		Size = UDim2.fromOffset(140, 40),
		StudsOffsetWorldSpace = Vector3.new(0, v.Size * 0.9 + 3, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Adornee = core,
		Parent = v.Model,
	})
	Theme.label({
		Size = UDim2.fromScale(1, 1),
		Text = Strings.Golden,
		TextColor3 = gold,
		Parent = tag,
	})
end

local function add(data: Instance)
	if not data:IsA("Configuration") then
		return
	end
	local kind = data:GetAttribute("Kind") :: string
	local size = data:GetAttribute("Size") :: number
	local rarity = data:GetAttribute("Rarity") :: string
	local colorIndex = data:GetAttribute("ColorIndex") :: number
	local seed = data:GetAttribute("Seed") :: number
	if not kind then
		return
	end
	local model = BodyBuilder.build(kind, size, rarity, colorIndex, seed)
	model.Name = data.Name
	model:SetAttribute("BodyId", data.Name)
	local rng = Random.new(seed)
	local v: Visual = {
		Id = data.Name,
		Data = data,
		Model = model,
		Size = size,
		BornAt = os.clock(),
		Scale = 1,
		Spin = rng:NextUnitVector() * rng:NextNumber(0.2, 0.6),
		Progress = 0,
		Tag = nil,
	}
	if data:GetAttribute("Golden") then
		makeGolden(v)
	end
	model:PivotTo(CFrame.new(BodyMotion.orbitPosition(data, Workspace:GetServerTimeNow())))
	model.Parent = folder
	visuals[data.Name] = v
	if data:GetAttribute("OwnerId") == localPlayer.UserId then
		makeTag(v)
	end
end

local function remove(data: Instance)
	local v = visuals[data.Name]
	if v then
		visuals[data.Name] = nil
		if hoverId == data.Name then
			BodyController.setHover(nil)
		end
		v.Model:Destroy()
	end
end

local function setScale(v: Visual, scale: number)
	scale = math.max(scale, 0.05)
	if math.abs(scale - v.Scale) > 0.004 then
		v.Model:ScaleTo(scale)
		v.Scale = scale
	end
end

local function update(_dt: number)
	local t = Workspace:GetServerTimeNow()
	local clock = os.clock()
	local localPulling = PullController.getBodyId()
	for id, v in visuals do
		local data = v.Data
		local state = data:GetAttribute("State")
		local pos: Vector3
		local scale = 1
		if state == "Pulling" then
			local pullerId = data:GetAttribute("PullerId") :: number
			local frozen = data:GetAttribute("FrozenPos") :: Vector3
			local hand = BodyController.handPosition(pullerId) or frozen
			local progress: number
			local mode = data:GetAttribute("Mode")
			if mode == "Duel" then
				-- pojedynek: ciało wisi między graczami i przesuwa się do wygrywającego
				local hand2 = BodyController.handPosition(data:GetAttribute("Puller2Id") :: number) or frozen
				local target = data:GetAttribute("Progress") :: number -- z punktu widzenia pierwszego gracza
				v.Progress += (target - v.Progress) * 0.2
				local lean = (v.Progress - 0.5) * 2 -- -1..1
				local toward = if lean >= 0 then hand else hand2
				pos = frozen:Lerp(toward, math.abs(lean) * 0.35)
				pos += Vector3.new(math.sin(clock * 31), math.sin(clock * 37), math.cos(clock * 29)) * 0.6
				scale = 1
			else
				if localPulling == id then
					progress = PullController.getProgress()
				else
					local target = data:GetAttribute("Progress") :: number
					v.Progress += (target - v.Progress) * 0.15
					progress = v.Progress
				end
				pos = BodyMotion.pulledPosition(frozen, hand, progress)
				scale = BodyMotion.pulledScale(progress)
				-- drżenie, gdy wskaźnik ucieka z zielonego pola
				if localPulling == id and not PullController.inZone() then
					pos += Vector3.new(math.sin(clock * 47), math.sin(clock * 53), math.cos(clock * 41)) * 0.5
				end
			end
		elseif state == "Mega" then
			-- Mega-Planeta: wisi nad hubem, trzęsie się i maleje, gdy serwer ją ciągnie
			local target = (data:GetAttribute("Progress") :: number?) or 0
			v.Progress += (target - v.Progress) * 0.1
			local pullers = (data:GetAttribute("Pullers") :: string?) or ""
			local shake = if pullers ~= "" then 0.8 + v.Progress * 2 else 0
			pos = BodyMotion.orbitPosition(data, t)
				+ Vector3.new(math.sin(clock * 23), math.sin(clock * 29), math.cos(clock * 19)) * shake
				- Vector3.new(0, v.Progress * 25, 0)
			scale = 1 - 0.4 * v.Progress
		elseif state == "Landing" then
			local from = data:GetAttribute("LandFrom") :: Vector3
			local to = data:GetAttribute("LandTo") :: Vector3
			local t0 = data:GetAttribute("LandT0") :: number
			local alpha = (t - t0) / Config.Pull.LandTime
			pos = BodyMotion.landingPosition(from, to, alpha)
			-- mityczna rękawica: ciało robi okrążenie wokół gracza przed lądowaniem
			local puller = Players:GetPlayerByUserId((data:GetAttribute("PullerId") :: number?) or 0)
			if puller and puller:GetAttribute("Gauntlet") == "Gravity" then
				local a = math.clamp(alpha, 0, 1)
				local ang = a * math.pi * 2
				local r = math.sin(a * math.pi) * 14
				pos += Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r)
			end
			local orbScale = Config.Orb.Size / v.Size
			local shrinkFrom = Config.Pull.ShrinkAtEnd
			scale = shrinkFrom + (orbScale - shrinkFrom) * math.clamp(alpha, 0, 1)
		else
			v.Progress = 0
			pos = BodyMotion.orbitPosition(data, t)
		end
		-- "wyskoczenie" przy pojawieniu się
		local born = math.clamp((clock - v.BornAt) / 0.5, 0, 1)
		local pop = 1 - (1 - born) ^ 3
		setScale(v, scale * math.max(pop, 0.05))
		local spin = v.Spin * clock
		v.Model:PivotTo(CFrame.new(pos) * CFrame.Angles(spin.X, spin.Y, spin.Z))

		if v.Tag and t > (data:GetAttribute("OwnerUntil") :: number) then
			v.Tag:Destroy()
			v.Tag = nil
		end
	end
end

function BodyController.init()
	folder = Instance.new("Folder")
	folder.Name = "ClientBodies"
	folder.Parent = Workspace

	highlight = Instance.new("Highlight")
	highlight.Name = "HoverHighlight"
	highlight.FillTransparency = 0.85
	highlight.FillColor = Color3.new(1, 1, 1)
	highlight.OutlineColor = Color3.new(1, 1, 1)
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = folder

	local data = ReplicatedStorage:WaitForChild("SkyBodies")
	data.ChildAdded:Connect(add)
	data.ChildRemoved:Connect(remove)
	for _, c in data:GetChildren() do
		add(c)
	end
	RunService.PreRender:Connect(update)
end

return BodyController
