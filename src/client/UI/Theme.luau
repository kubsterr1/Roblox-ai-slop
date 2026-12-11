--!strict
-- Wspólny wygląd UI: czcionka, kolory, pomocnicze funkcje do tworzenia elementów.

local Theme = {}

Theme.Font = Enum.Font.FredokaOne
Theme.Colors = {
	Panel = Color3.fromRGB(40, 24, 80),
	PanelLight = Color3.fromRGB(80, 50, 150),
	Stroke = Color3.fromRGB(255, 255, 255),
	Text = Color3.fromRGB(255, 255, 255),
	Green = Color3.fromRGB(90, 255, 140),
	GreenDark = Color3.fromRGB(20, 170, 90),
	Red = Color3.fromRGB(255, 80, 110),
	Yellow = Color3.fromRGB(255, 220, 70),
	Pink = Color3.fromRGB(255, 110, 200),
	Blue = Color3.fromRGB(90, 190, 255),
}

export type Props = { [string]: any }

-- Tworzy instancję z właściwościami i dziećmi: Theme.new("Frame", {Size = ...}, {child1, child2})
function Theme.new(className: string, props: Props?, children: { Instance }?): any
	local inst = Instance.new(className :: any)
	if props then
		for k, v in props do
			if k ~= "Parent" then
				(inst :: any)[k] = v
			end
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function Theme.corner(scale: number?): UICorner
	return Theme.new("UICorner", { CornerRadius = UDim.new(scale or 0.25, 0) })
end

function Theme.stroke(thickness: number?, color: Color3?): UIStroke
	return Theme.new("UIStroke", {
		Thickness = thickness or 3,
		Color = color or Theme.Colors.Stroke,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Theme.textStroke(thickness: number?): UIStroke
	return Theme.new("UIStroke", {
		Thickness = thickness or 2.5,
		Color = Color3.fromRGB(30, 10, 60),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
	})
end

function Theme.gradient(a: Color3, b: Color3, rotation: number?): UIGradient
	return Theme.new("UIGradient", {
		Color = ColorSequence.new(a, b),
		Rotation = rotation or 90,
	})
end

function Theme.label(props: Props): TextLabel
	local p: Props = {
		BackgroundTransparency = 1,
		Font = Theme.Font,
		TextColor3 = Theme.Colors.Text,
		TextScaled = true,
	}
	for k, v in props do
		p[k] = v
	end
	local label = Theme.new("TextLabel", p, { Theme.textStroke() })
	return label
end

return Theme
