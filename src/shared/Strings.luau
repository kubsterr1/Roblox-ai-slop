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
	KeepInGreen = "Keep the marker in the green!",
	AimAndHold = "Aim at a rock in the sky and hold to pull",
	TapToTarget = "Tap a rock in the sky, then hold PULL",
	YourBase = "%s's Base",
	FreeBase = "Free Base",
	Yours = "YOURS",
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
