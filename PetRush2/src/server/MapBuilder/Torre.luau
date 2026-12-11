-- Torre.luau
-- Torre de 15 niveles junto a la estacion "Torre" (centro en shared/TowerData.luau). Aqui solo hay piezas FIJAS:
--   * la entrada a nivel del suelo (pad, aro y haz de luz que se ve desde lejos) y un cartel,
--   * 15 salas flotantes, una cada 40 studs: 16 plataformas en serpiente (salida, checkpoint, meta), una red de
--     seguridad translucida debajo y un aro de portal en la meta.
-- Lo que se MUEVE (plataformas que aparecen o van y vienen, bastones, viento) lo anima client/Tower.luau con la hora
-- compartida a partir de TowerData.Layout; el servidor valida con server/Tower.luau. Sin luces (rendimiento movil).
-- Piezas: unas 20 por nivel (~330 en total).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local TowerData = require(Shared:WaitForChild("TowerData"))
local Theme = require(Shared:WaitForChild("Theme"))
local Util = require(script.Parent.Util)

local C = Theme.Colors
local M = Util.Mat

local Torre = {}

local function rgb(c): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function buildEntrance(parent: Instance)
	local e = TowerData.Entrance
	local folder = Util.Folder(parent, "Entrada_Torre")
	-- "Entrada" es la pieza a la que client/Tower.luau pone el aviso "Subir a la Torre".
	Util.Part(folder, "Entrada", Vector3.new(12, 0.6, 12), CFrame.new(e.X, 0.3, e.Z), C.Stone, M.Slate, true)
	Util.Cylinder(folder, "Aro", 6.5, 0.2, CFrame.new(e.X, 0.7, e.Z), rgb({ 255, 215, 90 }), M.Neon, false)
	-- haz de luz hasta la cima (una sola pieza translucida)
	local top = TowerData.BaseOf(TowerData.Levels) + 30
	Util.Part(
		folder,
		"Haz",
		Vector3.new(2.4, top, 2.4),
		CFrame.new(e.X, top / 2, e.Z),
		rgb({ 255, 225, 120 }),
		M.Neon,
		false,
		0.65
	)
	for _, dx in ipairs({ -5.2, 5.2 }) do
		Util.Part(
			folder,
			"Poste",
			Vector3.new(0.9, 5, 0.9),
			CFrame.new(e.X + dx, 2.8, e.Z + 5.2),
			C.WoodDark,
			M.Wood,
			true
		)
	end
	Util.Sign(
		folder,
		"Cartel",
		Vector3.new(11, 2.6, 0.4),
		CFrame.new(e.X, 5.4, e.Z + 5.2),
		"TORRE - 15 NIVELES",
		C.Snow,
		C.WoodDark,
		M.Planks
	)
end

local function platformColor(p, info)
	if p.Role ~= "Normal" then
		return rgb(info.Accent)
	end
	if p.Kind == "Trampoline" then
		return rgb(info.Accent)
	end
	return rgb(info.Color)
end

local function buildPlatform(folder: Instance, p, info)
	local color = platformColor(p, info)
	local name = if p.Kind == "Trampoline" then "Trampolin_" .. p.Index else "P" .. p.Index
	local material = M.Plastic
	if p.Ice then
		material = M.Ice
	elseif p.Kind == "Trampoline" then
		material = M.Neon
	elseif p.Role ~= "Normal" then
		material = M.Neon
	elseif p.Kind == "Conveyor" then
		material = M.Metal
	end
	local part
	local cy = p.Y - TowerData.Thickness / 2
	if p.Shape == "Round" then
		part =
			Util.Cylinder(folder, name, p.SX / 2, TowerData.Thickness, CFrame.new(p.X, cy, p.Z), color, material, true)
	else
		part = Util.Part(
			folder,
			name,
			Vector3.new(p.SX, TowerData.Thickness, p.SZ),
			CFrame.new(p.X, cy, p.Z),
			color,
			material,
			true
		)
	end
	if p.Ice then
		-- Casi sin rozamiento: se resbala (hace falta probarlo en Studio).
		pcall(function()
			part.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 1)
		end)
	end
	if p.Conveyor then
		part.AssemblyLinearVelocity = Vector3.new(p.Conveyor.X, 0, p.Conveyor.Z)
	end
	return part
end

local function buildLevel(parent: Instance, level: number)
	local info = TowerData.Info[level]
	local layout = TowerData.Layout(level)
	local folder = Util.Folder(parent, "Nivel_" .. level)

	for _, p in ipairs(layout.Platforms) do
		buildPlatform(folder, p, info)
	end

	-- Red de seguridad: translucida y solida. Si caes, aterrizas en ella y el servidor te devuelve al checkpoint.
	local net = layout.Net
	Util.Part(
		folder,
		"Red",
		Vector3.new(net.Size, 1, net.Size),
		CFrame.new(net.X, net.Y - 0.5, net.Z),
		rgb(info.Color),
		M.Glass,
		true,
		0.6
	)

	-- Cartel de salida (flota alto: no se puede golpear saltando).
	local s = layout.Start
	Util.Sign(
		folder,
		"Cartel",
		Vector3.new(12, 2.4, 0.3),
		CFrame.new(s.X, s.Y + 9, s.Z + 5.2),
		string.format("Nivel %d: %s", level, info.Name),
		C.Snow,
		rgb(info.Accent),
		M.Plastic
	)

	-- Portal de la meta: aro y haz.
	local g = layout.Goal
	Util.Cylinder(folder, "Portal", 4.4, 0.25, CFrame.new(g.X, g.Y + 0.15, g.Z), rgb({ 255, 255, 255 }), M.Neon, false)
	Util.Part(
		folder,
		"HazMeta",
		Vector3.new(1.4, 14, 1.4),
		CFrame.new(g.X, g.Y + 7, g.Z),
		rgb(info.Accent),
		M.Neon,
		false,
		0.55
	)
end

function Torre.Build(map: Instance)
	local folder = Util.Folder(map, "Torre")
	buildEntrance(folder)
	for level = 1, TowerData.Levels do
		local ok, err = pcall(buildLevel, folder, level)
		if not ok then
			warn("[PetRush] Torre: error al construir el nivel " .. level .. ": " .. tostring(err))
		end
	end
end

return Torre
