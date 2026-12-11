--!strict
-- Kamera: po pojawieniu się postaci ustawia widok za plecami, patrząc na niebo przed bazą.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CameraController = {}

local function faceForward(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root then
		return
	end
	-- serwer przenosi postać do bazy chwilę po spawnie
	task.wait(0.4)
	local cam = Workspace.CurrentCamera :: Camera
	local look = root.CFrame.LookVector
	local from = root.Position - look * 16 + Vector3.new(0, 7, 0)
	local target = root.Position + look * 60 + Vector3.new(0, 22, 0)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(from, target)
	task.wait()
	cam.CameraType = Enum.CameraType.Custom
end

function CameraController.init()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(faceForward)
	if player.Character then
		task.spawn(faceForward, player.Character)
	end
end

return CameraController
