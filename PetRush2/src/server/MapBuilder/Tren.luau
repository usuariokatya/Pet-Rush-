-- Tren.luau
-- Vía y estaciones del Expreso Estrella. El TREN en sí no se construye aquí: lo crean y lo mueven los clientes
-- (client/Train.luau) a partir de la hora compartida. Aquí solo hay piezas FIJAS y baratas:
--   * una vía ovalada con traviesas y raíles (sin colisión: se puede cruzar andando),
--   * 4 estaciones con andén (colisiona), tejadillo, farolillos y un cartel por cada lado
--     cuyo texto actualiza el cliente ("Próximo tren en N s").
-- server/Train.luau añade el ProximityPrompt al andén "Anden" de cada estación.
--
-- Medidas: óvalo de 275 x 125 studs (MapFeatures.Train). Piezas: ~100 traviesas, ~200 raíles
-- y unas 20 por estación.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Theme = require(Shared:WaitForChild("Theme"))
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))
local TrainPath = require(Shared:WaitForChild("TrainPath"))
local Util = require(script.Parent.Util)

local C = Theme.Colors
local M = Util.Mat

local Tren = {}

local GAUGE = 2.2 -- separación entre raíles
local SEGMENT = 14 -- studs de vía entre dos traviesas

local function buildTrack(folder: Instance, P)
	local cfg = P.Cfg
	local count = math.floor(P.Length / SEGMENT)
	local y = cfg.Y
	for i = 0, count - 1 do
		local s0 = i * P.Length / count
		local s1 = (i + 1) * P.Length / count
		local x0, z0, dx0, dz0 = TrainPath.Position(P, s0)
		local x1, z1, dx1, dz1 = TrainPath.Position(P, s1)
		-- raíles: segmentos rectos entre dos puntos, desplazados a cada lado de la vía
		for _, side in ipairs({ -1, 1 }) do
			local o = side * GAUGE / 2
			Util.Segment(
				folder,
				"Riel",
				Vector3.new(x0 + -dz0 * o, y + 0.45, z0 + dx0 * o),
				Vector3.new(x1 + -dz1 * o, y + 0.45, z1 + dx1 * o),
				0.3,
				C.Stone,
				M.Metal,
				false
			)
		end
		-- traviesa perpendicular a la marcha
		Util.Part(
			folder,
			"Traviesa",
			Vector3.new(GAUGE + 1.6, 0.25, 1.1),
			CFrame.lookAt(Vector3.new(x0, y + 0.15, z0), Vector3.new(x0 + dx0, y + 0.15, z0 + dz0)),
			C.WoodDark,
			M.Planks,
			false
		)
	end
end

local function buildStation(parent: Instance, P, station)
	local cfg = P.Cfg
	local info = TrainPath.StationInfo(P, station.Id)
	local folder = Util.Folder(parent, "Estacion_" .. station.Id)
	local y = cfg.Y

	local forward = Vector3.new(info.DX, 0, info.DZ)
	local outward = Vector3.new(info.NX, 0, info.NZ)
	local center = Vector3.new(info.X, y, info.Z) + outward * cfg.PlatformOffset
	local look = CFrame.lookAt(center, center + forward) -- -Z local = sentido de marcha

	-- Andén (colisiona; 0.9 de alto, se sube de un paso)
	Util.Part(folder, "Anden", Vector3.new(8, 0.9, 22), look * CFrame.new(0, 0.45, 0), C.Cream, M.Cobble, true)
	-- Borde rojo y dorado junto a la vía
	Util.Part(folder, "Borde", Vector3.new(0.5, 0.2, 22), look * CFrame.new(-3.75, 0.95, 0), C.Red, M.Plastic, false)

	-- Tejadillo sobre 4 postes
	for _, ox in ipairs({ -3, 3 }) do
		for _, oz in ipairs({ -8, 8 }) do
			Util.Part(
				folder,
				"Poste",
				Vector3.new(0.5, 6, 0.5),
				look * CFrame.new(ox, 0.9 + 3, oz),
				C.WoodDark,
				M.Planks,
				false
			)
		end
	end
	Util.Part(folder, "Techo", Vector3.new(9.5, 0.6, 20), look * CFrame.new(0, 7.2, 0), C.Red, M.Plastic, false)
	Util.Part(folder, "NieveTecho", Vector3.new(9.7, 0.4, 20.2), look * CFrame.new(0, 7.7, 0), C.Snow, M.Snow, false)

	-- Farolillos cálidos bajo el techo
	for _, oz in ipairs({ -6, 6 }) do
		Util.LightAnchor(folder, (look * CFrame.new(0, 6.4, oz)).Position, C.WarmLight, 16, 1.2)
	end

	-- Carteles por los dos lados (el cliente escribe el texto con la cuenta atrás)
	local signAt = look * CFrame.new(0, 4.6, 0)
	local toTrack = CFrame.lookAt(signAt.Position, signAt.Position - outward) -- mira hacia la vía
	local toOut = CFrame.lookAt(signAt.Position, signAt.Position + outward) -- mira hacia fuera
	Util.Sign(
		folder,
		"Letrero_" .. station.Id,
		Vector3.new(8.4, 2.2, 0.3),
		toTrack * CFrame.new(0, 0, 0.2),
		station.Name,
		C.Gold,
		C.Pine,
		M.Planks
	)
	Util.Sign(
		folder,
		"Letrero_" .. station.Id,
		Vector3.new(8.4, 2.2, 0.3),
		toOut * CFrame.new(0, 0, 0.2),
		station.Name,
		C.Gold,
		C.Pine,
		M.Planks
	)
end

function Tren.Build(map: Instance)
	local P = TrainPath.Build(MapFeatures.Train)
	local folder = Util.Folder(map, "Tren")
	local track = Util.Folder(folder, "Via")
	buildTrack(track, P)
	local stations = Util.Folder(folder, "Estaciones")
	for _, station in ipairs(MapFeatures.Train.Stations) do
		buildStation(stations, P, station)
	end
end

return Tren
