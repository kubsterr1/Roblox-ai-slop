--!strict
-- Kula na piedestale i jej pękanie. Po pęknięciu losuje stworka (rzadkość = rzadkość kuli)
-- i wysyła graczowi ekran odkrycia.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local BodyBuilder = require(ReplicatedStorage.Shared.Builders.BodyBuilder)
local CreatureMath = require(ReplicatedStorage.Shared.Util.CreatureMath)
local BaseService = require(script.Parent.BaseService)
local StandService = require(script.Parent.StandService)
local BonusService = require(script.Parent.BonusService)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)
local Funnel = require(script.Parent.Parent.Util.Funnel)

type OrbState = {
	Model: Model,
	Rarity: string,
	Kind: string,
	Cracks: number,
	Needed: number,
	Golden: boolean,
}

local RevealService = {}

local orbs: { [Player]: OrbState } = {}
local crackLimiter = RateLimiter.new(Config.Orb.CrackMaxPerSecond)
local rng = Random.new()

function RevealService.hasOrb(player: Player): boolean
	return orbs[player] ~= nil
end

function RevealService.placeOrb(player: Player, rarity: string, kind: string, colorIndex: number, golden: boolean?)
	local base = BaseService.getBase(player)
	if not base or orbs[player] then
		return
	end
	local model = BodyBuilder.buildOrb(rarity, kind, colorIndex)
	model:PivotTo(base.OrbSpot.CFrame)
	if golden then
		-- złota kula: złoty środek i blask
		local inner = model:FindFirstChild("Inner")
		if inner and inner:IsA("BasePart") then
			inner.Color = Config.Golden.Color
			inner.Material = Enum.Material.Neon
		end
		model:SetAttribute("Golden", true)
	end
	local needed = Config.Orb.CrackClicks[rarity] or 3
	model:SetAttribute("OwnerId", player.UserId)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("Cracks", 0)
	model:SetAttribute("Needed", needed)
	model.Parent = base.Model
	orbs[player] = { Model = model, Rarity = rarity, Kind = kind, Cracks = 0, Needed = needed, Golden = golden == true }
end

local function onCrack(player: Player)
	if not crackLimiter:check(player) then
		return
	end
	local orb = orbs[player]
	if not orb then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local pos = orb.Model:GetPivot().Position
	if (root.Position - pos).Magnitude > Config.Orb.CrackMaxDistance then
		return
	end
	orb.Cracks += 1
	orb.Model:SetAttribute("Cracks", orb.Cracks)
	if orb.Cracks >= orb.Needed then
		orbs[player] = nil
		orb.Model:Destroy()
		Remotes.event("OrbCracked"):FireAllClients(pos, orb.Rarity, player.UserId)
		Funnel.step(player, "FirstCreature")
		RevealService.giveCreature(player, orb.Rarity, if orb.Golden then 3 else 1)
	end
end

-- Czy to wyciągnięcie ogłaszamy całemu serwerowi.
local rarityRank: { [string]: number } = {}
for i, r in Config.RarityOrder do
	rarityRank[r] = i
end
local function isBig(rarity: string, mutation: string): boolean
	local A = Config.Announce
	return (rarityRank[rarity] or 0) >= (rarityRank[A.MinRarity] or 99) or A.Mutations[mutation] == true
end

-- Losuje stworka danej rzadkości (rozmiar, mutacja), daje graczowi i pokazuje ekran odkrycia.
-- Używane przez kulę, Mega-Planetę i dzienną skrzynkę.
function RevealService.giveCreature(player: Player, rarity: string, mutationLuck: number?)
	local luck = (mutationLuck or 1) * BonusService.luck(player)
	local entry = {
		Id = CreatureMath.rollCreature(rng, rarity),
		Size = CreatureMath.rollSize(rng),
		Mutation = CreatureMath.rollMutation(rng, luck, BonusService.eclipse()),
	}
	local uid, standIndex = StandService.give(player, entry)
	if uid then
		Remotes.event("Reveal"):FireClient(player, uid, entry, standIndex)
		if isBig(rarity, entry.Mutation) then
			Remotes.event("BigPull")
				:FireAllClients(player.DisplayName, player.UserId, rarity, entry.Id, entry.Size, entry.Mutation)
		end
	end
end

function RevealService.start()
	Remotes.event("CrackOrb").OnServerEvent:Connect(onCrack)
	Players.PlayerRemoving:Connect(function(player)
		local orb = orbs[player]
		if orb then
			orb.Model:Destroy()
			orbs[player] = nil
		end
		crackLimiter:remove(player)
	end)
end

return RevealService
