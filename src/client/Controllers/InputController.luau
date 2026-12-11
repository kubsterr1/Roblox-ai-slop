--!strict
-- Sterowanie: komputer (kursor + przytrzymanie LPM), telefon (tapnij ciało, trzymaj PULL),
-- pad (R2 = ciągnij najbliższe ciało przed kamerą).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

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
	if data:GetAttribute("State") ~= "Free" then
		return false
	end
	if (data:GetAttribute("Zone") :: number) > myMaxZone() then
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

local function mouseHit(): Hit?
	local pos = UserInputService:GetMouseLocation()
	return raycastFrom(camera():ViewportPointToRay(pos.X, pos.Y))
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

local function tryStart(hit: Hit?, holdNow: boolean): boolean
	if not hit then
		return false
	end
	if hit.Kind == "Orb" then
		crack()
		return true
	end
	local v = BodyController.get(hit.Id)
	if not v then
		return false
	end
	if (v.Data:GetAttribute("Zone") :: number) > myMaxZone() then
		Toast.show(Strings.TooFar)
		return true
	end
	if not canPull(v.Data) then
		Toast.show(Strings.OwnerLocked)
		return true
	end
	PullController.request(hit.Id, holdNow)
	return true
end

-- przycisk PULL i R2: trzymasz = ciągniesz; bez celu wybiera ciało przed kamerą
local function holdDown()
	if PullController.isActive() then
		PullController.setHolding(true)
		return
	end
	local id = autoTarget()
	if id then
		PullController.request(id, true)
	else
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		Toast.show(if touch then Strings.TapToTarget else Strings.AimAndHold)
	end
end

local function holdUp()
	PullController.setHolding(false)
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
	PullButton.init(gui, holdDown, holdUp)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 then
			if PullController.isActive() then
				PullController.setHolding(true)
			else
				tryStart(mouseHit(), true)
			end
		elseif t == Enum.UserInputType.Touch then
			if not PullController.isActive() then
				local ray = camera():ScreenPointToRay(input.Position.X, input.Position.Y)
				tryStart(raycastFrom(ray), false)
			end
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
			holdDown()
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB then
			PullController.cancel()
		elseif input.KeyCode == Enum.KeyCode.ButtonX then
			crack()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
			holdUp()
		end
	end)
	UserInputService.WindowFocusReleased:Connect(holdUp)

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
