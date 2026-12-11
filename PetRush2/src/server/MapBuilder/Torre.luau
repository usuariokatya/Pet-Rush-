-- Torre.luau
-- Torre de 15 niveles en SU PROPIA ISLA (centro en shared/TowerData.luau). Aqui solo hay piezas FIJAS:
--   * la isla (suelo, roca, muro, cristales), el portal de ida junto a la Estacion Torre y el de vuelta en la isla,
--   * la entrada a nivel del suelo (pad, aro y haz de luz) y un cartel,
--   * 15 salas flotantes, una cada 40 studs: 16 plataformas en serpiente (salida, checkpoint, meta), una red de
--     seguridad translucida debajo y un aro de portal en la meta.
-- Lo que se MUEVE (plataformas que aparecen o van y vienen, bastones, viento) lo anima client/Tower.luau con la hora
-- compartida a partir de TowerData.Layout; el servidor valida con server/Tower.luau. Sin luces (rendimiento movil).
-- Piezas: unas 20 por nivel (~330 en total).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local TowerData = require(Shared:WaitForChild("TowerData"))
local IslaData = require(Shared:WaitForChild("IslaData"))
local Theme = require(Shared:WaitForChild("Theme"))
local Util = require(script.Parent.Util)
local Props = require(script.Parent.Props)

local C = Theme.Colors
local M = Util.Mat

local Torre = {}

local function rgb(c): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Mira horizontalmente de `from` hacia `to` (las SurfaceGui de los carteles salen por la cara frontal = direccion de mirada).
local function facing(from: Vector3, to: Vector3): CFrame
	return CFrame.lookAt(from, Vector3.new(to.X, from.Y, to.Z))
end

-- Isla: suelo con la cara de arriba en y = 0, roca por debajo y un muro nevado que impide caerse (mas alto que un salto).
local function buildIsland(parent: Instance)
	local isl = TowerData.Island
	local folder = Util.Folder(parent, "Isla")
	Util.Cylinder(folder, "Suelo", isl.Radius, 6, CFrame.new(isl.X, -3, isl.Z), C.Snow, M.Snow, true)
	-- roca colgando (decorativa, sin colision)
	local radius = isl.Radius - 14
	for i = 1, 4 do
		Util.Cylinder(
			folder,
			"Roca_" .. i,
			radius,
			16,
			CFrame.new(isl.X, -6 - 16 * (i - 0.5), isl.Z),
			if i % 2 == 0 then C.Stone else C.IceDeep,
			M.Slate,
			false
		)
		radius = radius * 0.62
	end
	-- muro nevado alrededor
	local segments = 28
	local center = Vector3.new(isl.X, 5, isl.Z)
	for i = 1, segments do
		local angle = (i / segments) * math.pi * 2
		local pos = Vector3.new(isl.X + math.cos(angle) * isl.WallRadius, 5, isl.Z + math.sin(angle) * isl.WallRadius)
		Util.Part(
			folder,
			"Muro_" .. i,
			Vector3.new(20, 10, 3.5),
			CFrame.lookAt(pos, Vector3.new(center.X, 5, center.Z)),
			C.SnowShade,
			M.Snow,
			true
		)
	end
	-- cristales de hielo alrededor de la torre (sin colision, solo decoracion)
	local count = 9
	for i = 1, count do
		local angle = (i / count) * math.pi * 2 + 0.3
		local r = 38 + (i % 3) * 5
		local x, z = isl.X + math.cos(angle) * r, isl.Z + math.sin(angle) * r
		if not (math.abs(x - TowerData.Arrival.X) < 20 and z > TowerData.Entrance.Z + 12) then
			local h = 7 + (i % 4) * 2.5
			Util.Part(
				folder,
				"Cristal_" .. i,
				Vector3.new(2.6, h, 2.6),
				CFrame.lookAt(Vector3.new(x, h / 2, z), Vector3.new(isl.X, h * 0.9, isl.Z)),
				C.Ice,
				M.Ice,
				false,
				0.25
			)
		end
	end
end

-- Decoracion: farolas calidas, lamparas que cambian de color (las anima client/IslaLuces.luau) y regalos grandes.
-- Posiciones y reglas en shared/IslaData.luau (relativas al centro de la isla).
local function buildDecor(parent: Instance)
	local isl = TowerData.Island
	local folder = Util.Folder(parent, "Decoracion")

	local lamps = Util.Folder(folder, "Farolas")
	for _, p in ipairs(IslaData.WarmLamps) do
		Props.LampPost(lamps, Vector3.new(isl.X + p[1], 0, isl.Z + p[2]), IslaData.WarmLampHeight)
	end

	-- Lamparas: la pieza "Globo" lleva la luz; el cliente le cambia el color con la hora compartida.
	local colors = Util.Folder(folder, "Lamparas")
	for i, p in ipairs(IslaData.ColorLamps) do
		local lamp = Util.Folder(colors, "Lampara_" .. i)
		local x, z = isl.X + p[1], isl.Z + p[2]
		local h = IslaData.ColorLampHeight
		Util.Cylinder(lamp, "Base", 1.1, 0.8, CFrame.new(x, 0.4, z), C.Charcoal, M.Metal, true)
		Util.Cylinder(lamp, "Poste", 0.22, h, CFrame.new(x, 0.8 + h / 2, z), C.Charcoal, M.Metal, false)
		local r, g, b = IslaData.LampRGB(i, 0)
		local globe = Util.Ball(lamp, "Globo", 2.4, CFrame.new(x, h + 1.8, z), Color3.new(r, g, b), M.Neon, false)
		Util.Light(globe, Color3.new(r, g, b), 28, 1.4)
		Util.Cylinder(lamp, "Tapa", 0.9, 0.3, CFrame.new(x, h + 3.2, z), C.Charcoal, M.Metal, false)
		Util.Cylinder(lamp, "Nieve", 0.75, 0.25, CFrame.new(x, h + 3.45, z), C.Snow, M.Snow, false)
	end

	-- Regalos grandes y de colores (solo decoracion)
	local gifts = Util.Folder(folder, "Regalos")
	for _, g in ipairs(IslaData.Gifts) do
		local size = g[3]
		Props.Gift(
			gifts,
			Vector3.new(isl.X + g[1], 0, isl.Z + g[2]),
			g[4],
			Vector3.new(size, size, size),
			C[g[5]],
			C[g[6]]
		)
	end
end

-- Portal: pad, aro y haz de luz; el aviso de proximidad lo anade server/Tower.luau a "Pad".
local function buildPortal(
	parent: Instance,
	name: string,
	x: number,
	z: number,
	text: string,
	lookAtPoint: Vector3,
	color: Color3
)
	local folder = Util.Folder(parent, name)
	Util.Cylinder(folder, "Pad", 5, 0.6, CFrame.new(x, 0.3, z), C.Stone, M.Slate, true)
	Util.Cylinder(folder, "Aro", 4.4, 0.2, CFrame.new(x, 0.7, z), color, M.Neon, false)
	Util.Part(folder, "Haz", Vector3.new(7, 14, 7), CFrame.new(x, 7.6, z), color, M.Neon, false, 0.8)
	for _, dx in ipairs({ -5.4, 5.4 }) do
		Util.Part(folder, "Poste", Vector3.new(0.9, 9, 0.9), CFrame.new(x + dx, 4.5, z), C.WoodDark, M.Wood, true)
	end
	Util.Sign(
		folder,
		"Cartel",
		Vector3.new(11.8, 2.6, 0.4),
		facing(Vector3.new(x, 9.8, z), lookAtPoint),
		text,
		C.Snow,
		C.WoodDark,
		M.Planks
	)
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
	-- El cartel mira hacia donde llegas (el sur de la isla), no hacia la torre.
	Util.Sign(
		folder,
		"Cartel",
		Vector3.new(11, 2.6, 0.4),
		facing(Vector3.new(e.X, 5.4, e.Z + 5.2), Vector3.new(TowerData.Arrival.X, 5.4, TowerData.Arrival.Z)),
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
	local arrival = Vector3.new(TowerData.Arrival.X, 4, TowerData.Arrival.Z)
	pcall(buildIsland, folder)
	local okDecor, errDecor = pcall(buildDecor, folder)
	if not okDecor then
		warn("[PetRush] Torre: decoracion de la isla: " .. tostring(errDecor))
	end
	buildEntrance(folder)
	-- Portal de ida (mapa principal, junto a la Estacion Torre; el cartel mira a la estacion) y de vuelta (isla)
	local pin, pout = TowerData.PortalIn, TowerData.PortalOut
	buildPortal(
		folder,
		"Portal_Ida",
		pin.X,
		pin.Z,
		"ISLA DE LA TORRE",
		Vector3.new(pin.X, 4, pin.Z + 40),
		rgb({ 120, 200, 255 })
	)
	buildPortal(
		folder,
		"Portal_Vuelta",
		pout.X,
		pout.Z,
		"VOLVER A LA PLAZA",
		arrival + Vector3.new(0, 0, 0),
		rgb({ 255, 170, 120 })
	)
	for level = 1, TowerData.Levels do
		local ok, err = pcall(buildLevel, folder, level)
		if not ok then
			warn("[PetRush] Torre: error al construir el nivel " .. level .. ": " .. tostring(err))
		end
	end
end

return Torre
