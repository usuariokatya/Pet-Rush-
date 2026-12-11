-- UI.luau
-- Utilidades para construir interfaces por código y paleta de colores.

local UI = {}

-- Paleta navideña (coherente con shared/Theme.luau y con el mapa).
UI.Colors = {
	Panel = Color3.fromRGB(22, 30, 70), -- azul noche
	PanelLight = Color3.fromRGB(40, 54, 108),
	Accent = Color3.fromRGB(200, 34, 46), -- rojo Navidad
	Text = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(190, 205, 235),
	Coin = Color3.fromRGB(255, 200, 72), -- dorado
	Candy = Color3.fromRGB(255, 150, 184), -- rosa
	Good = Color3.fromRGB(38, 140, 96), -- pino
	Bad = Color3.fromRGB(214, 62, 74),
	Warn = Color3.fromRGB(255, 140, 40), -- zanahoria
	Disabled = Color3.fromRGB(78, 88, 125),
	Xp = Color3.fromRGB(120, 200, 255), -- hielo
	Snow = Color3.fromRGB(244, 248, 255),
	Gold = Color3.fromRGB(255, 200, 72),
}

-- Botones y paneles: tamaño mínimo cómodo para dedos (móvil) y para niños.
UI.MinTouch = 44

-- Franja de degradado suave para dar volumen a un panel.
function UI.Gradient(top: Color3, bottom: Color3): UIGradient
	return UI.Create("UIGradient", {
		Color = ColorSequence.new(top, bottom),
		Rotation = 90,
	})
end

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
