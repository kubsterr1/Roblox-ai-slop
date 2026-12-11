--!strict
-- Sterowanie: komputer (kliknij ciało), telefon (tapnij ciało lub PULL),
-- pad (R2 = ciągnij najbliższe ciało przed kamerą). W trakcie: klik/tap/E/R2 = szarpnięcie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Gauntlets = require(ReplicatedStorage.Shared.Data.Gauntlets)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local BodyController = require(script.Parent.BodyController)
local PullController = require(script.Parent.PullController)
local Toast = require(script.Parent.Parent.UI.Toast)
local PullButton = require(script.Parent.Parent.UI.PullButton)

local InputController = {}

local localPlayer = Players.LocalPlayer
local orbParts: { BasePart } = {}

local function camera(): Camera
	return Workspace.CurrentCamera :: Camera
end

local function myMaxZone(): number
	local id = localPlayer:GetAttribute("Gauntlet") :: string?
	local glove = if id then Gauntlets[id] else nil
	return if glove then glove.MaxZone else 1
end

-- Czy to ciało można teraz ciągnąć (po stronie klienta, serwer i tak sprawdzi).
local function canPull(data: Configuration): boolean
	local state = data:GetAttribute("State")
	if state == "Mega" then
		return true -- Mega-Planetę ciągnie cały serwer
	end
	if (data:GetAttribute("Zone") :: number) > myMaxZone() then
		return false
	end
	if state == "Pulling" then
		-- ktoś już ciągnie: można dołączyć (pomoc albo pojedynek), jeśli jest miejsce
		return data:GetAttribute("PullerId") ~= localPlayer.UserId
			and (data:GetAttribute("Puller2Id") :: number? or 0) == 0
	end
	if state ~= "Free" then
		return false
	end
	local owner = data:GetAttribute("OwnerId") :: number
	local untilT = data:GetAttribute("OwnerUntil") :: number
	if owner ~= 0 and owner ~= localPlayer.UserId and Workspace:GetServerTimeNow() < untilT then
		return false
	end
	return true
end

type Hit = { Kind: "Body", Id: string } | { Kind: "Orb" }

local function raycastFrom(ray: Ray): Hit?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local include: { Instance } = { BodyController.getFolder() }
	for _, p in orbParts do
		table.insert(include, p)
	end
	params.FilterDescendantsInstances = include
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
	if not result then
		return nil
	end
	local id = BodyController.idFromPart(result.Instance)
	if id then
		return { Kind = "Body", Id = id }
	end
	return { Kind = "Orb" }
end

local function mouseRay(pos: Vector2): Ray
	return camera():ViewportPointToRay(pos.X, pos.Y)
end

-- Punkt świata na ekranie (inset = współrzędne myszy, bez = współrzędne dotyku).
local function project(cam: Camera, world: Vector3, inset: boolean): (Vector2, boolean)
	local p: Vector3, onScreen: boolean
	if inset then
		p, onScreen = cam:WorldToViewportPoint(world)
	else
		p, onScreen = cam:WorldToScreenPoint(world)
	end
	return Vector2.new(p.X, p.Y), onScreen and p.Z > 0
end

-- Ciało najbliżej punktu na ekranie (kliknięcie obok też się liczy).
local function nearestOnScreen(screenPos: Vector2, inset: boolean): string?
	local cam = camera()
	local best: string? = nil
	local bestDist = Config.Pull.PickRadiusPx
	for id, v in BodyController.all() do
		if canPull(v.Data) then
			local world = v.Model:GetPivot().Position
			local p, onScreen = project(cam, world, inset)
			if onScreen then
				local size = (v.Data:GetAttribute("Size") :: number?) or 10
				local edge = project(cam, world + cam.CFrame.RightVector * size / 2, inset)
				local dist = (p - screenPos).Magnitude - (edge - p).Magnitude
				if dist < bestDist then
					bestDist = dist
					best = id
				end
			end
		end
	end
	return best
end

-- Co jest pod punktem ekranu: najpierw dokładny raycast, potem najbliższe ciało w promieniu.
local function pickAt(ray: Ray, screenPos: Vector2, inset: boolean): Hit?
	local hit = raycastFrom(ray)
	if hit then
		return hit
	end
	local id = nearestOnScreen(screenPos, inset)
	return if id then { Kind = "Body", Id = id } :: Hit else nil
end

local function mouseHit(): Hit?
	local pos = UserInputService:GetMouseLocation()
	return pickAt(mouseRay(pos), pos, true)
end

-- Najlepsze ciało w pobliżu środka ekranu (dla przycisku PULL i pada).
local function autoTarget(): string?
	local cam = camera()
	local look = cam.CFrame.LookVector
	local best: string? = nil
	local bestScore = math.huge
	for id, v in BodyController.all() do
		if canPull(v.Data) then
			local dir = (v.Model:GetPivot().Position - cam.CFrame.Position).Unit
			local angle = math.deg(math.acos(math.clamp(dir:Dot(look), -1, 1)))
			if angle < 40 then
				local score = angle
				if v.Data:GetAttribute("OwnerId") == localPlayer.UserId then
					score -= 10 -- twoje mają pierwszeństwo
				end
				if v.Data:GetAttribute("Mega") then
					score -= 30 -- Mega-Planeta najważniejsza
				end
				if score < bestScore then
					bestScore = score
					best = id
				end
			end
		end
	end
	return best
end

local function crack()
	Remotes.event("CrackOrb"):FireServer()
end

local function tryStart(hit: Hit?)
	if not hit then
		return
	end
	if hit.Kind == "Orb" then
		crack()
		return
	end
	local v = BodyController.get(hit.Id)
	if not v then
		return
	end
	if (v.Data:GetAttribute("Zone") :: number) > myMaxZone() then
		Toast.show(Strings.TooFar)
		return
	end
	if not canPull(v.Data) then
		Toast.show(Strings.OwnerLocked)
		return
	end
	PullController.request(hit.Id)
end

-- przycisk PULL i R2: w trakcie = kliknięcie; bez celu wybiera ciało przed kamerą
local function pullButton()
	if PullController.isActive() then
		PullController.tap()
		return
	end
	local id = autoTarget()
	if id then
		PullController.request(id)
	else
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		Toast.show(if touch then Strings.TapToTarget else Strings.AimAndHold)
	end
end

local function trackOrbs()
	-- kule na piedestałach (twoja = klikalna)
	local function check(inst: Instance)
		if inst:IsA("Model") and inst.Name == "Orb" then
			task.defer(function()
				if inst:GetAttribute("OwnerId") == localPlayer.UserId then
					local glass = inst:FindFirstChild("Glass")
					if glass and glass:IsA("BasePart") then
						table.insert(orbParts, glass)
						inst.Destroying:Once(function()
							local i = table.find(orbParts, glass)
							if i then
								table.remove(orbParts, i)
							end
						end)
					end
				end
			end)
		end
	end
	Workspace.DescendantAdded:Connect(check)
	for _, d in Workspace:GetDescendants() do
		check(d)
	end
end

function InputController.init(gui: ScreenGui)
	trackOrbs()
	PullButton.init(gui, pullButton, function() end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 then
			-- w trakcie ciągnięcia klik w dowolnym miejscu = szarpnięcie (cel jest zablokowany)
			if PullController.isActive() then
				PullController.tap()
			else
				tryStart(mouseHit())
			end
		elseif t == Enum.UserInputType.Touch then
			if PullController.isActive() then
				PullController.tap()
			else
				local pos = Vector2.new(input.Position.X, input.Position.Y)
				tryStart(pickAt(camera():ScreenPointToRay(pos.X, pos.Y), pos, false))
			end
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.E then
			pullButton()
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB then
			PullController.cancel()
		elseif input.KeyCode == Enum.KeyCode.ButtonX then
			crack()
		end
	end)

	-- podświetlenie ciała pod kursorem (komputer)
	RunService.PreRender:Connect(function()
		if PullController.isActive() then
			BodyController.setHover(PullController.getBodyId())
			return
		end
		if UserInputService.MouseEnabled and not UserInputService.TouchEnabled then
			local hit = mouseHit()
			if hit and hit.Kind == "Body" then
				local v = BodyController.get(hit.Id)
				BodyController.setHover(if v and canPull(v.Data) then hit.Id else nil)
			else
				BodyController.setHover(nil)
			end
		else
			BodyController.setHover(nil)
		end
	end)
end

return InputController
