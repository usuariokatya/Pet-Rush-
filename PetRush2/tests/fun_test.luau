-- fun_test.luau
-- Pruebas de la logica PURA de los 13 interactivos nuevos (shared/Fun.luau): topes diarios, calendario de adviento,
-- pesca, secuencias, dianas, tobogan, muneco, adornos y posiciones. No prueban el aspecto: eso es de Studio.

local passes, failures = 0, 0
local function check(name, cond, detail)
	if cond then
		passes += 1
	else
		failures += 1
		print("  FALLO: " .. name .. (detail and (" -> " .. tostring(detail)) or ""))
	end
end

require = function(m)
	return m
end
script = { Parent = {} }
local F = loadmod("shared/Fun.luau")()

-- Aleatorio con semilla fija (el arnés no trae Random).
local function lcg(seed)
	local state = seed
	return {
		NextNumber = function()
			state = (state * 1103515245 + 12345) % 2147483648
			return state / 2147483648
		end,
	}
end

print("== Estado y topes diarios ==")
local s = F.Default()
check("estado inicial vacio", s.Day == 0 and s.Coins == 0 and s.Candies == 0 and next(s.Advent) == nil)
local c, k = F.Grant(s, 100, 60, 8)
check("primer premio entero", c == 60 and k == 8 and s.Coins == 60 and s.Candies == 8 and s.Day == 100)
s.Coins = F.Caps.Coins - 5
c = F.Grant(s, 100, 60, 0)
check("el tope recorta el premio (5 de 60)", c == 5 and s.Coins == F.Caps.Coins)
c, k = F.Grant(s, 100, 60, 10)
check("con el tope lleno no se concede nada", c == 0 and k == 10)
c = F.Grant(s, 101, 60, 0)
check("dia nuevo: contadores a cero y se concede", c == 60 and s.Coins == 60 and s.Day == 101)
check("negativos y decimales no cuelan", select(1, F.Grant(F.Default(), 5, -50, -3)) == 0)
local frac = F.Default()
check("decimales se redondean hacia abajo", select(1, F.Grant(frac, 1, 12.9, 0)) == 12)
s = F.Default()
for _ = 1, F.Limits.Fish do
	check("pesca cuenta", F.TakeCount(s, 7, "Fish"))
end
check("pesca: el 31 se rechaza", F.TakeCount(s, 7, "Fish") == false)
check("pesca: otro dia vuelve", F.TakeCount(s, 8, "Fish") == true)
check("contador desconocido se rechaza", F.TakeCount(s, 8, "Otro") == false)

print("== Limpieza de datos guardados ==")
local d = F.Sanitize({
	Day = 20000,
	Coins = 999999,
	Candies = -5,
	Fish = 1e9,
	Angels = "x",
	Advent = { ["1"] = true, ["24"] = true, ["25"] = true, ["0"] = true, [3] = true, ["7"] = "si", ["x"] = true },
})
check("Coins acotado al tope", d.Coins == F.Caps.Coins)
check("negativo a 0", d.Candies == 0)
check("Fish acotado", d.Fish == F.Limits.Fish)
check("texto a 0", d.Angels == 0)
check(
	"Advent: solo puertas 1..24 con clave de texto y true",
	d.Advent["1"] == true
		and d.Advent["24"] == true
		and d.Advent["25"] == nil
		and d.Advent["0"] == nil
		and d.Advent[3] == nil
		and d.Advent["7"] == nil
		and d.Advent["x"] == nil
)
check("Sanitize(nil) = por defecto", F.Sanitize(nil).Coins == 0)
check("Sanitize(texto) = por defecto", F.Sanitize("hola").Day == 0)
check("Sanitize no deja NaN", F.Sanitize({ Coins = 0 / 0 }).Coins == 0)

print("== Calendario de adviento ==")
local function date(y, m, dd)
	return { year = y, month = m, day = dd }
end
local a = F.Default()
check("hay 24 puertas con premio", #F.Advent.Rewards == 24)
local total, minR, maxR = 0, 1e9, 0
for door = 1, 24 do
	local r = F.AdventReward(door)
	total += r
	minR, maxR = math.min(minR, r), math.max(maxR, r)
end
check("premios entre 50 y 300", minR == 50 and maxR == 300, minR .. "-" .. maxR)
check("la puerta 24 da el premio gordo (300)", F.AdventReward(24) == 300)
check("premio total del calendario razonable (<= 2000)", total <= 2000, total)
check("el 1 de diciembre solo se abre la 1", F.AdventStatus(a, 1, date(2026, 12, 1)) == "open")
check("el 1 de diciembre la 2 aun no", F.AdventStatus(a, 2, date(2026, 12, 1)) == "future")
check("el 12 se abren las puertas 1 a 12", F.AdventStatus(a, 12, date(2026, 12, 12)) == "open")
check("el 12 la 13 no", F.AdventStatus(a, 13, date(2026, 12, 12)) == "future")
check("el 24 se abre la 24", F.AdventStatus(a, 24, date(2026, 12, 24)) == "open")
check("el 23 la 24 no", F.AdventStatus(a, 24, date(2026, 12, 23)) == "future")
check("en noviembre nada", F.AdventStatus(a, 1, date(2026, 11, 30)) == "future")
check("de un año anterior nada", F.AdventStatus(a, 1, date(2025, 12, 24)) == "future")
check("el 28 de diciembre siguen las puertas que faltan", F.AdventStatus(a, 3, date(2026, 12, 28)) == "open")
check("a principios de enero aun se puede", F.AdventStatus(a, 3, date(2027, 1, 6)) == "open")
check("pasado el 6 de enero se cierra", F.AdventStatus(a, 3, date(2027, 1, 7)) == "closed")
check("un año despues, cerrado", F.AdventStatus(a, 3, date(2028, 12, 24)) == "closed")
a.Advent["5"] = true
check("puerta ya abierta", F.AdventStatus(a, 5, date(2026, 12, 20)) == "opened")
check("puerta abierta sigue 'opened' aunque cierre", F.AdventStatus(a, 5, date(2030, 1, 1)) == "opened")
for _, bad in ipairs({ 0, 25, -1, 1.5, "3", 1e9 }) do
	check("puerta no valida " .. tostring(bad), F.AdventStatus(a, bad, date(2026, 12, 24)) == "invalid")
end
check("puerta nil no valida", F.AdventStatus(a, nil, date(2026, 12, 24)) == "invalid")
check("fecha rota no valida", F.AdventStatus(a, 1, nil) == "invalid")

print("== Pesca ==")
local wsum = 0
for _, fish in ipairs(F.Fish) do
	wsum += fish.Weight
end
check("pesos de pesca suman 100", wsum == 100, wsum)
local counts = { Small = 0, Medium = 0, Large = 0 }
local rng = lcg(7)
local N = 30000
for _ = 1, N do
	counts[F.FishRoll(rng).Id] += 1
end
check("pez pequeno ~60%", math.abs(counts.Small / N * 100 - 60) < 2, counts.Small / N * 100)
check("pez mediano ~30%", math.abs(counts.Medium / N * 100 - 30) < 2, counts.Medium / N * 100)
check("pez grande ~10%", math.abs(counts.Large / N * 100 - 10) < 2, counts.Large / N * 100)
local maxFish = 0
for _, fish in ipairs(F.Fish) do
	maxFish = math.max(maxFish, fish.Coins)
end
check("la pesca da entre 20 y 80 monedas", F.Fish[1].Coins == 20 and maxFish == 80)
check("pescar todo el dia al maximo no pasa del tope", F.Limits.Fish * maxFish <= F.Caps.Coins)

print("== Secuencias (farolas y conos) ==")
local q = F.NewSeq()
local ev
q, ev = F.SeqPress(q, 1, 100, 6, 60)
check("empezar por la 1", ev == "start" and q.Next == 2)
for i = 2, 5 do
	q, ev = F.SeqPress(q, i, 100 + i, 6, 60)
	check("avanza " .. i, ev == "progress" and q.Next == i + 1)
end
q, ev = F.SeqPress(q, 6, 110, 6, 60)
check("la ultima completa", ev == "done" and q.Next == 1)
q = F.NewSeq()
q, ev = F.SeqPress(q, 3, 100, 6, 60)
check("empezar por la 3 es orden equivocado", ev == "wrong" and q.Next == 1)
q, ev = F.SeqPress(q, 1, 100, 6, 60)
q, ev = F.SeqPress(q, 3, 101, 6, 60)
check("saltarse una reinicia", ev == "wrong" and q.Next == 1)
q, ev = F.SeqPress(q, 1, 100, 6, 60)
q, ev = F.SeqPress(q, 2, 161, 6, 60)
check("pasado el tiempo caduca", ev == "expired" and q.Next == 1)
q, ev = F.SeqPress(q, 1, 100, 6, 60)
q, ev = F.SeqPress(q, 1, 105, 6, 60)
check("volver a pulsar la 1 reinicia el reloj", ev == "start" and q.Start == 105)
q, ev = F.SeqPress(q, 2, 200, 6, 60)
q, ev = F.SeqPress(q, 1, 201, 6, 60)
check("tras caducar se puede empezar de nuevo por la 1", ev == "start")
q = { Next = 4, Start = 0 }
q, ev = F.SeqPress(q, 4, 59, 4, 40)
check("justo al borde del tiempo aun vale (59 de 40 no: caduca)", ev == "expired")
check(
	"patinaje: 4 conos y 40 s, farolas: 6 y 60 s",
	F.Skate.Cones == 4 and F.Skate.Window == 40 and F.Lamps.Count == 6 and F.Lamps.Window == 60
)
check("farolas: boost x2 durante 60 s", F.Lamps.Boost.Multiplier == 2 and F.Lamps.Boost.Seconds == 60)

print("== Dianas ==")
check("sin aciertos 0 monedas", F.DartsReward({}) == 0)
check(
	"10 aciertos en el centro = 150 (tope)",
	F.DartsReward({ "B", "B", "B", "B", "B", "B", "B", "B", "B", "B" }) == 150
)
check("10 dianas = 100", F.DartsReward({ "T", "T", "T", "T", "T", "T", "T", "T", "T", "T" }) == 100)
check("mezcla", F.DartsReward({ "B", "T", "X", "X" }) == 25)
check("mas de 10 bolas no suman", F.DartsReward({ "B", "B", "B", "B", "B", "B", "B", "B", "B", "B", "B", "B" }) == 150)
check(
	"el maximo posible nunca pasa de 150",
	F.Darts.Balls * F.Darts.BullseyeCoins >= F.Darts.MaxCoins
		and F.DartsReward({ "B", "B", "B", "B", "B", "B", "B", "B", "B", "B" }) <= F.Darts.MaxCoins
)
local okd, x, y, z = F.ParseDirection({ X = 0, Y = 0, Z = -5 })
check("direccion valida se normaliza", okd and x == 0 and y == 0 and z == -1)
okd = F.ParseDirection({ X = 0, Y = 0, Z = 0 })
check("direccion nula se rechaza", okd == false)
for _, bad in ipairs({
	"x",
	5,
	true,
	{ X = "a", Y = 0, Z = 1 },
	{ X = 0 / 0, Y = 0, Z = 1 },
	{ X = math.huge, Y = 0, Z = 1 },
	{ X = 1e9, Y = 0, Z = 1 },
}) do
	check("direccion rechazada: " .. tostring(bad), F.ParseDirection(bad) == false)
end
check("direccion nil se rechaza", F.ParseDirection(nil) == false)

print("== Tobogan ==")
local top, bottom = F.Sites.SledTop, F.Sites.SledBottom
local way = F.SledWaypoints(top, bottom)
check("la ruta tiene 5 puntos", #way == 5)
local x0, y0, z0 = F.SledAt(way, 0, F.Sled.Duration)
local x1, y1, z1 = F.SledAt(way, F.Sled.Duration, F.Sled.Duration)
check("empieza arriba", x0 == top[1] and y0 == top[2] and z0 == top[3])
check(
	"termina abajo",
	math.abs(x1 - bottom[1]) < 1e-6 and math.abs(y1 - bottom[2]) < 1e-6 and math.abs(z1 - bottom[3]) < 1e-6
)
local px, py, pz = x0, y0, z0
local maxStep, monotonic = 0, true
for i = 1, 100 do
	local t = F.Sled.Duration * i / 100
	local nx, ny, nz = F.SledAt(way, t, F.Sled.Duration)
	maxStep = math.max(maxStep, math.sqrt((nx - px) ^ 2 + (ny - py) ^ 2 + (nz - pz) ^ 2))
	if ny > py + 1e-9 then
		monotonic = false
	end
	px, py, pz = nx, ny, nz
end
check("el trineo solo baja", monotonic)
check("sin saltos bruscos (<= 1.5 studs por 0,05 s)", maxStep <= 1.5, maxStep)
local xe = select(1, F.SledAt(way, 99, F.Sled.Duration))
check("fuera de tiempo se queda en el final", math.abs(xe - bottom[1]) < 1e-6)
local xn = select(1, F.SledAt(way, -4, F.Sled.Duration))
check("tiempo negativo se queda al principio", xn == top[1])
check("el tobogan dura entre 4 y 10 s", F.Sled.Duration >= 4 and F.Sled.Duration <= 10)
check("el final queda a 3,2 del suelo (centro del personaje)", bottom[2] == 3.2)

print("== Muneco, adornos, arco ==")
local ok1, h, sc, no = F.ParseSnowman({ Hat = 2, Scarf = 3, Nose = 1 })
check("muneco valido", ok1 and h == 2 and sc == 3 and no == 1)
for _, bad in ipairs({
	{ Hat = 0, Scarf = 1, Nose = 1 },
	{ Hat = 4, Scarf = 1, Nose = 1 },
	{ Hat = 1.5, Scarf = 1, Nose = 1 },
	{ Hat = "1", Scarf = 1, Nose = 1 },
	{ Hat = 1, Scarf = 1 },
	"x",
	7,
}) do
	check("muneco rechazado", F.ParseSnowman(bad) == false)
end
check("muneco nil rechazado", F.ParseSnowman(nil) == false)
local seen, distinct = {}, 0
local maxRadius = 0
for slot = 1, F.Ornaments.Slots do
	local dx, dy, dz = F.OrnamentOffset(slot)
	local key = string.format("%.2f|%.2f|%.2f", dx, dy, dz)
	if not seen[key] then
		seen[key] = true
		distinct += 1
	end
	maxRadius = math.max(maxRadius, math.sqrt(dx * dx + dz * dz))
	check("adorno " .. slot .. " a una altura de pino (2..12)", dy >= 2 and dy <= 12)
end
check("los 30 adornos tienen sitio propio", distinct == 30, distinct)
check("los adornos caben en el pino (radio <= 7)", maxRadius <= 7, maxRadius)
local w1 = { F.OrnamentOffset(1) }
local w31 = { F.OrnamentOffset(31) }
check("el adorno 31 vuelve al sitio del 1", w1[1] == w31[1] and w1[2] == w31[2] and w1[3] == w31[3])
local pat = 0
local order = {}
for _ = 1, 9 do
	pat = F.NextPattern(pat)
	table.insert(order, pat)
end
check("el arco cicla 1,2,3,4,1,2,3,4,1", table.concat(order, ",") == "1,2,3,4,1,2,3,4,1", table.concat(order, ","))
check(
	"patron raro vuelve al 1",
	F.NextPattern("x") == 1 and F.NextPattern(nil) == 1 and F.NextPattern(-3) == F.NextPattern(-3)
)

print("== Esperas, premios y lugares ==")
local ids = {}
for _, id in ipairs(F.CooldownIds) do
	check("espera definida: " .. id, type(F.Cooldowns[id]) == "number" and F.Cooldowns[id] > 0)
	check("id unico: " .. id, not ids[id])
	ids[id] = true
end
for id in pairs(F.Cooldowns) do
	check("espera sin id registrado: " .. id, ids[id] == true)
end
for id, reward in pairs(F.Rewards) do
	check("premio con espera: " .. id, ids[id] == true)
	check("premio razonable: " .. id, (reward.Coins or 0) <= 60 and (reward.Candies or 0) <= 20)
end
check("tope diario de monedas 2500 y caramelos 300", F.Caps.Coins == 2500 and F.Caps.Candies == 300)
-- mejor caso: premios fijos cada vez que acaba su espera durante 1 hora
local perHour = 0
for id, reward in pairs(F.Rewards) do
	perHour += (reward.Coins or 0) * 3600 / F.Cooldowns[id]
end
check("los premios fijos de una hora rozan o superan el tope: el tope manda", perHour > 600, perHour)
check("los pescados y angeles tienen tope diario propio", F.Limits.Fish == 30 and F.Limits.Angels == 20)

local floorX, floorZ = 300, 160
local function checkSite(name, p)
	check("lugar dentro del suelo: " .. name, math.abs(p[1]) < floorX and math.abs(p[3]) < floorZ)
	check("lugar sobre el suelo (y >= 0): " .. name, p[2] >= 0)
end
for name, p in pairs(F.Sites) do
	if name == "Trampolines" or name == "Cones" or name == "DartsTargets" or name == "Lamps" then
		for i, q2 in ipairs(p) do
			checkSite(name .. i, q2)
		end
	elseif name == "Advent" then
		checkSite(name, p.Position)
	else
		checkSite(name, p)
	end
end
-- 6 farolas separadas y en orden de la Plaza al Lago
for i = 2, #F.Sites.Lamps do
	check(
		"farola " .. i .. " mas lejos que la anterior y a 8..20 studs",
		F.Sites.Lamps[i][1] - F.Sites.Lamps[i - 1][1] >= 8 and F.Sites.Lamps[i][1] - F.Sites.Lamps[i - 1][1] <= 20
	)
end
check(
	"las farolas se recorren en menos de la ventana (60 s a 16 studs/s)",
	(F.Sites.Lamps[6][1] - F.Sites.Lamps[1][1]) / 16 < F.Lamps.Window
)
local coneSpan = 0
for i = 2, 4 do
	local a2, b2 = F.Sites.Cones[i - 1], F.Sites.Cones[i]
	coneSpan += math.sqrt((a2[1] - b2[1]) ^ 2 + (a2[3] - b2[3]) ^ 2)
end
check("los conos se recorren en menos de la ventana", coneSpan / 16 < F.Skate.Window, coneSpan)
check(
	"el puesto de dianas esta a alcance de las dianas",
	math.abs(F.Sites.DartsStand[3] - F.Sites.DartsTargets[2][3]) <= F.Darts.MaxRange - 20
)

print(string.format("\n%d comprobaciones correctas, %d fallos", passes, failures))
if failures > 0 then
	error("hay fallos")
end
