-- Juegos.luau
-- Las piezas FIJAS de los 13 interactivos nuevos (ver shared/Fun.luau para las posiciones y reglas):
--   Plaza: trampolines de nieve, calendario de adviento, arbol de adornos, arco de luces cambiantes.
--   Camino: 6 farolas magicas.   Lago: pesca, pista de patinaje, dianas.
--   Taller: tobogan, muneco decorable, angeles de nieve, chimenea con calcetines, maquina de juguetes.
-- Aqui NO hay ProximityPrompt ni logica: server/Fun.luau los anade a las piezas por su nombre y decide
-- todo (premios, esperas, topes). Todo esta apoyado en y = 0 (la cara de arriba del suelo).
-- Lo que colisiona queda fuera de los anillos de monedas; lo que esta sobre el hielo no colisiona.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Theme = require(Shared:WaitForChild("Theme"))
local Fun = require(Shared:WaitForChild("Fun"))
local Util = require(script.Parent.Util)
local Props = require(script.Parent.Props)

local C = Theme.Colors
local M = Util.Mat

local Juegos = {}

local function v(t): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

-- Trampolines de nieve -------------------------------------------------------------------------------------------
local function buildTrampolines(root: Instance)
	local folder = Util.Folder(root, "Trampolines")
	for i, t in ipairs(Fun.Sites.Trampolines) do
		local p = v(t)
		local R, H = Fun.Trampoline.Radius, Fun.Trampoline.Height
		Util.Cylinder(folder, "Aro_" .. i, R + 0.5, H, CFrame.new(p + Vector3.new(0, H / 2, 0)), C.Red, M.Plastic, true)
		Util.Cylinder(
			folder,
			"Trampolin_" .. i,
			R,
			0.2,
			CFrame.new(p + Vector3.new(0, H + 0.1, 0)),
			C.Snow,
			M.Snow,
			true
		)
	end
end

-- Calendario de adviento (24 puertas) --------------------------------------------------------------------------------
local function buildAdvent(root: Instance)
	local folder = Util.Folder(root, "Adviento")
	local A = Fun.Sites.Advent
	local base = v(A.Position)
	local look = CFrame.lookAt(base, Vector3.new(0, 0, 0)) -- el frente (-Z) mira al centro de la Plaza
	Util.Part(folder, "Panel", Vector3.new(16.4, 12, 0.8), look * CFrame.new(0, 7.2, 0.4), C.WoodDark, M.Planks, true)
	Util.Part(folder, "Techo", Vector3.new(17.6, 0.8, 2), look * CFrame.new(0, 13.6, 0.2), C.Red, M.Plastic, false)
	Util.Part(folder, "NieveTecho", Vector3.new(17.8, 0.5, 2.2), look * CFrame.new(0, 14.2, 0.2), C.Snow, M.Snow, false)
	for _, x in ipairs({ -8.2, 8.2 }) do
		Util.Part(folder, "Poste", Vector3.new(0.8, 14, 0.8), look * CFrame.new(x, 7, 0.4), C.Wood, M.Wood, true)
	end
	Util.Sign(
		folder,
		"Rotulo",
		Vector3.new(11, 2, 0.4),
		look * CFrame.new(0, 15.7, -0.1),
		"CALENDARIO DE ADVIENTO",
		C.Gold,
		C.Pine,
		M.Planks
	)
	local doorColors = { C.Red, C.Pine, C.Blue, C.Gold }
	for r = 1, A.Rows do
		for c = 1, A.Cols do
			local n = (r - 1) * A.Cols + c
			local x = (c - (A.Cols + 1) / 2) * 2.5
			local y = 7.2 + ((A.Rows + 1) / 2 - r) * 2.7
			local door = Util.Sign(
				folder,
				"Puerta_" .. n,
				Vector3.new(2.1, 2.1, 0.3),
				look * CFrame.new(x, y, -0.15),
				tostring(n),
				C.Snow,
				doorColors[(n - 1) % #doorColors + 1],
				M.Plastic
			)
		end
	end
	Util.LightAnchor(folder, (look * CFrame.new(0, 8, -5)).Position, C.WarmLight, 22, 0.9)
end

-- Arbol de adornos -------------------------------------------------------------------------------------------------
local function buildOrnamentTree(root: Instance)
	local folder = Util.Folder(root, "ArbolAdornos")
	local p = v(Fun.Sites.OrnamentTree)
	Props.Pine(folder, p, 1.6, true)
	-- cesta de adornos al pie: aqui va el aviso de proximidad
	local basket =
		Util.Cylinder(folder, "Cesta", 1.6, 1.4, CFrame.new(p + Vector3.new(8.8, 0.7, 0)), C.WoodLight, M.Wood, true)
	for i = 1, 3 do
		local a = i * 2.1
		Util.Ball(
			folder,
			"AdornoCesta",
			0.9,
			CFrame.new(p + Vector3.new(8.8 + math.cos(a) * 0.6, 1.6, math.sin(a) * 0.6)),
			Theme.Bulbs[i],
			M.Neon,
			false
		)
	end
	-- carpeta donde el servidor cuelga los adornos
	Util.Folder(folder, "Adornos")
end

-- Arco de luces cambiantes ------------------------------------------------------------------------------------------
local function buildArch(root: Instance)
	local folder = Util.Folder(root, "ArcoLuces")
	local p = v(Fun.Sites.Arch)
	local radius = 9
	local legH = 9
	for _, side in ipairs({ -1, 1 }) do
		Props.StripedPole(folder, p + Vector3.new(side * radius, 0, 0), legH, 0.7, 1.5, true)
	end
	local bulbs = Fun.Arch.Bulbs
	for i = 1, bulbs do
		local a = math.pi * (i - 1) / (bulbs - 1)
		local pos = p + Vector3.new(math.cos(a) * radius, legH + math.sin(a) * radius, 0)
		local bulb =
			Util.Ball(folder, "Bombilla_" .. i, 1.2, CFrame.new(pos), Theme.Bulbs[(i - 1) % 5 + 1], M.Neon, false)
	end
	Util.Segment(
		folder,
		"CableArco",
		p + Vector3.new(-radius, legH + 0.1, 0),
		p + Vector3.new(radius, legH + 0.1, 0),
		0.12,
		C.Charcoal,
		M.Metal,
		false
	)
	-- interruptor al lado de la pata derecha
	local box = Util.Part(
		folder,
		"Interruptor",
		Vector3.new(1.6, 2.4, 1.2),
		CFrame.new(p + Vector3.new(radius + 3.2, 1.2, 0)),
		C.Charcoal,
		M.Metal,
		true
	)
	Util.Ball(folder, "Boton", 0.9, CFrame.new(p + Vector3.new(radius + 3.2, 2.0, -0.7)), C.Red, M.Neon, false)
	Util.LightAnchor(folder, p + Vector3.new(0, 8, 2), C.WarmLight, 24, 0.8)
end

-- Farolas magicas del Camino ------------------------------------------------------------------------------------------
local function buildLamps(root: Instance)
	local folder = Util.Folder(root, "Farolas")
	for i, t in ipairs(Fun.Sites.Lamps) do
		local p = v(t)
		local model = Util.Folder(folder, "Farola_" .. i)
		Util.Cylinder(model, "Base", 1.1, 0.8, CFrame.new(p + Vector3.new(0, 0.4, 0)), C.Charcoal, M.Metal, true)
		Util.Cylinder(model, "Poste", 0.25, 6, CFrame.new(p + Vector3.new(0, 3.8, 0)), C.Charcoal, M.Metal, false)
		local bulb = Util.Ball(model, "Bulbo", 1.8, CFrame.new(p + Vector3.new(0, 7.4, 0)), C.SnowShade, M.Glass, false)
		Util.Sign(
			model,
			"Numero",
			Vector3.new(1.5, 1.5, 0.2),
			CFrame.new(p + Vector3.new(0, 1.9, 1.3)) * CFrame.Angles(0, math.pi, 0),
			tostring(i),
			C.Gold,
			C.Red,
			M.Plastic
		)
	end
end

-- Lago: pesca, patinaje y dianas -----------------------------------------------------------------------------------------
local function buildLake(root: Instance)
	local fishing = Util.Folder(root, "Pesca")
	local f = v(Fun.Sites.Fishing)
	Util.Cylinder(fishing, "Agujero", 1.8, 0.1, CFrame.new(f + Vector3.new(0, 0.1, 0)), C.IceDeep, M.Glass, false)
	Util.Cylinder(fishing, "BordeAgujero", 2.3, 0.08, CFrame.new(f + Vector3.new(0, 0.07, 0)), C.Snow, M.Snow, false)
	Util.Segment(
		fishing,
		"Cana",
		f + Vector3.new(2.6, 0.2, 0),
		f + Vector3.new(3.4, 3.4, 0),
		0.12,
		C.WoodDark,
		M.Wood,
		false
	)
	Util.Ball(fishing, "Corcho", 0.5, CFrame.new(f + Vector3.new(0.4, 0.25, 0)), C.Red, M.Plastic, false)

	local skate = Util.Folder(root, "Patinaje")
	for i, t in ipairs(Fun.Sites.Cones) do
		local p = v(t)
		local cone = Util.Cylinder(
			skate,
			"Cono_" .. i,
			0.9,
			1.5,
			CFrame.new(p + Vector3.new(0, 0.75, 0)),
			C.Carrot,
			M.Plastic,
			false
		)
		Util.Cylinder(skate, "Banda", 0.6, 0.3, CFrame.new(p + Vector3.new(0, 0.95, 0)), C.Snow, M.Plastic, false)
		Util.Sign(
			skate,
			"NumeroCono",
			Vector3.new(1.1, 1.1, 0.15),
			CFrame.new(p + Vector3.new(0, 2.3, 0)) * CFrame.Angles(0, math.pi, 0),
			tostring(i),
			C.Snow,
			C.Blue,
			M.Plastic
		).CanCollide =
			false
	end

	local darts = Util.Folder(root, "Dianas")
	local s = v(Fun.Sites.DartsStand)
	local stand = Util.Part(
		darts,
		"Puesto",
		Vector3.new(7, 1, 3),
		CFrame.new(s + Vector3.new(0, 0.5, 0)),
		C.WoodLight,
		M.Planks,
		true
	)
	Util.Part(
		darts,
		"MuroNieve",
		Vector3.new(7, 1.4, 1),
		CFrame.new(s + Vector3.new(0, 1.4, 1.6)),
		C.Snow,
		M.Snow,
		false
	)
	Util.Sign(
		darts,
		"CartelDianas",
		Vector3.new(6, 1.6, 0.3),
		CFrame.lookAt(s + Vector3.new(0, 3.2, 1.6), s + Vector3.new(0, 3.2, 1.6) + Vector3.new(0, 0, -1)),
		"BOLAS DE NIEVE",
		C.Gold,
		C.Red,
		M.Planks
	)
	for i, t in ipairs(Fun.Sites.DartsTargets) do
		local p = v(t)
		local model = Util.Folder(darts, "Diana_" .. i)
		Util.Segment(
			model,
			"PataA",
			p + Vector3.new(-1.4, 0, 0),
			p + Vector3.new(-1.4, 4, 0),
			0.4,
			C.WoodDark,
			M.Wood,
			false
		)
		Util.Segment(
			model,
			"PataB",
			p + Vector3.new(1.4, 0, 0),
			p + Vector3.new(1.4, 4, 0),
			0.4,
			C.WoodDark,
			M.Wood,
			false
		)
		-- los discos miran hacia el puesto (hacia -Z)
		local face = CFrame.new(p + Vector3.new(0, 5, 0)) * CFrame.Angles(math.rad(90), 0, 0)
		Util.Cylinder(model, "Diana", 2.4, 0.4, face * CFrame.new(0, 0, 0), C.Snow, M.Plastic, true)
		Util.Cylinder(model, "Aro", 1.7, 0.45, face * CFrame.new(0, -0.02, 0), C.Red, M.Plastic, true)
		Util.Cylinder(model, "Centro", 0.8, 0.5, face * CFrame.new(0, -0.04, 0), C.Gold, M.Plastic, true)
	end
end

-- Taller: tobogan, muneco, angeles, chimenea y maquina de juguetes ---------------------------------------------------------------
local function buildSlide(root: Instance)
	local folder = Util.Folder(root, "Tobogan")
	local top, bottom = v(Fun.Sites.SledTop), v(Fun.Sites.SledBottom)
	-- la pendiente (superficie) va 3,2 por debajo del centro del personaje
	local surfTop, surfBottom = top - Vector3.new(0, 3.2, 0), bottom - Vector3.new(0, 3.2, 0)
	local slabs = 10
	for i = 0, slabs - 1 do
		local a = surfTop:Lerp(surfBottom, i / slabs)
		local b = surfTop:Lerp(surfBottom, (i + 1) / slabs)
		local len = (b - a).Magnitude
		Util.Part(
			folder,
			"Pendiente",
			Vector3.new(5, 0.5, len + 0.2),
			CFrame.lookAt((a + b) / 2 - Vector3.new(0, 0.25, 0), b - Vector3.new(0, 0.25, 0)),
			C.Snow,
			M.Snow,
			true
		)
		for _, side in ipairs({ -1, 1 }) do
			Util.Part(
				folder,
				"Baranda",
				Vector3.new(0.3, 0.9, len + 0.2),
				CFrame.lookAt((a + b) / 2 + Vector3.new(side * 2.6, 0.45, 0), b + Vector3.new(side * 2.6, 0.45, 0)),
				C.Red,
				M.Plastic,
				false
			)
		end
	end
	-- plataforma de salida (aqui va el aviso de proximidad) y escalera por detras
	local px, pz = top.X, top.Z
	local platform = Util.Part(
		folder,
		"Salida",
		Vector3.new(6, 0.5, 6),
		CFrame.new(px, surfTop.Y - 0.25, pz + 3),
		C.Cream,
		M.Planks,
		true
	)
	for _, c in ipairs({ { -2.8, 0.2 }, { 2.8, 0.2 }, { -2.8, 5.8 }, { 2.8, 5.8 } }) do
		Util.Part(
			folder,
			"PostePlataforma",
			Vector3.new(0.4, surfTop.Y, 0.4),
			CFrame.new(px + c[1], surfTop.Y / 2, pz + c[2]),
			C.WoodDark,
			M.Wood,
			false
		)
	end
	local steps = math.floor(surfTop.Y + 0.5) -- un escalon por stud de altura
	local depth = 1.6
	for i = 1, steps do
		local h = surfTop.Y * i / steps
		Util.Part(
			folder,
			"Escalon",
			Vector3.new(5, h, depth),
			CFrame.new(px, h / 2, pz + 6 + (steps - i) * depth + depth / 2),
			C.Cream,
			M.Planks,
			true
		)
	end
	Util.Sign(
		folder,
		"CartelTobogan",
		Vector3.new(6, 1.5, 0.3),
		CFrame.lookAt(Vector3.new(px, surfTop.Y + 3.2, pz + 6), Vector3.new(px, surfTop.Y + 3.2, pz + 20)),
		"TOBOGAN DE CARAMELO",
		C.Gold,
		C.Red,
		M.Planks
	)
end

local function buildSnowman(root: Instance)
	local folder = Util.Folder(root, "Muneco")
	local p = v(Fun.Sites.Snowman)
	local body = Util.Ball(folder, "Cuerpo", 5.4, CFrame.new(p + Vector3.new(0, 2.7, 0)), C.Snow, M.Snow, true)
	Util.Ball(folder, "Torso", 3.9, CFrame.new(p + Vector3.new(0, 6.4, 0)), C.Snow, M.Snow, false)
	Util.Ball(folder, "Cabeza", 2.8, CFrame.new(p + Vector3.new(0, 9.2, 0)), C.Snow, M.Snow, false)
	for _, ox in ipairs({ -0.55, 0.55 }) do
		Util.Ball(folder, "Ojo", 0.35, CFrame.new(p + Vector3.new(ox, 9.5, -1.3)), C.Charcoal, M.Plastic, false)
	end
	for i = 1, 3 do
		Util.Ball(
			folder,
			"BotonCuerpo",
			0.45,
			CFrame.new(p + Vector3.new(0, 7.2 - i * 0.9, -1.85)),
			C.Charcoal,
			M.Plastic,
			false
		)
	end
	-- Las tres piezas que el jugador elige (el servidor cambia su color y tamano)
	Util.Cylinder(folder, "Sombrero", 1.5, 1.6, CFrame.new(p + Vector3.new(0, 11.2, 0)), C.Red, M.Fabric, false)
	Util.Cylinder(folder, "AlaSombrero", 2.2, 0.2, CFrame.new(p + Vector3.new(0, 10.5, 0)), C.Red, M.Fabric, false)
	Util.Cylinder(folder, "Bufanda", 1.9, 0.7, CFrame.new(p + Vector3.new(0, 7.9, 0)), C.Red, M.Fabric, false)
	Util.Part(
		folder,
		"Nariz",
		Vector3.new(0.4, 0.4, 1.4),
		CFrame.new(p + Vector3.new(0, 9.1, -1.9)),
		C.Carrot,
		M.Plastic,
		false
	)
end

local function buildAngels(root: Instance)
	local folder = Util.Folder(root, "Angeles")
	local p = v(Fun.Sites.AngelPatch)
	Util.Part(folder, "Parche", Vector3.new(16, 0.2, 16), CFrame.new(p + Vector3.new(0, 0.1, 0)), C.Snow, M.Snow, false)
	Util.Segment(
		folder,
		"BordeA",
		p + Vector3.new(-8, 0.2, -8),
		p + Vector3.new(8, 0.2, -8),
		0.3,
		C.SnowShade,
		M.Snow,
		false
	)
	Util.Segment(
		folder,
		"BordeB",
		p + Vector3.new(-8, 0.2, 8),
		p + Vector3.new(8, 0.2, 8),
		0.3,
		C.SnowShade,
		M.Snow,
		false
	)
	Util.Folder(folder, "Figuras")
end

local function buildFireplace(root: Instance)
	local folder = Util.Folder(root, "Chimenea")
	local p = v(Fun.Sites.Fireplace)
	local look = CFrame.lookAt(p, p + Vector3.new(0, 0, 1)) -- el frente mira a +Z (hacia el Taller)
	Util.Part(folder, "Pared", Vector3.new(16, 10, 2), look * CFrame.new(0, 5, 0), C.Brick, M.Brick, true)
	Util.Part(folder, "Repisa", Vector3.new(17, 0.8, 3), look * CFrame.new(0, 6.4, -1.2), C.WoodDark, M.Planks, false)
	Util.Part(folder, "NieveRepisa", Vector3.new(17, 0.4, 3), look * CFrame.new(0, 7, -1.2), C.Snow, M.Snow, false)
	Util.Part(folder, "Hogar", Vector3.new(6, 4, 0.4), look * CFrame.new(0, 2.2, -1.1), C.Charcoal, M.Slate, false)
	local fire = Util.Ball(folder, "Fuego", 1.6, look * CFrame.new(0, 1.2, -1.4), C.Carrot, M.Neon, false)
	Util.Light(fire, C.Carrot, 14, 1)
	local colors = { C.Red, C.Pine, C.Gold }
	for i = 1, 3 do
		local x = (i - 2) * 4.6
		local sock = Util.Part(
			folder,
			"Calcetin_" .. i,
			Vector3.new(1.6, 3, 0.7),
			look * CFrame.new(x, 4.6, -1.6),
			colors[i],
			M.Fabric,
			false
		)
		Util.Part(folder, "Puno", Vector3.new(1.9, 0.7, 0.9), look * CFrame.new(x, 6.1, -1.6), C.Snow, M.Fabric, false)
		Util.Part(
			folder,
			"Punta",
			Vector3.new(1.6, 0.9, 0.7),
			look * CFrame.new(x + 0.9, 3.4, -1.6),
			colors[i],
			M.Fabric,
			false
		)
	end
end

local function buildToyMachine(root: Instance)
	local folder = Util.Folder(root, "Juguetes")
	local p = v(Fun.Sites.ToyMachine)
	Util.Part(folder, "Caja", Vector3.new(7, 5, 5), CFrame.new(p + Vector3.new(0, 2.5, 0)), C.Red, M.Plastic, true)
	Util.Part(
		folder,
		"Techo",
		Vector3.new(7.6, 0.6, 5.6),
		CFrame.new(p + Vector3.new(0, 5.3, 0)),
		C.Gold,
		M.Metal,
		false
	)
	Util.Cylinder(folder, "Chimenea", 0.7, 2.6, CFrame.new(p + Vector3.new(2, 6.8, 0)), C.Charcoal, M.Metal, false)
	Util.Part(
		folder,
		"Rampa",
		Vector3.new(3, 0.4, 3),
		CFrame.new(p + Vector3.new(0, 0.9, -3.4)) * CFrame.Angles(math.rad(-20), 0, 0),
		C.WoodLight,
		M.Planks,
		false
	)
	Util.Sign(
		folder,
		"CartelJuguetes",
		Vector3.new(5.6, 1.4, 0.3),
		CFrame.lookAt(p + Vector3.new(0, 3.6, -2.55), p + Vector3.new(0, 3.6, -10)),
		"JUGUETES DE SANTA",
		C.Gold,
		C.Pine,
		M.Planks
	)
	local button = Util.Ball(folder, "Boton", 1.1, CFrame.new(p + Vector3.new(2.2, 1.8, -2.7)), C.Gold, M.Neon, false)
	Util.Folder(folder, "Juguetes")
end

function Juegos.Build(map: Instance)
	local folder = Util.Folder(map, "Juegos")
	local builders = {
		buildTrampolines,
		buildAdvent,
		buildOrnamentTree,
		buildArch,
		buildLamps,
		buildLake,
		buildSlide,
		buildSnowman,
		buildAngels,
		buildFireplace,
		buildToyMachine,
	}
	for _, build in ipairs(builders) do
		local ok, err = pcall(build, folder)
		if not ok then
			warn("[PetRush] Juegos: no se pudo construir una zona de juego: " .. tostring(err))
		end
	end
end

return Juegos
