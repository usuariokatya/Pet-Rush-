-- Lago.luau
-- Lago helado en el centro de la zona "Lago": hielo caminable, orilla de nieve,
-- grietas, destellos y un muelle de madera con farolillos.
--
-- Medidas (studs): hielo r=24 · orilla de nieve r=27 · muelle 12 x 4 en el lado oeste
-- (el de la llegada del camino). Todo lo sólido mide menos de 1.2 de alto, así que
-- las monedas que flotan sobre el lago nunca quedan dentro de nada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Theme = require(Shared:WaitForChild("Theme"))
local Util = require(script.Parent.Util)

local C = Theme.Colors
local M = Util.Mat

local Lago = {}

local ICE_RADIUS = 24
local BANK_RADIUS = 27

function Lago.Build(root: Instance)
	local folder = Util.Folder(root, "Lago")
	local center = Config.ZoneById.Lago.Center
	local rng = Random.new(21)

	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(center.X + x, y, center.Z + z)
	end

	-- orilla de nieve y hielo (los dos se pueden pisar)
	Util.Cylinder(folder, "OrillaNieve", BANK_RADIUS, 0.35, at(0, 0.175, 0), C.Snow, M.Snow, true)
	local ice = Util.Cylinder(folder, "Hielo", ICE_RADIUS, 0.2, at(0, 0.3, 0), C.Ice, M.Ice, true)
	ice.Reflectance = 0.15

	-- grietas: líneas finas y claras sobre el hielo
	for _ = 1, 7 do
		local a = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(3, ICE_RADIUS - 6)
		local start = Vector3.new(center.X + math.cos(a) * dist, 0.43, center.Z + math.sin(a) * dist)
		local heading = rng:NextNumber(0, math.pi * 2)
		local length = rng:NextNumber(5, 11)
		local finish = start + Vector3.new(math.cos(heading) * length, 0, math.sin(heading) * length)
		Util.Segment(folder, "Grieta", start, finish, 0.12, C.SnowShade, M.Plastic, false)
	end

	-- destellos
	for _ = 1, 14 do
		local a = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(1, ICE_RADIUS - 2)
		local pos = Vector3.new(center.X + math.cos(a) * dist, 0.42, center.Z + math.sin(a) * dist)
		Util.Cylinder(folder, "Destello", 0.45, 0.06, CFrame.new(pos), C.Ice, M.Neon, false)
	end

	-- muelle del lado oeste: tablones, pilotes y dos farolillos
	local dockX = -(ICE_RADIUS - 2) - 6
	Util.Part(folder, "Muelle", Vector3.new(14, 0.4, 4.2), at(dockX, 0.7, 0), C.WoodLight, M.Planks, true)
	for _, x in ipairs({ dockX - 6.2, dockX + 6.2 }) do
		for _, z in ipairs({ -1.8, 1.8 }) do
			Util.Cylinder(folder, "Pilote", 0.28, 1.6, at(x, 0.8, z), C.WoodDark, M.Wood, false)
		end
	end
	for _, z in ipairs({ -1.9, 1.9 }) do
		local lamp = Util.Ball(folder, "FarolilloMuelle", 0.8, at(dockX + 6.2, 1.9, z), C.WarmLight, M.Neon, false)
		Util.Light(lamp, C.WarmLight, 14, 0.9)
	end
	Util.Part(folder, "NieveMuelle", Vector3.new(13, 0.12, 1.2), at(dockX, 0.96, 1.2), C.Snow, M.Snow, false)
end

return Lago
