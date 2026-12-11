--!strict
-- Wspólne typy danych.

export type Rarity = string

-- Stan mini-gry przyciągania (taki sam u serwera i klienta).
-- Wskaźnik jeździ tam i z powrotem; jego pozycję liczy się z czasu: Phase0 + (t - T0) * Speed.
export type PullSimState = {
	ZoneCenter: number, -- środek zielonego pola 0..1 (stały w trakcie ciągnięcia)
	ZoneWidth: number,
	PerfectWidth: number,
	Phase0: number, -- faza wskaźnika w chwili T0 (0..2: 0→1 w prawo, 1→2 w lewo)
	T0: number, -- czas serwera
	Speed: number,
	Progress: number, -- 0..1
	StunUntil: number, -- do kiedy kliknięcia nie działają (po pudle)
	Gain: number, -- postęp za trafienie
}

-- Paczka stanu wysyłana z serwera do ciągnącego gracza.
export type PullStatePacket = PullSimState & {
	Mode: string?, -- nil = zwykłe ciągnięcie, "Duel" = pojedynek, "Help" = pomagasz komuś
	Rival: string?, -- nazwa drugiego gracza (przeciwnik albo ten, komu pomagasz)
	BodyId: string,
	Seq: number, -- ile kliknięć serwer już ocenił
	Result: string?, -- "Perfect" | "Hit" | "Miss" | nil
}

-- Stworek w ekwipunku gracza.
export type CreatureEntry = {
	Id: string,
	Size: string, -- "Mini" | "Normal" | "Big" | "Huge"
	Mutation: string, -- "" albo nazwa mutacji
}

-- Paczka danych gracza wysyłana klientowi (DataChanged).
export type DataSnapshot = {
	Inventory: { [string]: CreatureEntry },
	Stands: { [string]: string }, -- indeks stojaka (jako tekst) -> uid stworka
	StandCount: number,
	OwnedGauntlets: { [string]: boolean },
	Index: { [string]: { [string]: boolean } },
	Constellations: { [string]: boolean }?,
	Rebirths: number?,
	DailyStreak: number?,
	LastDailyClaim: number?,
	OwnedSkins: { [string]: boolean }?,
	OwnedOrbFx: { [string]: boolean }?,
	StarterPackBought: boolean?,
	Settings: { [string]: any }?,
}

export type GauntletDef = {
	Id: string,
	Name: string,
	Order: number,
	MaxZone: number,
	SpeedMult: number,
	Price: number,
	BeamColor: Color3,
	BeamColor2: Color3,
	GloveColor: Color3,
	CoreColor: Color3,
}

export type BodyKindDef = {
	Id: string,
	MinSize: number,
	MaxSize: number,
	Palette: { Color3 },
	Material: Enum.Material,
}

return {}
