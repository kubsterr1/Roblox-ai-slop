--!strict
-- Wspólne typy danych.

export type Rarity = string

-- Stan paska napięcia (ten sam kod liczy go na serwerze i u klienta).
export type PullSimState = {
	Indicator: number, -- pozycja wskaźnika 0..1
	Velocity: number,
	ZoneCenter: number, -- środek zielonego pola 0..1
	ZoneTarget: number,
	ZoneWidth: number,
	ZoneSpeed: number,
	Progress: number, -- 0..1
	Holding: boolean,
}

-- Paczka stanu wysyłana z serwera do ciągnącego gracza.
export type PullStatePacket = {
	BodyId: string,
	Indicator: number,
	Velocity: number,
	ZoneCenter: number,
	ZoneTarget: number,
	ZoneWidth: number,
	ZoneSpeed: number,
	Progress: number,
	Holding: boolean,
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
