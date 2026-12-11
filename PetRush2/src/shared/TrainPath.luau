-- TrainPath.luau
-- Geometría y horario del tren navideño. Funciones PURAS (sin Roblox): la posición del tren sale solo del tiempo
-- (workspace:GetServerTimeNow() en el juego), así que servidor y clientes calculan siempre lo mismo y los tests
-- pueden comprobarlo fuera de Roblox. Los puntos son números sueltos (x, z) para poder probarlos sin Vector3.
--
-- La vía es un óvalo: x = A cos(u), z = -B sin(u), con u en radianes. El tren avanza con u creciente.
-- Horario de una vuelta: [parada de Dwell s] -> [viaje con rampa de aceleración y frenado] -> siguiente parada...

local TrainPath = {}

local SAMPLES = 1440 -- puntos de la tabla de longitud de arco
local TWO_PI = math.pi * 2

local cache: { [any]: any } = {}

local function ellipse(cfg, u: number): (number, number)
	return cfg.A * math.cos(u), -cfg.B * math.sin(u)
end

-- Longitud de arco acumulada en cada muestra.
local function buildTable(cfg)
	local cum = { [0] = 0 }
	local px, pz = ellipse(cfg, 0)
	for i = 1, SAMPLES do
		local x, z = ellipse(cfg, TWO_PI * i / SAMPLES)
		local dx, dz = x - px, z - pz
		cum[i] = cum[i - 1] + math.sqrt(dx * dx + dz * dz)
		px, pz = x, z
	end
	return cum
end

local function sAtU(cum, u: number): number
	local f = (u % TWO_PI) / TWO_PI * SAMPLES
	local i = math.floor(f)
	if i >= SAMPLES then
		i = SAMPLES - 1
	end
	return cum[i] + (f - i) * (cum[i + 1] - cum[i])
end

local function uAtS(cum, length: number, s: number): number
	s = s % length
	local lo, hi = 0, SAMPLES
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if cum[mid] <= s then
			lo = mid
		else
			hi = mid
		end
	end
	local span = cum[lo + 1] - cum[lo]
	local frac = if span > 0 then (s - cum[lo]) / span else 0
	return (lo + frac) * TWO_PI / SAMPLES
end

-- Construye (y guarda en caché) el recorrido de una configuración. `cfg` es MapFeatures.Train.
function TrainPath.Build(cfg)
	local cached = cache[cfg]
	if cached then
		return cached
	end
	local cum = buildTable(cfg)
	local length = cum[SAMPLES]
	local P = { Cfg = cfg, Cum = cum, Length = length, Stops = {} }

	for index, station in ipairs(cfg.Stations) do
		local u = math.rad(station.U)
		local x, z = ellipse(cfg, u)
		P.Stops[index] = { Id = station.Id, Name = station.Name, U = u, S = sAtU(cum, u), X = x, Z = z }
	end
	for i = 2, #P.Stops do
		assert(P.Stops[i].S > P.Stops[i - 1].S, "Las estaciones deben ir ordenadas por ángulo creciente")
	end

	-- Horario de una vuelta.
	local count = #P.Stops
	local t = 0
	for index, stop in ipairs(P.Stops) do
		local nextStop = P.Stops[index % count + 1]
		local distance = nextStop.S - stop.S
		if distance <= 0 then
			distance = distance + length
		end
		assert(distance >= cfg.Speed * cfg.Ramp, "Estaciones demasiado juntas para la rampa")
		stop.Distance = distance
		stop.TravelSeconds = distance / cfg.Speed + cfg.Ramp
		stop.DwellStart = t
		stop.DwellEnd = t + cfg.Dwell
		t = stop.DwellEnd + stop.TravelSeconds
	end
	P.LapSeconds = t
	cache[cfg] = P
	return P
end

-- Recorrido recorrido en un viaje de `tau` segundos con rampa (trapecio de velocidad).
local function travelled(cfg, distance: number, total: number, tau: number): number
	local ramp, speed = cfg.Ramp, cfg.Speed
	local a = speed / ramp
	if tau <= 0 then
		return 0
	elseif tau >= total then
		return distance
	elseif tau < ramp then
		return a * tau * tau / 2
	elseif tau > total - ramp then
		local r = total - tau
		return distance - a * r * r / 2
	end
	return speed * ramp / 2 + speed * (tau - ramp)
end

-- Estado del tren en el instante `now`: dónde está el CENTRO del tren (arco S), si está parado y dónde.
function TrainPath.State(P, now: number)
	local cfg = P.Cfg
	local tm = now % P.LapSeconds
	local count = #P.Stops
	for index, stop in ipairs(P.Stops) do
		local nextIndex = index % count + 1
		if tm >= stop.DwellStart and tm < stop.DwellEnd then
			return {
				Moving = false,
				S = stop.S,
				Station = stop.Id,
				StationIndex = index,
				SecondsLeft = stop.DwellEnd - tm,
				NextStation = P.Stops[nextIndex].Id,
				NextIndex = nextIndex,
			}
		end
		local travelEnd = stop.DwellEnd + stop.TravelSeconds
		if tm >= stop.DwellEnd and tm < travelEnd then
			local tau = tm - stop.DwellEnd
			local d = travelled(cfg, stop.Distance, stop.TravelSeconds, tau)
			return {
				Moving = true,
				S = (stop.S + d) % P.Length,
				Station = nil,
				StationIndex = nil,
				NextStation = P.Stops[nextIndex].Id,
				NextIndex = nextIndex,
				SecondsToArrival = travelEnd - tm,
			}
		end
	end
	-- (no debería ocurrir) por redondeo: tratar como parado en la primera estación
	local first = P.Stops[1]
	return { Moving = false, S = first.S, Station = first.Id, StationIndex = 1, SecondsLeft = cfg.Dwell }
end

-- Posición y dirección en el punto de arco `s`: x, z, dx, dz (dirección unitaria de marcha).
function TrainPath.Position(P, s: number): (number, number, number, number)
	local u = uAtS(P.Cum, P.Length, s)
	local x, z = ellipse(P.Cfg, u)
	local dx, dz = -P.Cfg.A * math.sin(u), -P.Cfg.B * math.cos(u)
	local len = math.sqrt(dx * dx + dz * dz)
	return x, z, dx / len, dz / len
end

-- Unidades del tren: 0 = locomotora (delante), 1..Wagons = vagones. Devuelve el arco del centro de la unidad.
function TrainPath.UnitArc(P, centerS: number, unit: number): number
	local units = P.Cfg.Wagons + 1
	local offset = ((units - 1) / 2 - unit) * P.Cfg.UnitSpacing
	return (centerS + offset) % P.Length
end

function TrainPath.UnitPosition(P, centerS: number, unit: number): (number, number, number, number)
	return TrainPath.Position(P, TrainPath.UnitArc(P, centerS, unit))
end

-- Asiento global 1..(Wagons * #SeatLocal) -> (vagón, asiento dentro del vagón)
function TrainPath.SeatSlot(cfg, seatId: number): (number, number)
	local per = #cfg.SeatLocal
	return (seatId - 1) // per + 1, (seatId - 1) % per + 1
end

function TrainPath.SeatCount(cfg): number
	return cfg.Wagons * #cfg.SeatLocal
end

-- Posición en el mundo del asiento `seatId` (x, y, z). El local +X es la derecha del vagón y el -Z el frente.
function TrainPath.SeatWorld(P, now: number, seatId: number): (number, number, number)
	local cfg = P.Cfg
	local state = TrainPath.State(P, now)
	local wagon, slot = TrainPath.SeatSlot(cfg, seatId)
	local x, z, dx, dz = TrainPath.UnitPosition(P, state.S, wagon)
	local lx, lz = cfg.SeatLocal[slot][1], cfg.SeatLocal[slot][2]
	local rx, rz = -dz, dx
	return x + rx * lx - dx * lz, cfg.Y + cfg.SeatHeight, z + rz * lx - dz * lz
end

-- Segundos hasta que el tren esté PARADO en una estación. Devuelve (segundos, parado, segundosDeParada).
function TrainPath.NextArrival(P, stationId: string, now: number): (number, boolean, number)
	local tm = now % P.LapSeconds
	for _, stop in ipairs(P.Stops) do
		if stop.Id == stationId then
			if tm >= stop.DwellStart and tm < stop.DwellEnd then
				return 0, true, stop.DwellEnd - tm
			end
			local wait = stop.DwellStart - tm
			if wait < 0 then
				wait = wait + P.LapSeconds
			end
			return wait, false, 0
		end
	end
	return math.huge, false, 0
end

-- Cuántas llegadas a una estación hay en el intervalo (t0, t1]. Sirve para contar paradas de un viaje.
function TrainPath.ArrivalsBetween(P, t0: number, t1: number): number
	if t1 <= t0 then
		return 0
	end
	local total = 0
	for _, stop in ipairs(P.Stops) do
		total += math.floor((t1 - stop.DwellStart) / P.LapSeconds) - math.floor((t0 - stop.DwellStart) / P.LapSeconds)
	end
	return total
end

-- Datos fijos de una estación para construirla: posición, dirección de la vía y normal hacia fuera.
function TrainPath.StationInfo(P, stationId: string)
	for index, stop in ipairs(P.Stops) do
		if stop.Id == stationId then
			local x, z, dx, dz = TrainPath.Position(P, stop.S)
			local cfg = P.Cfg
			local nx, nz = x / (cfg.A * cfg.A), z / (cfg.B * cfg.B) -- gradiente: apunta hacia fuera del óvalo
			local nl = math.sqrt(nx * nx + nz * nz)
			return {
				Index = index,
				Id = stop.Id,
				Name = stop.Name,
				X = x,
				Z = z,
				DX = dx,
				DZ = dz,
				NX = nx / nl,
				NZ = nz / nl,
			}
		end
	end
	return nil
end

return TrainPath
