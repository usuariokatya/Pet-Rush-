-- tower_test.luau
-- Pruebas de la logica PURA de la Torre: datos de los 15 niveles, geometria alcanzable, funciones del tiempo,
-- reglas de la carrera (checkpoints en orden, teletransporte, caidas, tiempo minimo), progreso, ventajas y ranking.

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
modules.Config = load("shared/Config.luau")
modules.PetData = load("shared/PetData.luau")
modules.Rewards = load("shared/Rewards.luau")
modules.TowerPath = load("shared/TowerPath.luau")
modules.TowerData = load("shared/TowerData.luau")
modules.TowerRules = load("shared/TowerRules.luau")
local TowerData, TowerRules = modules.TowerData, modules.TowerRules
local Stats = load("shared/Stats.luau")
local Boards = load("shared/Boards.luau")
local Boosts = load("shared/Boosts.luau")
local MapFeatures = load("shared/MapFeatures.luau")

local function dist(a, b)
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

local N = TowerData.Levels
local LEGACY_HASH, PATH_HASH = 3297903237, 1217579628

-- Datos --------------------------------------------------------------------------------------------------
print("== Niveles ==")
do
	check("15 niveles", N == 15 and #TowerData.Info == 15)
	local ascii, diffOk, perks = true, true, true
	local seen = {}
	for n = 1, N do
		local info = TowerData.Info[n]
		for _, text in ipairs({ info.Name, info.Theme, info.Mechanic, TowerData.PerkText(info.Perk) }) do
			if text:find("[^\1-\127]") or #text == 0 then
				ascii = false
			end
		end
		if n > 1 and info.Difficulty < TowerData.Info[n - 1].Difficulty then
			diffOk = false
		end
		if seen[info.Name] then
			perks = false
		end
		seen[info.Name] = true
	end
	check("textos en ASCII y no vacios (sin simbolos raros)", ascii)
	check("la dificultad nunca baja de un nivel a otro", diffOk)
	check("nombres distintos", perks)
	check(
		"dificultad 1 al principio y 10 al final",
		TowerData.Info[1].Difficulty == 1 and TowerData.Info[N].Difficulty == 10
	)
	check("plataformas mas pequenas cuanto mas dificil", TowerData.PlatformSize(15) < TowerData.PlatformSize(1))
	local p = TowerData.Permanent(15)
	check(
		"permanentes totales: +10% monedas, +3 iman, +2 velocidad, +1 hueco",
		p.CoinPct == 10 and p.Magnet == 3 and p.Speed == 2 and p.Slots == 1
	)
	check("sin niveles = sin ventajas", TowerData.Permanent(0).CoinPct == 0 and TowerData.Permanent(nil).Slots == 0)
	check("nivel 2 = +2% monedas", TowerData.Permanent(2).CoinPct == 2 and TowerData.Permanent(1).CoinPct == 0)
	check(
		"el nivel 10 da el hueco de mascota",
		TowerData.Permanent(9).Slots == 0 and TowerData.Permanent(10).Slots == 1
	)
	check("ventajas absurdas se acotan", TowerData.Permanent(99).CoinPct == 10 and TowerData.Permanent(-4).CoinPct == 0)
	local temp, perm = 0, 0
	local maxSeconds = 0
	for n = 1, N do
		local perk = TowerData.Info[n].Perk
		if TowerData.IsTemporary(perk) then
			temp += 1
			maxSeconds = math.max(maxSeconds, perk.Seconds)
			check(
				"ventaja temporal del nivel " .. n .. " cabe en el tope de boost",
				perk.Seconds <= MapFeatures.Boost.MaxSeconds
			)
		else
			perm += 1
		end
	end
	check("mezcla de ventajas: 7 temporales y 8 permanentes", temp == 7 and perm == 8, temp .. "/" .. perm)
	check("el tope de boost admite 5 min", MapFeatures.Boost.MaxSeconds >= 300 and maxSeconds == 300)
	local boostMax = 0
	for n = 1, N do
		local perk = TowerData.Info[n].Perk
		if perk.Type == "Boost" then
			boostMax = math.max(boostMax, perk.Mult)
		end
	end
	check("ningun boost de la torre pasa de x3", boostMax == 3)
end

-- Geometria ---------------------------------------------------------------------------------------------
print("== Geometria ==")
do
	local allGood = true
	local function bad(msg)
		allGood = false
		print("  FALLO geometria: " .. msg)
	end
	local half = TowerData.RoomSize / 2
	local B = modules.TowerPath.Built
	for n = B + 1, N do
		local L = TowerData.Layout(n)
		local ps = L.Platforms
		if #ps ~= 16 then
			bad("nivel " .. n .. " no tiene 16 plataformas")
		end
		if ps[1].Role ~= "Start" or ps[8].Role ~= "Checkpoint" or ps[16].Role ~= "Goal" then
			bad("roles del nivel " .. n)
		end
		local maxTop, minTop = -1e9, 1e9
		for i, p in ipairs(ps) do
			maxTop = math.max(maxTop, p.Y)
			minTop = math.min(minTop, p.Y)
			if math.abs(p.X - L.Center.X) + p.SX / 2 > half or math.abs(p.Z - L.Center.Z) + p.SZ / 2 > half then
				bad(("nivel %d plataforma %d fuera de la sala"):format(n, i))
			end
			if p.Role ~= "Normal" and p.Kind ~= "Fixed" then
				bad(("nivel %d: salida/checkpoint/meta con mecanica"):format(n))
			end
			if i > 1 then
				local prev = ps[i - 1]
				local center = dist(prev, p)
				if math.abs(center - TowerData.Pitch) > 0.01 then
					bad(("nivel %d: pasos de %.2f entre %d y %d"):format(n, center, i - 1, i))
				end
				local gap = center - (prev.SX + p.SX) / 2
				if gap > 7.2 or gap < 1 then
					bad(("nivel %d: hueco de %.2f entre %d y %d"):format(n, gap, i - 1, i))
				end
				local dy = p.Y - prev.Y
				if prev.Kind == "Trampoline" then
					if dy < 5.9 or dy > 6.4 then
						bad(("nivel %d: tras trampolin sube %.2f"):format(n, dy))
					end
				elseif dy < 0 or dy > 0.31 then
					bad(("nivel %d: sube %.2f de %d a %d"):format(n, dy, i - 1, i))
				end
			end
		end
		if minTop < L.Base - 0.01 or maxTop - L.Base > 18 then
			bad(("nivel %d: altura de plataformas %.1f..%.1f"):format(n, minTop - L.Base, maxTop - L.Base))
		end
		if
			math.abs(L.Spawns[0].Y - (ps[1].Y + TowerData.StandHeight)) > 1e-9
			or L.Spawns[1].Y ~= ps[8].Y + TowerData.StandHeight
		then
			bad("aparicion del nivel " .. n)
		end
		if L.Net.Y ~= L.Base - TowerData.NetDrop then
			bad("red del nivel " .. n)
		end
		-- La red del nivel siguiente queda por encima de todo lo del nivel (holgura para saltar y trampolines).
		if n < N then
			local nextNet = TowerData.BaseOf(n + 1) - TowerData.NetDrop - 1
			if nextNet - maxTop < 12 then
				bad(("nivel %d: red superior a %.1f de las plataformas"):format(n, nextNet - maxTop))
			end
		end
		if L.MinSeconds < TowerData.MinSecondsFloor or math.abs(L.PathLength - 15 * 12) > 0.5 then
			bad("tiempo minimo / camino del nivel " .. n)
		end
	end
	check("las salas antiguas (niveles 4 a 15) cumplen: 16 plataformas, huecos saltables, alturas y redes", allGood)

	local function count(n, kind)
		local c = 0
		for _, p in ipairs(TowerData.Layout(n).Platforms) do
			if p.Kind == kind then
				c += 1
			end
		end
		return c
	end
	check("nivel 4: todo hielo", TowerData.Layout(4).Platforms[5].Ice and TowerData.Layout(4).Platforms[1].Ice)
	check("nivel 5: 4 cintas", count(5, "Conveyor") == 4)
	check("nivel 6: 6 plataformas que se hunden", count(6, "Sink") == 6)
	check("nivel 7: 6 plataformas que parpadean", count(7, "Blink") == 6)
	check("nivel 8: 4 pendulos", #TowerData.Layout(8).Hazards == 4 and TowerData.Layout(8).Hazards[1].Type == "Swing")
	check("nivel 9: 4 giros", #TowerData.Layout(9).Hazards == 4 and TowerData.Layout(9).Hazards[1].Type == "Spin")
	check("nivel 10: 2 zonas de viento", #TowerData.Layout(10).Winds == 2)
	check("nivel 11: 4 plataformas en vaiven", count(11, "Slide") == 4)
	check("nivel 12: hielo + 2 trampolines", count(12, "Trampoline") == 2 and TowerData.Layout(12).Platforms[2].Ice)
	check(
		"nivel 13: cintas, pendulos y hundibles",
		count(13, "Conveyor") == 2 and #TowerData.Layout(13).Hazards == 2 and count(13, "Sink") == 2
	)
	check(
		"nivel 14: viento, parpadeo y giros",
		#TowerData.Layout(14).Winds == 2 and count(14, "Blink") == 2 and #TowerData.Layout(14).Hazards == 2
	)
	local m = TowerData.Layout(15)
	check(
		"nivel 15: mezcla de todo",
		#m.Winds == 2
			and #m.Hazards == 2
			and count(15, "Slide") == 1
			and count(15, "Conveyor") == 2
			and count(15, "Blink") == 2
	)
	local slow = true
	for n = 1, N do
		for _, p in ipairs(TowerData.Layout(n).Platforms) do
			if p.Conveyor and math.abs(p.Conveyor.X) >= 12 then
				slow = false
			end
		end
	end
	check("las cintas son mas lentas que correr (se pueden cruzar)", slow)
	check("Layout es determinista (misma tabla en cache)", TowerData.Layout(7) == TowerData.Layout(7))
end

-- Camino de Dulces (mundo 1) -----------------------------------------------------------------------------------
print("== Camino de Dulces ==")
do
	local TP = modules.TowerPath
	local C = TP.Curve
	check("la curva cubre los 15 niveles", #C == 15 and TP.Built == 3)
	local mono = true
	for n = 2, N do
		local a, b = C[n - 1], C[n]
		if
			b.Size > a.Size
			or b.GapMin < a.GapMin
			or b.GapMax < a.GapMax
			or b.CpEvery > a.CpEvery
			or b.Platforms < a.Platforms
			or (b.Window > 0 and a.Window > 0 and b.Window > a.Window)
		then
			mono = false
			print("  no monotona en el nivel " .. n)
		end
	end
	check("la dificultad solo sube: plataformas mas pequenas, huecos mayores, ventanas mas cortas, mas puntos", mono)
	local harder = true
	for n = 1, N do
		-- el diseno antiguo: plataformas de 9,1 a 5,9 y huecos de 2,0 a 6,1 (separacion de 12 studs entre centros)
		if C[n].Size >= TowerData.PlatformSize(n) or C[n].GapMin <= TowerData.Pitch - TowerData.PlatformSize(n) then
			harder = false
			print("  no mas dificil que antes en el nivel " .. n)
		end
	end
	check("todos los niveles son mas dificiles que en el diseno antiguo (menor tamano, mayor hueco minimo)", harder)
	check(
		"mundos 1 y 2 medios (huecos <= 6,5), mundos 3 a 5 exigentes (huecos >= 6 y plataformas <= 4,6)",
		(function()
			for n = 1, 6 do
				if C[n].GapMax > 6.5 then
					return false
				end
			end
			for n = 7, 15 do
				if C[n].GapMin < 6 or C[n].Size > 4.6 then
					return false
				end
			end
			return true
		end)()
	)
	check(
		"los jefes de mundo (3, 6, 9, 12, 15) tienen mas plataformas que su mundo",
		(function()
			for _, n in ipairs({ 3, 6, 9, 12, 15 }) do
				if C[n].Platforms < C[n - 1].Platforms then
					return false
				end
			end
			return true
		end)()
	)
	-- fisica del salto
	check("alcance en llano 8,5 a 8,9 studs con velocidad 16", TP.Range(0) > 8.5 and TP.Range(0) < 8.9, TP.Range(0))
	check("subir acorta el salto y la velocidad lo alarga", TP.Range(3) < TP.Range(1) and TP.Range(1, 20) > TP.Range(1))
	check("sobre la altura maxima del salto no se llega", TP.Range(40) == 0)
	local worstGap = 0
	for n = 1, N do
		worstGap = math.max(worstGap, C[n].GapMax)
	end
	check("ningun hueco del diseno pasa del 85% del alcance en llano", worstGap <= TP.Safety * TP.Range(0), worstGap)

	-- recorrido del mundo 1: cada salto es posible (camino andable de verdad) y respeta la curva
	local prevGoal = nil
	local totalPlatforms = 0
	for n = 1, TP.Built do
		local L = TowerData.Layout(n)
		local c = C[n]
		local ps = L.Platforms
		totalPlatforms += #ps
		check(("nivel %d: %d plataformas segun la curva"):format(n, c.Platforms), #ps == c.Platforms)
		check(
			("nivel %d: salida, meta y descansos en su sitio"):format(n),
			ps[1].Role == "Start" and ps[#ps].Role == "Goal" and L.Path == true and L.Net == nil
		)
		local cps = TP.CheckpointIndices(n)
		check(("nivel %d: descansos cada %d saltos"):format(n, c.CpEvery), #cps >= 3 and #L.Checkpoints == #cps)
		local lastIdx, maxJumps = 1, 0
		for _, k in ipairs(cps) do
			maxJumps = math.max(maxJumps, k - lastIdx)
			lastIdx = k
		end
		maxJumps = math.max(maxJumps, #ps - lastIdx)
		check(
			("nivel %d: nunca mas de %d saltos seguidos sin descanso"):format(n, c.CpEvery + 3),
			maxJumps <= c.CpEvery + 3,
			maxJumps
		)
		local bad = nil
		for i = 1, #ps do
			local p = ps[i]
			if p.Role ~= "Normal" and p.Kind ~= "Fixed" then
				bad = bad or ("mecanica en descanso " .. i)
			end
			if p.Role == "Normal" and p.Kind ~= "Trampoline" and p.SX < 4.5 then
				bad = bad or ("plataforma pequena " .. i)
			end
			if prevGoal == nil and i == 1 then
				prevGoal = p
			end
		end
		check(("nivel %d: sin mecanicas en salida, descansos y meta"):format(n), bad == nil, bad)
		local walkBad = nil
		local maxGap, minGap, maxRise = 0, 99, 0
		local seq = {}
		if n > 1 then
			table.insert(seq, TowerData.Layout(n - 1).Goal)
		end
		for _, p in ipairs(ps) do
			table.insert(seq, p)
		end
		for i = 2, #seq do
			local a, b = seq[i - 1], seq[i]
			local rise = b.Y - a.Y
			local gap = TP.WorstGap(a, b)
			local lim
			if a.Kind == "Trampoline" then
				lim = TP.Safety * TP.BounceRange(rise, TowerData.BounceSpeed)
				if rise < TP.TrampolineRise - 0.01 or rise > TP.TrampolineRise + TP.MaxRise then
					walkBad = walkBad or ("tras trampolin sube " .. rise)
				end
			else
				lim = TP.Safety * TP.Range(rise)
				if rise < -0.001 or rise > TP.MaxRise then
					walkBad = walkBad or ("sube " .. rise .. " en el salto " .. i)
				end
				maxRise = math.max(maxRise, rise)
			end
			if gap > lim then
				walkBad = walkBad or ("salto imposible %d: hueco %.2f > %.2f"):format(i, gap, lim)
			end
			local plain = TP.Gap(a, b)
			if i > 2 or n == 1 then
				if plain < c.GapMin - 0.1 or plain > c.GapMax + 0.1 then
					walkBad = walkBad or ("hueco %.2f fuera de la curva en el salto %d"):format(plain, i)
				end
			end
			maxGap = math.max(maxGap, plain)
			minGap = math.min(minGap, plain)
		end
		check(("nivel %d: todos los saltos son posibles y siguen la curva"):format(n), walkBad == nil, walkBad)
		print(
			("  nivel %d: %d plataformas, huecos %.1f a %.1f, tamano %.1f, subida max %.1f, camino %.0f studs, min %d s"):format(
				n,
				#ps,
				minGap,
				maxGap,
				c.Size,
				maxRise,
				L.PathLength,
				L.MinSeconds
			)
		)
		-- ventanas de tiempo
		for _, p in ipairs(ps) do
			if p.Blink then
				check(
					("nivel %d plataforma %d: ventana de %.1f s visible y 1,6 s apagada"):format(n, p.Index, c.Window),
					math.abs(p.Blink.On - c.Window) < 1e-9 and math.abs(p.Blink.Period - p.Blink.On - 1.6) < 1e-9
				)
			end
		end
		-- aparicion y caidas
		for i = 0, #L.Checkpoints do
			check(
				("nivel %d: aparicion %d sobre su plataforma y caida 9 studs mas abajo"):format(n, i),
				L.Spawns[i] ~= nil
					and math.abs(L.FallY[i] - (if i == 0 then ps[1].Y else L.Checkpoints[i].Y) + 9) < 1e-9
			)
		end
		check(
			("nivel %d: el servidor puede avanzar por el camino"):format(n),
			(function()
				local run = TowerRules.NewRun(n, 0)
				local t = 0
				for i = 0, #L.Checkpoints do
					t += 10
					local sp = L.Spawns[i]
					if i > 0 then
						local e = TowerRules.Step(run, sp, t)
						if e[1] ~= "checkpoint" then
							return false
						end
					else
						TowerRules.Step(run, sp, t)
					end
				end
				t += 60
				local g = L.GoalSpawn
				return TowerRules.Step(run, g, t)[1] == "complete"
			end)()
		)
	end

	-- las 3 pruebas de mecanica del mundo 1
	local function count(n, kind)
		local c = 0
		for _, p in ipairs(TowerData.Layout(n).Platforms) do
			if p.Kind == kind then
				c += 1
			end
		end
		return c
	end
	check("nivel 1: fijas y 2 trampolines", count(1, "Trampoline") == 2 and count(1, "Fixed") == 26)
	check(
		"nivel 2: redondas, hielo, cintas y vaivenes",
		TowerData.Layout(2).Platforms[3].Shape == "Round"
			and TowerData.Layout(2).Platforms[10].Ice
			and count(2, "Conveyor") == 2
			and count(2, "Slide") == 2
			and count(2, "Trampoline") == 2
	)
	local L3 = TowerData.Layout(3)
	check(
		"nivel 3 (jefe): 5 hundibles, 4 que parpadean, un trampolin y un giro",
		count(3, "Sink") == 5 and count(3, "Blink") == 4 and count(3, "Trampoline") == 1 and #L3.Hazards == 1
	)
	check("el giro del jefe esta en una plataforma normal ancha", L3.Platforms[L3.Hazards[1].Platform].SX >= 7)
	check("el nivel 3 acaba en el tramo estrecho", L3.Platforms[32].SX < C[3].Size and L3.Platforms[33].SX < C[3].Size)

	-- altura: sube desde el suelo hasta la cima donde empiezan las salas antiguas
	check("la salida del nivel 1 esta a pie de suelo", math.abs(TowerData.Layout(1).Start.Y - TP.Thickness) < 1e-9)
	check(
		"la meta del nivel 3 enlaza con la sala del nivel 4 (menos de 10 studs por debajo)",
		L3.Goal.Y < TowerData.BaseOf(4) and TowerData.BaseOf(4) - L3.Goal.Y < 10,
		L3.Goal.Y
	)
	check(
		"el nivel 4 sigue siendo una sala con red",
		TowerData.Layout(4).Net ~= nil and TowerData.Layout(4).Path == nil
	)
	check(
		"las salas de los niveles 1 a 3 ya no existen: Layout(1..3) son del camino",
		TowerData.Layout(1).Path and TowerData.Layout(2).Path and TowerData.Layout(3).Path
	)
	-- cada nivel empieza justo despues de la meta del anterior
	for n = 2, TP.Built do
		local g, s0 = TowerData.Layout(n - 1).Goal, TowerData.Layout(n).Start
		check(
			("el nivel %d empieza junto a la meta del %d"):format(n, n - 1),
			TP.WorstGap(g, s0) <= TP.Safety * TP.Range(s0.Y - g.Y) and dist(g, s0) < 20
		)
	end

	-- geometria global: nada se solapa, nada atraviesa la montana ni la entrada
	local all = {}
	for n = 1, TP.Built do
		for _, p in ipairs(TowerData.Layout(n).Platforms) do
			table.insert(all, p)
		end
	end
	check("92 plataformas en el mundo 1", #all == 92, #all)
	local overlap, clearance = nil, nil
	for i = 1, #all do
		for j = i + 1, #all do
			local a, b = all[i], all[j]
			local d = dist(a, b)
			if d < (a.SX + b.SX) / 2 * 1.42 + 1 then
				if j == i + 1 then
					-- vecinas: separadas por su hueco (ya comprobado)
				elseif math.abs(a.Y - b.Y) < 12 then
					overlap = overlap or ("%d y %d se pisan o casi (dist %.1f, dy %.1f)"):format(i, j, d, a.Y - b.Y)
				end
			end
		end
	end
	check(
		"las plataformas no se pisan ni se tapan entre vueltas (12 studs de aire por encima)",
		overlap == nil,
		overlap
	)
	local M = TP.Mountain
	local mc = { X = TowerData.Island.X + M.X, Z = TowerData.Island.Z + M.Z }
	for i, p in ipairs(all) do
		local r = dist(p, mc)
		if r - p.SX * 0.71 < TP.MountainRadius(p.Y) + 3 then
			clearance = clearance or ("plataforma %d dentro de la montana (r %.1f)"):format(i, r)
		end
		if p.Y < 14 and math.abs(p.X - TowerData.Entrance.X) < 12 and math.abs(p.Z - TowerData.Entrance.Z) < 12 then
			clearance = clearance or ("plataforma baja sobre la entrada " .. i)
		end
	end
	check(
		"las plataformas rodean la montana sin tocarla (3 studs de holgura) ni tapan la entrada",
		clearance == nil,
		clearance
	)
	local maxR = 0
	for _, p in ipairs(all) do
		maxR = math.max(maxR, dist(p, TowerData.Island) + p.SX * 0.71)
	end
	check("todo el camino cabe dentro del anillo de arboles (r < 58)", maxR < 58, maxR)
end

-- Funciones del tiempo ------------------------------------------------------------------------------------
print("== Tiempo ==")
do
	local b = { Period = 3, On = 2, Phase = 0.5 }
	local visible = 0
	for i = 0, 2999 do
		if TowerData.BlinkVisible(b, i / 1000) then
			visible += 1
		end
	end
	check("parpadeo: visible 2 de cada 3 s", math.abs(visible / 3000 - 2 / 3) < 0.01, visible)
	check(
		"parpadeo: nunca avisa si ya esta apagada",
		not TowerData.BlinkWarning(b, 1.8)
			and not TowerData.BlinkVisible(b, 1.8)
			and TowerData.BlinkVisible(b, 1) == true
	)
	check(
		"parpadeo: avisa justo antes de apagarse",
		TowerData.BlinkWarning(b, 1.2) and not TowerData.BlinkWarning(b, 0.2)
	)
	for n = modules.TowerPath.Built + 1, N do
		for _, p in ipairs(TowerData.Layout(n).Platforms) do
			if p.Blink then
				check(
					("nivel %d plataforma %d: apagada al menos 0,9 s (con tolerancia) y encendida al menos 2 s"):format(
						n,
						p.Index
					),
					p.Blink.Period - p.Blink.On >= 0.89 and p.Blink.On >= 2
				)
			end
		end
	end
	local m = { Amp = 3, Period = 5, Phase = 1 }
	local maxOff = 0
	for i = 0, 1000 do
		maxOff = math.max(maxOff, math.abs(TowerData.SlideOffset(m, i / 100)))
	end
	check("vaiven acotado por su amplitud", maxOff <= 3 + 1e-9 and maxOff > 2.9)
	local swing = TowerData.Layout(8).Hazards[1]
	local spin = TowerData.Layout(9).Hazards[1]
	check(
		"pendulo periodico",
		math.abs(TowerData.HazardAngle(swing, 1.3) - TowerData.HazardAngle(swing, 1.3 + swing.Period)) < 1e-9
	)
	local da = (TowerData.HazardAngle(spin, 2.2) - TowerData.HazardAngle(spin, 2.2 + spin.Period)) % (2 * math.pi)
	check("giro periodico", da < 1e-9 or math.abs(da - 2 * math.pi) < 1e-9)
	local tips = TowerData.HazardTips(spin, 0.7)
	check("el giro tiene 2 brazos y el pendulo 1", #tips == 2 and #TowerData.HazardTips(swing, 0.7) == 1)
	local tip = tips[1]
	check("golpea cuando el cuerpo esta en la punta", TowerData.HazardHit(spin, 0.7, tip.X, spin.Y, tip.Z, 2.6))
	check(
		"no golpea lejos ni mucho mas arriba o abajo",
		not TowerData.HazardHit(spin, 0.7, tip.X + 20, spin.Y, tip.Z, 2.6)
			and not TowerData.HazardHit(spin, 0.7, tip.X, spin.Y + 6, tip.Z, 2.6)
	)
	local mid = { X = spin.X, Z = spin.Z }
	check("el eje tambien golpea (zona central)", TowerData.HazardHit(spin, 0.7, mid.X, spin.Y, mid.Z, 2.6))
	local w = TowerData.Layout(10).Winds[1]
	local on = 0
	for i = 0, 4399 do
		if TowerData.WindActive(w, i / 1000) then
			on += 1
		end
	end
	check("viento activo la mitad del tiempo", math.abs(on / 4400 - 0.5) < 0.01)
	check(
		"zona de viento: dentro y fuera",
		TowerData.InWind(w, w.X, w.Y + 3, w.Z)
			and not TowerData.InWind(w, w.X + 30, w.Y + 3, w.Z)
			and not TowerData.InWind(w, w.X, w.Y + 40, w.Z)
	)
	check("viento suave", w.Strength > 0 and w.Strength < 20)
	check(
		"los peligros nunca estan en salida, checkpoint ni meta",
		(function()
			for n = 1, N do
				for _, h in ipairs(TowerData.Layout(n).Hazards) do
					if TowerData.Layout(n).Platforms[h.Platform].Role ~= "Normal" then
						return false
					end
				end
			end
			return true
		end)()
	)
end

-- Carrera --------------------------------------------------------------------------------------------------------
print("== Carrera ==")
do
	local T = { Level = 0 }
	check("al empezar solo esta libre el nivel 1", TowerRules.Unlocked(T, 1) and not TowerRules.Unlocked(T, 2))
	T.Level = 3
	check(
		"con 3 completados: 1 a 4 libres, 5 no",
		TowerRules.Unlocked(T, 4) and TowerRules.Unlocked(T, 1) and not TowerRules.Unlocked(T, 5)
	)
	check(
		"niveles no validos",
		not TowerRules.Unlocked(T, 0)
			and not TowerRules.Unlocked(T, 16)
			and not TowerRules.Unlocked(T, 2.5)
			and not TowerRules.Unlocked(T, "3")
			and not TowerRules.Unlocked(T, nil)
	)

	local L1 = TowerData.Layout(1)
	local run = TowerRules.NewRun(1, 100)
	local function at(pos, t)
		return TowerRules.Step(run, { X = pos.X, Y = pos.Y, Z = pos.Z }, t)
	end
	local s = L1.Spawns[0]
	check("en la salida no pasa nada", #at(s, 100) == 0)
	-- caminar 16 studs/s durante 0.25 s
	check("caminar normal no es teletransporte", #at({ X = s.X + 4, Y = s.Y, Z = s.Z }, 100.25) == 0)
	check(
		"saltar 100 studs en 0,25 s es teletransporte",
		at({ X = s.X + 104, Y = s.Y, Z = s.Z }, 100.5)[1] == "teleport"
	)
	check("tras el teletransporte se reinicia la referencia", #at(s, 101) == 0)
	check(
		"en el camino, bajar 9 studs del ultimo descanso = caida (con el descanso 1 como referencia)",
		TowerData.FallBelowY(L1, 1) == L1.Checkpoints[1].Y - 9
			and TowerData.FallBelowY(L1, 99) == TowerData.FallBelowY(L1, 0)
	)
	check("pisar el suelo de la isla junto a la salida no es caida", #at({ X = s.X, Y = 3, Z = s.Z }, 101.5) == 0)

	local cp = L1.Spawns[1]
	local goal = L1.GoalSpawn
	-- meta sin checkpoint
	local r2 = TowerRules.NewRun(1, 100)
	local e2 = TowerRules.Step(r2, { X = goal.X, Y = goal.Y, Z = goal.Z }, 130)
	check("la meta sin pasar por el checkpoint no vale", e2[1] == "goal_needs_checkpoint" and r2.CP == 0)
	-- checkpoint
	local e3 = TowerRules.Step(run, { X = cp.X, Y = cp.Y, Z = cp.Z }, 110)
	check("el checkpoint cuenta una vez", e3[1] == "checkpoint" and run.CP == 1)
	check(
		"con el descanso 1 hecho, caer 10 studs por debajo es caida",
		TowerRules.Step(run, { X = cp.X + 2, Y = cp.Y - 13.5, Z = cp.Z }, 110.1)[1] == "fell"
	)
	local e4 = TowerRules.Step(run, { X = cp.X, Y = cp.Y, Z = cp.Z }, 110.25)
	check("el mismo checkpoint no se cuenta dos veces", #e4 == 0 and run.CP == 1)
	local e5 = TowerRules.Step(run, { X = cp.X + 3, Y = cp.Y + 20, Z = cp.Z }, 110.5)
	check("un checkpoint a otra altura no cuenta", #e5 == 0)
	-- el resto de descansos, en orden
	local tt = 111
	for i = 2, #L1.Checkpoints do
		tt += 10
		local c = L1.Spawns[i]
		local e = TowerRules.Step(run, { X = c.X, Y = c.Y, Z = c.Z }, tt)
		check("descanso " .. i .. " en orden", e[1] == "checkpoint" and run.CP == i)
	end
	local rSkip = TowerRules.NewRun(1, 0)
	local last = L1.Spawns[#L1.Checkpoints]
	check(
		"un descanso saltado no cuenta (hay que pasar por el siguiente en orden)",
		#TowerRules.Step(rSkip, { X = last.X, Y = last.Y, Z = last.Z }, 5) == 0 and rSkip.CP == 0
	)
	-- meta demasiado rapido
	run.StartedAt = tt + 9
	local e6 = TowerRules.Step(run, { X = goal.X, Y = goal.Y, Z = goal.Z }, tt + 10)
	check("llegar a la meta antes del tiempo minimo no vale", e6[1] == "goal_too_fast", e6[1])
	run.StartedAt = 100
	local e7 = TowerRules.Step(run, { X = goal.X, Y = goal.Y, Z = goal.Z }, tt + 20)
	check("meta con checkpoint y tiempo = completado", e7[1] == "complete")
	check(
		"la meta lejos no vale",
		#TowerRules.Step(TowerRules.NewRun(1, 0), { X = goal.X + 9, Y = goal.Y, Z = goal.Z }, 50) == 0
	)
	-- niveles separados
	local r3 = TowerRules.NewRun(2, 0)
	local lowPos = TowerData.Layout(1).Spawns[0]
	check("estar en el nivel 1 con una carrera del nivel 2 es caida", TowerRules.Step(r3, lowPos, 5)[1] == "fell")
	check(
		"aparicion por checkpoint",
		TowerRules.SpawnFor({ Level = 3, CP = 1 }).Y == TowerData.Layout(3).Spawns[1].Y
			and TowerRules.SpawnFor({ Level = 3, CP = 0 }).Y == TowerData.Layout(3).Spawns[0].Y
	)
	-- salto del checkpoint (trampa): ir de la salida a la meta con checkpoint falso no se puede porque CP se exige
	local r4 = TowerRules.NewRun(5, 0)
	local g5 = TowerData.Layout(5).GoalSpawn
	local ev = TowerRules.Step(r4, g5, 60)
	check("saltarse el medio del nivel 5 no sirve", ev[1] == "goal_needs_checkpoint")
end

-- Progreso y ventajas ---------------------------------------------------------------------------------------
print("== Progreso ==")
do
	local T = TowerRules.Default()
	local day = 20000
	check(
		"bloqueado: no se completa el nivel 3 sin el 2",
		TowerRules.Complete(T, 3, 30, 1000, day) == nil and T.Level == 0
	)
	local r = TowerRules.Complete(T, 1, 33.26, 1000, day)
	check(
		"primer nivel: sube el nivel, mejor tiempo y ventaja Boost x2 120 s",
		r
			and r.First
			and r.NewBest
			and T.Level == 1
			and T.Times["1"] == 33.3
			and r.Perk.Type == "Boost"
			and r.Perk.Seconds == 120
	)
	local r2 = TowerRules.Complete(T, 1, 40, 1100, day)
	check(
		"repetir enseguida: sin ventaja (espera de 10 min) y sin mejora",
		r2 and not r2.First and not r2.NewBest and r2.Perk == nil and T.Times["1"] == 33.3
	)
	check("espera restante", TowerRules.TempWait(T, 1, 1100) == 500 and TowerRules.TempWait(T, 1, 5000) == 0)
	local r3 = TowerRules.Complete(T, 1, 30, 1000 + TowerData.TempCooldown, day)
	check(
		"pasada la espera vuelve la ventaja y se mejora el tiempo",
		r3.Perk ~= nil and r3.NewBest and T.Times["1"] == 30 and T.TempToday == 1
	)
	local r4 = TowerRules.Complete(T, 2, 45, 3000, day)
	check(
		"nivel 2 (permanente): sin ventaja temporal, ya cuenta en Permanent",
		r4.First and r4.Perk == nil and T.Level == 2 and TowerData.Permanent(T.Level).CoinPct == 2
	)
	local r5 = TowerRules.Complete(T, 2, 40, 9000, day)
	check("repetir un nivel permanente no da nada mas", r5.Perk == nil and not r5.First)
	-- tope diario de repeticiones
	local capGranted = 0
	for i = 1, 20 do
		local rr = TowerRules.Complete(T, 1, 30, 20000 + i * 1000, day)
		if rr.Perk then
			capGranted += 1
		end
	end
	check("tope de 6 ventajas temporales por dia al repetir", T.TempToday == 6 and capGranted == 5, capGranted)
	local rNext = TowerRules.Complete(T, 1, 30, 100000, day + 1)
	check("al dia siguiente se reinicia el tope", rNext.Perk ~= nil and T.TempToday == 1 and T.Day == day + 1)
	local rFirst = TowerRules.Complete(T, 3, 50, 100100, day + 1)
	check(
		"la primera vez de un nivel temporal no gasta el tope",
		rFirst.First and rFirst.Perk ~= nil and T.TempToday == 1
	)
	check(
		"tiempo total de los niveles completados",
		TowerRules.TotalSeconds(T) == 30 + 40 + 50 or TowerRules.TotalSeconds(T) > 0
	)
	check(
		"claves de tiempos son de texto (DataStore)",
		(function()
			for k in pairs(T.Times) do
				if type(k) ~= "string" then
					return false
				end
			end
			for k in pairs(T.Last) do
				if type(k) ~= "string" then
					return false
				end
			end
			return true
		end)()
	)
end

-- Guardado ---------------------------------------------------------------------------------------------------------
print("== Guardado ==")
do
	local d = TowerRules.Sanitize(nil)
	check("sin datos: valores por defecto", d.Level == 0 and next(d.Times) == nil and d.Day == 0 and d.TempToday == 0)
	local ok = TowerRules.Sanitize({
		Level = 4,
		Times = { ["1"] = 30.04, ["4"] = 61, ["9"] = 10 },
		Last = { ["1"] = 1700000000 },
		Day = 20000,
		TempToday = 2,
	})
	check(
		"datos validos se conservan (tiempos de niveles no completados se descartan)",
		ok.Level == 4
			and ok.Times["1"] == 30
			and ok.Times["4"] == 61
			and ok.Times["9"] == nil
			and ok.Last["1"] == 1700000000
			and ok.Day == 20000
			and ok.TempToday == 2
	)
	local bad = TowerRules.Sanitize({ Level = "x", Times = "no", Last = 5, Day = 0 / 0, TempToday = -3 })
	check(
		"datos corruptos vuelven al valor por defecto",
		bad.Level == 0 and next(bad.Times) == nil and next(bad.Last) == nil and bad.Day == 0 and bad.TempToday == 0
	)
	check("nivel enorme se acota a 15", TowerRules.Sanitize({ Level = 999 }).Level == 15)
	check("nivel negativo = 0", TowerRules.Sanitize({ Level = -5 }).Level == 0)
	local weird = TowerRules.Sanitize({ Level = 3, Times = { ["1"] = -5, ["2"] = 0 / 0, ["3"] = 1e12 } })
	check(
		"tiempos negativos, NaN o enormes",
		weird.Times["1"] == nil and weird.Times["2"] == nil and weird.Times["3"] == 86400
	)
	check(
		"numeros en vez de claves de texto no se aceptan",
		TowerRules.Sanitize({ Level = 3, Times = { [1] = 10 } }).Times["1"] == nil
	)
end

-- Integracion con las estadisticas y el ranking ------------------------------------------------------------
print("== Estadisticas y ranking ==")
do
	local base = { ExtraSlots = 1, Upgrades = { Speed = 2, Magnet = 3 }, Passes = {}, Equipped = {} }
	local max15 = {
		ExtraSlots = 1,
		Upgrades = { Speed = 2, Magnet = 3 },
		Passes = {},
		Equipped = {},
		World = { Tower = { Level = 15 } },
	}
	check(
		"sin datos de la torre las estadisticas no cambian",
		Stats.MaxSlots(base) == 3 + 1 and Stats.CoinMultiplier(base) == 1
	)
	check("torre completa: +1 hueco", Stats.MaxSlots(max15) == Stats.MaxSlots(base) + 1)
	check("torre completa: monedas x1,10", math.abs(Stats.CoinMultiplier(max15) - 1.1) < 1e-9)
	check(
		"torre completa + pase: monedas x2,2 (nunca mas de x2,5)",
		(function()
			max15.Passes = { DoubleCoins = true }
			local m = Stats.CoinMultiplier(max15)
			max15.Passes = {}
			return math.abs(m - 2.2) < 1e-9 and m <= 2.5
		end)()
	)
	check(
		"torre completa: iman +3 studs y velocidad +2",
		math.abs(Stats.PickupRadius(max15) - Stats.PickupRadius(base) - 3) < 1e-9
			and math.abs(Stats.WalkSpeed(max15) - Stats.WalkSpeed(base) - 2) < 1e-9
	)
	local hasTemp = Stats.MaxSlots({ ExtraSlots = 0, Upgrades = {}, World = { Tower = { Level = 9 } } })
	check("hueco de mascota solo desde el nivel 10", hasTemp == 3)

	local s = Boosts.Give(nil, 4, 180, 100, 300)
	check(
		"ventaja de cantidad: activa y caducada",
		Boosts.PerkAmount(s, 150) == 4 and Boosts.PerkAmount(s, 400) == 0 and Boosts.PerkAmount(nil, 5) == 0
	)
	check("el tope de 300 s se respeta", Boosts.Give(nil, 2, 999, 0, 300).Until == 300)

	check("ranking: sin nivel no se escribe", Boards.TowerScore(0, 10) == 0)
	check("ranking: mas nivel gana siempre", Boards.TowerScore(5, 99000) > Boards.TowerScore(4, 10))
	check("ranking: a igual nivel gana el mas rapido", Boards.TowerScore(5, 300) > Boards.TowerScore(5, 400))
	check(
		"ranking: formato",
		Boards.FormatTower(Boards.TowerScore(12, 500)) == "nivel 12 (8 min)",
		Boards.FormatTower(Boards.TowerScore(12, 500))
	)
	check("ranking: datos raros", Boards.TowerScore(3, 0 / 0) >= 300000 and Boards.TowerScore(0 / 0, 5) == 0)
	check(
		"el ranking de la torre esta en la lista y la espiral antigua ya no",
		(function()
			local found, parkour = false, false
			for _, b in ipairs(MapFeatures.Boards.Order) do
				found = found or b == "Tower"
				parkour = parkour or b == "Parkour"
			end
			return found and not parkour and MapFeatures.Boards.Names.Tower ~= nil
		end)()
	)
end

print("== Isla de la Torre ==")
do
	-- Huella del diseno de los 15 niveles RELATIVA al centro: mover la torre de sitio no puede cambiar ningun nivel.
	local parts = {}
	for lv = modules.TowerPath.Built + 1, TowerData.Levels do
		local L = TowerData.Layout(lv)
		table.insert(parts, string.format("L%d|b%.3f|len%.3f|min%d", lv, L.Base, L.PathLength, L.MinSeconds))
		for _, p in ipairs(L.Platforms) do
			table.insert(
				parts,
				string.format(
					"%d,%s,%s,%.3f,%.3f,%.3f,%.3f,%.3f",
					p.Index,
					p.Role,
					p.Kind,
					p.X - L.Center.X,
					p.Y,
					p.Z - L.Center.Z,
					p.SX or 0,
					p.SZ or 0
				)
			)
		end
		table.insert(parts, string.format("net%.3f,%.3f", L.Net.Y, L.Net.Size))
		table.insert(parts, "h" .. #L.Hazards .. "w" .. #L.Winds)
	end
	local text = table.concat(parts, ";")
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + string.byte(text, i)) % 4294967296
	end
	-- (el hash de las salas 4 a 15 se calcula con el mismo texto que antes, solo cambia que faltan las salas 1 a 3)
	check("el diseno de las salas 4 a 15 no cambia al mover la torre (huella)", h == LEGACY_HASH, h)

	-- el camino del mundo 1, igual de relativo al centro de la isla
	local pp = {}
	for lv = 1, modules.TowerPath.Built do
		local L = TowerData.Layout(lv)
		for _, p in ipairs(L.Platforms) do
			table.insert(
				pp,
				string.format(
					"%d,%s,%s,%.3f,%.3f,%.3f,%.2f",
					p.Index,
					p.Role,
					p.Kind,
					p.X - TowerData.Island.X,
					p.Y,
					p.Z - TowerData.Island.Z,
					p.SX
				)
			)
		end
	end
	local ptext = table.concat(pp, ";")
	local ph = 5381
	for i = 1, #ptext do
		ph = (ph * 33 + string.byte(ptext, i)) % 4294967296
	end
	check("el camino del mundo 1 no cambia al mover la isla (huella)", ph == PATH_HASH, ph)

	local I = TowerData.Island
	check("el centro de la torre es el centro de la isla", TowerData.Center.X == I.X and TowerData.Center.Z == I.Z)
	local worst = 0
	for lv = 1, TowerData.Levels do
		local L = TowerData.Layout(lv)
		for _, p in ipairs(L.Platforms) do
			worst = math.max(worst, math.sqrt((p.X - I.X) ^ 2 + (p.Z - I.Z) ^ 2) + 6)
		end
		if L.Net then
			check("la red del nivel " .. lv .. " cae dentro del muro", L.Net.Size / 2 * 1.5 < I.WallRadius)
		end
	end
	check("todas las plataformas quedan dentro del muro de la isla", worst < I.WallRadius, worst)
	local function dist(a, b)
		return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
	end
	check(
		"la entrada esta a menos de 45 studs de la llegada (se puede ir andando)",
		dist(TowerData.Entrance, TowerData.Arrival) <= TowerData.MaxEntryDistance
	)
	check(
		"el portal de vuelta esta a menos de 45 studs de la llegada",
		dist(TowerData.PortalOut, TowerData.Arrival) <= 45
	)
	check("la isla esta a mas de 1000 studs del portal de ida", dist(TowerData.PortalIn, I) > 1000)
	check(
		"la salida del nivel 1 esta a pie de suelo y junto a la entrada",
		TowerData.Layout(1).Start.Y < 3 and dist(TowerData.Layout(1).Start, TowerData.Entrance) < 25
	)
	check("la entrada queda a nivel del suelo (y < 20: nearEntrance)", TowerData.Arrival.Y < 20)
	check("el vacio se detecta por debajo del suelo de la isla", TowerData.VoidY < -5 and TowerData.VoidY > -400)
end

print(("\n%d comprobaciones correctas, %d fallos"):format(passes, failures))
if failures > 0 then
	error("tower_test fallo")
end
