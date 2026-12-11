--!strict
-- Dźwięki i muzyka. Słucha zdarzeń gry (trafienia, pęknięcia, odkrycia, kasa),
-- więc inne moduły nie muszą nic wiedzieć o dźwiękach. Ustawienia: dźwięk / muzyka on-off.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PullController = require(script.Parent.PullController)

local SoundController = {}

local S = Config.Sounds
local player = Players.LocalPlayer
local soundOn = true
local musicOn = true
local folder: Folder
local music: Sound? = nil
local combo = 0
local lastCash = 0
local lastCashSound = 0

local function make(id: string): Sound?
	if id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = S.Volume
	s.Parent = folder
	return s
end

-- Zagraj dźwięk (z lekką zmianą wysokości, żeby nie nudził).
function SoundController.play(name: string, pitch: number?, volume: number?)
	if not soundOn then
		return
	end
	local id = S.Ids[name]
	if not id or id == "" then
		return
	end
	local s = make(id)
	if not s then
		return
	end
	s.PlaybackSpeed = (pitch or 1) * (0.96 + math.random() * 0.08)
	s.Volume = S.Volume * (volume or 1)
	s.Ended:Once(function()
		s:Destroy()
	end)
	s:Play()
	task.delay(5, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

-- Dźwięk w miejscu w świecie (cichnie z odległością).
function SoundController.playAt(name: string, pos: Vector3, pitch: number?)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local d = (cam.CFrame.Position - pos).Magnitude
	if d > S.OrbBreakHearDistance then
		return
	end
	SoundController.play(name, pitch, 1 - d / S.OrbBreakHearDistance * 0.8)
end

function SoundController.setEnabled(sound: boolean, musicEnabled: boolean)
	soundOn = sound
	musicOn = musicEnabled
	if music then
		if musicOn and not music.IsPlaying then
			music:Play()
		elseif not musicOn and music.IsPlaying then
			music:Pause()
		end
	end
end

local function watchOrb(orb: Model)
	if orb:GetAttribute("OwnerId") ~= player.UserId then
		return
	end
	orb:GetAttributeChangedSignal("Cracks"):Connect(function()
		local cracks = (orb:GetAttribute("Cracks") :: number?) or 0
		SoundController.play("Crack", 0.9 + cracks * 0.08)
	end)
end

function SoundController.init()
	folder = Instance.new("Folder")
	folder.Name = "GameSounds"
	folder.Parent = SoundService

	music = make(S.Ids.Music)
	if music then
		music.Looped = true
		music.Volume = S.MusicVolume
		music:Play()
	end

	PullController.onTap(function(result)
		if result == "Perfect" then
			combo += 1
			SoundController.play("Perfect", 1.2 + math.min(combo, 8) * 0.06)
		elseif result == "Hit" then
			combo += 1
			SoundController.play("Hit", 1 + math.min(combo, 8) * 0.04, 0.8)
		else
			combo = 0
			SoundController.play("Miss", 0.7, 0.8)
		end
	end)
	PullController.onEnded(function(reason)
		combo = 0
		if reason == "Success" then
			SoundController.play("Pulled", 0.9)
		end
	end)

	Workspace.DescendantAdded:Connect(function(inst: Instance)
		if inst:IsA("Model") and inst.Name == "Orb" then
			task.defer(watchOrb, inst)
		end
	end)
	Remotes.event("OrbCracked").OnClientEvent:Connect(function(pos: Vector3, _rarity: string, _userId: number)
		if typeof(pos) == "Vector3" then
			SoundController.playAt("OrbBreak", pos)
		end
	end)
	Remotes.event("Reveal").OnClientEvent:Connect(function()
		-- krótka "fanfara": trzy coraz wyższe dźwięki
		for i = 0, 2 do
			task.delay(0.45 + i * 0.12, SoundController.play, "Reveal", 1 + i * 0.25)
		end
	end)

	-- kasa: dźwięk przy większym wpływie (zbieranie, sprzedaż), nie przy każdym ticku
	lastCash = (player:GetAttribute("Cash") :: number?) or 0
	player:GetAttributeChangedSignal("Cash"):Connect(function()
		local cash = (player:GetAttribute("Cash") :: number?) or 0
		local income = (player:GetAttribute("Income") :: number?) or 0
		local gained = cash - lastCash
		lastCash = cash
		if gained > math.max(1, income * 1.5) and os.clock() - lastCashSound > 0.2 then
			lastCashSound = os.clock()
			SoundController.play("Cash", 1.5, 0.7)
		end
	end)
end

return SoundController
