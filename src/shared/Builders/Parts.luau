--!strict
-- Małe pomocniki do składania modeli z części.

local Parts = {}

export type PartProps = {
	Name: string?,
	Size: Vector3,
	CFrame: CFrame?,
	Color: Color3?,
	Material: Enum.Material?,
	Transparency: number?,
	Reflectance: number?,
	Shape: Enum.PartType?,
	Parent: Instance?,
	CanQuery: boolean?,
	CanCollide: boolean?,
	Anchored: boolean?,
}

-- Zwykła część bez kolizji (dekoracja).
function Parts.make(props: PartProps): Part
	local p = Instance.new("Part")
	p.Name = props.Name or "Part"
	p.Shape = props.Shape or Enum.PartType.Block
	p.Size = props.Size
	p.CFrame = props.CFrame or CFrame.identity
	p.Color = props.Color or Color3.new(1, 1, 1)
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Transparency = props.Transparency or 0
	p.Reflectance = props.Reflectance or 0
	p.Anchored = if props.Anchored == nil then true else props.Anchored
	p.CanCollide = props.CanCollide or false
	p.CanTouch = false
	p.CanQuery = props.CanQuery or false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.Parent then
		p.Parent = props.Parent
	end
	return p
end

-- Kula.
function Parts.ball(props: PartProps): Part
	local d = math.max(props.Size.X, props.Size.Y, props.Size.Z)
	props.Size = Vector3.new(d, d, d)
	props.Shape = Enum.PartType.Ball
	return Parts.make(props)
end

-- Elipsoida (kula rozciągnięta w osiach) przez SpecialMesh.
function Parts.ellipsoid(props: PartProps): Part
	props.Shape = Enum.PartType.Block
	local p = Parts.make(props)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Walec z osią wzdłuż Y (Roblox domyślnie ma oś walca wzdłuż X).
-- size = (średnica, wysokość, średnica)
function Parts.cylinderY(props: PartProps): Part
	local s = props.Size
	props.Size = Vector3.new(s.Y, s.X, s.Z)
	props.Shape = Enum.PartType.Cylinder
	props.CFrame = (props.CFrame or CFrame.identity) * CFrame.Angles(0, 0, math.rad(90))
	return Parts.make(props)
end

-- Spawa wszystkie części modelu do jednej części głównej (dla modeli nieanchorowanych).
function Parts.weldAll(model: Model, root: BasePart)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = d
			w.Parent = d
		end
	end
end

function Parts.light(parent: Instance, color: Color3, range: number, brightness: number): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	return l
end

return Parts
