-- Props.luau
-- Objetos compuestos que se repiten por el mapa: pinos, farolas, muñecos de nieve,
-- regalos, bancos, guirnaldas, bastones de caramelo y edificios de tejado a dos aguas.
-- Cuando tengas modelos 3D propios (docs/PROMPTS_MESH.md) se sustituyen aquí, en un solo sitio.
--
-- Convención: las funciones con `yaw` miran su "frente" hacia -Z local, igual que Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("Theme"))
local Util = require(script.Parent.Util)

local C = Theme.Colors
local M = Util.Mat

local Props = {}

-- Pino nevado de 3 pisos. `s` = escala (1 = 11 studs de alto aprox.).
function Props.Pine(parent: Instance, position: Vector3, s: number, light: boolean?)
	local green = if light then C.PineLight else C.Pine
	Util.Cylinder(
		parent,
		"Tronco",
		0.7 * s,
		2.8 * s,
		CFrame.new(position + Vector3.new(0, 1.4 * s, 0)),
		C.Wood,
		M.Wood,
		true
	)

	local radii = { 4.6 * s, 3.5 * s, 2.4 * s }
	for i, radius in ipairs(radii) do
		local yCenter = position.Y + (2.2 + (i - 1) * 2.1) * s + 1.2 * s
		local center = Vector3.new(position.X, yCenter, position.Z)
		Util.Cylinder(parent, "Rama", radius, 2.4 * s, CFrame.new(center), green, M.Plastic, false)
		-- nieve encima, algo más pequeña para que se vea el borde verde
		Util.Cylinder(
			parent,
			"NieveRama",
			radius * 0.8,
			0.45 * s,
			CFrame.new(center + Vector3.new(0, 1.25 * s, 0)),
			C.Snow,
			M.Snow,
			false
		)
	end

	local topY = position.Y + (2.2 + 2 * 2.1) * s + 2.4 * s + 0.5 * s
	Util.Ball(parent, "PuntaNieve", 1.5 * s, CFrame.new(position.X, topY, position.Z), C.Snow, M.Snow, false)
end

-- Poste rayado rojo/blanco como un bastón de caramelo.
function Props.StripedPole(
	parent: Instance,
	position: Vector3,
	height: number,
	radius: number,
	segmentHeight: number,
	collide: boolean?
)
	local count = math.max(1, math.floor(height / segmentHeight))
	local h = height / count
	for i = 1, count do
		local color = if i % 2 == 1 then C.Red else C.Snow
		Util.Cylinder(
			parent,
			"Raya",
			radius,
			h + 0.02,
			CFrame.new(position + Vector3.new(0, (i - 0.5) * h, 0)),
			color,
			M.Plastic,
			collide
		)
	end
end

-- Farola con poste de bastón y farol cálido. Devuelve el punto donde cuelgan las guirnaldas.
function Props.LampPost(parent: Instance, position: Vector3, height: number): Vector3
	Util.Cylinder(
		parent,
		"BaseFarola",
		0.7,
		0.8,
		CFrame.new(position + Vector3.new(0, 0.4, 0)),
		C.Charcoal,
		M.Metal,
		true
	)
	Props.StripedPole(parent, position + Vector3.new(0, 0.8, 0), height - 0.8, 0.24, 1.4, false)

	local top = position.Y + height
	Util.Cylinder(
		parent,
		"SoporteFarol",
		0.55,
		0.4,
		CFrame.new(position.X, top + 0.2, position.Z),
		C.Charcoal,
		M.Metal,
		false
	)
	local globe =
		Util.Ball(parent, "Farol", 1.7, CFrame.new(position.X, top + 1.2, position.Z), C.WarmLight, M.Neon, false)
	Util.Light(globe, C.WarmLight, 24, 1.3)
	Util.Cylinder(
		parent,
		"TechoFarol",
		1.0,
		0.35,
		CFrame.new(position.X, top + 2.2, position.Z),
		C.Charcoal,
		M.Metal,
		false
	)
	Util.Cylinder(parent, "NieveFarol", 0.85, 0.3, CFrame.new(position.X, top + 2.5, position.Z), C.Snow, M.Snow, false)

	return Vector3.new(position.X, top + 0.9, position.Z)
end

-- Caja de regalo con lazo. `position` es el punto del suelo bajo el centro.
function Props.Gift(parent: Instance, position: Vector3, yaw: number, size: Vector3, color: Color3, ribbon: Color3)
	local base = CFrame.new(position + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, yaw, 0)
	Util.Part(parent, "Regalo", size, base, color, M.Fabric, true)
	Util.Part(
		parent,
		"CintaA",
		Vector3.new(size.X * 0.18, size.Y + 0.06, size.Z + 0.06),
		base,
		ribbon,
		M.Plastic,
		false
	)
	Util.Part(
		parent,
		"CintaB",
		Vector3.new(size.X + 0.06, size.Y + 0.06, size.Z * 0.18),
		base,
		ribbon,
		M.Plastic,
		false
	)
	local bow = size.X * 0.3
	Util.Ball(
		parent,
		"LazoA",
		bow,
		base * CFrame.new(-size.X * 0.1, size.Y / 2 + bow * 0.3, 0),
		ribbon,
		M.Plastic,
		false
	)
	Util.Ball(
		parent,
		"LazoB",
		bow,
		base * CFrame.new(size.X * 0.1, size.Y / 2 + bow * 0.3, 0),
		ribbon,
		M.Plastic,
		false
	)
end

-- Muñeco de nieve con sombrero, bufanda y nariz de zanahoria. s=1 mide ~9 studs.
function Props.Snowman(parent: Instance, position: Vector3, s: number, yaw: number)
	local base = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x * s, y * s, z * s)
	end

	Util.Ball(parent, "Cuerpo", 4.0 * s, at(0, 2.0, 0), C.Snow, M.Snow, true)
	Util.Ball(parent, "Pecho", 2.8 * s, at(0, 5.1, 0), C.Snow, M.Snow, true)
	Util.Ball(parent, "Cabeza", 2.0 * s, at(0, 7.25, 0), C.Snow, M.Snow, false)

	-- cara
	Util.Ball(parent, "Ojo", 0.28 * s, at(-0.36, 7.5, -0.9), C.Charcoal, M.Plastic, false)
	Util.Ball(parent, "Ojo", 0.28 * s, at(0.36, 7.5, -0.9), C.Charcoal, M.Plastic, false)
	local noseA = base * Vector3.new(0, 7.2 * s, -0.95 * s)
	local noseB = base * Vector3.new(0, 7.1 * s, -2.1 * s)
	Util.Segment(parent, "Nariz", noseA, noseB, 0.38 * s, C.Carrot, M.Plastic, false)
	for i = 1, 3 do
		Util.Ball(parent, "Boton", 0.26 * s, at(0, 5.9 - (i - 1) * 0.7, -1.38), C.Charcoal, M.Plastic, false)
	end

	-- bufanda, sombrero y brazos
	Util.Cylinder(parent, "Bufanda", 1.2 * s, 0.5 * s, at(0, 6.4, 0), C.Red, M.Fabric, false)
	Util.Cylinder(parent, "AlaSombrero", 1.15 * s, 0.2 * s, at(0, 8.2, 0), C.Charcoal, M.Plastic, false)
	Util.Cylinder(parent, "CopaSombrero", 0.75 * s, 1.1 * s, at(0, 8.8, 0), C.Charcoal, M.Plastic, false)
	Util.Cylinder(parent, "CintaSombrero", 0.77 * s, 0.25 * s, at(0, 8.45, 0), C.Red, M.Plastic, false)
	for _, side in ipairs({ -1, 1 }) do
		local shoulder = base * Vector3.new(side * 1.3 * s, 5.4 * s, 0)
		local hand = base * Vector3.new(side * 2.8 * s, 6.5 * s, 0)
		Util.Segment(parent, "Brazo", shoulder, hand, 0.22 * s, C.WoodDark, M.Wood, false)
	end
end

-- Banco de madera con nieve. Mira hacia -Z (el respaldo queda en +Z).
function Props.Bench(parent: Instance, position: Vector3, yaw: number)
	local base = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	Util.Part(parent, "Asiento", Vector3.new(6, 0.4, 2), base * CFrame.new(0, 1.5, 0), C.WoodLight, M.Planks, true)
	Util.Part(
		parent,
		"Respaldo",
		Vector3.new(6, 1.6, 0.3),
		base * CFrame.new(0, 2.5, 0.85),
		C.WoodLight,
		M.Planks,
		true
	)
	for _, x in ipairs({ -2.6, 2.6 }) do
		Util.Part(parent, "Pata", Vector3.new(0.4, 1.5, 1.8), base * CFrame.new(x, 0.75, 0), C.Charcoal, M.Metal, true)
	end
	Util.Part(parent, "NieveAsiento", Vector3.new(5.6, 0.25, 1.6), base * CFrame.new(0, 1.8, 0), C.Snow, M.Snow, false)
	Util.Part(
		parent,
		"NieveRespaldo",
		Vector3.new(5.6, 0.2, 0.4),
		base * CFrame.new(0, 3.4, 0.85),
		C.Snow,
		M.Snow,
		false
	)
end

-- Bastón de caramelo decorativo de pie.
function Props.CandyCane(parent: Instance, position: Vector3, height: number)
	Props.StripedPole(parent, position, height, 0.2, 1.0, false)
	local top = position + Vector3.new(0, height, 0)
	local p1 = top + Vector3.new(0.45, 0.5, 0)
	local p2 = top + Vector3.new(1.15, 0, 0)
	local p3 = top + Vector3.new(1.15, -0.9, 0)
	Util.Segment(parent, "Gancho", top, p1, 0.4, C.Snow, M.Plastic, false)
	Util.Segment(parent, "Gancho", p1, p2, 0.4, C.Red, M.Plastic, false)
	Util.Segment(parent, "Gancho", p2, p3, 0.4, C.Snow, M.Plastic, false)
end

-- Guirnalda de bombillas Neon entre dos puntos, con la comba de un cable.
function Props.StringLights(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	sag: number,
	count: number,
	bulb: number,
	offset: number?
)
	local previous = a
	for i = 1, count do
		local t = i / count
		local point = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
		Util.Segment(parent, "Cable", previous, point, 0.08, C.Charcoal, M.Plastic, false)
		if i < count then
			local color = Theme.Bulbs[(i + (offset or 0)) % #Theme.Bulbs + 1]
			Util.Ball(parent, "Bombilla", bulb, CFrame.new(point), color, M.Neon, false)
		end
		previous = point
	end
end

-- Humo suave para una chimenea.
function Props.Smoke(part: BasePart)
	local emitter = Instance.new("ParticleEmitter")
	-- Textura integrada confirmada (la de ParticleEmitter por defecto); smoke_main.dds no se pudo confirmar.
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Rate = 6
	emitter.Lifetime = NumberRange.new(3, 4.5)
	emitter.Speed = NumberRange.new(2, 3.5)
	emitter.SpreadAngle = Vector2.new(12, 12)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0.8, 0.5, 0)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(Color3.fromRGB(235, 235, 245))
	emitter.Parent = part
end

-- Edificio de tejado a dos aguas con nieve. `origin` = suelo, centro de la planta,
-- frente hacia -Z. p = { W, D, H, Pitch, Wall, WallMat, Roof, RoofMat }.
-- Devuelve la altura de la cumbrera sobre el suelo.
function Props.Gable(parent: Instance, origin: CFrame, p): number
	local W, D, H = p.W, p.D, p.H
	local theta = math.rad(p.Pitch)
	local tan = math.tan(theta)
	local cos = math.cos(theta)
	local sin = math.sin(theta)
	local rise = (D / 2) * tan

	Util.Part(
		parent,
		"Base",
		Vector3.new(W + 0.6, 0.9, D + 0.6),
		origin * CFrame.new(0, 0.45, 0),
		C.Stone,
		M.Cobble,
		true
	)
	Util.Part(parent, "Paredes", Vector3.new(W, H, D), origin * CFrame.new(0, H / 2, 0), p.Wall, p.WallMat, true)

	-- Tejado: dos planchas inclinadas desde la cumbrera hasta el alero (con 1 stud de vuelo).
	local reach = D / 2 + 1
	local length = reach / cos + 0.2
	local yCenter = H + rise - tan * reach / 2 - 0.3 * cos
	local zCenter = reach / 2 - 0.3 * sin
	for _, s in ipairs({ -1, 1 }) do
		local slab = origin * CFrame.new(0, yCenter, s * zCenter) * CFrame.Angles(s * theta, 0, 0)
		Util.Part(parent, "Tejado", Vector3.new(W + 1.6, 0.6, length), slab, p.Roof, p.RoofMat, false)
		Util.Part(
			parent,
			"NieveTejado",
			Vector3.new(W + 2.0, 0.5, length + 0.2),
			slab * CFrame.new(0, 0.5, 0),
			C.Snow,
			M.Snow,
			false
		)
	end
	Util.Part(
		parent,
		"Cumbrera",
		Vector3.new(W + 2, 0.8, 1.4),
		origin * CFrame.new(0, H + rise + 0.15, 0),
		C.Snow,
		M.Snow,
		false
	)

	-- Frontones escalonados (triángulo aproximado con 3 peldaños).
	for _, side in ipairs({ -1, 1 }) do
		for k = 1, 3 do
			local y = H + (k - 0.5) * rise / 3
			local width = D * (1 - (k - 0.5) / 3)
			Util.Part(
				parent,
				"Frontón",
				Vector3.new(0.4, rise / 3 + 0.05, width),
				origin * CFrame.new(side * (W / 2 - 0.2), y, 0),
				p.Wall,
				p.WallMat,
				false
			)
		end
	end

	return H + rise
end

return Props
