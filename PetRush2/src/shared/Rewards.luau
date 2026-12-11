-- Rewards.luau
-- Bucles de "dopamina sana": recompensa diaria con racha, misiones diarias, logros, ruleta
-- gratuita, evento navideño y nivel de mascotas. Aquí está la configuración y la lógica PURA
-- sobre la tabla de datos del jugador (sin llamadas a Roblox), para poder probarla fuera de
-- Studio (tests/content_test.luau). El servidor entrega las recompensas con Economy.
--
-- Principios: todo es gratis, sin cuentas atrás agresivas, sin castigo por no jugar un día
-- (la racha solo reinicia el ciclo de 7 días) y sin ningún aviso que empuje a comprar.

local Rewards = {}

-- Tiempo --------------------------------------------------------------------------------

-- Número de día UTC (los días cambian a las 00:00 UTC = 01:00 en España en invierno).
function Rewards.DayNumber(now: number): number
	return math.floor(now / 86400)
end

-- Recompensa diaria (ciclo de 7 días) ---------------------------------------------------------

Rewards.DailyCycle = {
	{ Coins = 100 },
	{ Candies = 60 },
	{ Coins = 250 },
	{ Candies = 140 },
	{ Coins = 600 },
	{ Candies = 300 },
	{ Coins = 1500, XP = 150 },
}

function Rewards.DailyIndex(streak: number): number
	return (math.max(1, streak) - 1) % #Rewards.DailyCycle + 1
end

-- Estado para mostrar: ¿se puede reclamar hoy? ¿qué día del ciclo toca?
function Rewards.DailyStatus(data, today: number)
	local daily = data.Daily
	local canClaim = daily.LastDay ~= today
	local streakIfClaimed
	if daily.LastDay == today - 1 then
		streakIfClaimed = daily.Streak + 1
	elseif daily.LastDay == today then
		streakIfClaimed = daily.Streak
	else
		streakIfClaimed = 1
	end
	local shownStreak = if canClaim then streakIfClaimed else daily.Streak
	return {
		CanClaim = canClaim,
		Streak = daily.Streak,
		NextStreak = streakIfClaimed,
		NextIndex = Rewards.DailyIndex(if canClaim then streakIfClaimed else daily.Streak + 1),
		CurrentIndex = Rewards.DailyIndex(shownStreak),
	}
end

-- Reclama la recompensa de hoy. NO añade monedas: devuelve la recompensa para que el servidor la entregue.
function Rewards.ClaimDaily(data, today: number): (boolean, any, number)
	local daily = data.Daily
	if daily.LastDay == today then
		return false, nil, daily.Streak
	end
	if daily.LastDay == today - 1 then
		daily.Streak += 1
	else
		daily.Streak = 1 -- sin castigo: simplemente se empieza un ciclo nuevo
	end
	daily.LastDay = today
	return true, Rewards.DailyCycle[Rewards.DailyIndex(daily.Streak)], daily.Streak
end

-- Misiones diarias ----------------------------------------------------------------------------

-- Event: qué se cuenta. "Combo" guarda el MEJOR combo; el resto suma.
Rewards.MissionGroups = {
	{
		{ Id = "coins30", Name = "Recoge 30 monedas", Event = "Coin", Target = 30, Reward = { Coins = 60 } },
		{ Id = "coins80", Name = "Recoge 80 monedas", Event = "Coin", Target = 80, Reward = { Coins = 160 } },
		{ Id = "coins150", Name = "Recoge 150 monedas", Event = "Coin", Target = 150, Reward = { Coins = 320 } },
	},
	{
		{ Id = "candy30", Name = "Recoge 30 caramelos", Event = "Candy", Target = 30, Reward = { Candies = 40 } },
		{ Id = "candy80", Name = "Recoge 80 caramelos", Event = "Candy", Target = 80, Reward = { Candies = 110 } },
		{ Id = "candy150", Name = "Recoge 150 caramelos", Event = "Candy", Target = 150, Reward = { Candies = 220 } },
	},
	{
		{ Id = "egg1", Name = "Abre 1 huevo", Event = "Egg", Target = 1, Reward = { Coins = 80 } },
		{ Id = "combo8", Name = "Haz un combo de 8", Event = "Combo", Target = 8, Reward = { Coins = 120 } },
		{ Id = "combo15", Name = "Haz un combo de 15", Event = "Combo", Target = 15, Reward = { Candies = 120 } },
		{ Id = "wheel", Name = "Gira la ruleta del día", Event = "Wheel", Target = 1, Reward = { Candies = 40 } },
		{ Id = "daily", Name = "Reclama el regalo diario", Event = "Daily", Target = 1, Reward = { Coins = 70 } },
	},
}

function Rewards.MissionDef(id: string)
	for _, group in ipairs(Rewards.MissionGroups) do
		for _, def in ipairs(group) do
			if def.Id == id then
				return def
			end
		end
	end
	return nil
end

-- Elige 3 misiones (una de cada grupo) de forma determinista según el día.
function Rewards.PickMissions(today: number): { string }
	local picked = {}
	for g, group in ipairs(Rewards.MissionGroups) do
		local hash = (today * 2654435761 + g * 40503) % 4294967296
		local index = (hash // 65536) % #group + 1
		table.insert(picked, group[index].Id)
	end
	return picked
end

function Rewards.EnsureMissions(data, today: number)
	if data.Missions.Day == today and #data.Missions.List > 0 then
		return
	end
	data.Missions.Day = today
	data.Missions.List = {}
	for _, id in ipairs(Rewards.PickMissions(today)) do
		table.insert(data.Missions.List, { Id = id, Progress = 0, Claimed = false })
	end
end

-- Anota un hecho del juego: misiones del día y totales para los logros.
function Rewards.Record(data, event: string, amount: number, today: number)
	Rewards.EnsureMissions(data, today)
	for _, mission in ipairs(data.Missions.List) do
		local def = Rewards.MissionDef(mission.Id)
		if def and def.Event == event and not mission.Claimed then
			if event == "Combo" then
				mission.Progress = math.min(def.Target, math.max(mission.Progress, amount))
			else
				mission.Progress = math.min(def.Target, mission.Progress + amount)
			end
		end
	end

	if event == "Combo" then
		data.Totals.Combo = math.max(data.Totals.Combo or 0, amount)
	else
		data.Totals[event] = math.min((data.Totals[event] or 0) + amount, 1e12)
	end
end

-- Reclama una misión completada. Devuelve ok, recompensa o mensaje.
function Rewards.ClaimMission(data, index: number): (boolean, any)
	local mission = data.Missions.List[index]
	if not mission then
		return false, "Misión no válida."
	end
	local def = Rewards.MissionDef(mission.Id)
	if not def then
		return false, "Misión no válida."
	end
	if mission.Claimed then
		return false, "Ya la reclamaste."
	end
	if mission.Progress < def.Target then
		return false, "Todavía no está completada."
	end
	mission.Claimed = true
	return true, def.Reward
end

-- Logros ----------------------------------------------------------------------------------------
-- Stat: "Totals.<Evento>", "Discovered" (mascotas distintas) o "Level".
Rewards.Achievements = {
	{
		Id = "coins500",
		Name = "Monedero lleno",
		Description = "Recoge 500 monedas",
		Stat = "Coin",
		Target = 500,
		Reward = { Coins = 200 },
	},
	{
		Id = "coins5000",
		Name = "Tesoro navideño",
		Description = "Recoge 5.000 monedas",
		Stat = "Coin",
		Target = 5000,
		Reward = { Coins = 1500 },
	},
	{
		Id = "candy500",
		Name = "Golosa",
		Description = "Recoge 500 caramelos",
		Stat = "Candy",
		Target = 500,
		Reward = { Candies = 250 },
	},
	{
		Id = "egg5",
		Name = "Criadora",
		Description = "Abre 5 huevos",
		Stat = "Egg",
		Target = 5,
		Reward = { Coins = 250 },
	},
	{
		Id = "egg50",
		Name = "Granja de huevos",
		Description = "Abre 50 huevos",
		Stat = "Egg",
		Target = 50,
		Reward = { Coins = 2000 },
	},
	{
		Id = "combo10",
		Name = "¡Combo!",
		Description = "Consigue un combo de 10",
		Stat = "Combo",
		Target = 10,
		Reward = { Candies = 100 },
	},
	{
		Id = "combo20",
		Name = "Combo máximo",
		Description = "Consigue un combo de 20",
		Stat = "Combo",
		Target = 20,
		Reward = { Candies = 400 },
	},
	{
		Id = "pets5",
		Name = "Coleccionista",
		Description = "Descubre 5 mascotas distintas",
		Stat = "Discovered",
		Target = 5,
		Reward = { Coins = 500 },
	},
	{
		Id = "pets10",
		Name = "Álbum casi completo",
		Description = "Descubre 10 mascotas distintas",
		Stat = "Discovered",
		Target = 10,
		Reward = { Coins = 2500 },
	},
	{
		Id = "level10",
		Name = "Nivel 10",
		Description = "Llega al nivel 10",
		Stat = "Level",
		Target = 10,
		Reward = { Candies = 300 },
	},
	{
		Id = "wheel7",
		Name = "Constancia",
		Description = "Gira la ruleta 7 veces",
		Stat = "Wheel",
		Target = 7,
		Reward = { Coins = 400 },
	},
}

function Rewards.StatValue(data, stat: string): number
	if stat == "Discovered" then
		local n = 0
		for _ in pairs(data.Discovered) do
			n += 1
		end
		return n
	elseif stat == "Level" then
		return data.Level or 1
	end
	return data.Totals[stat] or 0
end

-- Marca los logros recién conseguidos y los devuelve (el servidor entrega las recompensas).
function Rewards.CheckAchievements(data): { any }
	local unlocked = {}
	for _, def in ipairs(Rewards.Achievements) do
		if not data.Achievements[def.Id] and Rewards.StatValue(data, def.Stat) >= def.Target then
			data.Achievements[def.Id] = true
			table.insert(unlocked, def)
		end
	end
	return unlocked
end

-- Ruleta diaria gratis -----------------------------------------------------------------------------
-- Pesos que suman 100. Es GRATIS (una vez al día), pero se muestran igualmente.
Rewards.Wheel = {
	{ Label = "50 monedas", Reward = { Coins = 50 }, Weight = 30 },
	{ Label = "100 monedas", Reward = { Coins = 100 }, Weight = 25 },
	{ Label = "30 caramelos", Reward = { Candies = 30 }, Weight = 20 },
	{ Label = "80 caramelos", Reward = { Candies = 80 }, Weight = 12 },
	{ Label = "300 monedas", Reward = { Coins = 300 }, Weight = 8 },
	{ Label = "200 caramelos", Reward = { Candies = 200 }, Weight = 4 },
	{ Label = "1.000 monedas", Reward = { Coins = 1000 }, Weight = 1 },
}

function Rewards.CanSpin(data, today: number): boolean
	return data.Wheel.LastDay ~= today
end

-- Gira: devuelve ok, índice del sector y recompensa. `rng` es un Random.
function Rewards.SpinWheel(data, today: number, rng): (boolean, number?, any?)
	if not Rewards.CanSpin(data, today) then
		return false, nil, nil
	end
	local roll = rng:NextNumber() * 100
	local acc = 0
	local chosen = #Rewards.Wheel
	for i, segment in ipairs(Rewards.Wheel) do
		acc += segment.Weight
		if roll < acc then
			chosen = i
			break
		end
	end
	data.Wheel.LastDay = today
	return true, chosen, Rewards.Wheel[chosen].Reward
end

-- Evento navideño -----------------------------------------------------------------------------------
-- Fechas en hora de España (Europe/Madrid). Cambia las dos cifras (segundos Unix) para otro año.
Rewards.Event = {
	Name = "Navidad",
	StartsAt = 1796079600, -- 2026-12-01 00:00 (UTC+1)
	EndsAt = 1798239599, -- 2026-12-25 23:59:59 (UTC+1)
	Bonus = 0.25, -- +25% a monedas y caramelos mientras dura
}

-- Phase: "before" | "active" | "after". SecondsLeft = hasta el final (si está activo) o el inicio.
function Rewards.EventStatus(now: number)
	local e = Rewards.Event
	if now < e.StartsAt then
		return { Phase = "before", Active = false, SecondsLeft = e.StartsAt - now }
	elseif now <= e.EndsAt then
		return { Phase = "active", Active = true, SecondsLeft = e.EndsAt - now }
	end
	return { Phase = "after", Active = false, SecondsLeft = 0 }
end

function Rewards.EventMultiplier(now: number): number
	return if Rewards.EventStatus(now).Active then 1 + Rewards.Event.Bonus else 1
end

-- "12 d 4 h" / "5 h 20 min" / "3 min"
function Rewards.FormatDuration(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local days = seconds // 86400
	local hours = (seconds % 86400) // 3600
	local minutes = (seconds % 3600) // 60
	if days > 0 then
		return string.format("%d d %d h", days, hours)
	elseif hours > 0 then
		return string.format("%d h %d min", hours, minutes)
	end
	return string.format("%d min", math.max(1, minutes))
end

-- Nivel de mascotas -----------------------------------------------------------------------------------
Rewards.PetMaxLevel = 10
Rewards.PetXPBase = 30 -- XP para pasar del nivel L al L+1 = 30 * L
Rewards.PetBonusPerLevel = 0.08 -- cada nivel suma +8% al bonus de la mascota

function Rewards.PetXPForNext(level: number): number
	return Rewards.PetXPBase * level
end

-- Devuelve nivel, XP dentro del nivel y XP necesaria para el siguiente (0 si es el máximo).
function Rewards.PetLevel(xp: number?): (number, number, number)
	local remaining = math.max(0, xp or 0)
	local level = 1
	while level < Rewards.PetMaxLevel and remaining >= Rewards.PetXPForNext(level) do
		remaining -= Rewards.PetXPForNext(level)
		level += 1
	end
	if level >= Rewards.PetMaxLevel then
		return level, 0, 0
	end
	return level, remaining, Rewards.PetXPForNext(level)
end

function Rewards.PetBonusFactor(level: number): number
	return 1 + Rewards.PetBonusPerLevel * (level - 1)
end

return Rewards
