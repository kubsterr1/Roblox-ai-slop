--!strict
-- Kopia danych gracza u klienta (ekwipunek, stojaki). Serwer wysyła ją przez DataChanged.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local DataController = {}

local snapshot: Types.DataSnapshot = { Inventory = {}, Stands = {}, StandCount = 0, OwnedGauntlets = {}, Index = {} }
local listeners: { (Types.DataSnapshot) -> () } = {}

function DataController.get(): Types.DataSnapshot
	return snapshot
end

-- Na którym stojaku stoi stworek (nil = w plecaku).
function DataController.standOf(uid: string): number?
	for key, u in snapshot.Stands do
		if u == uid then
			return tonumber(key)
		end
	end
	return nil
end

function DataController.onChanged(fn: (Types.DataSnapshot) -> ())
	table.insert(listeners, fn)
end

function DataController.init()
	Remotes.event("DataChanged").OnClientEvent:Connect(function(data: Types.DataSnapshot)
		if typeof(data) ~= "table" then
			return
		end
		snapshot = data
		for _, fn in listeners do
			task.spawn(fn, data)
		end
	end)
end

return DataController
