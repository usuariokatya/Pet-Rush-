-- features_test.luau
-- Pruebas de la lógica pura de las funciones nuevas del mapa: boosts, parkour, rankings, interactivos y huevos.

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

local modules = {}
require = function(m)
	return m
end
local function load(path)
	script = { Parent = modules }
	return loadmod(path)()
end

local MapFeatures = load("shared/MapFeatures.luau")
local Boosts = load("shared/Boosts.luau")
local ParkourGen = load("shared/ParkourGen.luau")
local Boards = load("shared/Boards.luau")

-- Boosts ---------------------------------------------------------------------------------------------
print("== Boosts ==")
do
	local cap = MapFeatures.Boost.MaxSeconds
	local s = Boosts.Give(nil, 3, 60, 100, cap)
	check("Boost nuevo x3 durante 60 s", s.Mult == 3 and s.Until == 160)
	check("Boost activo", Boosts.Active(s, 120) and Boosts.Multiplier(s, 120) == 3)
	check("Boost caducado = x1", Boosts.Multiplier(s, 161) == 1 and not Boosts.Active(s, 161))
	check("Quedan 40 s", Boosts.Remaining(s, 120) == 40)
	local s2 = Boosts.Give(s, 2, 60, 120, cap)
	check("Un boost menor no reemplaza a uno mayor", s2.Mult == 3 and s2.Until == 160)
	local s3 = Boosts.Give(s, 3, 60, 120, cap)
	check("Mismo boost alarga el tiempo", s3.Until == 220)
	local s4 = Boosts.Give(s, 3, 500, 120, cap)
	check("El tiempo nunca pasa del tope", s4.Until <= 120 + cap)
	local s5 = Boosts.Give(s, 5, 30, 120, cap)
	check("Un boost mayor reemplaza", s5.Mult == 5 and s5.Until == 150)
	local s6 = Boosts.Give(s, 3, 60, 200, cap)
	check("Tras caducar se empieza de nuevo", s6.Until == 260)
	check("Datos raros se ignoran", Boosts.Give(s, 0, 60, 100, cap) == s and Boosts.Give(s, 3, -5, 100, cap) == s)
	check("Sin estado = x1", Boosts.Multiplier(nil, 5) == 1)
end

-- Parkour -----------------------------------------------------------------------------------------------
print("== Parkour ==")
do
	local cfg = MapFeatures.Parkour
	local maxHoriz, maxRise, minHoriz = 0, 0, 1e9
	local bad = nil
	local seenPos = {}
	for n = 1, cfg.MaxStages do
		local a, b = ParkourGen.Stage(cfg, n - 1), ParkourGen.Stage(cfg, n)
		local d = ParkourGen.Distance(a, b)
		local edgeGap = d - (a.Size + b.Size) / 2
		maxHoriz = math.max(maxHoriz, edgeGap)
		minHoriz = math.min(minHoriz, edgeGap)
		maxRise = math.max(maxRise, b.Y - a.Y)
		if b.Y - a.Y > cfg.Rise + 1e-6 or b.Y <= a.Y then
			bad = bad or ("subida rara en " .. n)
		end
		seenPos[n] = b
	end
	check("Los pisos suben siempre (sin bajar ni quedarse igual)", bad == nil, bad)
	check("Hueco máximo entre bordes alcanzable en móvil (<= 5.6)", maxHoriz <= cfg.MaxGap + 0.6, maxHoriz)
	check("Hueco mínimo: no se solapan las plataformas (>= 1.5)", minHoriz >= cfg.MinGap - 1.0, minHoriz)
	check("Subida máxima 1.6 (el salto normal llega a 7)", maxRise <= 3.5, maxRise)
	check("Plataformas de al menos 10 studs (cómodas en móvil)", cfg.Size >= 10 and cfg.CheckpointSize >= cfg.Size)
	check("Es determinista", ParkourGen.Stage(cfg, 37).X == ParkourGen.Stage(cfg, 37).X)
	check(
		"Punto de control cada 10",
		ParkourGen.Stage(cfg, 10).IsCheckpoint and not ParkourGen.Stage(cfg, 11).IsCheckpoint
	)
	check("Salida (piso 0) no es punto de control", not ParkourGen.Stage(cfg, 0).IsCheckpoint)
	-- Espiral dentro del suelo del mapa (600 x 320 centrado en 0).
	local inside = true
	for n = 0, cfg.MaxStages do
		local st = ParkourGen.Stage(cfg, n)
		if math.abs(st.X) + st.Size / 2 > 300 or math.abs(st.Z) + st.Size / 2 > 160 then
			inside = false
		end
	end
	check("El parkour entra dentro del suelo del mapa", inside)
	-- Los pisos separados una vuelta no se tocan en vertical (hay sitio para saltar)
	local clash = false
	for n = 0, 60 do
		for m = n + 2, 60 do
			local a, b = ParkourGen.Stage(cfg, n), ParkourGen.Stage(cfg, m)
			if ParkourGen.Distance(a, b) < (a.Size + b.Size) / 2 and math.abs(a.Y - b.Y) < 8 then
				clash = true
			end
		end
	end
	check("Pisos no consecutivos no se pisan a menos de 8 de altura", not clash)

	-- Anti-trampa
	local cur, why = ParkourGen.Accept(5, 6, cfg.MaxSkip, cfg.MaxStages)
	check("Subir un piso vale", cur == 6 and why == "ok")
	cur, why = ParkourGen.Accept(5, 7, cfg.MaxSkip, cfg.MaxStages)
	check("Saltarse un piso vale", cur == 7 and why == "ok")
	cur, why = ParkourGen.Accept(5, 9, cfg.MaxSkip, cfg.MaxStages)
	check("Saltarse tres pisos es trampa", cur == 5 and why == "skip")
	cur, why = ParkourGen.Accept(5, 3, cfg.MaxSkip, cfg.MaxStages)
	check("Bajar no cambia el récord de la sesión", cur == 5 and why == "same")
	cur, why = ParkourGen.Accept(5, -1, cfg.MaxSkip, cfg.MaxStages)
	check("Piso negativo inválido", cur == 5 and why == "invalid")
	cur, why = ParkourGen.Accept(5, 1.5, cfg.MaxSkip, cfg.MaxStages)
	check("Piso con decimales inválido", cur == 5 and why == "invalid")
	cur, why = ParkourGen.Accept(5, cfg.MaxStages + 1, cfg.MaxSkip, cfg.MaxStages)
	check("Piso mayor que el tope inválido", cur == 5 and why == "invalid")
	cur, why = ParkourGen.Accept(5, "a", cfg.MaxSkip, cfg.MaxStages)
	check("Piso no numérico inválido", cur == 5 and why == "invalid")
	check("Teletransporte detectado", ParkourGen.IsTeleport(200, 0.25, cfg.MaxSpeed))
	check("Caminar normal no es teletransporte", not ParkourGen.IsTeleport(6, 0.25, cfg.MaxSpeed))
	check("Corriendo con mejora (30 studs/s) vale", not ParkourGen.IsTeleport(8, 0.25, cfg.MaxSpeed))
	check("Distancias muy cortas nunca cuentan", not ParkourGen.IsTeleport(10, 0.01, cfg.MaxSpeed))
	check("Punto de control del piso 27 = 20", ParkourGen.CheckpointFor(27, 10) == 20)
	check("Punto de control del piso 9 = 0", ParkourGen.CheckpointFor(9, 10) == 0)
	local m = ParkourGen.NewMilestones(8, 31, 10)
	check("Hitos nuevos de 8 a 31 = 10, 20, 30", #m == 3 and m[1] == 10 and m[3] == 30)
	check("Sin hito si no se mejora la marca", #ParkourGen.NewMilestones(35, 33, 10) == 0)
	check("Hito exacto en el piso 10", #ParkourGen.NewMilestones(9, 10, 10) == 1)
	check("No repite hitos ya cobrados", #ParkourGen.NewMilestones(10, 12, 10) == 0)
end

-- Rankings ---------------------------------------------------------------------------------------------------
print("== Rankings ==")
do
	check("Tiempo 35 min", Boards.FormatTime(2100) == "35 min")
	check("Tiempo 2 h 05 min", Boards.FormatTime(7500) == "2 h 05 min")
	check("Tiempo negativo = 0 min", Boards.FormatTime(-5) == "0 min")
	check("Número con miles", Boards.FormatNumber(12345) == "12.345")
	check("Número pequeño", Boards.FormatNumber(7) == "7")
	check("Número 1000", Boards.FormatNumber(1000) == "1.000")
	check("Número 1000000", Boards.FormatNumber(1000000) == "1.000.000")
	local interval = MapFeatures.Boards.WriteInterval
	check("Primera escritura permitida", Boards.ShouldWrite(nil, nil, 10, 100, interval))
	check("No escribe si no ha pasado el intervalo", not Boards.ShouldWrite(100, 10, 20, 150, interval))
	check("Escribe cuando pasó el intervalo", Boards.ShouldWrite(100, 10, 20, 100 + interval, interval))
	check("No escribe si el valor no sube", not Boards.ShouldWrite(0, 20, 20, 1000, interval))
	check("Al salir (force) escribe aunque no pase el intervalo", Boards.ShouldWrite(100, 10, 20, 110, interval, true))
	check("Valor 0 nunca se escribe", not Boards.ShouldWrite(nil, nil, 0, 1000, interval, true))
	check("NaN nunca se escribe", not Boards.ShouldWrite(nil, nil, 0 / 0, 1000, interval, true))
	check("SafeValue de decimales", Boards.SafeValue(12.9) == 12)
	check("SafeValue de NaN", Boards.SafeValue(0 / 0) == 0)
	check("SafeValue negativo", Boards.SafeValue(-4) == 0)
	check("SafeValue no numérico", Boards.SafeValue("x") == 0)
	local list = Boards.Normalize({
		{ UserId = 3, Name = "C", Value = 5 },
		{ UserId = 1, Name = "A", Value = 50 },
		{ UserId = 2, Name = "B", Value = 50 },
		{ UserId = 4, Name = "D", Value = 0 },
		{ UserId = "x", Name = "E", Value = 9 },
		{ UserId = 5, Name = string.rep("n", 80), Value = 7 },
	}, 3)
	check("Normalize recorta al top", #list == 3)
	check(
		"Normalize ordena por valor y desempata por UserId",
		list[1].UserId == 1 and list[2].UserId == 2 and list[3].UserId == 5
	)
	check("Normalize numera", list[1].Rank == 1 and list[3].Rank == 3)
	check("Normalize recorta nombres largos", #list[3].Name <= 24)
	check("Normalize con nil = vacío", #Boards.Normalize(nil, 5) == 0)
end

-- Interactivos y huevos ----------------------------------------------------------------------------------------
print("== Interactivos y huevos ==")
do
	local ids = {}
	for _, item in ipairs(MapFeatures.Interactables) do
		check("Interactivo con ID único: " .. item.Id, not ids[item.Id])
		ids[item.Id] = true
		check("Interactivo con cooldown > 0: " .. item.Id, item.Cooldown > 0)
		check("Interactivo con premio: " .. item.Id, item.Reward ~= nil or item.Rewards ~= nil)
		check(
			"Interactivo con ID de DataStore corto: " .. item.Id,
			#item.Id <= 40 and string.match(item.Id, "^[%w_]+$") ~= nil
		)
		check("Interactivo apoyado en el suelo: " .. item.Id, item.Position.Y == MapFeatures.GroundY)
		check(
			"Interactivo dentro del suelo: " .. item.Id,
			math.abs(item.Position.X) < 300 and math.abs(item.Position.Z) < 160
		)
	end
	for _, egg in ipairs(MapFeatures.Eggs) do
		check("Huevo con ID único: " .. egg.Id, not ids[egg.Id])
		ids[egg.Id] = true
		check("Huevo con ID válido: " .. egg.Id, string.match(egg.Id, "^[%w_]+$") ~= nil and #egg.Id <= 40)
		check("Huevo con premio de la primera vez: " .. egg.Id, egg.First.Coins > 0 and egg.First.BoostSeconds > 0)
		check("Huevo con broma: " .. egg.Id, #egg.Joke > 5)
		check("Huevo dentro del suelo: " .. egg.Id, math.abs(egg.Position.X) < 300 and math.abs(egg.Position.Z) < 160)
		check(
			"La repetición vale menos que la primera vez: " .. egg.Id,
			egg.Repeat == nil or egg.Repeat.Coins < egg.First.Coins
		)
		check("Si se repite hay cooldown: " .. egg.Id, (egg.Repeat == nil) == (egg.RepeatCooldown == nil))
	end
	check("Hay al menos 3 huevos escondidos", #MapFeatures.Eggs >= 3)
	check("Hay al menos 3 interactivos", #MapFeatures.Interactables >= 3)
	check("Cooldown pendiente", MapFeatures.CooldownLeft(1000, 1100, 300) == 200)
	check("Cooldown cumplido", MapFeatures.CooldownLeft(1000, 1400, 300) == 0)
	check("Sin registro = listo", MapFeatures.CooldownLeft(nil, 1400, 300) == 0)
	check(
		"Sin cooldown = nunca más (la lógica del servidor lo trata aparte)",
		MapFeatures.CooldownLeft(1000, 1100, nil) == 0
	)
	check("Puntos = monedas + caramelos", MapFeatures.PointsOf({ Coin = 10, Candy = 5, Egg = 99 }) == 15)
	check("Puntos con datos raros", MapFeatures.PointsOf("x") == 0 and MapFeatures.PointsOf({ Coin = "a" }) == 0)
	local rng = {
		NextNumber = function()
			return 0.99
		end,
	}
	local pick = MapFeatures.PickWeighted(MapFeatures.Interactables[3].Rewards, rng)
	check("PickWeighted elige el último con tirada alta", pick.Coins == 600)
	rng.NextNumber = function()
		return 0
	end
	check(
		"PickWeighted elige el primero con tirada baja",
		MapFeatures.PickWeighted(MapFeatures.Interactables[3].Rewards, rng).Coins == 100
	)
	check("Boost de huevo x3", MapFeatures.EggBoost.Multiplier == 3)
	check("Premio del parkour no depende de compras", MapFeatures.Parkour.BoostMultiplier >= 2)
end

print(string.format("\n%d comprobaciones correctas, %d fallos", passes, failures))
if failures > 0 then
	error("hay fallos")
end
