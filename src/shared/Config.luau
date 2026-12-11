--!strict
-- Wszystkie liczby do balansowania gry w jednym miejscu.
-- Zmieniasz tutaj, a gra (serwer i klient) od razu używa nowych wartości.

local Config = {}

Config.GAME_NAME = "Pull a Planet!"
Config.VERSION = "0.1.0"

-- Kolejność rzadkości (od najniższej).
Config.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" }

-- Kolory rzadkości: te same w UI, obwódkach ciał i cząsteczkach.
Config.RarityColors = {
	Common = Color3.fromRGB(190, 196, 210),
	Uncommon = Color3.fromRGB(80, 230, 110),
	Rare = Color3.fromRGB(70, 160, 255),
	Epic = Color3.fromRGB(190, 90, 255),
	Legendary = Color3.fromRGB(255, 200, 40),
	Mythic = Color3.fromRGB(255, 70, 150),
	Secret = Color3.fromRGB(30, 20, 45),
} :: { [string]: Color3 }

-- Niebo: skybox z mgławicą (darmowy, z Creator Store: "Sweet Mystery Galaxy Skybox", id 122161496973657)
Config.Sky = {
	Bk = "rbxassetid://107264897520277",
	Dn = "rbxassetid://135637946277638",
	Ft = "rbxassetid://135705252786048",
	Lf = "rbxassetid://119667604517747",
	Rt = "rbxassetid://75904303027092",
	Up = "rbxassetid://97011146822716",
}

-- Mapa ----------------------------------------------------------------------
Config.Map = {
	PlatformRadius = 120, -- promień okrągłej platformy (studs)
	PlatformTopY = 50, -- wysokość górnej powierzchni platformy
	PlatformThickness = 10,
	BarrierHeight = 40, -- niewidzialna ściana na krawędzi (nie da się spaść)
	BaseCount = 8, -- liczba baz (= maks. graczy)
	BaseRingRadius = 82, -- odległość środka bazy od środka mapy
	BaseRadius = 26, -- promień okrągłej podłogi bazy
	PedestalOffset = 24, -- piedestał: o ile dalej od środka niż środek bazy
	SectorHalfAngle = 20, -- połowa szerokości "sektora nieba" bazy (stopnie)
}

export type ZoneDef = {
	Name: string,
	Body: string,
	MinDist: number,
	MaxDist: number,
	MinHeight: number,
	MaxHeight: number,
	Chances: { [string]: number },
}

-- Strefy: odległość od krawędzi platformy (studs) i wysokość nad platformą.
-- Szanse rzadkości w każdej strefie sumują się do 100.
Config.Zones = {
	{
		Name = "Asteroid Belt",
		Body = "Asteroid",
		MinDist = 30,
		MaxDist = 90,
		MinHeight = 18,
		MaxHeight = 60,
		Chances = { Common = 70, Uncommon = 25, Rare = 5 },
	},
	{
		Name = "Moon Orbit",
		Body = "Moon",
		MinDist = 110,
		MaxDist = 180,
		MinHeight = 30,
		MaxHeight = 90,
		Chances = { Common = 35, Uncommon = 40, Rare = 20, Epic = 5 },
	},
	{
		Name = "Planet Ring",
		Body = "Planet",
		MinDist = 200,
		MaxDist = 280,
		MinHeight = 40,
		MaxHeight = 120,
		Chances = { Uncommon = 30, Rare = 40, Epic = 25, Legendary = 5 },
	},
	{
		Name = "Star Field",
		Body = "Star",
		MinDist = 300,
		MaxDist = 390,
		MinHeight = 60,
		MaxHeight = 150,
		Chances = { Rare = 30, Epic = 45, Legendary = 22, Mythic = 3 },
	},
	{
		Name = "Black Hole Rim",
		Body = "BlackHole",
		MinDist = 410,
		MaxDist = 500,
		MinHeight = 80,
		MaxHeight = 180,
		Chances = { Epic = 40, Legendary = 45, Mythic = 14.5, Secret = 0.5 },
	},
} :: { ZoneDef }

-- Spawny ciał na niebie --------------------------------------------------------
Config.Spawn = {
	PerPlayer = 5, -- ile "twoich" ciał naraz w sektorze gracza
	Interval = 2.5, -- co ile sekund próbujemy dorzucić nowe ciało
	OwnerLockTime = 5, -- przez tyle sekund tylko właściciel może ciągnąć
	Lifetime = 90, -- po tylu sekundach nieruszane ciało znika
	OrbitSpeedDeg = 0.12, -- jak szybko ciała dryfują po okręgu (stopnie/s)
	BobAmplitude = 2.5, -- unoszenie się góra-dół (studs)
}

-- Pasek napięcia (wartości 0..1, czas w sekundach) ----------------------------
Config.Pull = {
	StateRate = 15, -- ile razy na sekundę serwer wysyła stan paska
	LiftAccel = 3.4, -- przyspieszenie w górę, gdy trzymasz
	Gravity = 2.6, -- przyspieszenie w dół, gdy puszczasz
	MaxSpeed = 1.15, -- maks. prędkość wskaźnika
	Bounce = 0.25, -- odbicie od krawędzi paska (0 = brak)
	ZoneWidthBase = 0.22, -- szerokość zielonego pola przy sile 1
	ZoneWidthPerStrength = 0.004, -- dodatkowa szerokość za każdy punkt siły
	ZoneWidthMax = 0.42,
	ZoneSpeedBase = 0.32, -- prędkość zielonego pola przy wadze 1
	ZoneRetargetMin = 0.7, -- co ile sekund pole wybiera nowy cel (min)
	ZoneRetargetMax = 1.8,
	ProgressStart = 0.25, -- postęp na starcie
	GraceTime = 1.2, -- przez tyle sekund na starcie postęp nie spada
	ProgressGain = 0.2, -- postęp/s, gdy wskaźnik jest w polu (przy sile 1)
	ProgressGainPerStrength = 0.003,
	ProgressLoss = 0.11, -- utrata postępu/s poza polem
	PullInCurve = 0.55, -- jak blisko gracza ciało podlatuje w trakcie (0..1)
	ShrinkAtEnd = 0.5, -- skala ciała przy 100% (przed lotem na piedestał)
	LandTime = 1.1, -- lot z nieba na piedestał (s)
	MaxDistanceSlack = 140, -- tolerancja odległości gracz–ciało ponad strefę
	PullerWalkSpeed = 6, -- prędkość chodzenia w trakcie ciągnięcia
	RequestCooldown = 0.25,
	InputMaxPerSecond = 30,
	InputSlack = 0.04, -- zapas ruchu wskaźnika między pakietami
}

-- Waga ciała według rzadkości: wyższa = szybsze i bardziej nerwowe zielone pole.
Config.RarityWeight = {
	Common = 1,
	Uncommon = 1.15,
	Rare = 1.35,
	Epic = 1.6,
	Legendary = 1.9,
	Mythic = 2.3,
	Secret = 2.8,
} :: { [string]: number }

-- Kula na piedestale -----------------------------------------------------------
Config.Orb = {
	Size = 4.5,
	CrackClicks = {
		Common = 3,
		Uncommon = 4,
		Rare = 5,
		Epic = 6,
		Legendary = 7,
		Mythic = 8,
		Secret = 8,
	} :: { [string]: number },
	CrackMaxPerSecond = 12,
	CrackMaxDistance = 40,
}

-- Gracz na start ---------------------------------------------------------------
Config.Player = {
	StartStrength = 1,
	StartGauntlet = "Starter",
	WalkSpeed = 18,
}

return Config
