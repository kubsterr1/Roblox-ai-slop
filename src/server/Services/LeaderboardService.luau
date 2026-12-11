--!strict
-- Tablice wyników: lista graczy (leaderstats: zarobek/s i rebirthy) oraz dwie tablice w hubie
-- z najlepszymi graczami wszystkich serwerów (OrderedDataStore, odświeżane co 2 min).
-- Gdy DataStore nie działa (np. Studio bez dostępu do API), tablice pokazują graczy z serwera.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Parts = require(ReplicatedStorage.Shared.Builders.Parts)

local LeaderboardService = {}

local L = Config.Leaderboard
type Row = { Name: string, Value: number }
type Board = { Title: string, Store: OrderedDataStore?, Rows: { TextLabel }, Format: (number) -> string, Key: string }

local boards: { Board } = {}
local nameCache: { [number]: string } = {}

local function getStore(name: string): OrderedDataStore?
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(name)
	end)
	return if ok then store else nil
end

local function nameOf(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		nameCache[userId] = p.DisplayName
		return p.DisplayName
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local result = if ok and typeof(name) == "string" then name else "?"
	nameCache[userId] = result
	return result
end

local function buildBoard(parent: Instance, angle: number, title: string, color: Color3): { TextLabel }
	local top = Config.Map.PlatformTopY
	local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local pos = dir * 15 + Vector3.new(0, top + 7.5, 0)
	local part = Parts.make({
		Name = "Leaderboard",
		Size = Vector3.new(11, 13, 0.6),
		CFrame = CFrame.lookAt(pos, pos + dir),
		Color = Color3.fromRGB(40, 24, 80),
		CanCollide = true,
		Parent = parent,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.MaxDistance = 120
	gui.Parent = part
	local function label(y: number, h: number, text: string, c: Color3, xAlign: Enum.TextXAlignment): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0.06, y)
		l.Size = UDim2.fromScale(0.88, h)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = c
		l.TextXAlignment = xAlign
		l.Text = text
		l.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.fromRGB(20, 10, 40)
		stroke.Parent = l
		return l
	end
	label(0.03, 0.1, title, color, Enum.TextXAlignment.Center)
	local rows = {}
	for i = 1, L.Size do
		local c = if i == 1
			then Color3.fromRGB(255, 220, 70)
			elseif i <= 3 then Color3.fromRGB(220, 230, 255)
			else Color3.fromRGB(200, 190, 240)
		table.insert(rows, label(0.15 + (i - 1) * 0.083, 0.07, "", c, Enum.TextXAlignment.Left))
	end
	-- słupek pod tablicą
	Parts.make({
		Name = "BoardPost",
		Size = Vector3.new(1, 2, 1),
		CFrame = CFrame.new(pos - Vector3.new(0, 7.4, 0)),
		Color = Color3.new(1, 1, 1),
		Parent = parent,
	})
	return rows
end

local function show(board: Board, rows: { Row })
	for i, label in board.Rows do
		local r = rows[i]
		label.Text = if r then string.format("%d. %s   %s", i, r.Name, board.Format(r.Value)) else ""
	end
end

-- Gracze z tego serwera (zapasowo, gdy DataStore nie działa).
local function localRows(key: string): { Row }
	local rows: { Row } = {}
	for _, p in Players:GetPlayers() do
		local v = p:GetAttribute(key)
		if typeof(v) == "number" then
			table.insert(rows, { Name = p.DisplayName, Value = v })
		end
	end
	table.sort(rows, function(a, b)
		return a.Value > b.Value
	end)
	return rows
end

local function refresh()
	-- zapisz wyniki graczy z serwera
	for _, board in boards do
		local store = board.Store
		if store then
			for _, p in Players:GetPlayers() do
				local v = p:GetAttribute(board.Key)
				if typeof(v) == "number" and v > 0 then
					pcall(function()
						store:SetAsync(tostring(p.UserId), math.floor(v))
					end)
				end
			end
		end
	end
	-- pobierz najlepszych
	for _, board in boards do
		local store = board.Store
		local rows: { Row }? = nil
		if store then
			local ok, pages = pcall(function()
				return store:GetSortedAsync(false, L.Size)
			end)
			if ok and pages then
				rows = {}
				for _, item in (pages :: DataStorePages):GetCurrentPage() do
					local userId = tonumber(item.key)
					if userId then
						table.insert(rows :: { Row }, { Name = nameOf(userId), Value = item.value })
					end
				end
			end
		end
		show(board, rows or localRows(board.Key))
	end
end

local function setupLeaderstats(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local income = Instance.new("StringValue")
	income.Name = Strings.StatIncome
	income.Value = "$0"
	income.Parent = stats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = Strings.StatRebirths
	rebirths.Value = 0
	rebirths.Parent = stats
	stats.Parent = player
	local function update()
		income.Value = "$" .. Format.short((player:GetAttribute("Income") :: number?) or 0)
		rebirths.Value = (player:GetAttribute("Rebirths") :: number?) or 0
	end
	player:GetAttributeChangedSignal("Income"):Connect(update)
	player:GetAttributeChangedSignal("Rebirths"):Connect(update)
	update()
end

function LeaderboardService.start()
	local map = Workspace:WaitForChild("Map")
	local world = map:WaitForChild("World")
	local folder = Instance.new("Model")
	folder.Name = "Leaderboards"
	-- dwie tablice po bokach huba (sklep rękawic stoi na osi +Z)
	boards = {
		{
			Title = Strings.TopIncome,
			Store = getStore(L.StoreIncome),
			Rows = buildBoard(folder, math.rad(210), Strings.TopIncome, Color3.fromRGB(120, 255, 160)),
			Format = function(v: number): string
				return string.format(Strings.PerSecond, "$" .. Format.short(v))
			end,
			Key = "Income",
		},
		{
			Title = Strings.TopRebirths,
			Store = getStore(L.StoreRebirths),
			Rows = buildBoard(folder, math.rad(330), Strings.TopRebirths, Color3.fromRGB(255, 120, 200)),
			Format = function(v: number): string
				return tostring(math.floor(v))
			end,
			Key = "Rebirths",
		},
	}
	folder.Parent = world

	Players.PlayerAdded:Connect(setupLeaderstats)
	for _, p in Players:GetPlayers() do
		setupLeaderstats(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		nameCache[player.UserId] = nil
	end)
	task.spawn(function()
		task.wait(10)
		refresh()
		while true do
			task.wait(L.Refresh)
			refresh()
		end
	end)
end

return LeaderboardService
