-- ARCHIVO: versión monolítica del mapa de OpenCode (commit d14a65b). Ya no se usa; el mapa definitivo es PetRush2/src/server/MapBuilder/ (módulos por zona).
-- MapBuilder.luau
-- Construye el mapa y la iluminación por código (no depende de nada hecho a mano en Studio).
-- Diseño navideño: solo aspecto visual, sin tocar la lógica del juego.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))

local MapBuilder = {}

local PALETTE = {
	Red = Color3.fromRGB(200, 45, 45),
	DeepRed = Color3.fromRGB(150, 25, 35),
	Green = Color3.fromRGB(45, 130, 60),
	DarkGreen = Color3.fromRGB(25, 85, 40),
	Gold = Color3.fromRGB(255, 210, 80),
	WarmGold = Color3.fromRGB(255, 190, 90),
	White = Color3.fromRGB(245, 245, 250),
	Snow = Color3.fromRGB(250, 252, 255),
	Wood = Color3.fromRGB(120, 78, 48),
	DarkWood = Color3.fromRGB(90, 58, 36),
	Ice = Color3.fromRGB(185, 225, 255),
	IceDeep = Color3.fromRGB(140, 200, 245),
	Stone = Color3.fromRGB(170, 170, 175),
	WarmLight = Color3.fromRGB(255, 225, 170),
}

local function setCommon(part: BasePart)
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CastShadow = false
end

local function newPart(props)
	local part = Instance.new("Part")
	part.Name = props.Name or "Part"
	part.Size = props.Size or Vector3.new(1, 1, 1)
	part.CFrame = props.CFrame or CFrame.new(0, 0, 0)
	part.Color = props.Color or Color3.new(1, 1, 1)
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Transparency = props.Transparency or 0
	part.Reflectance = props.Reflectance or 0
	setCommon(part)
	part.CanCollide = props.CanCollide == true
	part.CanTouch = false
	part.CanQuery = props.CanQuery == true
	if props.Shape then
		part.Shape = props.Shape
	end
	part.Parent = props.Parent
	return part
end

local function newWedge(props)
	local wedge = Instance.new("WedgePart")
	wedge.Name = props.Name or "Wedge"
	wedge.Size = props.Size or Vector3.new(1, 1, 1)
	wedge.CFrame = props.CFrame or CFrame.new(0, 0, 0)
	wedge.Color = props.Color or Color3.new(1, 1, 1)
	wedge.Material = props.Material or Enum.Material.SmoothPlastic
	wedge.Transparency = props.Transparency or 0
	setCommon(wedge)
	wedge.CanCollide = false
	wedge.CanTouch = false
	wedge.CanQuery = false
	wedge.Parent = props.Parent
	return wedge
end

local function addPointLight(parent: Instance, color: Color3, brightness: number, range: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = false
	light.Parent = parent
	return light
end

local function makePine(position: Vector3, scale: number, parent: Instance)
	-- Tronco
	newPart({
		Name = "PineTrunk",
		Size = Vector3.new(1.2 * scale, 2.2 * scale, 1.2 * scale),
		CFrame = CFrame.new(position + Vector3.new(0, 1.1 * scale, 0)),
		Color = PALETTE.Wood,
		Material = Enum.Material.Wood,
		Parent = parent,
		CanCollide = true,
	})
	-- Capas de follaje (3 conos simulados con bolas aplastadas + una punta)
	local layers = {
		{ y = 2.6 * scale, size = 4.2 * scale },
		{ y = 4.0 * scale, size = 3.4 * scale },
		{ y = 5.2 * scale, size = 2.5 * scale },
	}
	for i, layer in ipairs(layers) do
		local green = if i % 2 == 0 then PALETTE.Green else PALETTE.DarkGreen
		local ball = newPart({
			Name = "PineLayer",
			Size = Vector3.new(layer.size, layer.size * 0.75, layer.size),
			CFrame = CFrame.new(position + Vector3.new(0, layer.y, 0)),
			Color = green,
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
			Shape = Enum.PartType.Ball,
		})
		ball.CanCollide = false
	end
	-- Nieve en la punta
	newPart({
		Name = "PineSnowCap",
		Size = Vector3.new(1.4 * scale, 0.7 * scale, 1.4 * scale),
		CFrame = CFrame.new(position + Vector3.new(0, 6.2 * scale, 0)),
		Color = PALETTE.Snow,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
		Shape = Enum.PartType.Ball,
	})
end

local function makeSnowman(position: Vector3, facing: number, parent: Instance)
	local baseCF = CFrame.new(position) * CFrame.Angles(0, facing, 0)
	local sizes = { 2.4, 1.8, 1.2 }
	local y = sizes[1] / 2
	for i, s in ipairs(sizes) do
		newPart({
			Name = "SnowmanBody",
			Size = Vector3.new(s, s, s),
			CFrame = baseCF * CFrame.new(0, y, 0),
			Color = PALETTE.Snow,
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
			Shape = Enum.PartType.Ball,
		})
		if i < #sizes then
			y = y + s / 2 + sizes[i + 1] / 2 - 0.2
		end
	end
	-- Ojos
	for _, x in ipairs({ -0.18, 0.18 }) do
		newPart({
			Name = "SnowmanEye",
			Size = Vector3.new(0.14, 0.14, 0.14),
			CFrame = baseCF * CFrame.new(x, y + 0.15, -0.55),
			Color = Color3.fromRGB(30, 30, 30),
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
			Shape = Enum.PartType.Ball,
		})
	end
	-- Nariz zanahoria
	newPart({
		Name = "SnowmanNose",
		Size = Vector3.new(0.18, 0.18, 0.5),
		CFrame = baseCF * CFrame.new(0, y, -0.8),
		Color = Color3.fromRGB(255, 140, 40),
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	-- Bufanda
	newPart({
		Name = "SnowmanScarf",
		Size = Vector3.new(1.4, 0.25, 1.4),
		CFrame = baseCF * CFrame.new(0, y - 0.55, 0),
		Color = PALETTE.Red,
		Material = Enum.Material.Fabric,
		Parent = parent,
	})
	-- Sombrero
	newPart({
		Name = "SnowmanHatBrim",
		Size = Vector3.new(1.4, 0.12, 1.4),
		CFrame = baseCF * CFrame.new(0, y + 0.6, 0),
		Color = Color3.fromRGB(35, 35, 35),
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	newPart({
		Name = "SnowmanHatTop",
		Size = Vector3.new(0.9, 0.7, 0.9),
		CFrame = baseCF * CFrame.new(0, y + 1.0, 0),
		Color = Color3.fromRGB(35, 35, 35),
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

local function makeGift(position: Vector3, size: Vector3, boxColor: Color3, ribbonColor: Color3, parent: Instance)
	local base = newPart({
		Name = "GiftBox",
		Size = size,
		CFrame = CFrame.new(position + Vector3.new(0, size.Y / 2, 0)),
		Color = boxColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
		CanCollide = true,
	})
	local ribbonW = math.max(0.25, size.X * 0.18)
	-- Cinta horizontal (dos bandas cruzadas)
	newPart({
		Name = "GiftRibbon",
		Size = Vector3.new(size.X + 0.05, size.Y + 0.05, ribbonW),
		CFrame = base.CFrame,
		Color = ribbonColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	newPart({
		Name = "GiftRibbon",
		Size = Vector3.new(ribbonW, size.Y + 0.05, size.Z + 0.05),
		CFrame = base.CFrame,
		Color = ribbonColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	-- Lazo arriba
	newPart({
		Name = "GiftBow",
		Size = Vector3.new(size.X * 0.45, 0.25, size.Z * 0.35),
		CFrame = CFrame.new(position + Vector3.new(0, size.Y + 0.15, 0)),
		Color = ribbonColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
		Shape = Enum.PartType.Ball,
	})
	return base
end

local function makeBench(position: Vector3, facing: number, parent: Instance)
	local cf = CFrame.new(position) * CFrame.Angles(0, facing, 0)
	-- Asiento
	newPart({
		Name = "BenchSeat",
		Size = Vector3.new(4, 0.35, 1.4),
		CFrame = cf * CFrame.new(0, 1.1, 0),
		Color = PALETTE.DarkWood,
		Material = Enum.Material.Wood,
		Parent = parent,
		CanCollide = true,
	})
	-- Respaldo
	newPart({
		Name = "BenchBack",
		Size = Vector3.new(4, 1.4, 0.25),
		CFrame = cf * CFrame.new(0, 1.9, 0.55),
		Color = PALETTE.DarkWood,
		Material = Enum.Material.Wood,
		Parent = parent,
	})
	-- Patas
	for _, x in ipairs({ -1.5, 1.5 }) do
		for _, z in ipairs({ -0.45, 0.45 }) do
			newPart({
				Name = "BenchLeg",
				Size = Vector3.new(0.25, 1.1, 0.25),
				CFrame = cf * CFrame.new(x, 0.55, z),
				Color = PALETTE.Wood,
				Material = Enum.Material.Wood,
				Parent = parent,
			})
		end
	end
	-- Nieve encima del respaldo
	newPart({
		Name = "BenchSnow",
		Size = Vector3.new(3.8, 0.15, 0.4),
		CFrame = cf * CFrame.new(0, 2.65, 0.55),
		Color = PALETTE.Snow,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

local function makeCandyLamp(position: Vector3, parent: Instance)
	-- Poste bastón de caramelo
	local poleHeight = 9
	local stripes = 9
	local stripeH = poleHeight / stripes
	for i = 0, stripes - 1 do
		local color = if i % 2 == 0 then PALETTE.Red else PALETTE.White
		newPart({
			Name = "LampStripe",
			Size = Vector3.new(0.7, stripeH, 0.7),
			CFrame = CFrame.new(position + Vector3.new(0, stripeH / 2 + i * stripeH, 0)),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
		})
	end
	-- Base
	newPart({
		Name = "LampBase",
		Size = Vector3.new(1.6, 0.5, 1.6),
		CFrame = CFrame.new(position + Vector3.new(0, 0.25, 0)),
		Color = PALETTE.Stone,
		Material = Enum.Material.Slate,
		Parent = parent,
	})
	-- Brazo curvo (simplificado)
	newPart({
		Name = "LampArm",
		Size = Vector3.new(1.6, 0.45, 0.45),
		CFrame = CFrame.new(position + Vector3.new(0.6, poleHeight - 0.2, 0)),
		Color = PALETTE.DarkWood,
		Material = Enum.Material.Metal,
		Parent = parent,
	})
	-- Farol
	local lamp = newPart({
		Name = "LampGlow",
		Size = Vector3.new(1.1, 1.4, 1.1),
		CFrame = CFrame.new(position + Vector3.new(1.2, poleHeight - 1.2, 0)),
		Color = PALETTE.WarmGold,
		Material = Enum.Material.Neon,
		Parent = parent,
		Transparency = 0.1,
	})
	addPointLight(lamp, PALETTE.WarmLight, 0.8, 18)
	-- Tejadito del farol
	newPart({
		Name = "LampCap",
		Size = Vector3.new(1.5, 0.3, 1.5),
		CFrame = CFrame.new(position + Vector3.new(1.2, poleHeight - 0.35, 0)),
		Color = PALETTE.DeepRed,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

local function makeGableHouse(opts)
	-- opts: name, position(Vector3), size(Vector3) (width,wallHeight,depth), wallColor, roofColor, trimColor, doorColor, parent
	local p = opts.position
	local w = opts.size.X
	local h = opts.size.Y
	local d = opts.size.Z
	local parent = opts.parent
	local baseY = p.Y
	local cx, cz = p.X, p.Z

	-- Suelo interior / base
	newPart({
		Name = opts.name .. "_Base",
		Size = Vector3.new(w + 0.4, 0.4, d + 0.4),
		CFrame = CFrame.new(cx, baseY + 0.2, cz),
		Color = PALETTE.DarkWood,
		Material = Enum.Material.Wood,
		Parent = parent,
		CanCollide = true,
	})

	-- Paredes (4 paredes huecas simples: 4 partes)
	local wallT = 0.5
	local wallMat = Enum.Material.SmoothPlastic
	-- Frente y atrás
	for _, zOff in ipairs({ -d / 2 + wallT / 2, d / 2 - wallT / 2 }) do
		newPart({
			Name = opts.name .. "_Wall",
			Size = Vector3.new(w, h, wallT),
			CFrame = CFrame.new(cx, baseY + 0.4 + h / 2, cz + zOff),
			Color = opts.wallColor,
			Material = wallMat,
			Parent = parent,
			CanCollide = true,
		})
	end
	-- Lados
	for _, xOff in ipairs({ -w / 2 + wallT / 2, w / 2 - wallT / 2 }) do
		newPart({
			Name = opts.name .. "_Wall",
			Size = Vector3.new(wallT, h, d - wallT * 2),
			CFrame = CFrame.new(cx + xOff, baseY + 0.4 + h / 2, cz),
			Color = opts.wallColor,
			Material = wallMat,
			Parent = parent,
			CanCollide = true,
		})
	end

	-- Tejado a dos aguas (dos wedges + relleno superior)
	local roofH = math.max(2.5, w * 0.28)
	local roofOver = 0.8
	local roofY = baseY + 0.4 + h
	-- Wedge izquierdo (sube hacia el centro)
	newWedge({
		Name = opts.name .. "_RoofL",
		Size = Vector3.new(d + roofOver * 2, roofH, w / 2 + roofOver),
		CFrame = CFrame.new(cx - w / 4, roofY + roofH / 2, cz) * CFrame.Angles(0, math.rad(90), 0),
		Color = opts.roofColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	-- Wedge derecho
	newWedge({
		Name = opts.name .. "_RoofR",
		Size = Vector3.new(d + roofOver * 2, roofH, w / 2 + roofOver),
		CFrame = CFrame.new(cx + w / 4, roofY + roofH / 2, cz) * CFrame.Angles(0, math.rad(-90), 0),
		Color = opts.roofColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	-- Cumbrera
	newPart({
		Name = opts.name .. "_RoofRidge",
		Size = Vector3.new(0.6, 0.4, d + roofOver * 2 + 0.2),
		CFrame = CFrame.new(cx, roofY + roofH + 0.1, cz),
		Color = opts.trimColor or PALETTE.Snow,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	-- Nieve en bordes del tejado
	for _, zOff in ipairs({ -d / 2 - roofOver + 0.3, d / 2 + roofOver - 0.3 }) do
		newPart({
			Name = opts.name .. "_RoofSnow",
			Size = Vector3.new(w + roofOver * 2, 0.35, 0.6),
			CFrame = CFrame.new(cx, roofY + 0.2, cz + zOff),
			Color = PALETTE.Snow,
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
		})
	end

	-- Puerta
	local doorW, doorH = 2.2, 3.2
	newPart({
		Name = opts.name .. "_Door",
		Size = Vector3.new(doorW, doorH, 0.35),
		CFrame = CFrame.new(cx, baseY + 0.4 + doorH / 2, cz - d / 2 + 0.2),
		Color = opts.doorColor or PALETTE.DarkWood,
		Material = Enum.Material.Wood,
		Parent = parent,
	})
	-- Pomo
	newPart({
		Name = opts.name .. "_Knob",
		Size = Vector3.new(0.25, 0.25, 0.25),
		CFrame = CFrame.new(cx + 0.7, baseY + 0.4 + doorH / 2, cz - d / 2 - 0.05),
		Color = PALETTE.Gold,
		Material = Enum.Material.Metal,
		Parent = parent,
		Shape = Enum.PartType.Ball,
	})

	-- Ventanas (frontales) con luz cálida
	for _, xOff in ipairs({ -w * 0.25, w * 0.25 }) do
		local win = newPart({
			Name = opts.name .. "_Window",
			Size = Vector3.new(1.6, 1.6, 0.2),
			CFrame = CFrame.new(cx + xOff, baseY + 0.4 + h * 0.55, cz - d / 2 + 0.15),
			Color = PALETTE.WarmGold,
			Material = Enum.Material.Neon,
			Parent = parent,
			Transparency = 0.15,
		})
		addPointLight(win, PALETTE.WarmLight, 0.4, 10)
		-- Marco
		newPart({
			Name = opts.name .. "_WindowFrame",
			Size = Vector3.new(1.9, 0.15, 0.25),
			CFrame = CFrame.new(cx + xOff, baseY + 0.4 + h * 0.55, cz - d / 2 + 0.1),
			Color = opts.trimColor or PALETTE.White,
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
		})
		newPart({
			Name = opts.name .. "_WindowFrame",
			Size = Vector3.new(0.15, 1.9, 0.25),
			CFrame = CFrame.new(cx + xOff, baseY + 0.4 + h * 0.55, cz - d / 2 + 0.1),
			Color = opts.trimColor or PALETTE.White,
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
		})
	end

	-- Nieve en base del tejado (cornisa)
	newPart({
		Name = opts.name .. "_SnowTrim",
		Size = Vector3.new(w + 0.8, 0.35, d + 0.8),
		CFrame = CFrame.new(cx, roofY + 0.15, cz),
		Color = PALETTE.Snow,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})

	-- Chimenea (opcional)
	if opts.chimney then
		local chX = cx + w * 0.25
		local chZ = cz + d * 0.1
		newPart({
			Name = opts.name .. "_Chimney",
			Size = Vector3.new(1.4, 3.2, 1.4),
			CFrame = CFrame.new(chX, roofY + 2.2, chZ),
			Color = Color3.fromRGB(170, 85, 70),
			Material = Enum.Material.Brick,
			Parent = parent,
		})
		newPart({
			Name = opts.name .. "_ChimneyCap",
			Size = Vector3.new(1.8, 0.3, 1.8),
			CFrame = CFrame.new(chX, roofY + 3.9, chZ),
			Color = PALETTE.Stone,
			Material = Enum.Material.Slate,
			Parent = parent,
		})
		newPart({
			Name = opts.name .. "_ChimneySnow",
			Size = Vector3.new(1.9, 0.25, 1.9),
			CFrame = CFrame.new(chX, roofY + 4.1, chZ),
			Color = PALETTE.Snow,
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
		})
	end

	return { Position = p, Size = opts.size }
end

local function buildZoneLabel(zone, parent: Instance)
	local anchor = newPart({
		Name = "Label_" .. zone.Id,
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(zone.Center + Vector3.new(0, 22, 0)),
		Color = Color3.new(1, 1, 1),
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
		Transparency = 1,
	})
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(300, 80)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 250
	gui.Adornee = anchor
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = PALETTE.WarmGold
	label.TextStrokeTransparency = 0.2
	label.TextStrokeColor3 = Color3.fromRGB(60, 20, 20)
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
end

local function buildCentralTree(parent: Instance)
	-- Ligeramente desplazado para no tapar el spawn (0,0,0)
	local base = Vector3.new(0, 0, -10)
	-- Tronco
	newPart({
		Name = "CentralTrunk",
		Size = Vector3.new(4, 8, 4),
		CFrame = CFrame.new(base + Vector3.new(0, 4, 0)),
		Color = PALETTE.DarkWood,
		Material = Enum.Material.Wood,
		Parent = parent,
		CanCollide = true,
	})

	-- Capas de árbol grande
	local layers = {
		{ y = 9, sx = 18, sy = 5 },
		{ y = 13, sx = 14, sy = 4.5 },
		{ y = 16.5, sx = 10, sy = 4 },
		{ y = 19.5, sx = 6.5, sy = 3.5 },
	}
	for i, layer in ipairs(layers) do
		local green = if i % 2 == 0 then PALETTE.Green else PALETTE.DarkGreen
		local cone = newPart({
			Name = "CentralTreeLayer",
			Size = Vector3.new(layer.sx, layer.sy, layer.sx),
			CFrame = CFrame.new(base + Vector3.new(0, layer.y, 0)),
			Color = green,
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
			Shape = Enum.PartType.Ball,
		})
		cone.CanCollide = false
	end

	-- Estrella
	local star = newPart({
		Name = "TreeStar",
		Size = Vector3.new(2.2, 2.2, 0.6),
		CFrame = CFrame.new(base + Vector3.new(0, 22.5, 0)),
		Color = PALETTE.Gold,
		Material = Enum.Material.Neon,
		Parent = parent,
	})
	addPointLight(star, PALETTE.WarmGold, 1.2, 30)

	-- Guirnalda/luces alrededor (pocas partes, con PointLights solo en algunas)
	local bulbColors = {
		PALETTE.Red,
		PALETTE.Gold,
		Color3.fromRGB(120, 220, 255),
		PALETTE.Green,
		PALETTE.White,
	}
	local bulbIndex = 0
	for ring = 1, 4 do
		local y = 8 + ring * 2.8
		local radius = 8.8 - ring * 1.6
		local count = 10 - ring
		for i = 1, count do
			local angle = (i / count) * math.pi * 2 + ring * 0.3
			local pos = base + Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius)
			bulbIndex += 1
			local color = bulbColors[((bulbIndex - 1) % #bulbColors) + 1]
			local bulb = newPart({
				Name = "TreeBulb",
				Size = Vector3.new(0.55, 0.55, 0.55),
				CFrame = CFrame.new(pos),
				Color = color,
				Material = Enum.Material.Neon,
				Parent = parent,
				Shape = Enum.PartType.Ball,
			})
			-- Solo algunas bombillas llevan luz real para rendimiento
			if bulbIndex % 4 == 0 then
				addPointLight(bulb, color, 0.4, 8)
			end
		end
	end

	-- Regalos alrededor del árbol
	local gifts = {
		{ off = Vector3.new(3.5, 0, 2.5), size = Vector3.new(2.2, 1.6, 2.2), box = PALETTE.Red, ribbon = PALETTE.Gold },
		{ off = Vector3.new(-3.2, 0, 3.0), size = Vector3.new(1.8, 1.4, 1.8), box = PALETTE.Green, ribbon = PALETTE.Red },
		{ off = Vector3.new(2.8, 0, -3.2), size = Vector3.new(2.0, 2.0, 1.6), box = Color3.fromRGB(70, 130, 220), ribbon = PALETTE.White },
		{ off = Vector3.new(-3.8, 0, -2.2), size = Vector3.new(1.5, 1.2, 1.5), box = PALETTE.Gold, ribbon = PALETTE.Red },
		{ off = Vector3.new(0.5, 0, 4.2), size = Vector3.new(1.6, 1.1, 2.0), box = PALETTE.White, ribbon = PALETTE.Green },
	}
	for _, g in ipairs(gifts) do
		makeGift(base + g.off, g.size, g.box, g.ribbon, parent)
	end
end

local function buildPlaza(parent: Instance)
	-- Plaza central circular de piedra clara
	newPart({
		Name = "Plaza",
		Size = Vector3.new(0.8, 44, 44),
		CFrame = CFrame.new(0, 0.08, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(210, 205, 195),
		Material = Enum.Material.Slate,
		Parent = parent,
		Shape = Enum.PartType.Cylinder,
	})
	-- Anillo decorativo rojo
	newPart({
		Name = "PlazaRing",
		Size = Vector3.new(0.15, 46, 46),
		CFrame = CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = PALETTE.Red,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
		Shape = Enum.PartType.Cylinder,
	})

	buildCentralTree(parent)

	-- Bancos alrededor de la plaza
	local benchRadius = 16
	for i = 1, 4 do
		local angle = (i / 4) * math.pi * 2 + math.rad(45)
		local pos = Vector3.new(math.cos(angle) * benchRadius, 0, math.sin(angle) * benchRadius)
		makeBench(pos, -angle + math.rad(90), parent)
	end

	-- Farolas en el borde de la plaza
	local lampRadius = 20
	for i = 1, 6 do
		local angle = (i / 6) * math.pi * 2
		local pos = Vector3.new(math.cos(angle) * lampRadius, 0, math.sin(angle) * lampRadius)
		makeCandyLamp(pos, parent)
	end
end

local function buildPath(parent: Instance)
	-- Camino principal desde plaza hacia Bosque Dulce (derecha, +X)
	newPart({
		Name = "PathMain",
		Size = Vector3.new(140, 0.25, 10),
		CFrame = CFrame.new(95, 0.12, 0),
		Color = Color3.fromRGB(200, 195, 185),
		Material = Enum.Material.Cobblestone,
		Parent = parent,
	})
	-- Camino hacia Cueva Arcoíris (izquierda, -X)
	newPart({
		Name = "PathMain",
		Size = Vector3.new(140, 0.25, 10),
		CFrame = CFrame.new(-95, 0.12, 0),
		Color = Color3.fromRGB(200, 195, 185),
		Material = Enum.Material.Cobblestone,
		Parent = parent,
	})

	-- Guirnaldas de luz sobre el camino (postes pequeños con cuerda de bombillas)
	local garlandColors = { PALETTE.Red, PALETTE.Gold, PALETTE.Green, PALETTE.White }
	local bulbIdx = 0
	for _, side in ipairs({ 1, -1 }) do
		-- postes a lo largo del camino
		for x = 30, 150, 30 do
			local px = x * side
			-- poste
			newPart({
				Name = "GarlandPost",
				Size = Vector3.new(0.4, 5.5, 0.4),
				CFrame = CFrame.new(px, 2.75, -6),
				Color = PALETTE.DarkWood,
				Material = Enum.Material.Wood,
				Parent = parent,
			})
			newPart({
				Name = "GarlandPost",
				Size = Vector3.new(0.4, 5.5, 0.4),
				CFrame = CFrame.new(px, 2.75, 6),
				Color = PALETTE.DarkWood,
				Material = Enum.Material.Wood,
				Parent = parent,
			})
			-- cuerda
			newPart({
				Name = "GarlandRope",
				Size = Vector3.new(0.15, 0.15, 12),
				CFrame = CFrame.new(px, 5.3, 0),
				Color = Color3.fromRGB(60, 60, 50),
				Material = Enum.Material.Fabric,
				Parent = parent,
			})
			-- bombillas en la cuerda (pocas, cada 2 studs)
			for z = -4, 4, 2 do
				bulbIdx += 1
				local color = garlandColors[((bulbIdx - 1) % #garlandColors) + 1]
				local bulb = newPart({
					Name = "GarlandBulb",
					Size = Vector3.new(0.35, 0.45, 0.35),
					CFrame = CFrame.new(px, 5.0, z),
					Color = color,
					Material = Enum.Material.Neon,
					Parent = parent,
					Shape = Enum.PartType.Ball,
				})
				if bulbIdx % 6 == 0 then
					addPointLight(bulb, color, 0.25, 6)
				end
			end
		end
	end
end

local function buildHouses(parent: Instance)
	-- Casitas cerca de la plaza (zona inicial) y una casita-taller
	local houses = {
		{
			name = "HouseA",
			position = Vector3.new(-28, 0, -28),
			size = Vector3.new(10, 6, 9),
			wallColor = Color3.fromRGB(245, 235, 220),
			roofColor = PALETTE.Red,
			trimColor = PALETTE.White,
			doorColor = PALETTE.DarkWood,
			chimney = true,
		},
		{
			name = "HouseB",
			position = Vector3.new(30, 0, -30),
			size = Vector3.new(9, 5.5, 8),
			wallColor = Color3.fromRGB(255, 225, 210),
			roofColor = PALETTE.DarkGreen,
			trimColor = PALETTE.White,
			doorColor = Color3.fromRGB(150, 50, 40),
			chimney = true,
		},
		{
			name = "HouseC",
			position = Vector3.new(-34, 0, 28),
			size = Vector3.new(8, 5, 8),
			wallColor = Color3.fromRGB(235, 245, 235),
			roofColor = PALETTE.DeepRed,
			trimColor = PALETTE.Gold,
			doorColor = PALETTE.DarkWood,
			chimney = false,
		},
	}
	for _, h in ipairs(houses) do
		makeGableHouse({
			name = h.name,
			position = h.position,
			size = h.size,
			wallColor = h.wallColor,
			roofColor = h.roofColor,
			trimColor = h.trimColor,
			doorColor = h.doorColor,
			chimney = h.chimney,
			parent = parent,
		})
	end

	-- Taller de Santa (más grande, con regalos fuera)
	makeGableHouse({
		name = "Workshop",
		position = Vector3.new(34, 0, 28),
		size = Vector3.new(14, 7, 11),
		wallColor = Color3.fromRGB(210, 170, 120),
		roofColor = PALETTE.Green,
		trimColor = PALETTE.Gold,
		doorColor = PALETTE.DeepRed,
		chimney = true,
		parent = parent,
	})

	-- Cartel "Taller"
	local signAnchor = newPart({
		Name = "WorkshopSignAnchor",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(34, 10.5, 22),
		Color = PALETTE.White,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
		Transparency = 1,
	})
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, 50)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 200
	gui.Adornee = signAnchor
	gui.Parent = signAnchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = PALETTE.WarmGold
	label.TextStrokeTransparency = 0.2
	label.Text = "Taller de Santa"
	label.Parent = gui

	-- Regalos apilados junto al taller
	local workshopGifts = {
		{ off = Vector3.new(-5, 0, -6.5), size = Vector3.new(2.4, 2.0, 2.2), box = PALETTE.Red, ribbon = PALETTE.Gold },
		{ off = Vector3.new(-7.5, 0, -5.5), size = Vector3.new(1.6, 1.2, 1.6), box = PALETTE.Green, ribbon = PALETTE.White },
		{ off = Vector3.new(-5.8, 0, -8.5), size = Vector3.new(1.8, 2.6, 1.8), box = Color3.fromRGB(80, 150, 230), ribbon = PALETTE.Gold },
		{ off = Vector3.new(6.5, 0, -6), size = Vector3.new(2.0, 1.5, 2.0), box = PALETTE.Gold, ribbon = PALETTE.Red },
		{ off = Vector3.new(8.5, 0, -5), size = Vector3.new(1.4, 1.0, 1.4), box = PALETTE.White, ribbon = PALETTE.Red },
	}
	for _, g in ipairs(workshopGifts) do
		makeGift(Vector3.new(34, 0, 28) + g.off, g.size, g.box, g.ribbon, parent)
	end
end

local function buildFrozenLake(parent: Instance)
	-- Lago helado en un lateral (no interfiere con zonas de juego)
	local center = Vector3.new(-70, 0.06, 60)
	local lake = newPart({
		Name = "FrozenLake",
		Size = Vector3.new(0.6, 34, 24),
		CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)),
		Color = PALETTE.Ice,
		Material = Enum.Material.Ice,
		Parent = parent,
		Transparency = 0.15,
		Reflectance = 0.05,
		Shape = Enum.PartType.Cylinder,
	})
	lake.CanCollide = false

	-- Borde de nieve alrededor
	local rim = newPart({
		Name = "FrozenLakeRim",
		Size = Vector3.new(0.3, 38, 28),
		CFrame = CFrame.new(center + Vector3.new(0, -0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = PALETTE.Snow,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
		Shape = Enum.PartType.Cylinder,
	})
	rim.CanCollide = false

	-- Pequeños detalles: "grietas" suaves (líneas sutiles)
	for i = 1, 3 do
		local offX = (i - 2) * 7
		newPart({
			Name = "IceCrack",
			Size = Vector3.new(8, 0.05, 0.3),
			CFrame = CFrame.new(center + Vector3.new(offX, 0.35, (i - 2) * 3)) * CFrame.Angles(0, math.rad(i * 25), 0),
			Color = PALETTE.IceDeep,
			Material = Enum.Material.Ice,
			Parent = parent,
			Transparency = 0.4,
		})
	end

	-- Algunos pinos alrededor del lago
	local treeSpots = {
		Vector3.new(-90, 0, 50),
		Vector3.new(-55, 0, 48),
		Vector3.new(-88, 0, 75),
		Vector3.new(-52, 0, 72),
	}
	for i, pos in ipairs(treeSpots) do
		makePine(pos, 0.9 + (i % 2) * 0.2, parent)
	end
end

local function buildScatteredDecor(parent: Instance)
	-- Pinos extra dispersos (fuera de zonas de recogida, sobre todo en bordes)
	local pines = {
		{ pos = Vector3.new(60, 0, -55), s = 1.0 },
		{ pos = Vector3.new(-60, 0, -58), s = 1.2 },
		{ pos = Vector3.new(80, 0, 55), s = 0.9 },
		{ pos = Vector3.new(-20, 0, -62), s = 1.1 },
		{ pos = Vector3.new(20, 0, 62), s = 1.0 },
		{ pos = Vector3.new(120, 0, -55), s = 1.3 },
		{ pos = Vector3.new(-120, 0, -50), s = 1.1 },
		{ pos = Vector3.new(150, 0, 55), s = 1.0 },
		{ pos = Vector3.new(-150, 0, 55), s = 1.2 },
		{ pos = Vector3.new(0, 0, -70), s = 1.4 },
		{ pos = Vector3.new(0, 0, 72), s = 1.1 },
	}
	for _, p in ipairs(pines) do
		makePine(p.pos, p.s, parent)
	end

	-- Muñecos de nieve
	makeSnowman(Vector3.new(-18, 0, -24), math.rad(30), parent)
	makeSnowman(Vector3.new(70, 0, 40), math.rad(-20), parent)
	makeSnowman(Vector3.new(-130, 0, -35), math.rad(10), parent)

	-- Regalos sueltos decorativos
	local looseGifts = {
		{ pos = Vector3.new(12, 0, -18), size = Vector3.new(1.4, 1.0, 1.4), box = PALETTE.Red, ribbon = PALETTE.White },
		{ pos = Vector3.new(-12, 0, 18), size = Vector3.new(1.2, 1.6, 1.2), box = PALETTE.Green, ribbon = PALETTE.Gold },
		{ pos = Vector3.new(55, 0, -35), size = Vector3.new(1.6, 1.2, 1.6), box = Color3.fromRGB(160, 90, 200), ribbon = PALETTE.Gold },
	}
	for _, g in ipairs(looseGifts) do
		makeGift(g.pos, g.size, g.box, g.ribbon, parent)
	end
end

local function buildSnow(parent: Instance)
	-- Emisor de nieve suave sobre la zona jugable
	local emitterPart = newPart({
		Name = "SnowEmitter",
		Size = Vector3.new(220, 1, 140),
		CFrame = CFrame.new(0, 60, 0),
		Color = PALETTE.White,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
		Transparency = 1,
	})
	emitterPart.CanCollide = false
	emitterPart.CanQuery = false

	local particles = Instance.new("ParticleEmitter")
	particles.Name = "Snow"
	particles.Texture = "rbxassetid://8158344433" -- textura de copo suave (asset público de Roblox)
	particles.Rate = 60
	particles.Lifetime = NumberRange.new(8, 12)
	particles.Speed = NumberRange.new(2, 4)
	particles.SpreadAngle = Vector2.new(20, 20)
	particles.RotSpeed = NumberRange.new(-20, 20)
	particles.Rotation = NumberRange.new(0, 360)
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.5, 0.25),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.8, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.Acceleration = Vector3.new(0, -1, 0)
	particles.EmissionDirection = Enum.NormalId.Bottom
	particles.LightEmission = 0.1
	particles.Parent = emitterPart
end

local function buildLighting()
	Lighting.ClockTime = 17.8 -- atardecer invernal
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(120, 110, 140)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 140, 170)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.4

	local atmosphere = Lighting:FindFirstChild("PetRushAtmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "PetRushAtmosphere"
		atmosphere.Parent = Lighting
	end
	atmosphere.Density = 0.35
	atmosphere.Offset = 0.1
	atmosphere.Haze = 1.8
	atmosphere.Color = Color3.fromRGB(200, 210, 235)
	atmosphere.Decay = Color3.fromRGB(120, 140, 180)
	atmosphere.Glare = 0

	local bloom = Lighting:FindFirstChild("PetRushBloom")
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Name = "PetRushBloom"
		bloom.Parent = Lighting
	end
	bloom.Intensity = 0.45
	bloom.Size = 24
	bloom.Threshold = 1.0

	local colorCorrection = Lighting:FindFirstChild("PetRushColor")
	if not colorCorrection then
		colorCorrection = Instance.new("ColorCorrectionEffect")
		colorCorrection.Name = "PetRushColor"
		colorCorrection.Parent = Lighting
	end
	colorCorrection.Brightness = 0.02
	colorCorrection.Contrast = 0.05
	colorCorrection.Saturation = 0.08
	colorCorrection.TintColor = Color3.fromRGB(255, 245, 235)

	-- Niebla suave para ambiente invernal
	Lighting.FogColor = Color3.fromRGB(210, 225, 245)
	Lighting.FogStart = 120
	Lighting.FogEnd = 600
end

function MapBuilder.Build(): Folder
	local old = Workspace:FindFirstChild("PetRushMap")
	if old then
		old:Destroy()
	end

	local map = Instance.new("Folder")
	map.Name = "PetRushMap"

	-- Suelo general nevado
	local floorSize = Config.Map.FloorSize
	newPart({
		Name = "Floor",
		Size = floorSize,
		CFrame = CFrame.new(0, -floorSize.Y / 2, 0),
		Color = PALETTE.Snow,
		Material = Enum.Material.Snow,
		Parent = map,
		CanCollide = true,
	})

	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = map

	-- Plaza central con árbol, farolas y bancos
	buildPlaza(decor)

	-- Caminos y guirnaldas
	buildPath(decor)

	-- Casitas y taller
	buildHouses(decor)

	-- Lago helado
	buildFrozenLake(decor)

	-- Pinos, muñecos y regalos dispersos
	buildScatteredDecor(decor)

	-- Discos de zona + pinos de borde + carteles (lógica de zonas intacta)
	local rng = Random.new(1234) -- semilla fija: el mapa es igual en cada servidor
	for _, zone in ipairs(Config.Zones) do
		local disc = newPart({
			Name = "Zone_" .. zone.Id,
			Size = Vector3.new(0.2, zone.Radius * 2, zone.Radius * 2),
			CFrame = CFrame.new(zone.Center + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = zone.GroundColor,
			Material = Enum.Material.Snow,
			Parent = map,
			Shape = Enum.PartType.Cylinder,
			Transparency = 0.15,
		})
		disc.CanCollide = false

		-- Pinos en el borde del disco (los coleccionables aparecen más adentro).
		for i = 1, 10 do
			local angle = (i / 10) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
			local r = zone.Radius - rng:NextNumber(1.5, 4)
			local pos = zone.Center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
			makePine(pos, 0.75 + rng:NextNumber(0, 0.4), decor)
		end

		-- Algunos regalos decorativos cerca del borde de la zona (fuera del radio de spawn de coleccionables)
		for i = 1, 2 do
			local angle = rng:NextNumber(0, math.pi * 2)
			local r = zone.Radius - rng:NextNumber(0.5, 2)
			local pos = zone.Center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
			local colors = {
				{ PALETTE.Red, PALETTE.Gold },
				{ PALETTE.Green, PALETTE.White },
				{ Color3.fromRGB(80, 140, 220), PALETTE.Gold },
			}
			local pick = colors[((i + #zone.Id) % #colors) + 1]
			makeGift(pos, Vector3.new(1.3, 1.1, 1.3), pick[1], pick[2], decor)
		end

		buildZoneLabel(zone, decor)
	end

	-- Punto de aparición en el centro de la Pradera.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Config.Map.SpawnPosition - Vector3.new(0, 0.5, 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = PALETTE.White
	spawn.Material = Enum.Material.Snow
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.BottomSurface = Enum.SurfaceType.Smooth
	spawn.CanCollide = true
	spawn.Transparency = 0.2
	spawn.Parent = map

	local collectibles = Instance.new("Folder")
	collectibles.Name = "Collectibles"
	collectibles.Parent = map

	-- Nieve (partículas)
	buildSnow(decor)

	map.Parent = Workspace
	buildLighting()
	return map
end

return MapBuilder
