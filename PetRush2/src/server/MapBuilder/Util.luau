-- Util.luau
-- Piezas básicas para construir el mapa: partes, bolas, cilindros, segmentos,
-- luces y carteles. Todo el mapa está hecho de estas piezas.
--
-- Regla de colisión: las funciones reciben `collide`. Solo es true para lo que el
-- jugador debe tocar (suelo, paredes, troncos). Lo decorativo no colisiona y
-- tampoco participa en consultas espaciales (CanQuery), que es más barato.

local Util = {}

Util.Mat = {
	Snow = Enum.Material.Snow,
	Ice = Enum.Material.Ice,
	Glacier = Enum.Material.Glacier,
	Neon = Enum.Material.Neon,
	Wood = Enum.Material.Wood,
	Planks = Enum.Material.WoodPlanks,
	Cobble = Enum.Material.Cobblestone,
	Brick = Enum.Material.Brick,
	Metal = Enum.Material.Metal,
	Plastic = Enum.Material.SmoothPlastic,
	Fabric = Enum.Material.Fabric,
	Slate = Enum.Material.Slate,
	Glass = Enum.Material.Glass,
}

function Util.Folder(parent: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function apply(
	part: BasePart,
	name: string,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?,
	transparency: number?
)
	local mat = material or Util.Mat.Plastic
	part.Name = name
	part.CFrame = cframe
	part.Color = color
	part.Material = mat
	part.Anchored = true
	part.CanCollide = collide == true
	part.CanQuery = collide == true -- los sólidos sí deben detectarse (suelo del Humanoid)
	part.CanTouch = false
	part.CastShadow = mat ~= Util.Mat.Neon
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if transparency then
		part.Transparency = transparency
	end
end

function Util.Part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?,
	transparency: number?
): Part
	local part = Instance.new("Part")
	part.Size = size
	apply(part, name, cframe, color, material, collide, transparency)
	part.Parent = parent
	return part
end

function Util.Ball(
	parent: Instance,
	name: string,
	diameter: number,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(diameter, diameter, diameter)
	apply(part, name, cframe, color, material, collide, nil)
	part.Parent = parent
	return part
end

-- Cilindro con el eje en vertical (Y). Para uno tumbado, gira `cframe` antes.
function Util.Cylinder(
	parent: Instance,
	name: string,
	radius: number,
	height: number,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(height, radius * 2, radius * 2) -- el eje del cilindro de Roblox es X
	apply(part, name, cframe * CFrame.Angles(0, 0, math.rad(90)), color, material, collide, nil)
	part.Parent = parent
	return part
end

-- Barra fina entre dos puntos (cables, ramas, patas).
function Util.Segment(
	parent: Instance,
	name: string,
	a: Vector3,
	b: Vector3,
	thickness: number,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part?
	local length = (b - a).Magnitude
	if length < 0.01 then
		return nil
	end
	local part = Instance.new("Part")
	part.Size = Vector3.new(thickness, thickness, length)
	apply(part, name, CFrame.lookAt((a + b) / 2, b), color, material, collide, nil)
	part.Parent = parent
	return part
end

function Util.Light(parent: Instance, color: Color3, range: number, brightness: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
	return light
end

-- Luz sin forma visible en una posición.
function Util.LightAnchor(
	parent: Instance,
	position: Vector3,
	color: Color3,
	range: number,
	brightness: number
): Part
	local anchor = Util.Part(parent, "Luz", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), color, nil, false, 1)
	Util.Light(anchor, color, range, brightness)
	return anchor
end

-- Cartel con texto. La cara delantera es la que mira hacia -Z del cframe.
function Util.Sign(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	text: string,
	textColor: Color3,
	boardColor: Color3,
	material: Enum.Material?
): Part
	local board = Util.Part(parent, name, size, cframe, boardColor, material or Util.Mat.Planks, true)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = textColor
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextStrokeTransparency = 0.6
	label.Parent = gui

	return board
end

-- Cartel flotante con el nombre de una zona, su nivel, coste y multiplicador.
function Util.ZoneBillboard(parent: Instance, position: Vector3, zone): Part
	local anchor = Util.Part(
		parent,
		"Cartel_" .. zone.Id,
		Vector3.new(1, 1, 1),
		CFrame.new(position),
		Color3.new(1, 1, 1),
		nil,
		false,
		1
	)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(340, 90)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 260
	gui.Adornee = anchor
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.25
	if zone.Cost > 0 then
		label.Text = ("%s\nNivel %d · %d monedas · x%s"):format(
			zone.Name,
			zone.RequiredLevel,
			zone.Cost,
			tostring(zone.Multiplier)
		)
	else
		label.Text = ("%s\nZona inicial · x%s"):format(zone.Name, tostring(zone.Multiplier))
	end
	label.Parent = gui

	return anchor
end

return Util
