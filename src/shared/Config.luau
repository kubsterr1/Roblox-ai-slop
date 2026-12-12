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
	Color: Color3,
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
		Color = Color3.fromRGB(190, 170, 255),
		Body = "Asteroid",
		MinDist = 30,
		MaxDist = 90,
		MinHeight = 18,
		MaxHeight = 60,
		Chances = { Common = 70, Uncommon = 25, Rare = 5 },
	},
	{
		Name = "Moon Orbit",
		Color = Color3.fromRGB(120, 220, 255),
		Body = "Moon",
		MinDist = 110,
		MaxDist = 180,
		MinHeight = 30,
		MaxHeight = 90,
		Chances = { Common = 35, Uncommon = 40, Rare = 20, Epic = 5 },
	},
	{
		Name = "Planet Ring",
		Color = Color3.fromRGB(120, 255, 160),
		Body = "Planet",
		MinDist = 200,
		MaxDist = 280,
		MinHeight = 40,
		MaxHeight = 120,
		Chances = { Uncommon = 30, Rare = 40, Epic = 25, Legendary = 5 },
	},
	{
		Name = "Star Field",
		Color = Color3.fromRGB(255, 220, 90),
		Body = "Star",
		MinDist = 300,
		MaxDist = 390,
		MinHeight = 60,
		MaxHeight = 150,
		Chances = { Rare = 30, Epic = 45, Legendary = 22, Mythic = 3 },
	},
	{
		Name = "Black Hole Rim",
		Color = Color3.fromRGB(255, 90, 170),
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
	-- Mini-gra "na wyczucie": wskaźnik jeździ lewo-prawo, kliknij gdy jest w zielonym polu.
	StateRate = 10, -- ile razy na sekundę serwer wysyła stan
	MarkerSpeed = 1.1, -- szerokości paska na sekundę (Common)
	MarkerSpeedPerWeight = 0.35, -- cięższe (rzadsze) ciała = szybszy wskaźnik
	SpeedUpPerHit = 1.05, -- po każdym trafieniu wskaźnik lekko przyspiesza
	ZoneWidthBase = 0.26, -- szerokość zielonego pola przy sile 1 (część paska)
	ZoneWidthPerStrength = 0.004, -- dodatkowa szerokość za każdy punkt siły
	ZoneWidthMax = 0.45,
	PerfectFraction = 0.32, -- złoty środek "Perfect" (część zielonego pola)
	ProgressStart = 0.1, -- postęp na starcie
	HitGain = 0.2, -- postęp za trafienie (Common, siła 1)
	HitGainPerStrength = 0.003,
	PerfectBonus = 1.6, -- mnożnik za "Perfect"
	MissLoss = 0.1, -- utrata postępu za pudło
	MissStun = 0.4, -- po pudle przez tyle sekund kliknięcia nic nie robią
	DecayDelay = 1.6, -- po tylu sekundach bez kliknięcia ciało zaczyna uciekać
	Decay = 0.05, -- utrata postępu/s, gdy nic nie klikasz
	TapMinInterval = 0.12, -- najkrótszy odstęp między kliknięciami
	MaxLagComp = 0.3, -- maks. kompensacja opóźnienia sieci przy ocenie kliknięcia (s)
	PullInCurve = 0.55, -- jak blisko gracza ciało podlatuje w trakcie (0..1)
	ShrinkAtEnd = 0.5, -- skala ciała przy 100% (przed lotem na piedestał)
	LandTime = 1.1, -- lot z nieba na piedestał (s)
	MaxDistanceSlack = 140, -- tolerancja odległości gracz–ciało ponad strefę
	PullerWalkSpeed = 6, -- prędkość chodzenia w trakcie ciągnięcia
	RequestCooldown = 0.25,
	InputMaxPerSecond = 15,
	PickRadiusPx = 90, -- kliknięcie obok ciała (w pikselach) też je wybiera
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

-- Stworki ---------------------------------------------------------------------
Config.Creatures = {
	BaseScale = 1.3, -- skala modelu przy rozmiarze Normal
	-- zarobek na sekundę dla rzadkości (przed mnożnikami)
	BaseEarn = {
		Common = 1,
		Uncommon = 3,
		Rare = 10,
		Epic = 35,
		Legendary = 120,
		Mythic = 500,
		Secret = 2000,
	} :: { [string]: number },
	SellMultiplier = 30, -- sprzedaż = 30 × zarobek na sekundę
	Sizes = {
		{ Id = "Mini", Mult = 0.75, Scale = 0.75, Weight = 30 },
		{ Id = "Normal", Mult = 1, Scale = 1, Weight = 50 },
		{ Id = "Big", Mult = 1.5, Scale = 1.35, Weight = 17 },
		{ Id = "Huge", Mult = 3, Scale = 2, Weight = 3 },
	},
	MutationChance = 0.05, -- szansa na jakąkolwiek mutację
	EclipseWeight = 20, -- waga mutacji Eclipse w trakcie Zaćmienia
	Mutations = {
		{ Id = "Gold", Mult = 2, Weight = 50, Color = Color3.fromRGB(255, 205, 60) },
		{ Id = "Ice", Mult = 1.5, Weight = 30, Color = Color3.fromRGB(160, 230, 255) },
		{ Id = "Rainbow", Mult = 3, Weight = 15, Color = Color3.fromRGB(255, 120, 220) },
		{ Id = "Glitch", Mult = 5, Weight = 5, Color = Color3.fromRGB(80, 255, 230) },
		-- tylko w trakcie wydarzenia Zaćmienie
		{ Id = "Eclipse", Mult = 8, Weight = 0, Color = Color3.fromRGB(255, 140, 40) },
	},
}

-- Stojaki i zbieranie kasy ---------------------------------------------------
Config.Stands = {
	Start = 6, -- stojaki na start
	Max = 20,
	RingRadius = 19.5, -- odległość stojaka od środka bazy
	FirstAngle = 40, -- kąt pierwszej pary stojaków od kierunku nieba (stopnie)
	AngleStep = 14,
	CollectOffset = 11, -- pole "Zbierz" za miejscem spawnu
	TickInterval = 1, -- co ile sekund stworki zarabiają
	PriceBase = 150, -- cena 7. stojaka
	PriceGrowth = 1.75, -- każdy kolejny droższy o tyle razy
}

Config.Data = {
	StoreName = "PlayerData_v1",
}

Config.Offline = {
	MaxSeconds = 8 * 3600, -- kasa offline liczy się maks. 8 h
	Rate = 0.5, -- 50% normalnego zarobku
	MinSeconds = 60, -- krócej = bez ekranu "Gdy cię nie było"
}

Config.Training = {
	XPBase = 12, -- powtórzeń na pierwszy poziom siły
	XPExponent = 1.3, -- im wyższa siła, tym więcej powtórzeń
	MaxPerSecond = 8, -- limit kliknięć treningu (serwer)
	HoldRate = 4, -- powtórzeń na sekundę przy przytrzymaniu
	StationRadius = 11, -- jak blisko hantli trzeba stać
	StationOffset = Vector3.new(-11, 0, 6), -- miejsce stanowiska w układzie bazy
}

Config.Shop = {
	KioskOffset = Vector3.new(0, 0, 13), -- sklep rękawic w hubie (od środka mapy)
}

Config.Golden = {
	Interval = 120, -- co ile sekund (średnio) pojawia się złote ciało na serwerze
	Lifetime = 100, -- ile sekund wisi na niebie
	MaxZone = 3, -- w której najdalej strefie może się pojawić (żeby nowi też mieli szansę)
	RarityBonus = 1, -- o ile poziomów rzadkości lepsze
	Color = Color3.fromRGB(255, 205, 60),
}

Config.Duel = {
	StartRange = 0.1, -- pojedynek startuje blisko środka liny (0.5 +- to)
	GainBase = 0.11, -- ile liny daje trafienie przy sile 1
	GainPerStrength = 0.004, -- tylko siła z treningu (bez płatnych bonusów)
	LoserShardsBase = 3, -- odłamki dla przegranego
	LoserShardsPerTier = 2,
}

Config.Coop = {
	HelpShare = 0.5, -- pomocnik dodaje 50% swojej siły
	HelperShardsBase = 2,
	HelperShardsPerTier = 1,
}

-- Wydarzenia (kamień 5) ---------------------------------------------------------
Config.Events = {
	-- Deszcz planet: o każdej pełnej godzinie (czas serwera UTC) przez 5 minut
	RainDuration = 5 * 60,
	RainSpawnMult = 3, -- 3x częstsze spawny
	RainPerPlayerBonus = 3, -- o tyle więcej "twoich" ciał naraz
	-- Kosmiczna pogoda: losowo co ok. 20 min, trwa 3 min
	WeatherEvery = 20 * 60,
	WeatherJitter = 5 * 60, -- +- losowe przesunięcie
	WeatherDuration = 3 * 60,
	WeatherKinds = { "Eclipse", "GoldenRain", "Supernova" },
	EclipseMutationMult = 2, -- 2x szansa na mutację (i możliwa mutacja Eclipse)
	GoldenRainIntervalMult = 0.2, -- złote ciała 5x częściej
	SupernovaCashMult = 1.25, -- +25% kasy
}

-- Mega-Planeta: co 15 min nad hubem, ciągnie cały serwer.
Config.Mega = {
	Every = 15 * 60,
	FirstDelay = 4 * 60, -- pierwsza po starcie serwera
	Lifetime = 120, -- tyle sekund na ściągnięcie (potem odlatuje)
	Size = 95,
	Height = 95, -- nad platformą
	HitsPerPlayer = 22, -- ile trafień potrzeba na gracza na serwerze (wymagana siła rośnie z liczbą graczy)
	MinPlayersFactor = 1,
	StrengthBonus = 0.01, -- każdy punkt siły = +1% wkładu trafienia
	MinHitsForReward = 3, -- żeby dostać nagrodę, trzeba trafić min. tyle razy
	RewardChances = { Rare = 70, Epic = 24, Legendary = 5.5, Mythic = 0.5 }, -- min. Rare
	MaxDistance = 260, -- skąd można ciągnąć (od środka mapy)
}

-- Długi postęp -------------------------------------------------------------------
Config.Rebirth = {
	PriceBase = 2500000, -- cena pierwszego rebirthu (kasa)
	PriceGrowth = 4, -- każdy kolejny x4
	CashBonus = 0.5, -- +50% kasy za każdy rebirth
	LuckBonus = 0.05, -- +5% szczęścia za każdy rebirth
	-- nowy kolor wiązki za każdy rebirth (powtarza się po końcu listy)
	BeamColors = {
		Color3.fromRGB(255, 120, 40),
		Color3.fromRGB(255, 70, 160),
		Color3.fromRGB(120, 255, 120),
		Color3.fromRGB(80, 200, 255),
		Color3.fromRGB(255, 240, 90),
	},
}

Config.Constellations = {
	Order = { "Cuties", "Space Farm", "Guardians", "Beasts", "Myths" },
	CashBonus = 0.1, -- +10% kasy za każdy zapalony gwiazdozbiór (na stałe)
	Colors = {
		Cuties = Color3.fromRGB(255, 160, 220),
		["Space Farm"] = Color3.fromRGB(120, 255, 150),
		Guardians = Color3.fromRGB(110, 190, 255),
		Beasts = Color3.fromRGB(255, 200, 60),
		Myths = Color3.fromRGB(255, 80, 150),
	} :: { [string]: Color3 },
}

-- Mityczna rękawica: zdobywana grą
Config.GravityGauntlet = {
	Rebirths = 3,
	Constellation = "Myths",
}

-- Indeks: nagroda za nowe odkrycia
Config.Index = {
	NewCreatureCashSeconds = 120, -- nowy stworek = jego zarobek z 2 minut
	NewCreatureMinCash = 50,
	NewCreatureShards = 5,
	NewMutationShards = 3,
}

-- Dzienna skrzynka: seria 7 dni, dzień 7 = gwarantowany Epic
Config.Daily = {
	-- kasa = max(Min, zarobek/s * Seconds); odłamki stałe
	Rewards = {
		{ Seconds = 300, Min = 100, Shards = 5 },
		{ Seconds = 450, Min = 200, Shards = 5 },
		{ Seconds = 600, Min = 400, Shards = 10 },
		{ Seconds = 900, Min = 800, Shards = 10 },
		{ Seconds = 1200, Min = 1500, Shards = 15 },
		{ Seconds = 1800, Min = 3000, Shards = 20 },
		{ Seconds = 1800, Min = 5000, Shards = 30, Creature = "Epic" },
	},
	DayLength = 86400, -- dzień liczony w UTC
}

Config.Leaderboard = {
	StoreIncome = "TopIncome_v1",
	StoreRebirths = "TopRebirths_v1",
	Refresh = 120, -- co ile sekund odświeżać tablice w hubie
	Size = 10,
}

-- Monetyzacja (kamień 6) ------------------------------------------------------------
-- Id: numer produktu / przepustki z Creator Hub (założone 12.12.2026). Id = 0 = jeszcze nie założony.
-- Price = cena w Robux pokazywana, dopóki Roblox nie poda prawdziwej (tylko do testów).
-- Random = true: wpływa na losowanie (ukrywany, gdy PolicyService zabrania płatnych losowań).
export type ProductDef = {
	Key: string,
	Id: number,
	Price: number,
	Kind: string, -- "Boost" | "Pack" | "Skin" | "OrbFx"
	Random: boolean?,
	Order: number,
}

Config.Products = {
	Luck2x = { Key = "Luck2x", Id = 3743524760, Price = 49, Kind = "Boost", Random = true, Order = 1 },
	PlanetRain = { Key = "PlanetRain", Id = 3743524857, Price = 149, Kind = "Boost", Random = true, Order = 2 },
	StarterPack = { Key = "StarterPack", Id = 3743524871, Price = 49, Kind = "Pack", Order = 3 },
	SkinCandy = { Key = "SkinCandy", Id = 3743524881, Price = 25, Kind = "Skin", Order = 10 },
	SkinFrost = { Key = "SkinFrost", Id = 3743524978, Price = 49, Kind = "Skin", Order = 11 },
	SkinGalaxy = { Key = "SkinGalaxy", Id = 3743524993, Price = 99, Kind = "Skin", Order = 12 },
	SkinDragon = { Key = "SkinDragon", Id = 3743525008, Price = 149, Kind = "Skin", Order = 13 },
	OrbHearts = { Key = "OrbHearts", Id = 3743525122, Price = 25, Kind = "OrbFx", Order = 20 },
	OrbFireworks = { Key = "OrbFireworks", Id = 3743525136, Price = 49, Kind = "OrbFx", Order = 21 },
	OrbRainbow = { Key = "OrbRainbow", Id = 3743525146, Price = 99, Kind = "OrbFx", Order = 22 },
} :: { [string]: ProductDef }

export type PassDef = { Key: string, Id: number, Price: number, Order: number }

Config.Passes = {
	DoubleCash = { Key = "DoubleCash", Id = 2122388602, Price = 199, Order = 1 },
	AutoCollect = { Key = "AutoCollect", Id = 2121728563, Price = 99, Order = 2 },
	ExtraStands = { Key = "ExtraStands", Id = 2121842536, Price = 199, Order = 3 },
	SuperGlove = { Key = "SuperGlove", Id = 2120954575, Price = 199, Order = 4 },
	VIP = { Key = "VIP", Id = 2121320545, Price = 199, Order = 5 },
} :: { [string]: PassDef }

Config.Boosts = {
	LuckMult = 2, -- Luck x2
	LuckSeconds = 15 * 60,
	RainSeconds = 10 * 60, -- Planet Rain dla całego serwera
	StarterCash = 2500,
	StarterShards = 50,
	StarterGloves = { "Magnet", "Crystal" }, -- od razu strefa 2
	ExtraStands = 4,
	SuperGloveSpeed = 1.5, -- +50% szybkości przyciągania (nie w pojedynkach)
	SuperGloveRange = 1.5, -- +50% zapasu zasięgu
	DoubleCash = 2, -- przepustka x2 Cash (mnoży się z VIP i rebirthami)
	VipCash = 1.25,
}

-- Skórki wiązki (kolory zamiast koloru rękawicy). VIP ma złotą wiązkę, gdy nie nosi skórki.
Config.Skins = {
	SkinCandy = { Color = Color3.fromRGB(255, 120, 200), Color2 = Color3.fromRGB(255, 255, 255) },
	SkinFrost = { Color = Color3.fromRGB(150, 240, 255), Color2 = Color3.fromRGB(230, 250, 255) },
	SkinGalaxy = { Color = Color3.fromRGB(150, 80, 255), Color2 = Color3.fromRGB(60, 140, 255) },
	SkinDragon = { Color = Color3.fromRGB(255, 70, 30), Color2 = Color3.fromRGB(255, 200, 40) },
	VIP = { Color = Color3.fromRGB(255, 215, 60), Color2 = Color3.fromRGB(255, 255, 200) },
} :: { [string]: { Color: Color3, Color2: Color3 } }

-- Efekty pęknięcia kuli (kolory konfetti i wybuchu).
Config.OrbFx = {
	OrbHearts = { Color3.fromRGB(255, 90, 150), Color3.fromRGB(255, 170, 210) },
	OrbFireworks = { Color3.fromRGB(255, 220, 70), Color3.fromRGB(90, 200, 255), Color3.fromRGB(255, 90, 90) },
	OrbRainbow = {
		Color3.fromRGB(255, 80, 80),
		Color3.fromRGB(255, 200, 60),
		Color3.fromRGB(90, 255, 120),
		Color3.fromRGB(80, 170, 255),
		Color3.fromRGB(200, 100, 255),
	},
} :: { [string]: { Color3 } }

-- Dźwięki (kamień 7) -----------------------------------------------------------------
-- Na razie wbudowane dźwięki Roblox (rbxasset://, działają bez wgrywania).
-- Ładniejsze darmowe dźwięki i muzykę można podmienić tutaj (rbxassetid://...).
-- Pusty tekst = cisza.
Config.Sounds = {
	Volume = 0.5,
	MusicVolume = 0.2,
	Ids = {
		Hit = "rbxasset://sounds/electronicpingshort.wav",
		Perfect = "rbxasset://sounds/electronicpingshort.wav",
		Miss = "rbxasset://sounds/clickfast.wav",
		Pulled = "rbxasset://sounds/swordslash.wav",
		Crack = "rbxasset://sounds/clickfast.wav",
		OrbBreak = "rbxasset://sounds/glassbreak.wav",
		Reveal = "rbxasset://sounds/electronicpingshort.wav",
		Cash = "rbxasset://sounds/electronicpingshort.wav",
		Button = "rbxasset://sounds/clickfast.wav",
		Music = "", -- wpisz ID muzyki z Creator Store (np. spokojna kosmiczna pętla)
	} :: { [string]: string },
	OrbBreakHearDistance = 120, -- dalej nie słychać cudzych kul
}

-- Paczka startowa pod viral --------------------------------------------------------
-- Ogłoszenie na cały serwer (baner + czat), gdy ktoś wyciągnie coś bardzo rzadkiego.
Config.Announce = {
	MinRarity = "Legendary", -- od tej rzadkości w górę
	Mutations = { Glitch = true, Eclipse = true } :: { [string]: boolean }, -- albo taka mutacja
	ShowSeconds = 4.5,
}

-- Znajomi na tym samym serwerze: +10% kasy za każdego (maks. 3).
Config.Friends = {
	CashPerFriend = 0.1,
	MaxFriends = 3,
}

-- Kody (wpisywane w Ustawieniach). Klucz = kod WIELKIMI literami.
-- Cash = sekundy zarobku (min. MinCash), Shards = odłamki, LuckMinutes = darmowe Luck x2.
-- Expires = os.time, po którym kod przestaje działać (0 = bez końca).
Config.Codes =
	{
		RELEASE = { Shards = 25, LuckMinutes = 15, Expires = 0 },
		PLANET = { CashSeconds = 600, MinCash = 500, Expires = 0 },
	} :: { [string]: { Shards: number?, LuckMinutes: number?, CashSeconds: number?, MinCash: number?, Expires: number } }

-- Prezenty za czas gry (co sesję od nowa): odbierasz po kolei, kropka na przycisku pokazuje gotowy.
-- Cash = sekundy zarobku (min. MinCash), Creature = rzadkość stworka.
export type GiftDef = {
	Minutes: number,
	CashSeconds: number?,
	MinCash: number?,
	Shards: number?,
	LuckMinutes: number?,
	Creature: string?,
}

Config.Playtime = {
	Rewards = {
		{ Minutes = 2, CashSeconds = 120, MinCash = 150 },
		{ Minutes = 5, Shards = 10 },
		{ Minutes = 10, LuckMinutes = 5 },
		{ Minutes = 15, Creature = "Rare" },
		{ Minutes = 25, CashSeconds = 900, MinCash = 2000, Shards = 20 },
		{ Minutes = 40, Creature = "Epic" },
	} :: { GiftDef },
}

-- Mała karta z paczką startową (raz po samouczku, max MaxShows razy na gracza). Łatwo ją zamknąć.
Config.StarterOffer = {
	DelaySeconds = 150, -- po tylu sekundach od końca samouczka
	MaxShows = 2,
	ShowSeconds = 25,
}

-- Wydajność: na słabych urządzeniach (ustawienie "Effects: Low") mniej cząsteczek.
Config.Quality = {
	LowConfettiMult = 0.3,
	LowBurstMult = 0.4,
	FarEffectsDistance = 220, -- cudze efekty dalej niż tyle studs są pomijane
}

return Config
