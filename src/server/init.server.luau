--!strict
-- Punkt startowy serwera. Ładuje moduły z tego folderu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

print(`[Server] {Config.GAME_NAME} v{Config.VERSION} uruchomiony`)
