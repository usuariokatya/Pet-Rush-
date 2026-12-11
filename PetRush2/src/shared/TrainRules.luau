-- TrainRules.luau
-- Reglas PURAS del tren: quién puede subir, cuándo cuenta un viaje y los límites del premio.
-- El servidor las aplica; los tests las comprueban fuera de Roblox. Sin Roblox, solo números y tablas.

local TrainPath = require(script.Parent.TrainPath)

local TrainRules = {}

-- ¿Puede subir en esta estación ahora? Devuelve (ok, motivo, segundosHastaLlegada).
function TrainRules.CanBoard(P, stationId: string, now: number): (boolean, string, number)
	local cfg = P.Cfg
	local wait, stopped, left = TrainPath.NextArrival(P, stationId, now)
	if not stopped then
		return false, "wait", wait
	end
	if left < cfg.BoardCutoff then
		return false, "closing", wait
	end
	return true, "ok", 0
end

-- ¿Puede bajar ahora? Solo con el tren parado en una estación (con un pequeño margen de red al arrancar).
function TrainRules.CanLeave(P, now: number): (boolean, string?)
	local state = TrainPath.State(P, now)
	if not state.Moving then
		return true, state.Station
	end
	-- justo después de arrancar: margen de red
	local back = TrainPath.State(P, now - P.Cfg.LeaveGrace)
	if not back.Moving then
		return true, back.Station
	end
	return false, nil
end

-- Primer asiento libre (1..N) dado un conjunto { [asiento] = true }. nil si está lleno.
function TrainRules.FreeSeat(cfg, taken): number?
	for seat = 1, TrainPath.SeatCount(cfg) do
		if not taken[seat] then
			return seat
		end
	end
	return nil
end

-- Resultado de un viaje al bajar.
--   ride = { BoardTime, LeaveTime, Samples, Near }  (tiempos en hora compartida; muestras de 1 s)
-- Devuelve (completo, motivo, paradasRecorridas)
function TrainRules.TripResult(P, ride): (boolean, string, number)
	local cfg = P.Cfg
	local stops = TrainPath.ArrivalsBetween(P, ride.BoardTime, ride.LeaveTime)
	if stops < cfg.MinStops then
		return false, "short", stops
	end
	if (ride.Samples or 0) < 3 then
		return false, "nosamples", stops
	end
	if (ride.Near or 0) / ride.Samples < cfg.MinNearRatio then
		return false, "away", stops
	end
	return true, "ok", stops
end

-- Datos diarios del tren de un jugador: { Day, Trips, LastReward } (LastReward en os.time()).
function TrainRules.Fresh(): { Day: number, Trips: number, LastReward: number }
	return { Day = 0, Trips = 0, LastReward = 0 }
end

-- ¿Se puede pagar un premio ahora? Devuelve (ok, motivo, segundosDeEspera)
function TrainRules.CanReward(cfg, train, day: number, now: number): (boolean, string, number)
	local trips = if train.Day == day then train.Trips else 0
	if trips >= cfg.MaxTripsPerDay then
		return false, "daily", 0
	end
	local left = cfg.RewardCooldown - (now - train.LastReward)
	if left > 0 and train.LastReward > 0 then
		return false, "cooldown", math.ceil(left)
	end
	return true, "ok", 0
end

-- Anota el premio pagado (cambia `train`).
function TrainRules.Register(train, day: number, now: number)
	if train.Day ~= day then
		train.Day = day
		train.Trips = 0
	end
	train.Trips += 1
	train.LastReward = now
end

return TrainRules
