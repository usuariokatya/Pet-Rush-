-- Arboles.luau
-- Pinos nevados: una barrera a lo largo del borde del mapa, un anillo alrededor de cada
-- zona y unos grupitos sueltos. Solo el tronco colisiona (el follaje es decorativo).
--
-- Reglas para no estorbar:
--   · el camino (|z| < 12) y el arco de entrada (0, 68) quedan libres,
--   · nada dentro de los círculos de aparición de coleccionables (ver Config.Zones.Spawn),
--   · los anillos van fuera de ellos: Plaza r=72, Lago y Taller r=59,
--   · NINGUN arbol tapa un cartel, un panel, una puerta del calendario ni un aviso de proximidad (reglas en
--     shared/MapClear.luau): Arboles se construye el ULTIMO, recoge los carteles ya construidos y los puntos de
--     aviso, y si un arbol cae en un sitio que tapa algo lo MUEVE al hueco libre mas cercano (o lo quita).
--     tests/map_test.luau comprueba el resultado sobre el mapa construido.
--   · tambien pone los pinos de la isla de la Torre.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local MapClear = require(Shared:WaitForChild("MapClear"))
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))
local TrainPath = require(Shared:WaitForChild("TrainPath"))
local TowerData = require(Shared:WaitForChild("TowerData"))
local IslaData = require(Shared:WaitForChild("IslaData"))
local Fun = require(Shared:WaitForChild("Fun"))
local Util = require(script.Parent.Util)
local Props = require(script.Parent.Props)

local Arboles = {}

local PATH_HALF_WIDTH = 12
local MIN_TREE_GAP = 2.5

-- Resultado de la ultima construccion (lo lee tests/map_test.luau y sirve para depurar):
-- Report.Moved = { { From = {X,Z}, To = {X,Z}, Scale }, ... }, Report.Removed = { { X, Z, Scale }, ... }, Report.Placed = n
Arboles.Report = { Moved = {}, Removed = {}, Placed = 0 }

-- Carteles y avisos --------------------------------------------------------------------------------------------------

local function addPoint(points, x: number, z: number)
	table.insert(points, { X = x, Z = z })
end

-- Puntos donde el jugador pulsa un aviso de proximidad (los datos de MapFeatures y Fun, la entrada de la Torre,
-- los portales y los andenes del tren).
local function collectPoints(): { any }
	local points = {}
	for _, item in ipairs(MapFeatures.Interactables) do
		addPoint(points, item.Position.X, item.Position.Z)
	end
	for _, egg in ipairs(MapFeatures.Eggs) do
		addPoint(points, egg.Position.X, egg.Position.Z)
	end
	for name, site in pairs(Fun.Sites) do
		if name ~= "OrnamentTree" then -- su propio pino es el arbol de adornos
			if type(site[1]) == "number" then
				addPoint(points, site[1], site[3])
			elseif type(site[1]) == "table" then
				for _, p in ipairs(site) do
					addPoint(points, p[1], p[3])
				end
			elseif site.Position then
				addPoint(points, site.Position[1], site.Position[3])
			end
		end
	end
	addPoint(points, Config.Map.SpawnPosition.X, Config.Map.SpawnPosition.Z)
	addPoint(points, TowerData.Entrance.X, TowerData.Entrance.Z)
	addPoint(points, TowerData.PortalIn.X, TowerData.PortalIn.Z)
	addPoint(points, TowerData.PortalOut.X, TowerData.PortalOut.Z)
	addPoint(points, TowerData.Arrival.X, TowerData.Arrival.Z)
	-- decoracion de la isla (farolas, lamparas y regalos): los arboles no se ponen encima
	local isl = TowerData.Island
	for _, group in ipairs({ IslaData.WarmLamps, IslaData.ColorLamps }) do
		for _, p in ipairs(group) do
			addPoint(points, isl.X + p[1], isl.Z + p[2])
		end
	end
	for _, g in ipairs(IslaData.Gifts) do
		addPoint(points, isl.X + g[1], isl.Z + g[2])
	end
	-- casitas, bancos y munecos de la isla (cada casita ocupa unos 14 x 11 studs: se marcan varios puntos)
	for _, h in ipairs(IslaData.Houses) do
		for _, o in ipairs({ { 0, 0 }, { -4, -4 }, { 4, -4 }, { -4, 4 }, { 4, 4 } }) do
			addPoint(points, isl.X + h[1] + o[1], isl.Z + h[2] + o[2])
		end
	end
	for _, b in ipairs(IslaData.Benches) do
		addPoint(points, isl.X + b[1], isl.Z + b[2])
	end
	for _, sn in ipairs(IslaData.Snowmen) do
		addPoint(points, isl.X + sn[1], isl.Z + sn[2])
	end
	local P = TrainPath.Build(MapFeatures.Train)
	for _, station in ipairs(MapFeatures.Train.Stations) do
		local info = TrainPath.StationInfo(P, station.Id)
		addPoint(
			points,
			info.X + info.NX * MapFeatures.Train.PlatformOffset,
			info.Z + info.NZ * MapFeatures.Train.PlatformOffset
		)
	end
	return points
end

-- Carteles construidos: cualquier pieza con una SurfaceGui, a ras de suelo (no los de la torre flotante).
local function collectSigns(node: Instance, signs)
	for _, child in ipairs(node:GetChildren()) do
		if child.ClassName == "Part" then
			local hasGui = false
			for _, c in ipairs(child:GetChildren()) do
				if c.ClassName == "SurfaceGui" then
					hasGui = true
					break
				end
			end
			if hasGui then
				local cf = child.CFrame
				local look = cf.LookVector
				local len = math.sqrt(look.X * look.X + look.Z * look.Z)
				if len > 0.3 and cf.Position.Y < MapClear.MaxSignHeight then
					table.insert(signs, {
						X = cf.Position.X,
						Z = cf.Position.Z,
						NX = look.X / len,
						NZ = look.Z / len,
						Half = child.Size.X / 2,
					})
				end
			end
		end
		collectSigns(child, signs)
	end
end

-- Carteles y puntos del mapa ya construido (Arboles va el ultimo).
function Arboles.Targets(map: Instance): ({ any }, { any })
	local signs = {}
	collectSigns(map, signs)
	return signs, collectPoints()
end

-- Colocacion con reglas -------------------------------------------------------------------------------------------------

local function nearTrack(x: number, z: number): boolean
	local cfg = MapFeatures.Train
	local e = math.sqrt((x / cfg.A) ^ 2 + (z / cfg.B) ^ 2)
	return math.abs(1 - e) < 0.06
end

local function inCoinArea(x: number, z: number): boolean
	for _, zone in ipairs(Config.Zones) do
		local s = zone.Spawn
		local d = math.sqrt((x - zone.Center.X - s.OffsetX) ^ 2 + (z - zone.Center.Z - s.OffsetZ) ^ 2)
		if d > s.Min - 3 and d < s.Max + 3 then
			return true
		end
	end
	return false
end

-- Offsets de busqueda: primero donde estaba, luego en anillos cada vez mas anchos.
local function candidates(x: number, z: number)
	local list = { { x, z } }
	for dist = 4, 28, 4 do
		local steps = 12
		for k = 0, steps - 1 do
			local a = (k / steps) * math.pi * 2 + dist * 0.37
			table.insert(list, { x + math.cos(a) * dist, z + math.sin(a) * dist })
		end
	end
	return list
end

local function newPlacer(folder: Instance, signs, points, region: (number, number) -> boolean, keepPath: boolean)
	local placed = {}
	local report = Arboles.Report

	local function free(x: number, z: number, radius: number, original: boolean): boolean
		if not region(x, z) then
			return false
		end
		if MapClear.Blocked({ X = x, Z = z, R = radius }, signs, points) then
			return false
		end
		if original then
			return true -- el sitio de siempre solo se cambia si tapa algo; el resto de reglas son para los sitios nuevos
		end
		if keepPath and math.abs(z) < PATH_HALF_WIDTH and math.abs(x) > 20 and math.abs(x) < 185 then
			return false
		end
		if keepPath and (nearTrack(x, z) or inCoinArea(x, z)) then
			return false
		end
		for _, t in ipairs(placed) do
			if (t.X - x) ^ 2 + (t.Z - z) ^ 2 < (MIN_TREE_GAP + (t.R + radius) * 0.25) ^ 2 then
				return false
			end
		end
		return true
	end

	return function(x: number, z: number, s: number, light: boolean?)
		local radius = MapClear.TreeRadius(s)
		for index, spot in ipairs(candidates(x, z)) do
			if free(spot[1], spot[2], radius, index == 1) then
				Props.Pine(folder, Vector3.new(spot[1], 0, spot[2]), s, light)
				table.insert(placed, { X = spot[1], Z = spot[2], R = radius })
				report.Placed += 1
				if index > 1 then
					table.insert(
						report.Moved,
						{ From = { X = x, Z = z }, To = { X = spot[1], Z = spot[2] }, Scale = s }
					)
				end
				return
			end
		end
		table.insert(report.Removed, { X = x, Z = z, Scale = s })
	end
end

local function ring(place, rng: Random, center: Vector3, radius: number, count: number, avoid, skipPath: boolean)
	for i = 1, count do
		local angle = (i / count) * math.pi * 2 + rng:NextNumber(-0.04, 0.04)
		local x = center.X + math.cos(angle) * radius
		local z = center.Z + math.sin(angle) * radius
		local onPath = skipPath and math.abs(z) < PATH_HALF_WIDTH
		if not onPath and not (avoid and avoid(x, z)) then
			place(x, z, rng:NextNumber(1.1, 1.6), i % 2 == 0)
		end
	end
end

function Arboles.Build(root: Instance)
	Arboles.Report = { Moved = {}, Removed = {}, Placed = 0 }
	local signs, points = Arboles.Targets(root)
	local folder = Util.Folder(root, "Arboles")
	local rng = Random.new(99)
	local size = Config.Map.FloorSize
	local halfX = size.X / 2 - 12
	local halfZ = size.Z / 2 - 12

	local place = newPlacer(folder, signs, points, function(x, z)
		return math.abs(x) <= size.X / 2 - 8 and math.abs(z) <= size.Z / 2 - 8
	end, true)

	-- borde del mapa
	local step = 30
	for x = -halfX, halfX, step do
		for _, z in ipairs({ -halfZ, halfZ }) do
			place(x + rng:NextNumber(-4, 4), z + rng:NextNumber(-3, 3), rng:NextNumber(1.5, 2.1), x % 60 == 0)
		end
	end
	for z = -halfZ + step, halfZ - step, step do
		for _, x in ipairs({ -halfX, halfX }) do
			place(x + rng:NextNumber(-3, 3), z + rng:NextNumber(-4, 4), rng:NextNumber(1.5, 2.1), z % 60 == 0)
		end
	end

	-- anillos alrededor de las zonas
	local plaza = Config.ZoneById.Plaza.Center
	ring(place, rng, plaza, 72, 22, function(x, z)
		return math.abs(x) < 14 and z > 50 -- arco de entrada
	end, true)
	ring(place, rng, Config.ZoneById.Lago.Center, 59, 16, nil, true)
	ring(place, rng, Config.ZoneById.Taller.Center, 59, 16, nil, true)

	-- grupitos entre zonas (fuera del camino)
	for _, spot in ipairs({
		Vector3.new(-100, 0, 55),
		Vector3.new(100, 0, 55),
		Vector3.new(-100, 0, -55),
		Vector3.new(100, 0, -55),
		Vector3.new(0, 0, -105),
		Vector3.new(0, 0, 112),
	}) do
		for k = 1, 4 do
			local offset = Vector3.new(rng:NextNumber(-10, 10), 0, rng:NextNumber(-10, 10))
			local p = spot + offset
			place(p.X, p.Z, rng:NextNumber(0.9, 1.5), k % 2 == 0)
		end
	end

	-- isla de la Torre: un anillo de pinos dentro del muro (sin pasar por los carteles ni los portales)
	local isl = TowerData.Island
	local islandPlace = newPlacer(folder, signs, points, function(x, z)
		return (x - isl.X) ^ 2 + (z - isl.Z) ^ 2 <= (isl.WallRadius - 6) ^ 2
	end, false)
	local islandRng = Random.new(7)
	ring(islandPlace, islandRng, Vector3.new(isl.X, 0, isl.Z), 70, 22, nil, false)
	ring(islandPlace, islandRng, Vector3.new(isl.X, 0, isl.Z), 62, 12, nil, false)
end

return Arboles
