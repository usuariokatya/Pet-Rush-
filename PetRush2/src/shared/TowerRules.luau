-- TowerRules.luau
-- Reglas PURAS (sin Roblox) de la Torre: acceso, seguimiento de una carrera, progreso y premios.
-- El servidor llama a estas funciones con la posicion REAL del personaje; el cliente no decide nada.
--
--   * Unlocked: solo se puede jugar el nivel siguiente al ultimo completado (o uno ya completado).
--   * Step: comprueba teletransportes (velocidad horizontal imposible), caidas, checkpoints EN ORDEN y la meta.
--   * Complete: guarda el progreso y decide que ventaja se entrega (las permanentes salen del nivel maximo;
--     las temporales se pueden repetir con espera y tope diario).

local TowerData = require(script.Parent.TowerData)

local TowerRules = {}

-- Times y Last usan claves de TEXTO ("3"): el DataStore no admite tablas con huecos en las claves numericas.
function TowerRules.Key(n: number): string
	return tostring(math.floor(n))
end

-- Datos por defecto de World.Tower.
function TowerRules.Default()
	return { Level = 0, Times = {}, Last = {}, Day = 0, TempToday = 0 }
end

-- Limpia lo que venga del DataStore (campos que falten, tipos y rangos).
function TowerRules.Sanitize(saved)
	local out = TowerRules.Default()
	if type(saved) ~= "table" then
		return out
	end
	local level = tonumber(saved.Level)
	if level and level == level then
		out.Level = math.clamp(math.floor(level), 0, TowerData.Levels)
	end
	for n = 1, TowerData.Levels do
		local k = TowerRules.Key(n)
		local time = type(saved.Times) == "table" and tonumber(saved.Times[k]) or nil
		if time and time == time and time > 0 and n <= out.Level then
			out.Times[k] = math.clamp(math.floor(time * 10 + 0.5) / 10, 0.1, 86400)
		end
		local last = type(saved.Last) == "table" and tonumber(saved.Last[k]) or nil
		if last and last == last and last > 0 then
			out.Last[k] = math.clamp(math.floor(last), 0, 4e9)
		end
	end
	local day = tonumber(saved.Day)
	if day and day == day then
		out.Day = math.clamp(math.floor(day), 0, 1e6)
	end
	local temp = tonumber(saved.TempToday)
	if temp and temp == temp then
		out.TempToday = math.clamp(math.floor(temp), 0, 1000)
	end
	return out
end

function TowerRules.ValidLevel(n): boolean
	return type(n) == "number" and n == math.floor(n) and n >= 1 and n <= TowerData.Levels
end

-- Se puede jugar el nivel n si ya tienes completado el anterior.
function TowerRules.Unlocked(tower, n): boolean
	return TowerRules.ValidLevel(n) and n <= (tower.Level or 0) + 1
end

-- Carrera -------------------------------------------------------------------------------------------------------
function TowerRules.NewRun(level: number, now: number)
	return { Level = level, CP = 0, StartedAt = now, LastPos = nil, LastT = nil, NearGoalWarned = false }
end

-- Posicion donde aparece el jugador al volver (CP 0 = salida, 1 = checkpoint).
function TowerRules.SpawnFor(run)
	local layout = TowerData.Layout(run.Level)
	return layout.Spawns[run.CP] or layout.Spawns[0]
end

local function near(pos, pad): boolean
	local dx, dz = pos.X - pad.X, pos.Z - pad.Z
	return math.sqrt(dx * dx + dz * dz) <= TowerData.CheckRadius
		and math.abs(pos.Y - (pad.Y + TowerData.StandHeight)) <= TowerData.CheckHeight
end

-- Avanza la carrera con la posicion {X, Y, Z} del personaje a la hora `now`.
-- Devuelve una lista de eventos: "teleport", "fell", "checkpoint", "goal_needs_checkpoint", "goal_too_fast", "complete".
function TowerRules.Step(run, pos, now: number)
	local events = {}
	local layout = TowerData.Layout(run.Level)

	if run.LastPos and run.LastT and now > run.LastT then
		local dx, dz = pos.X - run.LastPos.X, pos.Z - run.LastPos.Z
		local dist = math.sqrt(dx * dx + dz * dz)
		if dist > 12 and dist / (now - run.LastT) > TowerData.MaxSpeed then
			run.LastPos = nil
			run.LastT = nil
			table.insert(events, "teleport")
			return events
		end
	end
	run.LastPos = { X = pos.X, Y = pos.Y, Z = pos.Z }
	run.LastT = now

	if pos.Y < TowerData.FallBelowY(layout, run.CP) then
		table.insert(events, "fell")
		return events
	end

	-- Checkpoints: solo el SIGUIENTE en orden cuenta.
	local nextCp = layout.Checkpoints[run.CP + 1]
	if nextCp and near(pos, nextCp) then
		run.CP += 1
		table.insert(events, "checkpoint")
	end

	if near(pos, layout.Goal) then
		if run.CP < #layout.Checkpoints then
			table.insert(events, "goal_needs_checkpoint")
		elseif now - run.StartedAt < layout.MinSeconds then
			table.insert(events, "goal_too_fast")
		else
			table.insert(events, "complete")
		end
	end
	return events
end

-- Progreso y premios ---------------------------------------------------------------------------------------------
-- `day` = numero de dia (Rewards.DayNumber). Devuelve nil si el nivel esta bloqueado, o
-- { First, NewBest, Perk, Level } con la ventaja TEMPORAL a entregar (nil si no toca). Modifica `tower`.
function TowerRules.Complete(tower, n: number, elapsed: number, now: number, day: number)
	if not TowerRules.Unlocked(tower, n) then
		return nil
	end
	if tower.Day ~= day then
		tower.Day = day
		tower.TempToday = 0
	end
	local first = n > (tower.Level or 0)
	if first then
		tower.Level = n
	end
	local seconds = math.clamp(math.floor(elapsed * 10 + 0.5) / 10, 0.1, 86400)
	local k = TowerRules.Key(n)
	local best = tower.Times[k]
	local newBest = best == nil or seconds < best
	if newBest then
		tower.Times[k] = seconds
	end

	local perk = TowerData.Info[n].Perk
	local grant = nil
	if TowerData.IsTemporary(perk) then
		if first then
			grant = perk
			tower.Last[k] = now
		elseif now - (tower.Last[k] or 0) >= TowerData.TempCooldown and tower.TempToday < TowerData.TempPerDay then
			grant = perk
			tower.Last[k] = now
			tower.TempToday += 1
		end
	end
	return { First = first, NewBest = newBest, Perk = grant, Level = tower.Level, Seconds = seconds }
end

-- Segundos que faltan para repetir la ventaja temporal de un nivel (0 si ya se puede).
function TowerRules.TempWait(tower, n: number, now: number): number
	return math.max(0, (tower.Last[TowerRules.Key(n)] or 0) + TowerData.TempCooldown - now)
end

-- Suma de los mejores tiempos de los niveles completados (para el ranking).
function TowerRules.TotalSeconds(tower): number
	local total = 0
	for n = 1, tower.Level or 0 do
		total += tower.Times[TowerRules.Key(n)] or 0
	end
	return total
end

return TowerRules
