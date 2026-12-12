--!strict
-- Zakupy za Robux: developer products (ProcessReceipt, idempotentnie), game passy i PolicyService.
-- Zasady Roblox: szanse pokazane liczbowo (panel Odds), produkty wpływające na losowanie są
-- ukryte, gdy PolicyService tego wymaga, bez presji w tekstach i bez fałszywych liczników.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gauntlets = require(ReplicatedStorage.Shared.Data.Gauntlets)
local Parts = require(ReplicatedStorage.Shared.Builders.Parts)
local DataService = require(script.Parent.DataService)
local BonusService = require(script.Parent.BonusService)
local ShopService = require(script.Parent.ShopService)
local StandService = require(script.Parent.StandService)
local EventService = require(script.Parent.EventService)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)

local MonetizationService = {}

local B = Config.Boosts
local limiter = RateLimiter.new(4)
local RECEIPT_KEEP = 60 * 86400 -- jak długo pamiętamy PurchaseId (Roblox ponawia najwyżej kilka dni)

local productById: { [number]: Config.ProductDef } = {}
local passById: { [number]: Config.PassDef } = {}
for _, def in Config.Products do
	if def.Id ~= 0 then
		productById[def.Id] = def
	end
end
for _, def in Config.Passes do
	if def.Id ~= 0 then
		passById[def.Id] = def
	end
end

local function notify(player: Player, text: string, rarity: string?)
	Remotes.event("Notify"):FireClient(player, text, rarity)
end

function MonetizationService.hasPass(player: Player, key: string): boolean
	return player:GetAttribute("Pass_" .. key) == true
end

-- Gamepass +4 stojaki: dodaje je raz (i po każdym rebirthie, patrz ProgressService).
local function applyExtraStands(player: Player)
	local profile = DataService.get(player)
	if not profile or profile.ExtraStandsGiven then
		return
	end
	profile.ExtraStandsGiven = true
	profile.StandCount = math.min(Config.Stands.Max, profile.StandCount + B.ExtraStands)
	player:SetAttribute("StandCount", profile.StandCount)
	StandService.refresh(player)
	DataService.sync(player)
end

local function vipTag(player: Player, character: Model)
	if not MonetizationService.hasPass(player, "VIP") then
		return
	end
	local head = character:WaitForChild("Head", 5) :: BasePart?
	if not head or head:FindFirstChild("VipTag") then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "VipTag"
	gui.Size = UDim2.fromScale(2.4, 0.8)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	gui.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = Strings.VipTag
	label.TextColor3 = Color3.fromRGB(255, 215, 60)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(90, 50, 0)
	stroke.Parent = label
end

local function setPass(player: Player, key: string, owned: boolean)
	player:SetAttribute("Pass_" .. key, owned)
	if not owned then
		return
	end
	if key == "ExtraStands" then
		applyExtraStands(player)
	elseif key == "VIP" and player.Character then
		task.spawn(vipTag, player, player.Character)
	end
end

-- Nadaje developer product. Zwraca true, gdy się udało.
local function grant(player: Player, key: string): boolean
	local profile = DataService.get(player)
	if not profile then
		return false
	end
	if key == "Luck2x" then
		profile.LuckUntil = math.max(profile.LuckUntil, os.time()) + B.LuckSeconds
		player:SetAttribute("LuckUntil", profile.LuckUntil)
		notify(player, Strings.LuckActive, "Legendary")
	elseif key == "PlanetRain" then
		EventService.startRain(B.RainSeconds, player.DisplayName)
	elseif key == "StarterPack" then
		profile.StarterPackBought = true
		DataService.addCash(player, B.StarterCash)
		DataService.addShards(player, B.StarterShards)
		local best: string? = nil
		for _, id in B.StarterGloves do
			profile.OwnedGauntlets[id] = true
			best = id
		end
		local current = Gauntlets[profile.Gauntlet]
		local bestDef = best and Gauntlets[best]
		if best and bestDef and (not current or current.Order < bestDef.Order) then
			ShopService.equip(player, best)
		end
		notify(player, Strings.StarterThanks, "Epic")
	elseif Config.Skins[key] then
		profile.OwnedSkins[key] = true
		profile.EquippedSkin = key
		notify(player, Strings.SkinUnlocked, "Epic")
	elseif Config.OrbFx[key] then
		profile.OwnedOrbFx[key] = true
		profile.EquippedOrbFx = key
		notify(player, Strings.SkinUnlocked, "Epic")
	else
		return false
	end
	DataService.publish(player)
	DataService.sync(player)
	return true
end

local function pruneReceipts(profile: DataService.Profile)
	local now = os.time()
	for id, t in profile.ProcessedReceipts do
		if typeof(t) ~= "number" or now - t > RECEIPT_KEEP then
			profile.ProcessedReceipts[id] = nil
		end
	end
end

local function processReceipt(info: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local profile = player and DataService.get(player)
	if not player or not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(info.PurchaseId)
	if profile.ProcessedReceipts[purchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- już nadane wcześniej
	end
	local def = productById[info.ProductId]
	if not def then
		warn("[Monetization] unknown product", info.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, granted = pcall(grant, player, def.Key)
	if not ok or not granted then
		warn("[Monetization] grant failed", def.Key, granted)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	profile.ProcessedReceipts[purchaseId] = os.time()
	pruneReceipts(profile)
	DataService.saveSoon(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function checkPolicy(player: Player)
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	-- jeśli nie wiadomo, ostrożnie: traktuj jak ograniczone
	local restricted = not ok or (policy :: any).ArePaidRandomItemsRestricted == true
	player:SetAttribute("NoPaidRandom", restricted)
end

local function checkPasses(player: Player)
	for _, def in Config.Passes do
		if def.Id == 0 then
			continue
		end
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.Id)
		end)
		setPass(player, def.Key, ok and owns == true)
	end
end

-- Zakładanie kupionych skórek i efektów (albo zdjęcie: id = "").
local function onEquipCosmetic(player: Player, kind: unknown, id: unknown)
	if not limiter:check(player) or typeof(kind) ~= "string" or typeof(id) ~= "string" then
		return
	end
	local profile = DataService.get(player)
	if not profile then
		return
	end
	if kind == "Skin" and (id == "" or profile.OwnedSkins[id]) then
		profile.EquippedSkin = id
	elseif kind == "OrbFx" and (id == "" or profile.OwnedOrbFx[id]) then
		profile.EquippedOrbFx = id
	else
		return
	end
	DataService.publish(player)
end

-- Poduszka VIP w hubie: siadać mogą tylko gracze z VIP.
local function buildVipCushion()
	local world = Workspace:WaitForChild("Map"):WaitForChild("World")
	local top = Config.Map.PlatformTopY
	local pos = Vector3.new(0, top + 0.9, -13)
	local seat = Instance.new("Seat")
	seat.Name = "VipCushion"
	seat.Size = Vector3.new(5, 1.2, 5)
	seat.CFrame = CFrame.lookAt(pos, Vector3.new(0, pos.Y, -40))
	seat.Color = Color3.fromRGB(255, 205, 60)
	seat.Material = Enum.Material.Fabric
	seat.Anchored = true
	seat.TopSurface = Enum.SurfaceType.Smooth
	seat.Parent = world
	local glow = Parts.cylinderY({
		Name = "VipGlow",
		Size = Vector3.new(7.5, 0.3, 7.5),
		CFrame = CFrame.new(pos - Vector3.new(0, 0.7, 0)),
		Color = Color3.fromRGB(255, 220, 90),
		Material = Enum.Material.Neon,
		Parent = world,
	})
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(4, 1.2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	gui.MaxDistance = 60
	gui.Adornee = glow
	gui.Parent = glow
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = Strings.VipTag
	label.TextColor3 = Color3.fromRGB(255, 215, 60)
	label.Parent = gui
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local humanoid = seat.Occupant
		local player = humanoid and Players:GetPlayerFromCharacter(humanoid.Parent)
		if humanoid and (not player or not MonetizationService.hasPass(player, "VIP")) then
			humanoid.Sit = false
			humanoid.Jump = true
			if player then
				notify(player, Strings.VipOnly)
			end
		end
	end)
end

-- Paczka startowa: mała karta po samouczku (patrz StarterOffer na kliencie), max kilka razy na gracza.
local function scheduleStarterOffer(player: Player, profile: DataService.Profile)
	local O = Config.StarterOffer
	if profile.StarterPackBought or profile.StarterOffersShown >= O.MaxShows then
		return
	end
	task.spawn(function()
		while player.Parent and not profile.TutorialDone do
			task.wait(2)
		end
		task.wait(O.DelaySeconds)
		if player.Parent and not profile.StarterPackBought then
			profile.StarterOffersShown += 1
			player:SetAttribute("StarterOffer", true)
		end
	end)
end

function MonetizationService.start()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local def = passById[passId]
		if def and purchased then
			setPass(player, def.Key, true)
			notify(player, Strings.PassThanks, "Legendary")
		end
	end)
	Remotes.event("EquipCosmetic").OnServerEvent:Connect(onEquipCosmetic)

	-- mnożniki z płatnych bonusów (NIE działają w pojedynkach: tam liczy się tylko siła)
	BonusService.addLuckProvider("Luck2x", function(player)
		local profile = DataService.get(player)
		return if profile and profile.LuckUntil > os.time() then B.LuckMult else 1
	end)
	BonusService.addCashProvider("DoubleCash", function(player)
		return if MonetizationService.hasPass(player, "DoubleCash") then B.DoubleCash else 1
	end)
	BonusService.addCashProvider("VIP", function(player)
		return if MonetizationService.hasPass(player, "VIP") then B.VipCash else 1
	end)

	local function onAdded(player: Player)
		task.spawn(checkPolicy, player)
		player.CharacterAdded:Connect(function(character)
			vipTag(player, character)
		end)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, p in Players:GetPlayers() do
		onAdded(p)
	end
	DataService.onLoaded(function(player, profile)
		checkPasses(player)
		scheduleStarterOffer(player, profile)
	end)
	Players.PlayerRemoving:Connect(function(player)
		limiter:remove(player)
	end)
	task.spawn(buildVipCushion)

	-- szczęście gracza do tabeli szans (zmienia się, gdy boost wygasa)
	task.spawn(function()
		while true do
			for _, p in Players:GetPlayers() do
				p:SetAttribute("Luck", BonusService.luck(p))
			end
			task.wait(2)
		end
	end)

	-- tylko w Studio: ServerStorage.DebugGrant:Fire(player, "Luck2x" | "VIP" | ...) bez płacenia
	if RunService:IsStudio() then
		local debug = Instance.new("BindableEvent")
		debug.Name = "DebugGrant"
		debug.Event:Connect(function(player: Player, key: string)
			if Config.Passes[key] then
				setPass(player, key, true)
			else
				grant(player, key)
			end
		end)
		debug.Parent = ServerStorage
	end
end

return MonetizationService
