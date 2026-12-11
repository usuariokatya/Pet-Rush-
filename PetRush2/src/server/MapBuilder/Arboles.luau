-- Arboles.luau
-- Pinos nevados: una barrera a lo largo del borde del mapa, un anillo alrededor de cada
-- zona y unos grupitos sueltos. Solo el tronco colisiona (el follaje es decorativo).
--
-- Reglas para no estorbar:
--   · el camino (|z| < 12) y el arco de entrada (0, 68) quedan libres,
--   · nada dentro de los círculos de aparición de coleccionables (ver Config.Zones.Spawn),
--   · los anillos van fuera de ellos: Plaza r=72, Lago y Taller r=59.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(script.Parent.Util)
local Props = require(script.Parent.Props)

local Arboles = {}

local PATH_HALF_WIDTH = 12

local function ring(folder: Instance, rng: Random, center: Vector3, radius: number, count: number, avoid)
	for i = 1, count do
		local angle = (i / count) * math.pi * 2 + rng:NextNumber(-0.04, 0.04)
		local x = center.X + math.cos(angle) * radius
		local z = center.Z + math.sin(angle) * radius
		local onPath = math.abs(z) < PATH_HALF_WIDTH
		if not onPath and not (avoid and avoid(x, z)) then
			Props.Pine(folder, Vector3.new(x, 0, z), rng:NextNumber(1.1, 1.6), i % 2 == 0)
		end
	end
end

function Arboles.Build(root: Instance)
	local folder = Util.Folder(root, "Arboles")
	local rng = Random.new(99)
	local size = Config.Map.FloorSize
	local halfX = size.X / 2 - 12
	local halfZ = size.Z / 2 - 12

	-- borde del mapa
	local step = 30
	for x = -halfX, halfX, step do
		for _, z in ipairs({ -halfZ, halfZ }) do
			Props.Pine(
				folder,
				Vector3.new(x + rng:NextNumber(-4, 4), 0, z + rng:NextNumber(-3, 3)),
				rng:NextNumber(1.5, 2.1),
				x % 60 == 0
			)
		end
	end
	for z = -halfZ + step, halfZ - step, step do
		for _, x in ipairs({ -halfX, halfX }) do
			Props.Pine(
				folder,
				Vector3.new(x + rng:NextNumber(-3, 3), 0, z + rng:NextNumber(-4, 4)),
				rng:NextNumber(1.5, 2.1),
				z % 60 == 0
			)
		end
	end

	-- anillos alrededor de las zonas
	local plaza = Config.ZoneById.Plaza.Center
	ring(folder, rng, plaza, 72, 22, function(x, z)
		return math.abs(x) < 14 and z > 50 -- arco de entrada
	end)
	ring(folder, rng, Config.ZoneById.Lago.Center, 59, 16)
	ring(folder, rng, Config.ZoneById.Taller.Center, 59, 16)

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
			Props.Pine(folder, spot + offset, rng:NextNumber(0.9, 1.5), k % 2 == 0)
		end
	end
end

return Arboles
