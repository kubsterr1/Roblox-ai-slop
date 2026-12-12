--!strict
-- Lejek pierwszych minut gracza (Creator Hub → Analytics → Funnels → Onboarding).
-- Pokazuje, na którym kroku nowi gracze odpadają. Roblox liczy każdy krok raz na gracza.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")

local Funnel = {}

-- Numery kroków są stałe: nowe kroki dopisuj na końcu, nie zmieniaj starych numerów.
local STEPS: { [string]: number } = {
	Joined = 1,
	PullStarted = 2,
	BodyPulled = 3,
	FirstCreature = 4,
	CashCollected = 5,
	MagnetGlove = 6,
	SeventhStand = 7,
	CrystalGlove = 8,
	LavaGlove = 9,
	StormGlove = 10,
	FirstRebirth = 11,
}

local logged: { [Player]: { [number]: boolean } } = {}

function Funnel.step(player: Player, name: string)
	local n = STEPS[name]
	if not n then
		return
	end
	local done = logged[player]
	if not done then
		done = {}
		logged[player] = done
	end
	if done[n] then
		return
	end
	done[n] = true
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, n, name)
	end)
end

-- Zwykły licznik (np. użyte kody, zaproszenia).
function Funnel.custom(player: Player, name: string, fields: { [string]: string }?)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, name, 1, fields)
	end)
end

function Funnel.start()
	local function onAdded(player: Player)
		Funnel.step(player, "Joined")
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, p in Players:GetPlayers() do
		onAdded(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		logged[player] = nil
	end)
end

return Funnel
