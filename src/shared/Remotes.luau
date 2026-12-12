--!strict
-- Lista wszystkich RemoteEventów. Serwer je tworzy, klient na nie czeka.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

-- klient -> serwer
local RELIABLE = {
	"RequestPull",
	"PullInput",
	"CancelPull",
	"CrackOrb",
	"PlaceCreature",
	"RemoveCreature",
	"SellCreature",
	"BuyGauntlet",
	"EquipGauntlet",
	"BuyStand",
	"Train",
	"ClaimDaily",
	"Rebirth",
	"EquipCosmetic",
	"TutorialDone",
	"SaveSettings",
	"RedeemCode",
	"ClaimPlaytime",
	-- serwer -> klient
	"PullEnded",
	"OrbCracked",
	"Notify",
	"Reveal",
	"DataChanged",
	"OfflineEarnings",
	"DailyClaimed",
	"BigPull",
}

-- częste pakiety, które mogą zginąć (nowszy i tak zaraz przyjdzie)
local UNRELIABLE = {
	"PullState",
}

local folder: Folder

function Remotes.init()
	assert(RunService:IsServer(), "Remotes.init only on server")
	local f = Instance.new("Folder")
	f.Name = "Remotes"
	for _, name in RELIABLE do
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = f
	end
	for _, name in UNRELIABLE do
		local r = Instance.new("UnreliableRemoteEvent")
		r.Name = name
		r.Parent = f
	end
	f.Parent = ReplicatedStorage
	folder = f
end

local function getFolder(): Folder
	if not folder then
		folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	end
	return folder
end

function Remotes.event(name: string): RemoteEvent
	return getFolder():WaitForChild(name) :: RemoteEvent
end

function Remotes.unreliable(name: string): UnreliableRemoteEvent
	return getFolder():WaitForChild(name) :: UnreliableRemoteEvent
end

return Remotes
