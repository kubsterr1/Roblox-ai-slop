--!strict
-- Stojaki w bazie: stawianie stworków, zarobek co sekundę, pole "Zbierz", sprzedaż.
-- Modele stworków na stojakach buduje serwer (widzą je wszyscy).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local CreatureMath = require(ReplicatedStorage.Shared.Util.CreatureMath)
local Economy = require(ReplicatedStorage.Shared.Util.Economy)
local CreatureBuilder = require(ReplicatedStorage.Shared.Builders.CreatureBuilder)
local DataService = require(script.Parent.DataService)
local BaseService = require(script.Parent.BaseService)
local BonusService = require(script.Parent.BonusService)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)
local Funnel = require(script.Parent.Parent.Util.Funnel)

local StandService = {}

local S = Config.Stands
local limiter = RateLimiter.new(6)
local lastCollect: { [Player]: number } = {}
-- ostatnia baza gracza (BaseService zwalnia bazę przed nami przy wyjściu)
local lastBase: { [Player]: Model } = {}
-- słuchacze: zmiana stojaków i nowe odkrycia (ProgressService)
local changedListeners: { (player: Player) -> () } = {}
local discoverListeners: { (player: Player, entry: Types.CreatureEntry, newCreature: boolean) -> () } = {}

function StandService.onStandsChanged(fn: (player: Player) -> ())
	table.insert(changedListeners, fn)
end

-- newCreature = pierwszy raz ten stworek; false = tylko nowa mutacja
function StandService.onDiscover(fn: (player: Player, entry: Types.CreatureEntry, newCreature: boolean) -> ())
	table.insert(discoverListeners, fn)
end

local function standModel(base: Model, index: number): Model?
	local folder = base:FindFirstChild("Stands")
	return folder and folder:FindFirstChild("Stand" .. index) :: Model?
end

local function clearCreature(stand: Model)
	local old = stand:FindFirstChild("Creature")
	if old then
		old:Destroy()
	end
end

-- Buduje stworka na stojaku z podpisem zarobku.
local function showCreature(stand: Model, uid: string, entry: Types.CreatureEntry)
	local old = stand:FindFirstChild("Creature")
	if old and old:GetAttribute("Uid") == uid then
		return
	end
	clearCreature(stand)
	local spot = stand:FindFirstChild("Spot") :: BasePart?
	if not spot then
		return
	end
	local model = CreatureBuilder.build(entry.Id, entry.Size, entry.Mutation)
	model.Name = "Creature"
	model:SetAttribute("Uid", uid)
	model:PivotTo(spot.CFrame)
	CollectionService:AddTag(model, "Creature")

	local gui = Instance.new("BillboardGui")
	gui.Name = "EarnGui"
	gui.Size = UDim2.fromScale(4, 1.1)
	gui.StudsOffsetWorldSpace =
		Vector3.new(0, 4.2 * Config.Creatures.BaseScale * CreatureBuilder.sizeScale(entry.Size) + 0.5, 0)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	gui.Adornee = spot
	gui.Parent = model
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(140, 255, 160)
	label.Text = string.format(Strings.PerSecond, "$" .. Format.short(CreatureMath.earn(entry)))
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(20, 40, 30)
	stroke.Parent = label

	model.Parent = stand
end

-- Odświeża wszystkie stojaki bazy gracza (widoczność zablokowanych + modele).
local function refresh(player: Player)
	local profile = DataService.get(player)
	local base = BaseService.getBase(player)
	if not profile or not base then
		return
	end
	lastBase[player] = base.Model
	for i = 1, S.Max do
		local stand = standModel(base.Model, i)
		if not stand then
			continue
		end
		local unlocked = i <= profile.StandCount
		for _, d in stand:GetChildren() do
			if d:IsA("BasePart") and d.Name ~= "Spot" then
				d.Transparency = if unlocked then 0 else 0.8
			end
		end
		local uid = profile.Stands[tostring(i)]
		local entry = uid and profile.Inventory[uid]
		if unlocked and uid and entry then
			showCreature(stand, uid, entry)
		else
			clearCreature(stand)
		end
	end
	for _, fn in changedListeners do
		task.spawn(fn, player)
	end
end
StandService.refresh = refresh

-- Czyści bazę po wyjściu gracza (zablokowane stojaki wyglądają na wolne).
local function clearBase(base: Model)
	for i = 1, S.Max do
		local stand = standModel(base, i)
		if stand then
			clearCreature(stand)
			for _, d in stand:GetChildren() do
				if d:IsA("BasePart") and d.Name ~= "Spot" then
					d.Transparency = if i <= S.Start then 0 else 0.8
				end
			end
		end
	end
end

local function standOf(profile: DataService.Profile, uid: string): string?
	for key, u in profile.Stands do
		if u == uid then
			return key
		end
	end
	return nil
end

local function firstFree(profile: DataService.Profile): number?
	for i = 1, profile.StandCount do
		if not profile.Stands[tostring(i)] then
			return i
		end
	end
	return nil
end

-- Dodaje stworka do ekwipunku i stawia na pierwszym wolnym stojaku. Zwraca uid i indeks stojaka.
function StandService.give(player: Player, entry: Types.CreatureEntry): (string?, number?)
	local profile = DataService.get(player)
	if not profile then
		return nil, nil
	end
	local uid = DataService.newUid(profile)
	profile.Inventory[uid] = entry
	-- indeks odkryć (zostaje na zawsze, także po rebirthie)
	local newCreature = profile.Index[entry.Id] == nil
	local found = profile.Index[entry.Id] or {}
	local newMutation = not found[entry.Mutation]
	found[entry.Mutation] = true
	profile.Index[entry.Id] = found
	if newCreature or newMutation then
		for _, fn in discoverListeners do
			task.spawn(fn, player, entry, newCreature)
		end
	end
	local index = firstFree(profile)
	if index then
		profile.Stands[tostring(index)] = uid
	end
	refresh(player)
	DataService.sync(player)
	return uid, index
end

local function validUid(uid: unknown): boolean
	return typeof(uid) == "string" and #uid <= 16
end

local function onPlace(player: Player, uid: unknown, index: unknown)
	if not limiter:check(player) or not validUid(uid) then
		return
	end
	local profile = DataService.get(player)
	if not profile or not profile.Inventory[uid :: string] then
		return
	end
	local target: number?
	if typeof(index) == "number" and index == math.floor(index) and index >= 1 and index <= profile.StandCount then
		target = index
	else
		target = firstFree(profile)
	end
	if not target then
		Remotes.event("Notify"):FireClient(player, Strings.StandsFull)
		return
	end
	local key = tostring(target)
	local current = standOf(profile, uid :: string)
	if current then
		profile.Stands[current] = nil
	end
	-- zajęty stojak: zamiana miejscami
	local occupant = profile.Stands[key]
	if occupant and current then
		profile.Stands[current] = occupant
	end
	profile.Stands[key] = uid :: string
	refresh(player)
	DataService.sync(player)
end

local function onRemove(player: Player, uid: unknown)
	if not limiter:check(player) or not validUid(uid) then
		return
	end
	local profile = DataService.get(player)
	if not profile then
		return
	end
	local key = standOf(profile, uid :: string)
	if key then
		profile.Stands[key] = nil
		refresh(player)
		DataService.sync(player)
	end
end

local function onSell(player: Player, uid: unknown)
	if not limiter:check(player) or not validUid(uid) then
		return
	end
	local profile = DataService.get(player)
	if not profile then
		return
	end
	local entry = profile.Inventory[uid :: string]
	if not entry then
		return
	end
	local key = standOf(profile, uid :: string)
	if key then
		profile.Stands[key] = nil
	end
	profile.Inventory[uid :: string] = nil
	local price = CreatureMath.sellPrice(entry)
	DataService.addCash(player, price)
	Remotes.event("Notify"):FireClient(player, "+$" .. Format.short(price))
	refresh(player)
	DataService.sync(player)
end

local function updateCollectLabel(base: Model, amount: number)
	local pad = base:FindFirstChild("CollectPad")
	local gui = pad and pad:FindFirstChild("CollectGui")
	local label = gui and gui:FindFirstChild("Amount")
	if label and label:IsA("TextLabel") then
		label.Text = "$" .. Format.short(math.floor(amount))
	end
end

local function collect(player: Player)
	local profile = DataService.get(player)
	local base = BaseService.getBase(player)
	if not profile or not base then
		return
	end
	local now = os.clock()
	if lastCollect[player] and now - lastCollect[player] < 0.5 then
		return
	end
	lastCollect[player] = now
	local amount = math.floor(profile.Uncollected)
	if amount < 1 then
		return
	end
	profile.Uncollected -= amount
	DataService.addCash(player, amount)
	updateCollectLabel(base.Model, profile.Uncollected)
	Remotes.event("Notify"):FireClient(player, "+$" .. Format.short(amount))
	Funnel.step(player, "CashCollected")
end

-- Zarobek na sekundę ze wszystkich odblokowanych stojaków (z mnożnikami gracza).
function StandService.incomeOf(player: Player, profile: DataService.Profile): number
	local income = 0
	for key, uid in profile.Stands do
		local entry = profile.Inventory[uid]
		if entry and (tonumber(key) or 99) <= profile.StandCount then
			income += CreatureMath.earn(entry)
		end
	end
	return income * BonusService.cashMult(player)
end

local function onBuyStand(player: Player)
	if not limiter:check(player) then
		return
	end
	local profile = DataService.get(player)
	if not profile or profile.StandCount >= S.Max then
		return
	end
	local price = Economy.standPrice(profile.StandCount + 1)
	if not DataService.spend(player, price) then
		Remotes.event("Notify"):FireClient(player, Strings.NotEnoughCash)
		return
	end
	profile.StandCount += 1
	player:SetAttribute("StandCount", profile.StandCount)
	refresh(player)
	if profile.StandCount == 7 then
		Funnel.step(player, "SeventhStand")
	end
	DataService.sync(player)
	Remotes.event("Notify"):FireClient(player, Strings.StandBought)
end

-- Po wczytaniu danych: postaw stworki i wypłać kasę offline.
local function onLoaded(player: Player, profile: DataService.Profile, offlineSeconds: number)
	-- baza jest przydzielana w BaseService przy wejściu; poczekaj, aż będzie
	local t0 = os.clock()
	while not BaseService.getBase(player) and player.Parent == Players and os.clock() - t0 < 10 do
		task.wait(0.2)
	end
	refresh(player)
	local O = Config.Offline
	if offlineSeconds >= O.MinSeconds then
		local seconds = math.min(offlineSeconds, O.MaxSeconds)
		local amount = math.floor(StandService.incomeOf(player, profile) * O.Rate * seconds)
		if amount > 0 then
			DataService.addCash(player, amount)
			Remotes.event("OfflineEarnings"):FireClient(player, amount, seconds)
		end
	end
end

local function tick()
	for _, player in Players:GetPlayers() do
		local profile = DataService.get(player)
		local base = BaseService.getBase(player)
		if not profile or not base then
			continue
		end
		local income = StandService.incomeOf(player, profile)
		if player:GetAttribute("Pass_AutoCollect") then
			-- gamepass Auto Collect: kasa od razu na konto
			DataService.addCash(player, income * S.TickInterval + profile.Uncollected)
			profile.Uncollected = 0
		else
			profile.Uncollected += income * S.TickInterval
		end
		player:SetAttribute("Income", income)
		updateCollectLabel(base.Model, profile.Uncollected)
	end
end

function StandService.start()
	Remotes.event("PlaceCreature").OnServerEvent:Connect(onPlace)
	Remotes.event("RemoveCreature").OnServerEvent:Connect(onRemove)
	Remotes.event("SellCreature").OnServerEvent:Connect(onSell)

	-- pola "Zbierz": tylko właściciel bazy zbiera swoją kasę
	local bases = workspace:WaitForChild("Map"):WaitForChild("Bases")
	for _, base in bases:GetChildren() do
		local pad = base:FindFirstChild("CollectPad") :: BasePart?
		if pad then
			pad.Touched:Connect(function(hit)
				local character = hit.Parent
				local player = character and Players:GetPlayerFromCharacter(character)
				if player and base:GetAttribute("OwnerId") == player.UserId then
					collect(player)
				end
			end)
		end
	end

	Remotes.event("BuyStand").OnServerEvent:Connect(onBuyStand)
	DataService.onLoaded(onLoaded)
	Players.PlayerRemoving:Connect(function(player)
		local base = lastBase[player]
		if base then
			clearBase(base)
			updateCollectLabel(base, 0)
		end
		lastBase[player] = nil
		lastCollect[player] = nil
		limiter:remove(player)
	end)

	task.spawn(function()
		while true do
			task.wait(S.TickInterval)
			tick()
		end
	end)
end

return StandService
