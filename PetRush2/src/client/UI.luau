-- UI.luau
-- Utilidades para construir interfaces por código y paleta de colores.

local UI = {}

UI.Colors = {
	Panel = Color3.fromRGB(34, 28, 62),
	PanelLight = Color3.fromRGB(54, 46, 92),
	Accent = Color3.fromRGB(255, 110, 165),
	Text = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(190, 184, 220),
	Coin = Color3.fromRGB(255, 208, 70),
	Candy = Color3.fromRGB(255, 120, 170),
	Good = Color3.fromRGB(90, 210, 120),
	Bad = Color3.fromRGB(240, 90, 100),
	Warn = Color3.fromRGB(255, 170, 60),
	Disabled = Color3.fromRGB(95, 90, 125),
	Xp = Color3.fromRGB(110, 200, 255),
}

-- Crea una instancia, aplica propiedades y le cuelga hijos. "Parent" se asigna al final.
function UI.Create(className: string, props: { [string]: any }?, children: { Instance }?): any
	local instance = Instance.new(className)
	local parent = nil
	if props then
		for key, value in pairs(props) do
			if key == "Parent" then
				parent = value
			else
				(instance :: any)[key] = value
			end
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = instance
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

function UI.Corner(radius: number?): UICorner
	return UI.Create("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function UI.Stroke(color: Color3, thickness: number?, transparency: number?): UIStroke
	return UI.Create("UIStroke", {
		Color = color,
		Thickness = thickness or 2,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function UI.Padding(pixels: number): UIPadding
	local p = UDim.new(0, pixels)
	return UI.Create("UIPadding", { PaddingTop = p, PaddingBottom = p, PaddingLeft = p, PaddingRight = p })
end

function UI.List(direction: Enum.FillDirection, padding: number): UIListLayout
	return UI.Create("UIListLayout", {
		FillDirection = direction,
		Padding = UDim.new(0, padding),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

local function merge(defaults: { [string]: any }, props: { [string]: any }?)
	if props then
		for key, value in pairs(props) do
			defaults[key] = value
		end
	end
	return defaults
end

function UI.Label(props: { [string]: any }?): TextLabel
	return UI.Create(
		"TextLabel",
		merge({
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextColor3 = UI.Colors.Text,
			TextSize = 18,
			Text = "",
		}, props)
	)
end

function UI.Button(props: { [string]: any }?): TextButton
	return UI.Create(
		"TextButton",
		merge({
			BackgroundColor3 = UI.Colors.Accent,
			TextColor3 = UI.Colors.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			AutoButtonColor = true,
			Text = "",
		}, props),
		{ UI.Corner(10) }
	)
end

-- 1234 -> "1,234" ; 12500 -> "12.5K"
function UI.Format(value: number): string
	local n = math.floor(value)
	if n >= 1e9 then
		return string.format("%.1fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.1fK", n / 1e3)
	end
	local reversed = string.reverse(tostring(n))
	reversed = string.gsub(reversed, "(%d%d%d)", "%1,")
	local result = string.reverse(reversed)
	result = string.gsub(result, "^,", "")
	return result
end

return UI
