-- MapBuilder/init.luau
-- Construye todo el mapa navideño. Cada zona vive en su propio módulo de esta carpeta:
--   Plaza · Camino · Casitas · Lago · Taller · Arboles · Nieve · Tren · Torre · Juegos · Atmosphere
-- (Util y Props son piezas compartidas; las medidas están en docs/MAPA.md).
--
-- Si un módulo de zona falla, se avisa con warn() y el resto del mapa se construye igual.
-- Devuelve la carpeta "PetRushMap". Collectibles.Start(map) necesita su subcarpeta "Collectibles".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Theme = require(Shared:WaitForChild("Theme"))
local Util = require(script.Util)

local C = Theme.Colors
local M = Util.Mat

local MapBuilder = {}

-- Orden: primero lo grande; Arboles va el ULTIMO porque mira los carteles ya construidos para no taparlos.
local ZONE_MODULES = { "Plaza", "Camino", "Casitas", "Lago", "Taller", "Nieve", "Tren", "Torre", "Juegos", "Arboles" }

local BARRIER_HEIGHT = 80

local function buildFloor(map: Instance)
	local size = Config.Map.FloorSize
	Util.Part(map, "Suelo", size, CFrame.new(0, -size.Y / 2, 0), C.Snow, M.Snow, true)

	-- disco de color suave bajo cada zona (apenas 0.1 sobre el suelo, sin colisión)
	for _, zone in ipairs(Config.Zones) do
		Util.Cylinder(
			map,
			"Terreno_" .. zone.Id,
			zone.Radius,
			0.1,
			CFrame.new(zone.Center.X, 0.05, zone.Center.Z),
			zone.GroundColor,
			M.Snow,
			false
		)
	end
end

-- Cuatro muros invisibles para que nadie salga del mapa.
local function buildBarriers(map: Instance)
	local size = Config.Map.FloorSize
	local folder = Util.Folder(map, "Limites")
	local halfX, halfZ = size.X / 2, size.Z / 2
	local walls = {
		{ Vector3.new(size.X, BARRIER_HEIGHT, 2), Vector3.new(0, BARRIER_HEIGHT / 2, -halfZ - 1) },
		{ Vector3.new(size.X, BARRIER_HEIGHT, 2), Vector3.new(0, BARRIER_HEIGHT / 2, halfZ + 1) },
		{ Vector3.new(2, BARRIER_HEIGHT, size.Z), Vector3.new(-halfX - 1, BARRIER_HEIGHT / 2, 0) },
		{ Vector3.new(2, BARRIER_HEIGHT, size.Z), Vector3.new(halfX + 1, BARRIER_HEIGHT / 2, 0) },
	}
	for _, wall in ipairs(walls) do
		Util.Part(folder, "Muro", wall[1], CFrame.new(wall[2]), C.Snow, M.Plastic, true, 1)
	end
end

local function buildSpawn(map: Instance)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Size = Vector3.new(10, 0.4, 10)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0 -- sin escudo de reaparición
	spawn.Transparency = 1
	spawn.CanCollide = true
	spawn.TopSurface = Enum.SurfaceType.Smooth
	-- mira hacia el árbol (centro de la Plaza)
	local position = Vector3.new(Config.Map.SpawnPosition.X, 0.2, Config.Map.SpawnPosition.Z)
	spawn.CFrame = CFrame.lookAt(position, Vector3.new(0, 0.2, 0))
	spawn.Parent = map
end

local function buildZoneSigns(map: Instance)
	local folder = Util.Folder(map, "Carteles")
	for _, zone in ipairs(Config.Zones) do
		Util.ZoneBillboard(folder, zone.Entrance, zone)
	end
end

function MapBuilder.Build(): Folder
	local previous = workspace:FindFirstChild("PetRushMap")
	if previous then
		previous:Destroy()
	end

	local map = Instance.new("Folder")
	map.Name = "PetRushMap"

	buildFloor(map)
	buildBarriers(map)

	for _, name in ipairs(ZONE_MODULES) do
		local ok, err = pcall(function()
			require(script[name]).Build(map)
		end)
		if not ok then
			warn(("[PetRush] No se pudo construir '%s': %s"):format(name, tostring(err)))
		end
	end

	local ok, err = pcall(buildZoneSigns, map)
	if not ok then
		warn("[PetRush] No se pudieron crear los carteles de zona: " .. tostring(err))
	end

	buildSpawn(map)
	Util.Folder(map, "Collectibles")

	local okAmbient, errAmbient = pcall(function()
		require(script.Atmosphere).Apply()
	end)
	if not okAmbient then
		warn("[PetRush] No se pudo aplicar el ambiente: " .. tostring(errAmbient))
	end

	map.Parent = workspace
	return map
end

return MapBuilder
