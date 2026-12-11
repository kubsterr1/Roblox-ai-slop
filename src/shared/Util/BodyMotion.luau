--!strict
-- Ruch ciał na niebie. Ten sam wzór liczy serwer (sprawdzanie odległości)
-- i klient (płynna animacja), więc nie trzeba wysyłać pozycji co klatkę.

local Config = require(script.Parent.Parent.Config)

local BodyMotion = {}

-- Pozycja na orbicie w chwili t (czas serwera: workspace:GetServerTimeNow()).
function BodyMotion.orbitPosition(body: Instance, t: number): Vector3
	local radius = body:GetAttribute("Radius") :: number
	local height = body:GetAttribute("Height") :: number
	local angle0 = body:GetAttribute("Angle0") :: number
	local t0 = body:GetAttribute("T0") :: number
	local angSpeed = body:GetAttribute("AngSpeed") :: number
	local bobPhase = body:GetAttribute("BobPhase") :: number
	local a = angle0 + angSpeed * (t - t0)
	local y = Config.Map.PlatformTopY + height + math.sin(t * 1.3 + bobPhase) * Config.Spawn.BobAmplitude
	return Vector3.new(math.cos(a) * radius, y, math.sin(a) * radius)
end

-- Kąt na orbicie w chwili t (żeby wznowić orbitę w tym samym miejscu).
function BodyMotion.angleAt(body: Instance, t: number): number
	local angle0 = body:GetAttribute("Angle0") :: number
	local t0 = body:GetAttribute("T0") :: number
	local angSpeed = body:GetAttribute("AngSpeed") :: number
	return angle0 + angSpeed * (t - t0)
end

-- Pozycja ciała w trakcie ciągnięcia: podlatuje w stronę ręki wraz z postępem.
function BodyMotion.pulledPosition(frozen: Vector3, hand: Vector3, progress: number): Vector3
	local k = math.clamp(progress, 0, 1) * Config.Pull.PullInCurve
	return frozen:Lerp(hand, k)
end

function BodyMotion.pulledScale(progress: number): number
	return 1 + (Config.Pull.ShrinkAtEnd - 1) * math.clamp(progress, 0, 1)
end

-- Lot na piedestał po łuku (alpha 0..1).
function BodyMotion.landingPosition(from: Vector3, to: Vector3, alpha: number): Vector3
	local a = math.clamp(alpha, 0, 1)
	local e = 1 - (1 - a) ^ 3 -- szybki start, miękkie lądowanie
	local p = from:Lerp(to, e)
	local arc = math.sin(a * math.pi) * 12
	return p + Vector3.new(0, arc, 0)
end

return BodyMotion
