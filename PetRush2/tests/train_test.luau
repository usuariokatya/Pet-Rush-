-- train_test.luau
-- Pruebas de la lógica pura del tren: ruta, horario, continuidad del movimiento, subir/bajar y premios.

local passes, failures = 0, 0
local function check(name, cond, detail)
	if cond then
		passes += 1
	else
		failures += 1
		print("  FALLO: " .. name .. (detail and (" -> " .. tostring(detail)) or ""))
	end
end

warn = function() end
Vector3 = {
	new = function(x, y, z)
		return { X = x, Y = y, Z = z }
	end,
}

Color3 = {
	fromRGB = function(r, g, b)
		return { R = r, G = g, B = b }
	end,
	new = function(r, g, b)
		return { R = r, G = g, B = b }
	end,
}

local modules = {}
require = function(m)
	return m
end
local function load(path)
	script = { Parent = modules }
	return loadmod(path)()
end

modules.Theme = load("shared/Theme.luau")
local Config = load("shared/Config.luau")
local MapFeatures = load("shared/MapFeatures.luau")
modules.TrainPath = load("shared/TrainPath.luau")
local TrainPath = modules.TrainPath
local TrainRules = load("shared/TrainRules.luau")

local cfg = MapFeatures.Train
local P = TrainPath.Build(cfg)

local function dist(x1, z1, x2, z2)
	return math.sqrt((x1 - x2) ^ 2 + (z1 - z2) ^ 2)
end

-- Ruta y horario -----------------------------------------------------------------------------------
print("== Ruta y horario ==")
check("la vía mide entre 1200 y 1500 studs", P.Length > 1200 and P.Length < 1500, P.Length)
check("hay 4 estaciones", #P.Stops == 4)
check("la vuelta dura entre 80 y 140 s", P.LapSeconds > 80 and P.LapSeconds < 140, P.LapSeconds)
check("Build usa caché", TrainPath.Build(cfg) == P)
do
	local plaza = TrainPath.StationInfo(P, "Plaza")
	check(
		"la estación Plaza está al sur de la plaza",
		math.abs(plaza.X) < 1 and math.abs(plaza.Z - 125) < 1,
		plaza.X .. "," .. plaza.Z
	)
	local lago = TrainPath.StationInfo(P, "Lago")
	check("la estación Lago está junto al lago", lago.X > 150 and lago.Z > 60)
	local taller = TrainPath.StationInfo(P, "Taller")
	check("la estación Taller está junto al taller", taller.X < -150 and taller.Z < -60)
	local torre = TrainPath.StationInfo(P, "Torre")
	check("la estación Torre está al noreste", torre.X > 100 and torre.Z < -90)
	check("la normal del andén apunta hacia fuera", plaza.NZ > 0.9 and lago.NX > 0 and taller.NX < 0)
	check("estación desconocida = nil", TrainPath.StationInfo(P, "Nada") == nil)
end

-- La vía queda fuera de las zonas de recogida y dentro del suelo.
do
	local worst = math.huge
	local inside = true
	local half = Config.Map.FloorSize
	for s = 0, P.Length, 4 do
		local x, z = TrainPath.Position(P, s)
		if math.abs(x) > half.X / 2 - 10 or math.abs(z) > half.Z / 2 - 10 then
			inside = false
		end
		for _, zone in ipairs(Config.Zones) do
			worst = math.min(worst, dist(x, z, zone.Center.X, zone.Center.Z) - zone.Radius)
		end
	end
	check("la vía queda dentro del suelo con margen", inside)
	check("la vía queda al menos 8 studs fuera de cada zona", worst >= 8, worst)
end

-- Movimiento continuo y sin sacudidas ---------------------------------------------------------------------
print("== Movimiento ==")
do
	local dt = 0.05
	local prev = TrainPath.State(P, 0).S
	local maxStep, maxAccel, prevSpeed = 0, 0, 0
	local backwards = false
	local stoppedExact = 0
	for i = 1, math.floor(3 * P.LapSeconds / dt) do
		local st = TrainPath.State(P, i * dt)
		local step = st.S - prev
		if step < -P.Length / 2 then
			step += P.Length -- vuelta de la vía
		end
		if step < -1e-6 then
			backwards = true
		end
		local speed = step / dt
		maxStep = math.max(maxStep, speed)
		maxAccel = math.max(maxAccel, math.abs(speed - prevSpeed) / dt)
		prevSpeed = speed
		prev = st.S
		if not st.Moving then
			for _, stop in ipairs(P.Stops) do
				if stop.Id == st.Station and math.abs(st.S - stop.S) < 1e-6 then
					stoppedExact += 1
					break
				end
			end
		end
	end
	check("nunca va hacia atrás", not backwards)
	check("nunca supera la velocidad de crucero", maxStep <= cfg.Speed + 0.05, maxStep)
	check("la aceleración está acotada", maxAccel <= cfg.Speed / cfg.Ramp * 1.2 + 1, maxAccel)
	check("en las paradas el tren está exactamente en la estación", stoppedExact > 0)
end

-- Posición continua en el cierre de la vuelta.
do
	local x1, z1 = TrainPath.Position(P, 0)
	local x2, z2 = TrainPath.Position(P, P.Length)
	check("la vía se cierra sobre sí misma", dist(x1, z1, x2, z2) < 0.5)
	local _, _, dx, dz = TrainPath.Position(P, 123)
	check("la dirección es unitaria", math.abs(dx * dx + dz * dz - 1) < 1e-6)
	local a1, a2 = TrainPath.Position(P, -10)
	local b1, b2 = TrainPath.Position(P, P.Length - 10)
	check("arcos negativos dan la vuelta", math.abs(a1 - b1) < 1e-6 and math.abs(a2 - b2) < 1e-6)
end

-- Coches: separados y siguiendo la vía.
do
	local ok = true
	local worstGap = 0
	for k = 0, 50 do
		local S = k * P.Length / 50
		for unit = 0, cfg.Wagons - 1 do
			local x1, z1 = TrainPath.UnitPosition(P, S, unit)
			local x2, z2 = TrainPath.UnitPosition(P, S, unit + 1)
			local d = dist(x1, z1, x2, z2)
			worstGap = math.max(worstGap, math.abs(d - cfg.UnitSpacing))
			if d > cfg.UnitSpacing + 0.01 or d < cfg.UnitSpacing * 0.9 then
				ok = false
			end
		end
	end
	check("los coches mantienen su distancia (cuerda <= separación y >= 90%)", ok, worstGap)
	local lx, lz = TrainPath.UnitPosition(P, 500, 0)
	local mx, mz = TrainPath.UnitPosition(P, 500, 1)
	local fx, fz = TrainPath.Position(P, 500)
	check("la locomotora va delante del centro", (lx - fx) * 1 ~= 0 or (lz - fz) ~= 0)
	check("locomotora y primer vagón están separados", dist(lx, lz, mx, mz) > 10)
end

-- Estado y horarios -----------------------------------------------------------------------------------------
print("== Estado ==")
do
	local stop = P.Stops[3]
	local st = TrainPath.State(P, stop.DwellStart + 1)
	check("al inicio de la parada está parado en su estación", not st.Moving and st.Station == stop.Id)
	check("quedan Dwell-1 segundos", math.abs(st.SecondsLeft - (cfg.Dwell - 1)) < 1e-6)
	check("la siguiente estación es la correcta", st.NextStation == P.Stops[4].Id)
	local mv = TrainPath.State(P, stop.DwellEnd + 5)
	check("tras la parada va en marcha", mv.Moving and mv.SecondsToArrival > 0)
	local last = P.Stops[4]
	local wrap = TrainPath.State(P, last.DwellEnd + 1)
	check("tras la última parada la siguiente es la primera", wrap.NextStation == P.Stops[1].Id)
	local later = TrainPath.State(P, stop.DwellStart + 1 + 5 * P.LapSeconds)
	check(
		"el horario se repite cada vuelta",
		later.Station == stop.Id and math.abs(later.SecondsLeft - st.SecondsLeft) < 1e-6
	)

	local wait, stopped, left = TrainPath.NextArrival(P, stop.Id, stop.DwellStart + 3)
	check("NextArrival en parada: 0 s y parado", wait == 0 and stopped and math.abs(left - (cfg.Dwell - 3)) < 1e-6)
	wait, stopped = TrainPath.NextArrival(P, stop.Id, stop.DwellEnd + 1)
	check(
		"NextArrival tras salir: casi una vuelta",
		not stopped and wait > P.LapSeconds - cfg.Dwell - 1.001 and wait < P.LapSeconds
	)
	wait, stopped = TrainPath.NextArrival(P, stop.Id, stop.DwellStart - 5)
	check("NextArrival antes de llegar: 5 s", not stopped and math.abs(wait - 5) < 1e-6)
	wait = TrainPath.NextArrival(P, "Nada", 10)
	check("estación desconocida: infinito", wait == math.huge)

	check("una vuelta = 4 llegadas", TrainPath.ArrivalsBetween(P, 1000, 1000 + P.LapSeconds) == 4)
	check("dos vueltas = 8 llegadas", TrainPath.ArrivalsBetween(P, 1000, 1000 + 2 * P.LapSeconds) == 8)
	check(
		"intervalo vacío = 0",
		TrainPath.ArrivalsBetween(P, 50, 50) == 0 and TrainPath.ArrivalsBetween(P, 60, 50) == 0
	)
	check(
		"llegada justo en el límite se cuenta una vez",
		TrainPath.ArrivalsBetween(P, stop.DwellStart - 1, stop.DwellStart) == 1
	)
	check(
		"no se cuenta la llegada del propio instante inicial",
		TrainPath.ArrivalsBetween(P, stop.DwellStart, stop.DwellStart + 1) == 0
	)
end

-- Subir y bajar ---------------------------------------------------------------------------------------------------
print("== Subir y bajar ==")
do
	local stop = P.Stops[2]
	local ok, why = TrainRules.CanBoard(P, stop.Id, stop.DwellStart + 1)
	check("se puede subir con el tren parado", ok and why == "ok")
	ok, why = TrainRules.CanBoard(P, stop.Id, stop.DwellEnd - 1)
	check("no se sube cuando está a punto de salir", not ok and why == "closing")
	ok, why = TrainRules.CanBoard(P, stop.Id, stop.DwellEnd + 4)
	check("no se sube con el tren en marcha", not ok and why == "wait")
	ok, why = TrainRules.CanBoard(P, P.Stops[1].Id, stop.DwellStart + 1)
	check("no se sube en una estación donde el tren no está", not ok and why == "wait")

	check("se puede bajar parado", (TrainRules.CanLeave(P, stop.DwellStart + 2)))
	check("no se puede bajar en marcha", not (TrainRules.CanLeave(P, stop.DwellEnd + 4)))
	check("margen de red justo al arrancar", (TrainRules.CanLeave(P, stop.DwellEnd + 1)))
	check("el margen termina", not (TrainRules.CanLeave(P, stop.DwellEnd + cfg.LeaveGrace + 0.5)))

	local taken = {}
	check("primer asiento libre = 1", TrainRules.FreeSeat(cfg, taken) == 1)
	taken[1], taken[2] = true, true
	check("salta los ocupados", TrainRules.FreeSeat(cfg, taken) == 3)
	for seat = 1, TrainPath.SeatCount(cfg) do
		taken[seat] = true
	end
	check("lleno = nil", TrainRules.FreeSeat(cfg, taken) == nil)
	check("12 plazas", TrainPath.SeatCount(cfg) == 12)
	local w, s = TrainPath.SeatSlot(cfg, 1)
	local w2, s2 = TrainPath.SeatSlot(cfg, 12)
	local w3, s3 = TrainPath.SeatSlot(cfg, 5)
	check(
		"asientos: 1 = vagón 1 sitio 1, 12 = vagón 3 sitio 4, 5 = vagón 2 sitio 1",
		w == 1 and s == 1 and w2 == 3 and s2 == 4 and w3 == 2 and s3 == 1
	)
end

-- Asientos siguen al vagón -------------------------------------------------------------------------------------------
print("== Asientos ==")
do
	local t0 = P.Stops[1].DwellEnd + 8
	local okNear, okDistinct = true, true
	local seen = {}
	for seat = 1, TrainPath.SeatCount(cfg) do
		local sx, sy, sz = TrainPath.SeatWorld(P, t0, seat)
		local wagon = TrainPath.SeatSlot(cfg, seat)
		local state = TrainPath.State(P, t0)
		local cx, cz = TrainPath.UnitPosition(P, state.S, wagon)
		if dist(sx, sz, cx, cz) > 5 then
			okNear = false
		end
		local key = string.format("%.1f,%.1f", sx, sz)
		if seen[key] then
			okDistinct = false
		end
		seen[key] = true
		if sy ~= cfg.Y + cfg.SeatHeight then
			okNear = false
		end
	end
	check("cada asiento está a menos de 5 studs del centro de su vagón", okNear)
	check("los 12 asientos están en sitios distintos", okDistinct)

	-- Un asiento no salta de un instante a otro (continuidad real del movimiento visto por un pasajero).
	local worst = 0
	local px, _, pz = TrainPath.SeatWorld(P, 0, 7)
	for i = 1, math.floor(2 * P.LapSeconds / 0.05) do
		local x, _, z = TrainPath.SeatWorld(P, i * 0.05, 7)
		worst = math.max(worst, dist(x, z, px, pz))
		px, pz = x, z
	end
	check("el asiento nunca salta más de lo que permite la velocidad", worst <= cfg.Speed * 0.05 * 1.15, worst)
end

-- Premio del viaje -------------------------------------------------------------------------------------------------------
print("== Premio ==")
do
	local stop = P.Stops[1]
	local board = stop.DwellStart + 2
	local function ride(leaveAfter, samples, near)
		return { BoardTime = board, LeaveTime = board + leaveAfter, Samples = samples, Near = near }
	end
	-- Torre -> Taller (una parada) no cuenta; hasta Plaza (2 paradas) sí.
	local ok, why, stops = TrainRules.TripResult(P, ride(P.Stops[2].DwellStart + 2 - board, 30, 30))
	check("una sola parada no es viaje completo", not ok and why == "short" and stops == 1)
	ok, why, stops = TrainRules.TripResult(P, ride(P.Stops[3].DwellStart + 2 - board, 60, 58))
	check("dos paradas es viaje completo", ok and why == "ok" and stops == 2)
	ok, why = TrainRules.TripResult(P, ride(P.Stops[3].DwellStart + 2 - board, 60, 20))
	check("irse del asiento anula el viaje", not ok and why == "away")
	ok, why = TrainRules.TripResult(P, ride(P.Stops[3].DwellStart + 2 - board, 1, 1))
	check("sin muestras no hay premio", not ok and why == "nosamples")
	ok = TrainRules.TripResult(P, ride(P.LapSeconds, 100, 100))
	check("una vuelta entera siempre cuenta", ok)
end

print("== Límites diarios y espera ==")
do
	local train = TrainRules.Fresh()
	local day, now = 20800, 1000000
	check("sin premios previos se puede", (TrainRules.CanReward(cfg, train, day, now)))
	TrainRules.Register(train, day, now)
	local ok, why, wait = TrainRules.CanReward(cfg, train, day, now + 30)
	check("espera tras un premio", not ok and why == "cooldown" and wait == cfg.RewardCooldown - 30)
	check("pasada la espera se puede", (TrainRules.CanReward(cfg, train, day, now + cfg.RewardCooldown)))
	for i = 1, cfg.MaxTripsPerDay - 1 do
		TrainRules.Register(train, day, now + i * 1000)
	end
	check("contador diario", train.Trips == cfg.MaxTripsPerDay)
	ok, why = TrainRules.CanReward(cfg, train, day, now + 100000)
	check("tope diario", not ok and why == "daily")
	ok = TrainRules.CanReward(cfg, train, day + 1, now + 100000)
	check("al día siguiente se reinicia", ok)
	TrainRules.Register(train, day + 1, now + 100000)
	check("el contador vuelve a 1 el día nuevo", train.Trips == 1 and train.Day == day + 1)
	local total = cfg.Reward.Coins * cfg.MaxTripsPerDay
	check("el máximo diario de monedas es moderado (<= 400)", total <= 400, total)
end

print(string.format("\n%d comprobaciones correctas, %d fallos", passes, failures))
if failures > 0 then
	error("hay fallos")
end
