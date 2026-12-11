--!strict
-- Podgląd 3D stworka w UI (ViewportFrame z modelem zbudowanym lokalnie).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureBuilder = require(ReplicatedStorage.Shared.Builders.CreatureBuilder)

local CreatureView = {}

export type View = {
	Frame: ViewportFrame,
	Model: Model,
	Center: Vector3,
	Distance: number,
	Camera: Camera,
}

function CreatureView.new(parent: GuiObject, id: string, size: string, mutation: string): View
	local vp = Instance.new("ViewportFrame")
	vp.Name = "View"
	vp.Size = UDim2.fromScale(1, 1)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(200, 190, 220)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.4, -1, -0.6)
	vp.Parent = parent

	-- w podglądzie rozmiar nie zmienia wielkości (kamera i tak dopasowuje się do modelu)
	local model = CreatureBuilder.build(id, "Normal", mutation)
	model:SetAttribute("Size", size)
	model:PivotTo(CFrame.identity)
	model.Parent = vp
	local cf, ext = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 35
	camera.Parent = vp
	vp.CurrentCamera = camera
	local view: View = {
		Frame = vp,
		Model = model,
		Center = cf.Position,
		Distance = math.max(ext.X, ext.Y, ext.Z) * 1.9 + 1,
		Camera = camera,
	}
	CreatureView.setAngle(view, 0)
	return view
end

-- angle = obrót kamery wokół stworka (radiany), 0 = widok z przodu
function CreatureView.setAngle(view: View, angle: number)
	local offset = Vector3.new(math.sin(angle), 0.25, -math.cos(angle)).Unit * view.Distance
	view.Camera.CFrame = CFrame.lookAt(view.Center + offset, view.Center)
end

return CreatureView
