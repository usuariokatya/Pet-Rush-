-- Taller.luau
-- Zona "Taller de Santa": taller grande de madera con puerta doble, ventanas
-- encendidas y chimenea, montón de regalos, trineo y un cartel de bienvenida.
--
-- Medidas (studs): taller 34 x 22 x 11 de pared, tejado a 30° (cumbrera ~17),
-- 34 studs al norte (-Z) del centro de la zona, con la puerta mirando al sur (+Z).
-- Los coleccionables aparecen en un círculo de r=28 centrado 18 studs al sur del
-- centro, así que nada sólido se construye dentro de ese círculo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Theme = require(Shared:WaitForChild("Theme"))
local Util = require(script.Parent.Util)
local Props = require(script.Parent.Props)

local C = Theme.Colors
local M = Util.Mat

local Taller = {}

local WORKSHOP_OFFSET = Vector3.new(0, 0, -34)
local W, D, H = 34, 22, 11

local function buildWorkshop(folder: Instance, center: Vector3)
	local ws = Util.Folder(folder, "Taller")
	-- el frente de Gable es -Z local: giramos 180° para que mire a +Z
	local origin = CFrame.new(center + WORKSHOP_OFFSET) * CFrame.Angles(0, math.pi, 0)

	local ridge = Props.Gable(ws, origin, {
		W = W,
		D = D,
		H = H,
		Pitch = 30,
		Wall = C.WoodLight,
		WallMat = M.Planks,
		Roof = C.Red,
		RoofMat = M.Plastic,
	})

	local front = -D / 2

	-- puerta doble roja con pomos dorados y marco
	Util.Part(
		ws,
		"MarcoPuerta",
		Vector3.new(8.6, 8.4, 0.4),
		origin * CFrame.new(0, 4.2 + 0.9, front - 0.05),
		C.Snow,
		M.Plastic,
		false
	)
	for _, x in ipairs({ -2, 2 }) do
		Util.Part(
			ws,
			"Puerta",
			Vector3.new(3.8, 7.6, 0.4),
			origin * CFrame.new(x, 3.8 + 0.9, front - 0.25),
			C.Red,
			M.Wood,
			false
		)
		Util.Ball(ws, "Pomo", 0.5, origin * CFrame.new(x * 0.4, 4.6, front - 0.6), C.Gold, M.Metal, false)
	end
	local wreath = origin * CFrame.new(0, 7.2, front - 0.6) * CFrame.Angles(math.rad(90), 0, 0)
	Util.Cylinder(ws, "Corona", 1.3, 0.35, wreath, C.Pine, M.Plastic, false)
	Util.Ball(ws, "LazoCorona", 0.9, origin * CFrame.new(0, 6.0, front - 0.75), C.Red, M.Plastic, false)

	-- cuatro ventanas encendidas (dos a cada lado de la puerta)
	for _, x in ipairs({ -12, -7, 7, 12 }) do
		local base = origin * CFrame.new(x, 6.2, front - 0.05)
		Util.Part(ws, "MarcoVentana", Vector3.new(3.6, 3.6, 0.3), base, C.Snow, M.Plastic, false)
		local pane = Util.Part(
			ws,
			"Cristal",
			Vector3.new(3.0, 3.0, 0.35),
			base * CFrame.new(0, 0, -0.05),
			C.WarmLight,
			M.Neon,
			false
		)
		Util.Part(ws, "Travesano", Vector3.new(0.18, 3.0, 0.4), base * CFrame.new(0, 0, -0.1), C.Snow, M.Plastic, false)
		Util.Part(ws, "Travesano", Vector3.new(3.0, 0.18, 0.4), base * CFrame.new(0, 0, -0.1), C.Snow, M.Plastic, false)
		Util.Part(ws, "NieveAlfeizar", Vector3.new(4, 0.4, 1), base * CFrame.new(0, -2, -0.4), C.Snow, M.Snow, false)
		if x == -12 or x == 12 then
			Util.Light(pane, C.WarmLight, 24, 1.1)
		end
	end

	-- cartel sobre la puerta, apoyado en la pared
	local signCFrame = origin * CFrame.new(0, H - 1.4, front - 0.5)
	Util.Sign(
		ws,
		"CartelTaller",
		Vector3.new(16, 2.6, 0.6),
		signCFrame,
		"TALLER DE SANTA",
		C.Gold,
		C.WoodDark,
		M.Planks
	)

	-- chimenea alta con humo
	local chimney = origin * CFrame.new(W / 2 - 5, H + ridge / 2 + 1.5, 0)
	Util.Part(ws, "Chimenea", Vector3.new(2.6, 8, 2.6), chimney, C.Brick, M.Brick, false)
	Util.Part(ws, "NieveChimenea", Vector3.new(3.2, 0.5, 3.2), chimney * CFrame.new(0, 4.2, 0), C.Snow, M.Snow, false)
	local smoke =
		Util.Part(ws, "Humo", Vector3.new(0.5, 0.5, 0.5), chimney * CFrame.new(0, 4.8, 0), C.Snow, nil, false, 1)
	Props.Smoke(smoke)

	-- guirnalda de luces a lo largo del alero delantero
	local eaveY = H + 0.2
	Props.StringLights(
		ws,
		(origin * CFrame.new(-W / 2, eaveY, front - 1.2)).Position,
		(origin * CFrame.new(W / 2, eaveY, front - 1.2)).Position,
		1.6,
		18,
		0.5
	)

	-- luz cálida delante de la puerta
	Util.LightAnchor(ws, (origin * CFrame.new(0, 4, front - 3)).Position, C.WarmLight, 32, 1.2)
end

local function buildGiftPile(folder: Instance, center: Vector3)
	local pile = Util.Folder(folder, "MontonRegalos")
	local base = center + Vector3.new(34, 0, -22)
	local colors = {
		{ C.Red, C.Gold },
		{ C.Blue, C.Snow },
		{ C.Mint, C.Red },
		{ C.Pink, C.Gold },
		{ C.Gold, C.Red },
		{ C.Pine, C.Snow },
	}
	local rng = Random.new(7)
	-- base de 3x2 y segundo piso de 2 + 1 arriba
	local layout = {
		{ -5, -3, 0, 5 },
		{ 0, -3, 0, 5.6 },
		{ 5, -3, 0, 4.8 },
		{ -5, 3, 0, 5.2 },
		{ 0, 3, 0, 4.6 },
		{ 5, 3, 0, 5.4 },
		{ -2.5, 0, 5, 4.4 },
		{ 2.5, 0, 5, 4.2 },
		{ 0, 0, 9.4, 3.6 },
	}
	for i, g in ipairs(layout) do
		local size = Vector3.new(g[4], g[4] * 0.9, g[4])
		local col = colors[(i - 1) % #colors + 1]
		Props.Gift(pile, base + Vector3.new(g[1], g[3], g[2]), rng:NextNumber(-0.4, 0.4), size, col[1], col[2])
	end
	Util.Light(
		Util.Part(
			pile,
			"Brillo",
			Vector3.new(0.3, 0.3, 0.3),
			CFrame.new(base + Vector3.new(0, 11, 0)),
			C.Gold,
			M.Neon,
			false
		),
		C.Gold,
		22,
		0.9
	)
end

-- Trineo: dos patines curvados, caja roja con asiento y un saco de regalos.
local function buildSleigh(folder: Instance, center: Vector3)
	local sleigh = Util.Folder(folder, "Trineo")
	local origin = CFrame.new(center + Vector3.new(-40, 0, 16)) * CFrame.Angles(0, math.rad(-25), 0)
	for _, z in ipairs({ -2.2, 2.2 }) do
		Util.Part(sleigh, "Patin", Vector3.new(11, 0.4, 0.5), origin * CFrame.new(0, 0.6, z), C.Gold, M.Metal, true)
		local curl = origin * CFrame.new(5.8, 1.3, z) * CFrame.Angles(0, 0, math.rad(45))
		Util.Part(sleigh, "PuntaPatin", Vector3.new(2, 0.4, 0.5), curl, C.Gold, M.Metal, false)
		for _, x in ipairs({ -3.5, 3 }) do
			Util.Part(
				sleigh,
				"Soporte",
				Vector3.new(0.4, 1.4, 0.4),
				origin * CFrame.new(x, 1.3, z),
				C.Gold,
				M.Metal,
				false
			)
		end
	end
	Util.Part(sleigh, "Caja", Vector3.new(8, 2.2, 5.4), origin * CFrame.new(0, 2.5, 0), C.Red, M.Plastic, true)
	Util.Part(sleigh, "Asiento", Vector3.new(2.6, 2.4, 5), origin * CFrame.new(-3, 4, 0), C.RedDark, M.Fabric, false)
	Util.Part(sleigh, "NieveCaja", Vector3.new(7.4, 0.3, 5), origin * CFrame.new(1, 3.7, 0), C.Snow, M.Snow, false)
	Util.Ball(sleigh, "Saco", 4.4, origin * CFrame.new(1.4, 5.4, 0), C.WoodLight, M.Fabric, false)
	Util.Ball(sleigh, "NudoSaco", 1.4, origin * CFrame.new(1.4, 7.4, 0), C.Gold, M.Plastic, false)
end

function Taller.Build(root: Instance)
	local folder = Util.Folder(root, "Taller")
	local center = Config.ZoneById.Taller.Center

	buildWorkshop(folder, center)
	buildGiftPile(folder, center)
	buildSleigh(folder, center)

	-- cartel de bienvenida junto al camino de entrada
	local post = center + Vector3.new(-30, 0, 10)
	Util.Cylinder(
		folder,
		"PosteBienvenida",
		0.35,
		5,
		CFrame.new(post + Vector3.new(0, 2.5, 0)),
		C.WoodDark,
		M.Wood,
		true
	)
	local facing = CFrame.lookAt(post + Vector3.new(0, 4.6, 0), post + Vector3.new(0, 4.6, 0) + Vector3.new(1, 0, 0))
	Util.Sign(
		folder,
		"CartelBienvenida",
		Vector3.new(11, 2.4, 0.5),
		facing,
		"¡LOS REGALOS ESTÁN LISTOS!",
		C.Gold,
		C.WoodDark,
		M.Planks
	)
end

return Taller
