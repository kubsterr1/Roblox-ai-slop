--!strict
-- Wszystkie teksty widoczne w grze (po angielsku = język źródłowy).
-- Roblox tłumaczy je automatycznie (Localization). Nie wpisuj tekstu na sztywno w UI.

local Strings = {
	Pull = "PULL",
	Cancel = "Cancel",
	TapToCrack = "Tap to crack!",
	ClickToCrack = "Click to crack!",
	CrackOrbFirst = "Crack the orb on your pedestal first!",
	TooFar = "Too far! Get a better glove.",
	NotYours = "Someone else is pulling this one.",
	OwnerLocked = "This one belongs to another player for a few seconds.",
	Escaped = "It slipped away!",
	Pulled = "Got it!",
	ClickInGreen = "Click when the marker is in the green!",
	TapInGreen = "Tap when the marker is in the green!",
	TapResult = {
		Perfect = "PERFECT!",
		Nice = "NICE!",
		Miss = "MISS!",
	} :: { [string]: string },
	AimAndHold = "Click a rock in the sky to pull it",
	TapToTarget = "Tap a rock in the sky to pull it",
	YourBase = "%s's Base",
	FreeBase = "Free Base",
	Yours = "YOURS",
	Collect = "COLLECT",
	PerSecond = "%s/s",
	StandsFull = "Your stands are full! It went to your bag.",
	Sell = "Sell %s",
	Keep = "Keep",
	Place = "Place",
	Remove = "Remove",
	Creatures = "Creatures",
	Placed = "On stand",
	NoCreatures = "Pull a planet and crack the orb to find creatures!",
	TapToContinue = "Tap to continue",
	Sizes = {
		Mini = "Mini",
		Normal = "Normal",
		Big = "Big",
		Huge = "HUGE",
	} :: { [string]: string },
	Mutations = {
		Gold = "Gold",
		Ice = "Ice",
		Rainbow = "Rainbow",
		Glitch = "Glitch",
		Eclipse = "Eclipse",
	} :: { [string]: string },
	Rarity = {
		Common = "Common",
		Uncommon = "Uncommon",
		Rare = "Rare",
		Epic = "Epic",
		Legendary = "Legendary",
		Mythic = "Mythic",
		Secret = "Secret",
	} :: { [string]: string },
}

return Strings
