-- Plaza.luau
-- Zona inicial: plaza adoquinada con el árbol de Navidad gigante en el centro,
-- regalos, bancos, farolas, muñecos de nieve y el arco de bienvenida del spawn.
--
-- Medidas (studs): plaza r=36 · árbol 46 de alto, base r=16 · falda roja r=19.
-- Todo lo sólido queda fuera del anillo de aparición de coleccionables (r 30..60).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Theme = require(Shared:WaitForChild("Theme"))
local Util = require(script.Parent.Util)
local Props = require(script.Parent.Props)

local C = Theme.Colors
local M = Util.Mat

local Plaza = {}

local TIERS = 7
local TIER_HEIGHT = 5.4
local TIER_BASE_Y = 6

local function tierRadius(i: number): number
	return 18 - 2 * i -- 16, 14, 12, ... 4
end

local function tierCenterY(i: number): number
	return TIER_BASE_Y + (i - 1) * 5
end

local function buildTree(folder: Instance)
	local tree = Util.Folder(folder, "ArbolGigante")

	Util.Cylinder(tree, "Tronco", 2.4, 9, CFrame.new(0, 4.5, 0), C.Wood, M.Wood, true)
	Util.Cylinder(tree, "FaldaRoja", 19, 0.3, CFrame.new(0, 0.55, 0), C.RedDark, M.Fabric, false)

	for i = 1, TIERS do
		local r = tierRadius(i)
		local y = tierCenterY(i)
		local green = if i % 2 == 1 then C.Pine else C.PineLight
		Util.Cylinder(tree, "Piso", r, TIER_HEIGHT, CFrame.new(0, y, 0), green, M.Plastic, false)
		Util.Cylinder(
			tree,
			"NievePiso",
			r - 0.8,
			0.5,
			CFrame.new(0, y + TIER_HEIGHT / 2 + 0.1, 0),
			C.Snow,
			M.Snow,
			false
		)

		-- bolas colgando del borde inferior
		local count = math.max(3, math.floor(r * 0.9))
		for k = 1, count do
			local angle = (k / count) * math.pi * 2 + i * 0.7
			local color = Theme.Bulbs[(k + i) % #Theme.Bulbs + 1]
			local pos = Vector3.new(math.cos(angle) * (r - 0.3), y - TIER_HEIGHT / 2 + 0.3, math.sin(angle) * (r - 0.3))
			Util.Ball(tree, "Adorno", 1.4, CFrame.new(pos), color, M.Neon, false)
		end
	end

	-- guirnalda en espiral de arriba abajo
	local bulbs = 84
	for k = 1, bulbs do
		local t = k / bulbs
		local radius = 3 + t * 13.5
		local angle = t * 7 * math.pi * 2
		local y = 40 - t * 33
		local color = Theme.Bulbs[k % #Theme.Bulbs + 1]
		Util.Ball(
			tree,
			"Bombilla",
			0.7,
			CFrame.new(math.cos(angle) * radius, y, math.sin(angle) * radius),
			color,
			M.Neon,
			false
		)
	end

	-- estrella de 8 puntas
	local starY = tierCenterY(TIERS) + TIER_HEIGHT / 2 + 3
	for k = 0, 3 do
		-- 4 cuchillas cruzadas a 0/45/90/135 grados; las rectas son más largas
		local size = if k % 2 == 0 then Vector3.new(6.6, 1.4, 1.1) else Vector3.new(4.6, 1.1, 1.0)
		local cf = CFrame.new(0, starY, 0) * CFrame.Angles(0, 0, math.rad(k * 45))
		Util.Part(tree, "Estrella", size, cf, C.Gold, M.Neon, false)
	end
	Util.Ball(tree, "CentroEstrella", 2.4, CFrame.new(0, starY, 0), C.WarmLight, M.Neon, false)

	-- luces: el árbol ilumina la plaza
	Util.LightAnchor(tree, Vector3.new(0, starY, 0), C.Gold, 40, 1.6)
	for _, y in ipairs({ 8, 17, 26, 35 }) do
		Util.LightAnchor(tree, Vector3.new(0, y, 0), C.WarmLight, 36, 0.9)
	end
end

local function buildFloor(folder: Instance)
	local rng = Random.new(7)
	Util.Cylinder(folder, "Adoquines", 36, 0.5, CFrame.new(0, 0.25, 0), C.Stone, M.Cobble, true)
	Util.Cylinder(folder, "AnilloInterior", 24, 0.2, CFrame.new(0, 0.5, 0), C.Charcoal, M.Slate, false)
	for _ = 1, 14 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(5, 33)
		local radius = rng:NextNumber(1.5, 4)
		Util.Cylinder(
			folder,
			"Nieve",
			radius,
			0.14,
			CFrame.new(math.cos(angle) * dist, 0.55, math.sin(angle) * dist),
			C.Snow,
			M.Snow,
			false
		)
	end
end

local function buildGifts(folder: Instance)
	local fills = { C.Red, C.Gold, C.Blue, C.Mint, C.Pink, C.Cream }
	local ribbons = { C.Gold, C.Red, C.Snow, C.Red, C.Blue, C.Red }
	for i = 1, 9 do
		local angle = (i / 9) * math.pi * 2 + 0.3
		local dist = 11 + (i % 3) * 3.5
		local size = Vector3.new(2.4 + (i % 4) * 0.6, 2.0 + (i % 3) * 0.8, 2.4 + ((i + 1) % 4) * 0.6)
		local pos = Vector3.new(math.cos(angle) * dist, 0.7, math.sin(angle) * dist)
		local idx = (i - 1) % #fills + 1
		Props.Gift(folder, pos, angle, size, fills[idx], ribbons[idx])
	end
end

local function buildArch(folder: Instance)
	local spawn = Config.Map.SpawnPosition
	for _, side in ipairs({ -1, 1 }) do
		Props.StripedPole(folder, Vector3.new(spawn.X + side * 8, 0, spawn.Z), 11, 0.7, 1.5, true)
		Util.Ball(folder, "RemateArco", 1.8, CFrame.new(spawn.X + side * 8, 11.6, spawn.Z), C.Gold, M.Neon, false)
	end
	-- cara exterior (se lee al acercarse desde fuera de la plaza)
	local facing = CFrame.lookAt(Vector3.new(spawn.X, 10, spawn.Z), Vector3.new(spawn.X, 10, spawn.Z + 10))
	Util.Sign(folder, "CartelBienvenida", Vector3.new(14, 3, 0.7), facing, "¡PET RUSH!", C.Gold, C.WoodDark, M.Planks)
	-- cara interior: la que ve el jugador al aparecer, mirando al árbol
	local back = CFrame.lookAt(Vector3.new(spawn.X, 10, spawn.Z - 0.4), Vector3.new(spawn.X, 10, spawn.Z - 10))
	Util.Sign(folder, "CartelBienvenida", Vector3.new(14, 3, 0.1), back, "¡FELIZ NAVIDAD!", C.Snow, C.Red, M.Fabric)
	Props.StringLights(
		folder,
		Vector3.new(spawn.X - 8, 11.2, spawn.Z),
		Vector3.new(spawn.X + 8, 11.2, spawn.Z),
		0.9,
		10,
		0.6,
		2
	)
end

function Plaza.Build(root: Instance)
	local folder = Util.Folder(root, "Plaza")

	buildFloor(folder)
	buildTree(folder)
	buildGifts(folder)

	-- bancos mirando al árbol
	for i = 0, 3 do
		local angle = math.rad(45 + i * 90)
		local pos = Vector3.new(math.cos(angle) * 26, 0.5, math.sin(angle) * 26)
		Props.Bench(folder, pos, -angle + math.rad(90))
	end

	-- farolas en el borde exterior (8, repartidas sin tocar el camino ni el arco)
	for i = 0, 7 do
		local angle = math.rad(22.5 + i * 45)
		Props.LampPost(folder, Vector3.new(math.cos(angle) * 66, 0, math.sin(angle) * 66), 9)
	end

	-- muñecos de nieve
	-- (el yaw hace que miren hacia el árbol)
	Props.Snowman(folder, Vector3.new(-37, 0, 52), 1.0, math.rad(-36))
	Props.Snowman(folder, Vector3.new(36, 0, 53), 0.85, math.rad(34))

	buildArch(folder)
end

return Plaza
