-- TowerData.luau
-- Datos y geometria PURA (sin Roblox) de la Torre de 15 niveles. Servidor, cliente y tests usan lo mismo:
--   * Info: nombre, tema, mecanica, dificultad y ventaja de cada nivel.
--   * Layout(n): plataformas, checkpoint, meta, peligros, viento y red de seguridad de un nivel (determinista).
--   * Funciones de tiempo (aparecer/desaparecer, vaiven, pendulos, giros, viento) que dependen SOLO de la hora
--     compartida (workspace:GetServerTimeNow()): todos los clientes ven lo mismo y no viaja nada por la red.
--   * Permanent(level): ventajas permanentes que se derivan del nivel maximo completado (sin guardar nada mas).
-- Ninguna ventaja se compra con Robux. El texto va sin simbolos raros (tools/revisar_glifos.py).
-- Los puntos son tablas { X, Y, Z }.

local TowerPath = require(script.Parent.TowerPath)

local TowerData = {}

TowerData.Levels = 15

-- Colocacion: la Torre vive en su propia ISLA, muy lejos del suelo principal (que llega hasta x = 300) ---------------
-- Se llega con el portal junto a la Estacion Torre (PortalIn) y se vuelve a la Plaza con el portal de la isla
-- (PortalOut). Las zonas reservadas para la batalla de nieve (Y 1200, Z -2400) y la isla tycoon (Y 1800, Z 2400)
-- estan en MapFeatures.Reserved; la isla de la Torre esta a mas de 2.500 studs de las dos.
TowerData.Island = { X = 1500, Z = 0, Radius = 88, WallRadius = 83 } -- suelo de la isla: cara de arriba en y = 0
TowerData.Center = { X = 1500, Z = 0 } -- centro de todas las salas (cada una flota sobre la anterior)
TowerData.Entrance = { X = 1500, Z = 6 } -- plataforma de entrada, a nivel del suelo de la isla
TowerData.Arrival = { X = 1500, Y = 4, Z = 42 } -- donde apareces al cruzar el portal de ida
TowerData.PortalIn = { X = 150, Z = -130 } -- portal de ida, en el mapa principal junto a la Estacion Torre
TowerData.PortalOut = { X = 1474, Z = 36 } -- portal de vuelta, en la isla
TowerData.PlazaReturn = { X = 0, Y = 4, Z = 60 } -- la Plaza (junto al arco de entrada)
TowerData.PortalDistance = 18 -- distancia maxima al portal para usarlo (el servidor la comprueba)
TowerData.VoidY = -30 -- por debajo de esto, en la isla y sin carrera, vuelves a la llegada
TowerData.BaseY = 30 -- altura de la cara de arriba de la plataforma de salida del nivel 1
TowerData.LevelHeight = 40 -- separacion vertical entre niveles
TowerData.RoomSize = 48 -- lado de la red de seguridad de cada sala
TowerData.NetDrop = 10 -- la red esta a base - NetDrop (cara de arriba)
TowerData.FallBelow = 3 -- el personaje (HumanoidRootPart) por debajo de base - FallBelow = ha caido

-- Plataformas ---------------------------------------------------------------------------------------------
TowerData.Thickness = 1.2
TowerData.Pitch = 12 -- distancia entre centros de plataformas contiguas
TowerData.PadSize = 11 -- salida, checkpoint y meta
TowerData.StandHeight = 3.5 -- altura de la HumanoidRootPart sobre la cara de arriba
TowerData.Platforms = 16 -- 4 x 4 recorridas en serpiente
TowerData.CheckpointIndex = 8
local XS = { -18, -6, 6, 18 }
local ZS = { 18, 6, -6, -18 }

-- Reglas que valida el servidor ---------------------------------------------------------------------------
TowerData.CheckRadius = 5.5 -- distancia horizontal para tocar un checkpoint o la meta
TowerData.CheckHeight = 7 -- diferencia de altura admitida
TowerData.MaxSpeed = 90 -- studs/s horizontales: por encima es teletransporte
TowerData.RunSpeedCap = 40 -- velocidad maxima razonable, solo para calcular el tiempo minimo de un nivel
TowerData.MinSecondsFloor = 6
TowerData.TickSeconds = 0.25
TowerData.TempCooldown = 600 -- segundos entre dos ventajas temporales del mismo nivel al repetirlo
TowerData.TempPerDay = 6 -- ventajas temporales por dia al repetir niveles (la primera vez no cuenta)
TowerData.MaxEntryDistance = 45 -- distancia a la entrada para subir desde el suelo
TowerData.BounceSpeed = 78 -- velocidad vertical de los trampolines (unos 15 studs de salto)
TowerData.HazardPush = 38 -- empujon (horizontal) de pendulos y giros; nunca hacen dano

-- Niveles -----------------------------------------------------------------------------------------------------
-- Perk: Type "Boost" (Puntos xN), "Coins" (% monedas, permanente), "Magnet" y "Speed" (studs/s; permanentes si no
-- tienen Seconds, temporales si lo tienen) y "Slot" (hueco de mascota, permanente).
TowerData.Info = {
	{
		Name = "Colina de Caramelo",
		Theme = "caramelo",
		Mechanic = "Camino de caramelo con trampolines",
		Difficulty = 1,
		Perk = { Type = "Boost", Mult = 2, Seconds = 120 },
		Color = { 255, 170, 190 },
		Accent = { 255, 80, 110 },
	},
	{
		Name = "Pasos de Piruleta",
		Theme = "piruletas",
		Mechanic = "Piruletas redondas, hielo, cintas y vaivenes",
		Difficulty = 1,
		Perk = { Type = "Coins", Pct = 2 },
		Color = { 255, 140, 200 },
		Accent = { 255, 255, 255 },
	},
	{
		Name = "Patio de Nieve",
		Theme = "nieve",
		Mechanic = "Jefe del mundo 1: plataformas que se hunden y aparecen, giros",
		Difficulty = 2,
		Perk = { Type = "Boost", Mult = 2, Seconds = 180 },
		Color = { 235, 245, 255 },
		Accent = { 120, 200, 255 },
	},
	{
		Name = "Pista de Hielo",
		Theme = "hielo",
		Mechanic = "Suelo resbaladizo",
		Difficulty = 2,
		Perk = { Type = "Magnet", Studs = 1.5 },
		Color = { 170, 225, 255 },
		Accent = { 255, 255, 255 },
	},
	{
		Name = "Cintas del Taller",
		Theme = "taller",
		Mechanic = "Cintas transportadoras",
		Difficulty = 3,
		Perk = { Type = "Speed", Amount = 4, Seconds = 180 },
		Color = { 150, 150, 165 },
		Accent = { 255, 190, 60 },
	},
	{
		Name = "Bosque de Turron",
		Theme = "pinos",
		Mechanic = "Plataformas que se hunden y vuelven",
		Difficulty = 3,
		Perk = { Type = "Speed", Amount = 1 },
		Color = { 190, 140, 90 },
		Accent = { 40, 140, 80 },
	},
	{
		Name = "Luces Parpadeantes",
		Theme = "luces",
		Mechanic = "Plataformas que aparecen y desaparecen",
		Difficulty = 4,
		Perk = { Type = "Magnet", Studs = 6, Seconds = 180 },
		Color = { 255, 230, 120 },
		Accent = { 255, 100, 100 },
	},
	{
		Name = "Pendulos de Baston",
		Theme = "bastones",
		Mechanic = "Bastones que oscilan y empujan",
		Difficulty = 5,
		Perk = { Type = "Coins", Pct = 3 },
		Color = { 255, 255, 255 },
		Accent = { 220, 40, 50 },
	},
	{
		Name = "Giros de Galleta",
		Theme = "galletas",
		Mechanic = "Barras que giran",
		Difficulty = 5,
		Perk = { Type = "Boost", Mult = 2, Seconds = 240 },
		Color = { 215, 160, 95 },
		Accent = { 120, 70, 40 },
	},
	{
		Name = "Viento Polar",
		Theme = "ventisca",
		Mechanic = "Rachas de viento lateral",
		Difficulty = 6,
		Perk = { Type = "Slot", Amount = 1 },
		Color = { 200, 225, 245 },
		Accent = { 140, 190, 235 },
	},
	{
		Name = "Nubes de Algodon",
		Theme = "nubes",
		Mechanic = "Plataformas en vaiven",
		Difficulty = 6,
		Perk = { Type = "Boost", Mult = 3, Seconds = 120 },
		Color = { 250, 250, 255 },
		Accent = { 255, 190, 220 },
	},
	{
		Name = "Aurora Boreal",
		Theme = "aurora",
		Mechanic = "Hielo y trampolines",
		Difficulty = 7,
		Perk = { Type = "Magnet", Studs = 1.5 },
		Color = { 120, 230, 200 },
		Accent = { 170, 120, 255 },
	},
	{
		Name = "Fabrica de Juguetes",
		Theme = "juguetes",
		Mechanic = "Cintas, pendulos y plataformas que se hunden",
		Difficulty = 8,
		Perk = { Type = "Boost", Mult = 2, Seconds = 300 },
		Color = { 255, 120, 90 },
		Accent = { 80, 150, 255 },
	},
	{
		Name = "Tormenta de Nieve",
		Theme = "tormenta",
		Mechanic = "Viento, luces que parpadean y giros",
		Difficulty = 9,
		Perk = { Type = "Speed", Amount = 1 },
		Color = { 170, 185, 215 },
		Accent = { 255, 255, 255 },
	},
	{
		Name = "Cima de la Estrella",
		Theme = "estrella",
		Mechanic = "Mezcla de todo",
		Difficulty = 10,
		Perk = { Type = "Coins", Pct = 5 },
		Color = { 255, 215, 90 },
		Accent = { 255, 255, 255 },
	},
}

-- Mecanicas de cada nivel: listas de indices de plataforma (1..16; nunca 1, 8 ni 16, que son salida, checkpoint y meta).
-- Wind = filas (1..4) con rachas de viento.
local MIX = {
	[1] = {},
	[2] = { Round = true },
	[3] = { Tramp = { 4, 10 } },
	[4] = { IceAll = true },
	[5] = { Conveyor = { 3, 6, 10, 14 } },
	[6] = { Sink = { 3, 5, 7, 10, 12, 14 } },
	[7] = { Blink = { 3, 5, 6, 10, 11, 14 } },
	[8] = { Swing = { 3, 6, 10, 14 } },
	[9] = { Spin = { 3, 6, 10, 14 } },
	[10] = { Wind = { 2, 3 } },
	[11] = { Slide = { 3, 6, 10, 13 } },
	[12] = { IceAll = true, Tramp = { 6, 12 } },
	[13] = { Conveyor = { 3, 10 }, Swing = { 6, 14 }, Sink = { 5, 12 } },
	[14] = { Wind = { 1, 3 }, Blink = { 5, 11 }, Spin = { 3, 14 } },
	[15] = {
		Ice = { 2, 4 },
		Conveyor = { 6, 10 },
		Blink = { 5, 13 },
		Spin = { 3 },
		Swing = { 14 },
		Wind = { 2, 4 },
		Slide = { 11 },
	},
}

local function contains(list, value): boolean
	if list then
		for _, v in ipairs(list) do
			if v == value then
				return true
			end
		end
	end
	return false
end

-- Geometria ------------------------------------------------------------------------------------------------------
function TowerData.BaseOf(level: number): number
	return TowerData.BaseY + (level - 1) * TowerData.LevelHeight
end

-- Fila y columna (1..4) de la plataforma i en el recorrido en serpiente.
function TowerData.Cell(index: number): (number, number)
	local row = (index - 1) // 4 + 1
	local col = (index - 1) % 4 + 1
	if row % 2 == 0 then
		col = 5 - col
	end
	return row, col
end

-- Tamano de las plataformas normales: mas pequenas cuanto mas dificil el nivel.
function TowerData.PlatformSize(level: number): number
	local d = TowerData.Info[level].Difficulty
	local size = 9.4 - 0.35 * d
	if MIX[level].Round then
		size -= 1.2
	end
	return size
end

local cache: { [number]: any } = {}

-- Distancia al nivel de salida (indice 0), checkpoint (1) o meta (2) -> posicion de aparicion: encima de la plataforma.
function TowerData.Layout(level: number)
	local cached = cache[level]
	if cached then
		return cached
	end
	if level >= 1 and level <= TowerPath.Built then
		local generated = TowerPath.Generate(level, TowerData)
		cache[level] = generated
		return generated
	end
	local info = TowerData.Info[level]
	local mix = MIX[level]
	assert(info and mix, "nivel no valido: " .. tostring(level))
	local d = info.Difficulty
	local base = TowerData.BaseOf(level)
	local cx, cz = TowerData.Center.X, TowerData.Center.Z
	local size = TowerData.PlatformSize(level)

	-- Altura: sube 0.3 por plataforma y +6 tras cada trampolin (el trampolin la hace alcanzable).
	local tramps = mix.Tramp or {}
	local platforms = {}
	local hazards = {}
	local rowDir: { [number]: number } = {}
	for i = 1, TowerData.Platforms do
		local row, col = TowerData.Cell(i)
		local bump = 0
		for _, t in ipairs(tramps) do
			if i > t then
				bump += 6
			end
		end
		local role = "Normal"
		if i == 1 then
			role = "Start"
		elseif i == TowerData.CheckpointIndex then
			role = "Checkpoint"
		elseif i == TowerData.Platforms then
			role = "Goal"
		end
		local x = cx + XS[col]
		local z = cz + ZS[row]
		local y = base + 0.3 * (i - 1) + bump
		rowDir[i] = if row % 2 == 1 then 1 else -1

		local p = {
			Index = i,
			Role = role,
			Kind = "Fixed",
			X = x,
			Y = y,
			Z = z,
			SX = if role == "Normal" then size else TowerData.PadSize,
			SZ = if role == "Normal" then size else TowerData.PadSize,
			Shape = if mix.Round and role == "Normal" then "Round" else "Box",
			Ice = mix.IceAll == true or contains(mix.Ice, i),
		}
		if role == "Normal" then
			if contains(tramps, i) then
				p.Kind = "Trampoline"
			elseif contains(mix.Conveyor, i) then
				p.Kind = "Conveyor"
				-- La cinta va contra el sentido de la marcha (despacio: se puede cruzar andando).
				p.Conveyor = { X = -rowDir[i] * (6 + 0.5 * d), Z = 0 }
			elseif contains(mix.Sink, i) then
				p.Kind = "Sink"
				p.Blink = { Period = 4.6 - 0.1 * d, On = 3.2 - 0.05 * d, Phase = i * 0.9, Style = "Sink" }
			elseif contains(mix.Blink, i) then
				p.Kind = "Blink"
				p.Blink = { Period = 3.7 - 0.07 * d, On = 2.5 - 0.04 * d, Phase = i * 0.7, Style = "Fade" }
			elseif contains(mix.Slide, i) then
				p.Kind = "Slide"
				p.Move = { AxisX = 0, AxisZ = 1, Amp = 3.2, Period = 5.2 - 0.1 * d, Phase = i * 0.8 }
			end
			if contains(mix.Swing, i) then
				table.insert(hazards, {
					Type = "Swing",
					Platform = i,
					X = x,
					Z = z,
					Y = y + 2,
					Length = 6.5,
					Base = math.pi / 2,
					Amp = 1.25,
					Period = 4.2 - 0.12 * d,
					Phase = i * 0.5,
					Arms = 1,
				})
			elseif contains(mix.Spin, i) then
				table.insert(hazards, {
					Type = "Spin",
					Platform = i,
					X = x,
					Z = z,
					Y = y + 2,
					Length = 6,
					Base = 0,
					Amp = 0,
					Period = 5.4 - 0.18 * d,
					Phase = i * 0.6,
					Arms = 2,
				})
			end
		end
		platforms[i] = p
	end

	-- Viento: una franja por fila, empuja de lado (hacia el hueco de la fila contigua).
	local winds = {}
	for _, row in ipairs(mix.Wind or {}) do
		local dirZ = if row % 2 == 1 then -1 else 1
		table.insert(winds, {
			Row = row,
			X = cx,
			Z = cz + ZS[row],
			Y = base - 2,
			SX = 44,
			SZ = 12,
			Height = 16,
			DirX = 0,
			DirZ = dirZ,
			Strength = 9 + 0.5 * d,
			Period = 4.4,
			On = 2.2,
			Phase = row * 1.3,
		})
	end

	local function spawnAt(p)
		return { X = p.X, Y = p.Y + TowerData.StandHeight, Z = p.Z }
	end

	local length = 0
	for i = 2, #platforms do
		local a, b = platforms[i - 1], platforms[i]
		length += math.sqrt((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2)
	end

	local layout = {
		Level = level,
		Base = base,
		Center = { X = cx, Z = cz },
		Platforms = platforms,
		Start = platforms[1],
		Checkpoints = { platforms[TowerData.CheckpointIndex] },
		Goal = platforms[TowerData.Platforms],
		Spawns = { [0] = spawnAt(platforms[1]), [1] = spawnAt(platforms[TowerData.CheckpointIndex]) },
		GoalSpawn = spawnAt(platforms[TowerData.Platforms]),
		Hazards = hazards,
		Winds = winds,
		Net = { X = cx, Y = base - TowerData.NetDrop, Z = cz, Size = TowerData.RoomSize },
		PathLength = length,
		MinSeconds = math.max(TowerData.MinSecondsFloor, math.floor(length / TowerData.RunSpeedCap)),
	}
	cache[level] = layout
	return layout
end

-- Altura por debajo de la cual se considera una caida: en el camino, 9 studs bajo el ultimo punto de descanso;
-- en las salas antiguas, bajo la red de seguridad.
function TowerData.FallBelowY(layout, cp: number): number
	if layout.Path then
		return layout.FallY[cp] or layout.FallY[0]
	end
	return layout.Base - TowerData.FallBelow
end

-- Funciones del tiempo (t = workspace:GetServerTimeNow()) -------------------------------------------------------
-- Plataformas que aparecen y desaparecen / se hunden: visible durante `On` segundos de cada `Period`.
function TowerData.BlinkVisible(b, t: number): boolean
	return (t + b.Phase) % b.Period < b.On
end

-- Verdadero poco antes de desaparecer (el cliente la hace parpadear como aviso).
function TowerData.BlinkWarning(b, t: number): boolean
	local x = (t + b.Phase) % b.Period
	return x < b.On and b.On - x < 0.6
end

-- Desplazamiento (studs) de una plataforma en vaiven.
function TowerData.SlideOffset(m, t: number): number
	return m.Amp * math.sin(2 * math.pi * t / m.Period + m.Phase)
end

-- Angulo (radianes) de un baston (Swing: oscila; Spin: gira).
function TowerData.HazardAngle(h, t: number): number
	if h.Type == "Swing" then
		return h.Base + h.Amp * math.sin(2 * math.pi * t / h.Period + h.Phase)
	end
	return h.Base + (2 * math.pi * t / h.Period + h.Phase) % (2 * math.pi)
end

-- Puntas de los brazos { {X, Z}, ... }.
function TowerData.HazardTips(h, t: number)
	local a = TowerData.HazardAngle(h, t)
	local tips = { { X = h.X + math.cos(a) * h.Length, Z = h.Z + math.sin(a) * h.Length } }
	if h.Arms == 2 then
		table.insert(tips, { X = h.X - math.cos(a) * h.Length, Z = h.Z - math.sin(a) * h.Length })
	end
	return tips
end

local function segmentDistance(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local len2 = dx * dx + dz * dz
	local u = 0
	if len2 > 0 then
		u = math.clamp(((px - ax) * dx + (pz - az) * dz) / len2, 0, 1)
	end
	local qx, qz = ax + dx * u, az + dz * u
	return math.sqrt((px - qx) ^ 2 + (pz - qz) ^ 2)
end

-- ¿Toca el baston a alguien en (px, py, pz)? `radius` = grosor mas margen del cuerpo.
function TowerData.HazardHit(h, t: number, px: number, py: number, pz: number, radius: number): boolean
	if math.abs(py - h.Y) > 3.5 then
		return false
	end
	for _, tip in ipairs(TowerData.HazardTips(h, t)) do
		if segmentDistance(px, pz, h.X, h.Z, tip.X, tip.Z) <= radius then
			return true
		end
	end
	return false
end

-- Viento: activo durante `On` segundos de cada `Period`.
function TowerData.WindActive(w, t: number): boolean
	return (t + w.Phase) % w.Period < w.On
end

function TowerData.InWind(w, px: number, py: number, pz: number): boolean
	return math.abs(px - w.X) <= w.SX / 2 and math.abs(pz - w.Z) <= w.SZ / 2 and py >= w.Y and py <= w.Y + w.Height
end

-- Ventajas -----------------------------------------------------------------------------------------------------------
local function isTemporary(perk): boolean
	return perk.Seconds ~= nil
end

function TowerData.IsTemporary(perk): boolean
	return isTemporary(perk)
end

-- Ventajas PERMANENTES que da haber completado hasta el nivel `level` (se calculan; no se guardan).
function TowerData.Permanent(level)
	local total = { CoinPct = 0, Magnet = 0, Speed = 0, Slots = 0 }
	level = math.clamp(math.floor(tonumber(level) or 0), 0, TowerData.Levels)
	for n = 1, level do
		local perk = TowerData.Info[n].Perk
		if not isTemporary(perk) then
			if perk.Type == "Coins" then
				total.CoinPct += perk.Pct
			elseif perk.Type == "Magnet" then
				total.Magnet += perk.Studs
			elseif perk.Type == "Speed" then
				total.Speed += perk.Amount
			elseif perk.Type == "Slot" then
				total.Slots += perk.Amount
			end
		end
	end
	return total
end

local function minutes(seconds: number): string
	if seconds % 60 == 0 then
		return string.format("%d min", seconds // 60)
	end
	return string.format("%d s", seconds)
end

local function trim(n: number): string
	if n == math.floor(n) then
		return string.format("%d", n)
	end
	return (string.format("%.1f", n):gsub("%.", ","))
end

-- Texto corto de la ventaja de un nivel (para el panel).
function TowerData.PerkText(perk): string
	if perk.Type == "Boost" then
		return string.format("Puntos x%d durante %s", perk.Mult, minutes(perk.Seconds))
	elseif perk.Type == "Coins" then
		return string.format("+%d%% de monedas (para siempre)", perk.Pct)
	elseif perk.Type == "Magnet" then
		if isTemporary(perk) then
			return string.format("Iman +%s studs durante %s", trim(perk.Studs), minutes(perk.Seconds))
		end
		return string.format("Iman +%s studs (para siempre)", trim(perk.Studs))
	elseif perk.Type == "Speed" then
		if isTemporary(perk) then
			return string.format("Velocidad +%s durante %s", trim(perk.Amount), minutes(perk.Seconds))
		end
		return string.format("Velocidad +%s (para siempre)", trim(perk.Amount))
	elseif perk.Type == "Slot" then
		return "+1 hueco de mascota (para siempre)"
	end
	return ""
end

return TowerData
