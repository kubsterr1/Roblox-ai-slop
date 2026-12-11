--!strict
-- Fizyka paska napięcia. Serwer to źródło prawdy; klient liczy to samo lokalnie,
-- żeby wskaźnik ruszał się płynnie bez czekania na sieć.

local Config = require(script.Parent.Parent.Config)
local Types = require(script.Parent.Parent.Types)

local PullSim = {}

local P = Config.Pull

function PullSim.zoneWidth(strength: number): number
	return math.min(P.ZoneWidthBase + P.ZoneWidthPerStrength * (strength - 1), P.ZoneWidthMax)
end

function PullSim.new(strength: number, weight: number): Types.PullSimState
	local width = PullSim.zoneWidth(strength)
	return {
		Indicator = 0.35,
		Velocity = 0,
		ZoneCenter = 0.5,
		ZoneTarget = 0.5,
		ZoneWidth = width,
		ZoneSpeed = P.ZoneSpeedBase * weight,
		Progress = P.ProgressStart,
		Holding = false,
	}
end

-- Ruch wskaźnika: trzymasz = leci w górę, puszczasz = spada.
function PullSim.stepIndicator(s: Types.PullSimState, dt: number)
	local accel = if s.Holding then P.LiftAccel else -P.Gravity
	s.Velocity = math.clamp(s.Velocity + accel * dt, -P.MaxSpeed, P.MaxSpeed)
	s.Indicator += s.Velocity * dt
	if s.Indicator < 0 then
		s.Indicator = 0
		s.Velocity = -s.Velocity * P.Bounce
	elseif s.Indicator > 1 then
		s.Indicator = 1
		s.Velocity = -s.Velocity * P.Bounce
	end
end

-- Ruch zielonego pola w stronę celu.
function PullSim.stepZone(s: Types.PullSimState, dt: number)
	local diff = s.ZoneTarget - s.ZoneCenter
	local step = s.ZoneSpeed * dt
	if math.abs(diff) <= step then
		s.ZoneCenter = s.ZoneTarget
	else
		s.ZoneCenter += math.sign(diff) * step
	end
end

function PullSim.inZone(s: Types.PullSimState): boolean
	return math.abs(s.Indicator - s.ZoneCenter) <= s.ZoneWidth / 2
end

-- Nowy losowy cel dla zielonego pola (tylko serwer).
function PullSim.retarget(s: Types.PullSimState, rng: Random)
	local half = s.ZoneWidth / 2
	-- skacz co najmniej o 0.15, żeby było co robić
	local target = s.ZoneCenter
	for _ = 1, 6 do
		target = rng:NextNumber(half, 1 - half)
		if math.abs(target - s.ZoneCenter) > 0.15 then
			break
		end
	end
	s.ZoneTarget = target
end

return PullSim
