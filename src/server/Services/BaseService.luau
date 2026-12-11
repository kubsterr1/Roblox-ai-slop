--!strict
-- Przydziela graczom bazy, ustawia napis na tablicy i spawnuje postać w bazie z rękawicą.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local GauntletBuilder = require(ReplicatedStorage.Shared.Builders.GauntletBuilder)
local DataService = require(script.Parent.DataService)

export type BaseInfo = {
	Index: number,
	Model: Model,
	Angle: number,
	OrbSpot: BasePart,
	SpawnPoint: BasePart,
}

local BaseService = {}

local bases: { BaseInfo } = {}
local owners: { [Player]: BaseInfo } = {}

local function setSign(base: BaseInfo, text: string)
	local sign = base.Model:FindFirstChild("Sign")
	if not sign then
		return
	end
	for _, gui in sign:GetChildren() do
		local label = gui:FindFirstChild("Title")
		if label and label:IsA("TextLabel") then
			label.Text = text
		end
	end
end

function BaseService.getBase(player: Player): BaseInfo?
	return owners[player]
end

function BaseService.getOwner(base: BaseInfo): Player?
	for p, b in owners do
		if b == base then
			return p
		end
	end
	return nil
end

local function assign(player: Player)
	for _, base in bases do
		if base.Model:GetAttribute("OwnerId") == 0 then
			base.Model:SetAttribute("OwnerId", player.UserId)
			owners[player] = base
			player:SetAttribute("BaseIndex", base.Index)
			setSign(base, string.format(Strings.YourBase, player.DisplayName))
			return
		end
	end
	warn("[BaseService] no free base for", player.Name)
end

local function release(player: Player)
	local base = owners[player]
	if base then
		base.Model:SetAttribute("OwnerId", 0)
		setSign(base, Strings.FreeBase)
		owners[player] = nil
	end
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not humanoid or not root then
		return
	end
	humanoid.WalkSpeed = Config.Player.WalkSpeed
	-- poczekaj, aż ręce się wczytają, i przypnij rękawicę
	character:WaitForChild("RightHand", 5)
	local profile = DataService.get(player)
	GauntletBuilder.attach(character, if profile then profile.Gauntlet else Config.Player.StartGauntlet)
	local base = owners[player]
	if base then
		task.defer(function()
			character:PivotTo(base.SpawnPoint.CFrame)
		end)
	end
end

function BaseService.start()
	local map = Workspace:WaitForChild("Map")
	local folder = map:WaitForChild("Bases")
	for i = 1, Config.Map.BaseCount do
		local model = folder:WaitForChild("Base" .. i) :: Model
		local info: BaseInfo = {
			Index = i,
			Model = model,
			Angle = model:GetAttribute("Angle") :: number,
			OrbSpot = model:WaitForChild("OrbSpot") :: BasePart,
			SpawnPoint = model:WaitForChild("SpawnPoint") :: BasePart,
		}
		bases[i] = info
		setSign(info, Strings.FreeBase)
	end

	local function onAdded(player: Player)
		assign(player)
		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
		if player.Character then
			onCharacter(player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, p in Players:GetPlayers() do
		task.spawn(onAdded, p)
	end
	Players.PlayerRemoving:Connect(release)
end

return BaseService
