--!strict
-- Punkt startowy serwera: buduje świat i uruchamia serwisy (kolejność ma znaczenie).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Atmosphere = require(script.World.Atmosphere)
local MapBuilder = require(script.World.MapBuilder)
local DataService = require(script.Services.DataService)
local BaseService = require(script.Services.BaseService)
local SpawnService = require(script.Services.SpawnService)
local StandService = require(script.Services.StandService)
local ShopService = require(script.Services.ShopService)
local RevealService = require(script.Services.RevealService)
local PullService = require(script.Services.PullService)
local EventService = require(script.Services.EventService)
local ProgressService = require(script.Services.ProgressService)
local LeaderboardService = require(script.Services.LeaderboardService)
local MonetizationService = require(script.Services.MonetizationService)
local TutorialService = require(script.Services.TutorialService)

Remotes.init()
Atmosphere.apply()
MapBuilder.build()

DataService.start()
BaseService.start()
SpawnService.start()
StandService.start()
ShopService.start()
RevealService.start()
PullService.start()
EventService.start()
ProgressService.start()
LeaderboardService.start()
MonetizationService.start()
TutorialService.start()

print(`[Server] {Config.GAME_NAME} v{Config.VERSION} uruchomiony`)
