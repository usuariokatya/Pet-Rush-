-- ParkourGen.luau
-- Generador puro (sin Roblox) del parkour en espiral y comprobaciones anti-trampa. Es DETERMINISTA:
-- el piso N siempre sale igual, así que servidor y tests ven lo mismo.
-- Los puntos son tablas { X, Y, Z } para poder probarlos fuera de Roblox.

local ParkourGen = {}

-- Cache por configuracion: { [cfg] = { Stages = {}, Angles = { [0] = 0 } } }
local caches: { [any]: any } = {}

local function cacheFor(cfg)
	local c = caches[cfg]
	if not c then
		c = { Stages = {}, Angles = { [0] = 0 } }
		caches[cfg] = c
	end
	return c
end

local function sizeOf(cfg, n: number): number
	if n % cfg.CheckpointEvery == 0 then
		return cfg.CheckpointSize
	end
	return cfg.Size
end

local function gapOf(cfg, n: number): number
	local t = ((n * 37) % 7) / 6 -- 0..1, determinista
	return cfg.MinGap + t * (cfg.MaxGap - cfg.MinGap)
end

-- Piso 0 = plataforma de salida (junto al suelo). Piso N sube N * Rise.
function ParkourGen.Stage(cfg, n: number)
	local c = cacheFor(cfg)
	local cached = c.Stages[n]
	if cached then
		return cached
	end
	local angles = c.Angles
	-- Ángulo acumulado: el centro del piso n está a (lado_prev/2 + hueco + lado_n/2) del anterior (cuerda).
	local k = #angles
	while k < n do
		k += 1
		local d = (sizeOf(cfg, k - 1) + sizeOf(cfg, k)) / 2 + gapOf(cfg, k)
		angles[k] = angles[k - 1] + 2 * math.asin(math.min(d / (2 * cfg.Radius), 1))
	end
	local a = angles[n]
	local size = sizeOf(cfg, n)
	local stage = {
		N = n,
		X = cfg.Center.X + math.cos(a) * cfg.Radius,
		Y = cfg.Center.Y + cfg.Rise * n,
		Z = cfg.Center.Z + math.sin(a) * cfg.Radius,
		Size = size,
		Yaw = -a + math.pi / 2, -- el lado de la plataforma sigue la tangente
		IsCheckpoint = n > 0 and n % cfg.CheckpointEvery == 0,
		Gap = if n > 0 then gapOf(cfg, n) else 0,
	}
	c.Stages[n] = stage
	return stage
end

function ParkourGen.Distance(a, b): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- ¿Se acepta el piso que dice el servidor haber visto bajo el jugador? Devuelve (nuevoPiso, motivo).
-- Subir de 1 en 1 (o 2 si se salta una) vale; saltar más es trampa; bajar/igual no cambia nada.
function ParkourGen.Accept(current: number, seen: number, maxSkip: number, maxStages: number): (number, string)
	if type(seen) ~= "number" or seen ~= math.floor(seen) or seen < 0 or seen > maxStages then
		return current, "invalid"
	end
	if seen <= current then
		return current, "same"
	end
	if seen - current <= maxSkip then
		return seen, "ok"
	end
	return current, "skip"
end

-- ¿Eso fue un teletransporte? (distancia horizontal en dt segundos).
function ParkourGen.IsTeleport(distance: number, dt: number, maxSpeed: number): boolean
	if dt <= 0 then
		return false
	end
	return distance / dt > maxSpeed and distance > 12
end

-- Último punto de control legítimo alcanzado (piso múltiplo de `every`, 0 si ninguno).
function ParkourGen.CheckpointFor(stage: number, every: number): number
	return math.floor(stage / every) * every
end

-- Premio de hito: pisos múltiplos de `every` que mejoran su marca personal. Devuelve la lista de hitos nuevos.
function ParkourGen.NewMilestones(previousBest: number, newStage: number, every: number): { number }
	local list = {}
	local m = (math.floor(previousBest / every) + 1) * every
	while m <= newStage do
		table.insert(list, m)
		m += every
	end
	return list
end

return ParkourGen
