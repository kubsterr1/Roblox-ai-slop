--!strict
-- Punkt startowy klienta (działa u każdego gracza).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

print(`[Client] Cześć {Players.LocalPlayer.Name}! {Config.GAME_NAME} v{Config.VERSION}`)
