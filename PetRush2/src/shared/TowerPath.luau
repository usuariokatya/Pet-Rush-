-- TowerPath.luau
-- Camino de Dulces (PURO, sin Roblox): en vez de salas aisladas, los niveles de cada MUNDO forman un unico camino en
-- espiral que sube alrededor de una montana dulce, visible desde toda la isla. Este modulo genera las plataformas de
-- los niveles que ya usan el camino (TowerPath.Built) con la misma estructura que las salas antiguas, para que el
-- cliente (animaciones), el servidor (validacion) y los tests sigan funcionando igual.
--
--   * Curve: la curva de dificultad de los 15 niveles (tamano, huecos, ventanas de tiempo, puntos de descanso).
--     Mundos 1 y 2 = medios; mundos 3 a 5 = muy exigentes (huecos casi en el limite fisico, plataformas pequenas).
--   * Range / Reach: lo que se puede saltar de verdad (fisica de Roblox con el salto por defecto, velocidad 16).
--   * Generate(level, T): T = TowerData (se pasa como parametro para no crear un ciclo de modulos).
-- Todo es determinista (sin Random): servidor y clientes calculan lo mismo.

local TowerPath = {}

TowerPath.Built = 3 -- niveles generados con el camino (mundo 1); del 4 al 15 siguen las salas antiguas por ahora
TowerPath.Gravity = 196.2
TowerPath.JumpSpeed = 53.15 -- velocidad vertical del salto por defecto (JumpHeight 7.2)
TowerPath.WalkSpeed = 16 -- velocidad base (la minima que puede tener un jugador)
TowerPath.Safety = 0.85 -- se diseña con el 85 % del alcance real
TowerPath.MaxRise = 2.6 -- subida maxima entre dos plataformas normales
TowerPath.TrampolineRise = 8 -- lo que sube el camino tras un trampolin
TowerPath.PathFallDrop = 9 -- caes si bajas esto por debajo del ultimo punto de descanso

-- Montana: centro relativo al de la isla y radio medio de la espiral.
TowerPath.Mountain = { X = 0, Z = -22, Radius = 28, Wiggle = 2, BaseRadius = 17, TopRadius = 4, Height = 170 }
TowerPath.StartAngle = math.rad(120)
TowerPath.RestPad = 8 -- lado de los puntos de descanso
TowerPath.EndPad = 10 -- lado de la salida y de la meta de cada nivel
TowerPath.Thickness = 1.2

-- Curva de dificultad ----------------------------------------------------------------------------------------------
-- Size = lado de las plataformas normales; GapMin/GapMax = hueco entre bordes; Window = segundos que dura visible una
-- plataforma que aparece o se hunde (0 = no hay); CpEvery = saltos entre puntos de descanso; Platforms = cuantas hay.
TowerPath.Curve = {
	{ Size = 6.5, GapMin = 3.5, GapMax = 5.0, Window = 0, CpEvery = 7, Platforms = 28 },
	{ Size = 6.0, GapMin = 4.3, GapMax = 5.5, Window = 0, CpEvery = 7, Platforms = 30 },
	{ Size = 5.4, GapMin = 4.5, GapMax = 6.0, Window = 1.8, CpEvery = 6, Platforms = 34 }, -- jefe del mundo 1
	{ Size = 5.4, GapMin = 5.0, GapMax = 6.0, Window = 1.6, CpEvery = 6, Platforms = 34 },
	{ Size = 5.2, GapMin = 5.2, GapMax = 6.2, Window = 1.4, CpEvery = 6, Platforms = 36 },
	{ Size = 5.0, GapMin = 5.5, GapMax = 6.5, Window = 1.3, CpEvery = 5, Platforms = 38 }, -- jefe del mundo 2
	{ Size = 4.6, GapMin = 6.0, GapMax = 6.8, Window = 1.2, CpEvery = 5, Platforms = 38 },
	{ Size = 4.4, GapMin = 6.2, GapMax = 7.0, Window = 1.1, CpEvery = 5, Platforms = 40 },
	{ Size = 4.2, GapMin = 6.4, GapMax = 7.2, Window = 1.0, CpEvery = 5, Platforms = 42 }, -- jefe del mundo 3
	{ Size = 4.0, GapMin = 6.5, GapMax = 7.2, Window = 1.0, CpEvery = 4, Platforms = 42 },
	{ Size = 3.8, GapMin = 6.6, GapMax = 7.3, Window = 0.9, CpEvery = 4, Platforms = 44 },
	{ Size = 3.6, GapMin = 6.8, GapMax = 7.3, Window = 0.85, CpEvery = 4, Platforms = 46 }, -- jefe del mundo 4
	{ Size = 3.4, GapMin = 6.8, GapMax = 7.3, Window = 0.8, CpEvery = 4, Platforms = 48 },
	{ Size = 3.2, GapMin = 6.9, GapMax = 7.3, Window = 0.7, CpEvery = 4, Platforms = 50 },
	{ Size = 3.0, GapMin = 7.0, GapMax = 7.3, Window = 0.6, CpEvery = 4, Platforms = 54 }, -- jefe final
}

-- Fisica del salto ------------------------------------------------------------------------------------------------
-- Alcance horizontal (studs) de un salto que acaba `rise` studs por encima del punto de partida.
function TowerPath.Range(rise: number, speed: number?): number
	local v0, g = TowerPath.JumpSpeed, TowerPath.Gravity
	local disc = v0 * v0 - 2 * g * math.max(rise, 0)
	if disc <= 0 then
		return 0
	end
	return (speed or TowerPath.WalkSpeed) * (v0 + math.sqrt(disc)) / g
end

-- Alcance tras un trampolin (sales disparado a `bounce` studs/s hacia arriba).
function TowerPath.BounceRange(rise: number, bounce: number, speed: number?): number
	local g = TowerPath.Gravity
	local disc = bounce * bounce - 2 * g * math.max(rise, 0)
	if disc <= 0 then
		return 0
	end
	return (speed or TowerPath.WalkSpeed) * (bounce + math.sqrt(disc)) / g
end

-- Hueco entre los BORDES de dos plataformas, medido en la direccion que las une.
-- Las plataformas cuadradas giran con el camino (p.Axis = direccion de su lado X); las redondas no dependen del giro.
local function halfExtent(p, dirAngle: number): number
	if p.Shape == "Round" then
		return p.SX / 2
	end
	local d = dirAngle - (p.Axis or 0)
	return p.SX / 2 * math.abs(math.cos(d)) + p.SZ / 2 * math.abs(math.sin(d))
end

function TowerPath.Gap(a, b): number
	local dx, dz = b.X - a.X, b.Z - a.Z
	local dist = math.sqrt(dx * dx + dz * dz)
	local dir = math.atan2(dz, dx)
	return dist - halfExtent(a, dir) - halfExtent(b, dir)
end

-- Peor hueco posible si alguna de las dos se mueve (vaiven de lado: crece la distancia en diagonal).
function TowerPath.WorstGap(a, b): number
	local extra = 0
	if a.Move then
		extra += a.Move.Amp
	end
	if b.Move then
		extra += b.Move.Amp
	end
	if extra == 0 then
		return TowerPath.Gap(a, b)
	end
	local dx, dz = b.X - a.X, b.Z - a.Z
	local dist = math.sqrt(dx * dx + dz * dz)
	local dir = math.atan2(dz, dx)
	local worst = math.sqrt(dist * dist + extra * extra)
	return worst - halfExtent(a, dir) - halfExtent(b, dir)
end

-- Descripcion de cada nivel del mundo 1 -------------------------------------------------------------------------------
-- Indices LOCALES (1 = salida, ultimo = meta). Los puntos de descanso salen de Curve.CpEvery y nada especial cae en ellos.
local SPEC = {
	[1] = { Tramp = { 11, 18 } }, -- Colina de Caramelo: plataformas fijas anchas y dos trampolines
	[2] = { Round = true, Tramp = { 5, 19 }, Ice = { 10, 11, 12 }, Conveyor = { 16, 17 }, Slide = { 25, 27 } },
	[3] = { Sink = { 3, 5, 9, 11, 16 }, Tramp = { 14 }, Blink = { 21, 23, 27, 28 }, Spin = { 29 }, Narrow = { 32, 33 } },
}

local function contains(list, v): boolean
	if list then
		for _, x in ipairs(list) do
			if x == v then
				return true
			end
		end
	end
	return false
end

-- "Azar" determinista en [0, 1).
local function hash(i: number, salt: number): number
	local x = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453
	return x - math.floor(x)
end

-- Indices locales de los puntos de descanso de un nivel.
function TowerPath.CheckpointIndices(level: number): { number }
	local c = TowerPath.Curve[level]
	local list = {}
	local k = 1 + c.CpEvery
	while k <= c.Platforms - 3 do
		table.insert(list, k)
		k += c.CpEvery
	end
	return list
end

-- Alturas objetivo de la cima de cada nivel del mundo 1 (y de la meta del tercero: enlaza con las salas antiguas).
local ENDS = { 46, 96, 146 }

local world1: any = nil

local function generateWorld1(T)
	local isl = T.Island
	local m = TowerPath.Mountain
	local mx, mz = isl.X + m.X, isl.Z + m.Z
	local levels = {}
	local platforms = {} -- lista global
	local theta = TowerPath.StartAngle
	local y = TowerPath.Thickness
	local prev = nil
	local tramps = {}

	for level = 1, TowerPath.Built do
		local c, spec = TowerPath.Curve[level], SPEC[level]
		local cps = TowerPath.CheckpointIndices(level)
		local n = c.Platforms
		-- subida: reparto entre los saltos (menos lo que aportan los trampolines) con algo de variacion
		local target = ENDS[level] - y
		local bump = TowerPath.TrampolineRise * #(spec.Tramp or {})
		local weights, total = {}, 0
		for k = 2, n do
			local w = ({ 0.3, 1.0, 1.7, 1.0 })[(k + level) % 4 + 1]
			weights[k] = w
			total += w
		end
		-- si el nivel anterior termino en una meta, la salida de este es el siguiente salto del camino
		local list = {}
		for k = 1, n do
			local role = "Normal"
			if k == 1 then
				role = "Start"
			elseif k == n then
				role = "Goal"
			elseif contains(cps, k) then
				role = "Checkpoint"
			end
			local rise = 0
			if prev then
				if k == 1 then
					rise = 1.0 -- de la meta anterior a la nueva salida
				else
					rise = (target - bump - 1.0) * weights[k] / total
					if contains(spec.Tramp, k - 1) then
						rise += TowerPath.TrampolineRise
					end
				end
			end
			y += rise
			-- tamano y forma
			local size = c.Size
			local shape = "Box"
			if role ~= "Normal" then
				size = if role == "Checkpoint" then TowerPath.RestPad else TowerPath.EndPad
			else
				if spec.Round then
					shape = "Round"
				end
				if contains(spec.Narrow, k) then
					size = c.Size - 0.8
				elseif contains(spec.Spin, k) then
					size = 7
					shape = "Box"
				end
			end
			local p = {
				Index = k,
				Role = role,
				Kind = "Fixed",
				X = 0,
				Y = y,
				Z = 0,
				SX = size,
				SZ = size,
				Shape = shape,
				Ice = false,
				Theta = theta,
			}
			if role == "Normal" then
				if contains(spec.Tramp, k) then
					p.Kind = "Trampoline"
					p.SX, p.SZ = math.max(size, 5), math.max(size, 5)
				elseif contains(spec.Conveyor, k) then
					p.Kind = "Conveyor"
				elseif contains(spec.Sink, k) then
					p.Kind = "Sink"
					p.Blink = { Period = c.Window + 1.6, On = c.Window, Phase = k * 0.9, Style = "Sink" }
				elseif contains(spec.Blink, k) then
					p.Kind = "Blink"
					p.Blink = { Period = c.Window + 1.6, On = c.Window, Phase = k * 0.7, Style = "Fade" }
				elseif contains(spec.Slide, k) then
					p.Kind = "Slide"
				end
				p.Ice = contains(spec.Ice, k)
			end

			-- posicion: en la espiral, con la separacion (hueco) que pide la curva
			if prev then
				local gapFrac = 0.35 * hash(#platforms + 1, level) + 0.65 * (k / n)
				local target_gap = c.GapMin + (c.GapMax - c.GapMin) * gapFrac
				if role ~= "Normal" and k ~= 1 then
					target_gap = math.min(target_gap, c.GapMax) -- los descansos tambien se saltan, no se andan
				end
				local lo, hi = theta, theta + 1.0
				local wig = 0
				local idx = #platforms + 1
				wig = m.Wiggle * math.sin(idx * 0.9) * 0.7 + m.Wiggle * 0.3 * math.cos(idx * 1.7)
				local radius = m.Radius + wig
				local function place(th: number)
					p.Theta = th
					p.X = mx + radius * math.cos(th)
					p.Z = mz + radius * math.sin(th)
					p.Axis = th + math.pi / 2
					p.Yaw = -p.Axis
					if p.Kind == "Slide" then
						p.Move =
							{ AxisX = math.cos(th), AxisZ = math.sin(th), Amp = 2.2, Period = 4.6, Phase = idx * 0.8 }
					end
					return TowerPath.Gap(prev, p)
				end
				for _ = 1, 40 do
					local mid = (lo + hi) / 2
					if place(mid) < target_gap then
						lo = mid
					else
						hi = mid
					end
				end
				place(hi)
				theta = hi
			else
				p.X = mx + m.Radius * math.cos(theta)
				p.Z = mz + m.Radius * math.sin(theta)
				p.Axis = theta + math.pi / 2
				p.Yaw = -p.Axis
			end
			list[k] = p
			table.insert(platforms, p)
			prev = p
			if p.Kind == "Trampoline" then
				table.insert(tramps, p)
			end
		end
		levels[level] = list
		-- la meta es la ultima: cuando se pasa al nivel siguiente, y = y de la meta
	end
	return levels
end

function TowerPath.World1(T)
	if not world1 then
		world1 = generateWorld1(T)
	end
	return world1
end

-- Estructura de Layout (la misma que las salas antiguas) para un nivel del camino.
function TowerPath.Generate(level: number, T)
	local list = TowerPath.World1(T)[level]
	local c, spec = TowerPath.Curve[level], SPEC[level]
	local cps = TowerPath.CheckpointIndices(level)
	local n = #list

	-- ritmos de cintas y peligros
	for _, p in ipairs(list) do
		if p.Kind == "Conveyor" then
			p.Conveyor = { X = -math.cos(p.Axis) * 5, Z = -math.sin(p.Axis) * 5 }
		end
	end
	local hazards = {}
	for _, k in ipairs(spec.Spin or {}) do
		local p = list[k]
		table.insert(hazards, {
			Type = "Spin",
			Platform = k,
			X = p.X,
			Z = p.Z,
			Y = p.Y + 2,
			Length = 6,
			Base = 0,
			Amp = 0,
			Period = 4.2,
			Phase = k * 0.6,
			Arms = 2,
		})
	end

	local function spawnAt(p)
		return { X = p.X, Y = p.Y + T.StandHeight, Z = p.Z }
	end
	local checkpoints, spawns, fallY = {}, { [0] = spawnAt(list[1]) }, { [0] = list[1].Y - TowerPath.PathFallDrop }
	for i, k in ipairs(cps) do
		checkpoints[i] = list[k]
		spawns[i] = spawnAt(list[k])
		fallY[i] = list[k].Y - TowerPath.PathFallDrop
	end
	local length = 0
	for i = 2, n do
		length += math.sqrt((list[i].X - list[i - 1].X) ^ 2 + (list[i].Z - list[i - 1].Z) ^ 2)
	end
	return {
		Level = level,
		Path = true,
		Base = list[1].Y,
		Center = { X = T.Island.X + TowerPath.Mountain.X, Z = T.Island.Z + TowerPath.Mountain.Z },
		Platforms = list,
		Start = list[1],
		Checkpoints = checkpoints,
		Goal = list[n],
		Spawns = spawns,
		GoalSpawn = spawnAt(list[n]),
		Hazards = hazards,
		Winds = {},
		FallY = fallY,
		PathLength = length,
		MinSeconds = math.max(T.MinSecondsFloor, math.floor(length / T.RunSpeedCap)),
		Jumps = n - 1,
	}
end

-- Radio de la montana a una altura (para construirla y para los tests).
function TowerPath.MountainRadius(y: number): number
	local m = TowerPath.Mountain
	local t = math.clamp(y / m.Height, 0, 1)
	return m.BaseRadius + (m.TopRadius - m.BaseRadius) * t
end

return TowerPath
