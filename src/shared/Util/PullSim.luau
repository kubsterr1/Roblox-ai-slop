--!strict
-- Mini-gra przyciągania "na wyczucie": wskaźnik jeździ lewo-prawo po pasku,
-- gracz klika, gdy wskaźnik jest w zielonym polu. Ruch wskaźnika zależy tylko od czasu,
-- więc serwer i klient liczą dokładnie to samo. Serwer ocenia kliknięcia i decyduje o wyniku.

local Config = require(script.Parent.Parent.Config)
local Types = require(script.Parent.Parent.Types)

local PullSim = {}

local P = Config.Pull

export type TapResult = "Perfect" | "Hit" | "Miss" | "Stunned"

function PullSim.zoneWidth(strength: number): number
	return math.min(P.ZoneWidthBase + P.ZoneWidthPerStrength * (strength - 1), P.ZoneWidthMax)
end

function PullSim.markerSpeed(weight: number): number
	return P.MarkerSpeed * (1 + P.MarkerSpeedPerWeight * (weight - 1))
end

function PullSim.new(strength: number, weight: number, gain: number, t: number, rng: Random): Types.PullSimState
	local width = PullSim.zoneWidth(strength)
	return {
		ZoneCenter = rng:NextNumber(0.35, 0.65),
		ZoneWidth = width,
		PerfectWidth = width * P.PerfectFraction,
		-- start po lewej stronie, jedzie w prawo
		Phase0 = 0.05,
		T0 = t,
		Speed = PullSim.markerSpeed(weight),
		Progress = P.ProgressStart,
		StunUntil = 0,
		Gain = gain,
	}
end

-- faza 0..2 (0→1 = w prawo, 1→2 = w lewo)
function PullSim.phaseAt(s: Types.PullSimState, t: number): number
	return (s.Phase0 + (t - s.T0) * s.Speed) % 2
end

-- pozycja wskaźnika 0..1
function PullSim.markerAt(s: Types.PullSimState, t: number): number
	local phase = PullSim.phaseAt(s, t)
	return if phase <= 1 then phase else 2 - phase
end

function PullSim.inZone(s: Types.PullSimState, t: number): boolean
	return math.abs(PullSim.markerAt(s, t) - s.ZoneCenter) <= s.ZoneWidth / 2
end

function PullSim.judge(s: Types.PullSimState, t: number): TapResult
	if t < s.StunUntil then
		return "Stunned"
	end
	local d = math.abs(PullSim.markerAt(s, t) - s.ZoneCenter)
	if d <= s.PerfectWidth / 2 then
		return "Perfect"
	elseif d <= s.ZoneWidth / 2 then
		return "Hit"
	end
	return "Miss"
end

-- Kliknięcie w chwili t: ocenia i zmienia stan. Zwraca wynik.
function PullSim.tap(s: Types.PullSimState, t: number): TapResult
	local result = PullSim.judge(s, t)
	if result == "Stunned" then
		return result
	end
	-- "przypnij" wskaźnik w chwili kliknięcia, żeby zmiana prędkości nie powodowała skoku
	s.Phase0 = PullSim.phaseAt(s, t)
	s.T0 = t
	if result == "Perfect" then
		s.Progress = math.min(1, s.Progress + s.Gain * P.PerfectBonus)
		s.Speed *= P.SpeedUpPerHit
	elseif result == "Hit" then
		s.Progress = math.min(1, s.Progress + s.Gain)
		s.Speed *= P.SpeedUpPerHit
	else
		s.Progress = math.max(0, s.Progress - P.MissLoss)
		s.StunUntil = t + P.MissStun
	end
	return result
end

return PullSim
