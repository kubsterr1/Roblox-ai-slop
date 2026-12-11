--!strict
-- Samouczek w pierwszej minucie. Klient prowadzi strzałkami (TutorialController),
-- serwer tylko zapamiętuje, że gracz go skończył. Pierwsze ciała nowego gracza są
-- gwarantowanym Uncommon (patrz SpawnService).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local TutorialService = {}

function TutorialService.start()
	Remotes.event("TutorialDone").OnServerEvent:Connect(function(player: Player)
		local profile = DataService.get(player)
		if profile and not profile.TutorialDone then
			profile.TutorialDone = true
			player:SetAttribute("TutorialDone", true)
		end
	end)
end

return TutorialService
