-- Torre.luau
-- Torre de 15 niveles en SU PROPIA ISLA (centro en shared/TowerData.luau). Aqui solo hay piezas FIJAS:
--   * la isla (suelo, roca, muro, cristales), el portal de ida junto a la Estacion Torre y el de vuelta en la isla,
--   * la entrada a nivel del suelo (pad, aro y haz de luz) y un cartel,
--   * decoracion con el estilo de la Plaza y el Lago (casitas, bancos, munecos de nieve, regalos, 3 luces),
--   * la MONTANA DULCE y el Camino de Dulces: los niveles 1 a 3 (mundo 1) son un camino en espiral (shared/TowerPath),
--   * los niveles 4 a 15 siguen siendo salas flotantes (una cada 40 studs: 16 plataformas en serpiente, red de
--     seguridad translucida debajo y aro de portal en la meta) hasta que se rehagan mundo a mundo.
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
local Casitas = require(script.Parent.Casitas)
local TowerPath = require(Shared:WaitForChild("TowerPath"))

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
		local m = TowerPath.Mountain
		local dm = math.sqrt((x - (isl.X + m.X)) ^ 2 + (z - (isl.Z + m.Z)) ^ 2)
		local free = dm > m.Radius + m.Wiggle + 9
		for _, h in ipairs(IslaData.Houses) do
			if math.sqrt((x - isl.X - h[1]) ^ 2 + (z - isl.Z - h[2]) ^ 2) < IslaData.HouseRadius + 4 then
				free = false
			end
		end
		for _, g in ipairs(IslaData.Gifts) do
			if math.sqrt((x - isl.X - g[1]) ^ 2 + (z - isl.Z - g[2]) ^ 2) < 9 then
				free = false
			end
		end
		for _, group in ipairs({ IslaData.WarmLamps, IslaData.ColorLamps, IslaData.Benches, IslaData.Snowmen }) do
			for _, q in ipairs(group) do
				if math.sqrt((x - isl.X - q[1]) ^ 2 + (z - isl.Z - q[2]) ^ 2) < 8 then
					free = false
				end
			end
		end
		if free and not (math.abs(x - TowerData.Arrival.X) < 20 and z > TowerData.Entrance.Z + 12) then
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

-- Decoracion con el estilo de la Plaza y el Lago: casitas, bancos, munecos de nieve y regalos (los mismos
-- constructores que el mapa principal), mas 2 farolas calidas y 1 lampara que cambia de color (client/IslaLuces.luau).
-- Posiciones y reglas en shared/IslaData.luau (relativas al centro de la isla).
local function buildDecor(parent: Instance)
	local isl = TowerData.Island
	local folder = Util.Folder(parent, "Decoracion")

	local lamps = Util.Folder(folder, "Farolas")
	for _, p in ipairs(IslaData.WarmLamps) do
		Props.LampPost(lamps, Vector3.new(isl.X + p[1], 0, isl.Z + p[2]), IslaData.WarmLampHeight)
	end

	-- Lampara de color: la pieza "Globo" lleva la luz; el cliente le cambia el color con la hora compartida.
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

	-- Casitas del Lago (sin luz en la ventana: el presupuesto de luces es de 3)
	local houses = Util.Folder(folder, "Casitas")
	for _, h in ipairs(IslaData.Houses) do
		local pos = Vector3.new(isl.X + h[1], 0, isl.Z + h[2])
		Casitas.House(houses, CFrame.lookAt(pos, Vector3.new(isl.X, 0, pos.Z)), h[3], false)
	end

	local props = Util.Folder(folder, "Adornos")
	for _, b in ipairs(IslaData.Benches) do
		Props.Bench(props, Vector3.new(isl.X + b[1], 0, isl.Z + b[2]), b[3])
	end
	for _, s in ipairs(IslaData.Snowmen) do
		local x, z = isl.X + s[1], isl.Z + s[2]
		Props.Snowman(props, Vector3.new(x, 0, z), s[3], math.atan2(-(x - isl.X), -(z - isl.Z - 10)))
	end

	-- Regalos de colores (solo decoracion)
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

-- Montana dulce: cono nevado de anillos apilados (sin colision) con franjas rojas, en el centro de la espiral.
local function buildMountain(parent: Instance)
	local isl = TowerData.Island
	local m = TowerPath.Mountain
	local x, z = isl.X + m.X, isl.Z + m.Z
	local folder = Util.Folder(parent, "Montana")
	local step = 14
	local count = math.ceil(m.Height / step)
	for i = 1, count do
		local y0 = (i - 1) * step
		local r = TowerPath.MountainRadius(y0 + step / 2)
		Util.Cylinder(
			folder,
			"Anillo_" .. i,
			r,
			step,
			CFrame.new(x, y0 + step / 2, z),
			if i % 2 == 0 then C.Snow else C.SnowShade,
			M.Snow,
			false
		)
		if i % 2 == 1 then
			Util.Cylinder(
				folder,
				"Franja_" .. i,
				r + 0.35,
				1.2,
				CFrame.new(x, y0 + step - 0.6, z),
				C.Red,
				M.Plastic,
				false
			)
		end
	end
	-- estrella en la cima (neon: no cuesta luz)
	Util.Ball(folder, "Estrella", 7, CFrame.new(x, m.Height + 3, z), C.Gold, M.Neon, false)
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
	-- haz de luz corto que marca la entrada (una sola pieza translucida)
	local top = 40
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

-- Camino de Dulces ---------------------------------------------------------------------------------------------------
-- Plataformas con el estilo del anden de la Plaza (adoquin crema con borde rojo); las que se mueven o aparecen llevan
-- color propio (el cliente anima solo la pieza "P<n>", por eso no llevan borde aparte).
local PATH_COLORS = {
	Sink = "Pink",
	Blink = "Mint",
	Slide = "Blue",
	Conveyor = "Charcoal",
}

local function pathPlatform(folder: Instance, p, info)
	local thickness = TowerData.Thickness
	local cy = p.Y - thickness / 2
	local cf = CFrame.new(p.X, cy, p.Z) * CFrame.Angles(0, p.Yaw or 0, 0)
	local round = p.Shape == "Round"
	local part
	if p.Kind == "Trampoline" then
		local name = "Trampolin_" .. p.Index
		if round then
			part = Util.Cylinder(folder, name, p.SX / 2, thickness, cf, rgb(info.Accent), M.Neon, true)
		else
			part = Util.Part(folder, name, Vector3.new(p.SX, thickness, p.SZ), cf, rgb(info.Accent), M.Neon, true)
		end
		return part
	end

	local name = "P" .. p.Index
	local moving = p.Blink ~= nil or p.Move ~= nil
	local color, material = C.Cream, M.Cobble
	if p.Role ~= "Normal" then
		material = M.Cobble
	elseif p.Ice then
		color, material = C.Ice, M.Ice
	elseif PATH_COLORS[p.Kind] then
		color = C[PATH_COLORS[p.Kind]]
		material = if p.Kind == "Conveyor" then M.Metal else M.Plastic
	end
	if round then
		part = Util.Cylinder(folder, name, p.SX / 2, thickness, cf, color, material, true)
	else
		part = Util.Part(folder, name, Vector3.new(p.SX, thickness, p.SZ), cf, color, material, true)
	end
	if p.Ice then
		pcall(function()
			part.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 1)
		end)
	end
	if p.Conveyor then
		part.AssemblyLinearVelocity = Vector3.new(p.Conveyor.X, 0, p.Conveyor.Z)
	end

	if not moving then
		-- borde de color bajo la plataforma (como el anden): rojo; dorado en salida y meta
		local rimColor = if p.Role == "Start" or p.Role == "Goal" then C.Gold else C.Red
		local rcf = CFrame.new(p.X, p.Y - thickness - 0.2, p.Z) * CFrame.Angles(0, p.Yaw or 0, 0)
		if round then
			Util.Cylinder(folder, "Borde_" .. p.Index, p.SX / 2 + 0.4, 0.5, rcf, rimColor, M.Plastic, false)
		else
			Util.Part(
				folder,
				"Borde_" .. p.Index,
				Vector3.new(p.SX + 0.8, 0.5, p.SZ + 0.8),
				rcf,
				rimColor,
				M.Plastic,
				false
			)
		end
	end
	-- aro de luz neon en los puntos de descanso, la salida y la meta (neon: sin luz real)
	if p.Role ~= "Normal" then
		Util.Cylinder(
			folder,
			"Aro_" .. p.Index,
			p.SX / 2 - 0.8,
			0.12,
			CFrame.new(p.X, p.Y + 0.07, p.Z),
			rgb(info.Accent),
			M.Neon,
			false
		)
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

-- Un nivel del Camino de Dulces: plataformas en espiral, bancos en los puntos de descanso, cartel de salida y meta.
local function buildPathLevel(parent: Instance, level: number)
	local info = TowerData.Info[level]
	local layout = TowerData.Layout(level)
	local folder = Util.Folder(parent, "Nivel_" .. level)
	local m = TowerPath.Mountain
	local mx, mz = TowerData.Island.X + m.X, TowerData.Island.Z + m.Z

	for _, p in ipairs(layout.Platforms) do
		pathPlatform(folder, p, info)
		if p.Role == "Checkpoint" then
			-- banco como los de la Plaza, en el lado de fuera del descanso, mirando hacia la montana
			local cx, cz = math.cos(p.Theta), math.sin(p.Theta)
			Props.Bench(folder, Vector3.new(p.X + cx * 2.4, p.Y, p.Z + cz * 2.4), math.pi / 2 - p.Theta)
		end
	end

	-- Cartel de salida (flota alto: no se puede golpear saltando). El del primer nivel mira a la llegada.
	local s = layout.Start
	local from = Vector3.new(s.X, s.Y + 9, s.Z)
	local toward = if level == 1
		then Vector3.new(TowerData.Arrival.X, from.Y, TowerData.Arrival.Z)
		else Vector3.new(from.X + (s.X - mx), from.Y, from.Z + (s.Z - mz))
	Util.Sign(
		folder,
		"Cartel",
		Vector3.new(12, 2.4, 0.3),
		facing(from, toward),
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
	local okMountain, errMountain = pcall(buildMountain, folder)
	if not okMountain then
		warn("[PetRush] Torre: montana: " .. tostring(errMountain))
	end
	for level = 1, TowerData.Levels do
		local build = if level <= TowerPath.Built then buildPathLevel else buildLevel
		local ok, err = pcall(build, folder, level)
		if not ok then
			warn("[PetRush] Torre: error al construir el nivel " .. level .. ": " .. tostring(err))
		end
	end
end

return Torre
