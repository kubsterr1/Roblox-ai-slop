--!strict
-- Punkt startowy klienta: tworzy główne UI i uruchamia kontrolery.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Toast = require(script.UI.Toast)
local Announcement = require(script.UI.Announcement)
local SkyController = require(script.Controllers.SkyController)
local CameraController = require(script.Controllers.CameraController)
local PullController = require(script.Controllers.PullController)
local BodyController = require(script.Controllers.BodyController)
local InputController = require(script.Controllers.InputController)
local EffectsController = require(script.Controllers.EffectsController)
local CreatureController = require(script.Controllers.CreatureController)
local BaseController = require(script.Controllers.BaseController)
local ProgressController = require(script.Controllers.ProgressController)
local TutorialController = require(script.Controllers.TutorialController)

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "MainGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
-- telefony z wycięciem ekranu: UI nie wchodzi pod wycięcie (na komputerze bez zmian)
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

Toast.init(gui)
Announcement.init(gui)
SkyController.init()
CameraController.init()
PullController.init(gui)
BodyController.init()
InputController.init(gui)
EffectsController.init()
CreatureController.init(gui)
BaseController.init(gui)
ProgressController.init(gui)
TutorialController.init(gui)

print(`[Client] {Config.GAME_NAME} v{Config.VERSION}`)
