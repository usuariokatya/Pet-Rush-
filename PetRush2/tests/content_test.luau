-- tests/content_test.luau
-- Pruebas de la lógica PURA del contenido (sin Roblox): monetización, probabilidades de
-- huevos, recompensas diarias, misiones, logros, ruleta, evento y nivel de mascotas.
-- Ejecutar con el arnés de tests/README.md.

local failures, passes = 0, 0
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
modules.Stats = load("shared/Stats.luau")
local PetData, Monetization, Stats = modules.PetData, load("shared/Monetization.luau"), modules.Stats
modules.Monetization = Monetization

local function newRng(seed)
	local s = seed
	return {
		NextNumber = function()
			s = (s * 1664525 + 1013904223) % 4294967296
			return s / 4294967296
		end,
		NextInteger = function(self, a, b)
			return a + math.floor(self:NextNumber() * (b - a + 1))
		end,
	}
end

----------------------------------------------------------------------------------------
print("== Probabilidades de huevos ==")
for _, eggId in ipairs(PetData.EggOrder) do
	for _, luck in ipairs({ 1, 1.5, 2.5 }) do
		local rows = PetData.OddsTable(eggId, luck)
		local totalHundredths = 0
		local petsOk = true
		for _, row in ipairs(rows) do
			totalHundredths += math.floor(row.Percent * 100 + 0.5)
			local sub = 0
			for _, pet in ipairs(row.Pets) do
				sub += math.floor(pet.Percent * 100 + 0.5)
			end
			if sub ~= math.floor(row.Percent * 100 + 0.5) then
				petsOk = false
			end
		end
		check(
			("%s suerte %.1f: porcentajes suman 100.00"):format(eggId, luck),
			totalHundredths == 10000,
			totalHundredths
		)
		check(("%s suerte %.1f: pesos por mascota suman lo de su rareza"):format(eggId, luck), petsOk)
	end
end
do
	local base = PetData.EffectiveWeights("CaramelEgg", 1)
	check("suerte 1 deja los pesos originales", base.Common == 70 and base.Rare == 25 and base.Epic == 5)
	local lucky = PetData.EffectiveWeights("CaramelEgg", 1.5)
	check("suerte sube Rara y Épica", lucky.Rare > 25 and lucky.Epic > 5)
	check("suerte baja la Común", lucky.Common < 70)
	local total = 0
	for _, w in pairs(lucky) do
		total += w
	end
	check("pesos con suerte suman 100", math.abs(total - 100) < 1e-9, total)
end
do
	local counts = { Rare = 0, Epic = 0, Legendary = 0, Common = 0 }
	local rng = newRng(7)
	local N = 100000
	for _ = 1, N do
		local petId = PetData.RollEgg("PetalEgg", rng, 1.5)
		counts[PetData.Pets[petId].Rarity] += 1
	end
	local expected = PetData.EffectiveWeights("PetalEgg", 1.5)
	check(
		"tirada con suerte respeta los pesos efectivos (±1%)",
		math.abs(counts.Legendary / N * 100 - expected.Legendary) < 1
			and math.abs(counts.Common / N * 100 - expected.Common) < 1
	)
end
do
	local exclusiveDrops = false
	local rng = newRng(99)
	for _ = 1, 20000 do
		for _, eggId in ipairs(PetData.EggOrder) do
			local petId = PetData.RollEgg(eggId, rng, 3)
			if PetData.Pets[petId].Exclusive then
				exclusiveDrops = true
			end
		end
	end
	check("las mascotas exclusivas NUNCA salen de huevos", not exclusiveDrops)
	check("Reno Dorado existe y es exclusiva", PetData.Pets.RenoDorado and PetData.Pets.RenoDorado.Exclusive == true)
end
do
	local r = PetData.Apportion({ 1, 1, 1 }, 100)
	check("Apportion reparte 100 entre 3 sin perder nada", r[1] + r[2] + r[3] == 100 and r[1] == 34)
end

----------------------------------------------------------------------------------------
print("== Monetización ==")
do
	local data = { Candies = 10, Pets = {}, Passes = {}, Receipts = {}, Cosmetics = {} }
	check("ids a 0 = sin configurar", not Monetization.IsConfigured(Monetization.Passes.DoubleCoins.PassId))
	check("PassByGameId con id sin configurar = nil", Monetization.PassByGameId(0) == nil)

	check("primera concesión de pase = true", Monetization.GrantPass(data, "DoubleCoins") == true)
	check(
		"segunda concesión del mismo pase = false (idempotente)",
		Monetization.GrantPass(data, "DoubleCoins") == false
	)
	check("OwnsPass", Monetization.OwnsPass(data, "DoubleCoins"))
	check("pase desconocido = false", Monetization.GrantPass(data, "NoExiste") == false)
	check("DoubleCoins duplica monedas", Stats.CoinMultiplier(data) == 2)
	check("sin pase, x1", Stats.CoinMultiplier({ Passes = {} }) == 1)

	Monetization.GrantPass(data, "ReindeerGold")
	check("Reno Dorado entra al inventario una vez", data.Pets.RenoDorado == 1)
	data.Pets.RenoDorado = 1
	Monetization.GrantPass(data, "ReindeerGold")
	check("Reno Dorado no se duplica", data.Pets.RenoDorado == 1)

	Monetization.GrantPass(data, "GoldenTrail")
	check("cosmético activo por defecto", data.Cosmetics.Trail == true)

	check("suerte sin pase = 1", Monetization.LuckFor(data, false) == 1)
	Monetization.GrantPass(data, "LuckyEggs")
	check("suerte con pase = 1.5", Monetization.LuckFor(data, false) == 1.5)
	check("suerte con restricción regional = 1", Monetization.LuckFor(data, true) == 1)
end
do
	-- Productos: se simula un id configurado sin tocar la config real.
	local product = { Id = "Test", ProductId = 123, Candies = 200 }
	local data = { Candies = 0, Receipts = {} }
	check("compra nueva = granted", Monetization.ApplyReceipt(data, 5001, product) == "granted")
	check("caramelos sumados", data.Candies == 200)
	check("misma compra = duplicate", Monetization.ApplyReceipt(data, 5001, product) == "duplicate")
	check("duplicado no suma", data.Candies == 200)
	check("otra compra = granted", Monetization.ApplyReceipt(data, 5002, product) == "granted" and data.Candies == 400)
	check("producto desconocido = unknown", Monetization.ApplyReceipt(data, 5003, nil) == "unknown")
	check("unknown no suma ni apunta recibo", data.Candies == 400 and not Monetization.HasReceipt(data, 5003))

	for i = 1, Monetization.MaxReceipts + 20 do
		Monetization.ApplyReceipt(data, 10000 + i, product)
	end
	check("lista de recibos con tope", #data.Receipts == Monetization.MaxReceipts)
	check("los recientes se recuerdan", Monetization.HasReceipt(data, 10000 + Monetization.MaxReceipts + 20))
end

----------------------------------------------------------------------------------------
print("== Recompensas, misiones, logros, ruleta, evento, nivel de mascotas ==")
local Rewards = modules.Rewards
local function freshData()
	return {
		Level = 1,
		Daily = { Streak = 0, LastDay = 0 },
		Missions = { Day = 0, List = {} },
		Totals = {},
		Achievements = {},
		Wheel = { LastDay = 0 },
		Discovered = {},
		PetXP = {},
	}
end

do -- racha diaria
	local d = freshData()
	local DAY = 20000
	check("día 1: se puede reclamar", Rewards.DailyStatus(d, DAY).CanClaim)
	local ok, reward, streak = Rewards.ClaimDaily(d, DAY)
	check("primer reclamo ok, racha 1", ok and streak == 1 and reward.Coins == 100)
	local ok2 = Rewards.ClaimDaily(d, DAY)
	check("no se reclama dos veces el mismo día", ok2 == false)
	check("después de reclamar ya no se puede", Rewards.DailyStatus(d, DAY).CanClaim == false)
	local _, r2, s2 = Rewards.ClaimDaily(d, DAY + 1)
	check("día siguiente: racha 2 y recompensa 2", s2 == 2 and r2.Candies == 60)
	for i = 2, 6 do
		Rewards.ClaimDaily(d, DAY + i)
	end
	local _, r7, s7 = Rewards.ClaimDaily(d, DAY + 7)
	check("día 8 consecutivo: racha 8 -> vuelve a empezar el ciclo", s7 == 8 and r7.Coins == 100)
	local _, r7b = Rewards.ClaimDaily(freshData(), 1)
	check("ciclo de 7 días tiene premio grande el 7º", Rewards.DailyCycle[7].Coins == 1500 and r7b ~= nil)
	local _, _, sGap = Rewards.ClaimDaily(d, DAY + 20)
	check("saltarse días reinicia la racha a 1 (sin castigo extra)", sGap == 1)
end

do -- misiones
	local d = freshData()
	Rewards.EnsureMissions(d, 20000)
	check("hay 3 misiones al día", #d.Missions.List == 3)
	local again = d.Missions.List[1].Id
	Rewards.EnsureMissions(d, 20000)
	check("EnsureMissions no cambia las del día", d.Missions.List[1].Id == again and #d.Missions.List == 3)
	local a, b = Rewards.PickMissions(20000), Rewards.PickMissions(20000)
	check("elección determinista por día", a[1] == b[1] and a[2] == b[2] and a[3] == b[3])
	local seen = {}
	for day = 20000, 20020 do
		for _, id in ipairs(Rewards.PickMissions(day)) do
			seen[id] = true
		end
	end
	local count = 0
	for _ in pairs(seen) do
		count += 1
	end
	check("a lo largo de los días salen misiones variadas", count >= 7, count)

	-- Forzamos misiones conocidas para probar progreso y reclamo.
	d.Missions.List = {
		{ Id = "coins30", Progress = 0, Claimed = false },
		{ Id = "combo8", Progress = 0, Claimed = false },
		{ Id = "egg1", Progress = 0, Claimed = false },
	}
	d.Missions.Day = 20000
	Rewards.Record(d, "Coin", 20, 20000)
	check("progreso suma", d.Missions.List[1].Progress == 20)
	local ok = Rewards.ClaimMission(d, 1)
	check("no se reclama incompleta", ok == false)
	Rewards.Record(d, "Coin", 50, 20000)
	check("progreso se limita al objetivo", d.Missions.List[1].Progress == 30)
	local ok2, reward = Rewards.ClaimMission(d, 1)
	check("se reclama completa", ok2 and reward.Coins == 60)
	check("no se reclama dos veces", Rewards.ClaimMission(d, 1) == false)
	Rewards.Record(d, "Combo", 5, 20000)
	Rewards.Record(d, "Combo", 3, 20000)
	check("combo guarda el mejor", d.Missions.List[2].Progress == 5 and d.Totals.Combo == 5)
	check("índice inválido", Rewards.ClaimMission(d, 9) == false)
	-- cambio de día: se regeneran
	Rewards.Record(d, "Coin", 1, 20001)
	check("nuevo día = misiones nuevas", d.Missions.Day == 20001)
end

do -- logros
	local d = freshData()
	check("sin progreso no hay logros", #Rewards.CheckAchievements(d) == 0)
	d.Totals.Coin = 600
	local got = Rewards.CheckAchievements(d)
	check("logro de 500 monedas", #got == 1 and got[1].Id == "coins500")
	check("no se repite", #Rewards.CheckAchievements(d) == 0)
	d.Discovered = { a = true, b = true, c = true, d = true, e = true }
	check("logro de colección", Rewards.CheckAchievements(d)[1].Id == "pets5")
	d.Level = 12
	check("logro de nivel", Rewards.CheckAchievements(d)[1].Id == "level10")
end

do -- ruleta
	local total = 0
	for _, seg in ipairs(Rewards.Wheel) do
		total += seg.Weight
	end
	check("la ruleta suma 100", total == 100, total)
	local d = freshData()
	local rng = newRng(5)
	local ok, index, reward = Rewards.SpinWheel(d, 20000, rng)
	check("gira una vez", ok and index >= 1 and reward ~= nil)
	check("no gira dos veces el mismo día", Rewards.SpinWheel(d, 20000, rng) == false)
	check("gira al día siguiente", Rewards.SpinWheel(d, 20001, rng) == true)
	local counts = {}
	for i = 1, #Rewards.Wheel do
		counts[i] = 0
	end
	local N = 100000
	local r2 = newRng(11)
	for _ = 1, N do
		local d2 = freshData()
		local _, idx = Rewards.SpinWheel(d2, 1, r2)
		counts[idx] += 1
	end
	check(
		"ruleta respeta pesos (±1%)",
		math.abs(counts[1] / N * 100 - 30) < 1 and math.abs(counts[7] / N * 100 - 1) < 0.5
	)
end

do -- evento
	local e = Rewards.Event
	check("evento antes", Rewards.EventStatus(e.StartsAt - 100).Phase == "before")
	check("evento activo", Rewards.EventStatus(e.StartsAt + 100).Active)
	check("tiempo restante exacto", Rewards.EventStatus(e.EndsAt - 3600).SecondsLeft == 3600)
	check("evento después", Rewards.EventStatus(e.EndsAt + 1).Phase == "after")
	check("bonus durante el evento", Rewards.EventMultiplier(e.StartsAt + 5) == 1.25)
	check("sin bonus fuera del evento", Rewards.EventMultiplier(e.EndsAt + 5) == 1)
	check("fin del evento = 25-dic-2026 23:59:59 (Madrid)", e.EndsAt == 1798239599)
	check("formato días/horas", Rewards.FormatDuration(2 * 86400 + 5 * 3600) == "2 d 5 h")
	check("formato horas/min", Rewards.FormatDuration(3 * 3600 + 120) == "3 h 2 min")
	check("formato minutos", Rewards.FormatDuration(10) == "1 min")
end

do -- nivel de mascotas
	local lvl, into, need = Rewards.PetLevel(0)
	check("0 XP = nivel 1", lvl == 1 and into == 0 and need == 30)
	check("30 XP = nivel 2", (Rewards.PetLevel(30)) == 2)
	check("29 XP = nivel 1", (Rewards.PetLevel(29)) == 1)
	check("30 + 60 XP = nivel 3", (Rewards.PetLevel(90)) == 3)
	local top = Rewards.PetLevel(1e9)
	check("tope en nivel 10", top == 10)
	check("factor nivel 1 = 1", Rewards.PetBonusFactor(1) == 1)
	check("factor nivel 10 = 1.72", math.abs(Rewards.PetBonusFactor(10) - 1.72) < 1e-9)
	local data = { Equipped = { "Gominola" }, PetXP = { Gominola = 90 } }
	local base = Stats.PetMultiplier({ Equipped = { "Gominola" } })
	local leveled = Stats.PetMultiplier(data)
	check(
		"multiplicador sube con el nivel de la mascota",
		leveled > base and math.abs(leveled - (1 + 0.10 * 1.16)) < 1e-9,
		leveled
	)
end

----------------------------------------------------------------------------------------
print("== Modelos 3D de mascotas (PetModels + AssetIds) ==")
modules.AssetIds = load("shared/AssetIds.luau")
local PetModels = load("shared/PetModels.luau")
for petId in pairs(PetData.Pets) do
	check("PetModels tiene entrada para " .. petId, PetModels.ByPet[petId] ~= nil)
end
check("Gominola toma su ID de AssetIds", PetModels.ByPet.Gominola.AssetId == modules.AssetIds.ByFbx.gominola)
for petId, entry in pairs(PetModels.ByPet) do
	check(
		"HasMesh coherente con AssetId en " .. petId,
		PetModels.HasMesh(petId) == (type(entry.AssetId) == "number" and entry.AssetId > 0)
	)
end
check("HasMesh false para mascota inexistente", not PetModels.HasMesh("NoExiste"))
check("reno_comun queda anotado sin usar", PetModels.Unused.reno_comun == modules.AssetIds.ByFbx.reno_comun)
for petId, entry in pairs(PetModels.ByPet) do
	check("AssetId es numero en " .. petId, type(entry.AssetId) == "number")
end

print("== Lista de reproducción de música ==")
local MusicTracks = load("shared/MusicTracks.luau")
local Playlist = load("shared/MusicPlaylist.luau")
local seed = 12345
local fakeRng = {
	NextInteger = function(_, a, b)
		seed = (seed * 1103515245 + 12345) % 2147483648
		return a + seed % (b - a + 1)
	end,
}
do
	local audio = { navidad_alegre = 111, noche_de_nieve = 222, trineo_veloz = 333 }
	local list = Playlist.Resolve(MusicTracks.Tracks, audio)
	check("Resolve solo deja canciones con ID (3 de 3 subidas)", #list == 3)
	check("Resolve ignora huecos con Id = 0", #Playlist.Resolve({ { Key = "x", Name = "X", Id = 0 } }, audio) == 0)
	check("Resolve acepta Id manual", #Playlist.Resolve({ { Key = "x", Name = "X", Id = 55 } }, {}) == 1)
	check(
		"Resolve ignora claves repetidas",
		#Playlist.Resolve({ { Key = "x", Id = 5 }, { Key = "x", Id = 6 } }, {}) == 1
	)
	check("Resolve ignora IDs raros", #Playlist.Resolve({ { Key = "x", Id = -4 }, { Key = "y", Id = 1.5 } }, {}) == 0)
	local keys = {}
	for _, track in ipairs(MusicTracks.Tracks) do
		check(
			"Clave de canción válida: " .. track.Key,
			Playlist.SanitizePrefs({ Track = track.Key }, MusicTracks.Defaults).Track == track.Key
		)
		check("Clave de canción única: " .. track.Key, not keys[track.Key])
		keys[track.Key] = true
	end
	local extras = 0
	for _, track in ipairs(MusicTracks.Tracks) do
		if track.Id == 0 then
			extras += 1
		end
	end
	check("Hay 4-6 huecos libres para canciones", extras >= 4 and extras <= 6)

	-- Orden aleatorio: nunca repite seguidas y suenan todas antes de repetir.
	local queue, current, noRepeat, allBeforeRepeat = {}, nil, true, true
	for round = 1, 200 do
		local seen = {}
		for _ = 1, 5 do
			local index
			index, queue = Playlist.NextIndex(5, current, queue, fakeRng)
			if index == current then
				noRepeat = false
			end
			if seen[index] then
				allBeforeRepeat = false
			end
			seen[index] = true
			current = index
		end
	end
	check("NextIndex nunca repite la misma canción seguida", noRepeat)
	check("NextIndex suena todas antes de repetir", allBeforeRepeat)
	check("NextIndex con 1 canción da 1", (Playlist.NextIndex(1, 1, {}, fakeRng)) == 1)
	check("NextIndex sin canciones da nil", (Playlist.NextIndex(0, nil, {}, fakeRng)) == nil)
	local idx = Playlist.NextIndex(3, 2, { 2, 3 }, fakeRng)
	check("NextIndex evita la actual aunque venga en la cola", idx ~= 2)

	-- Categorías
	local catIds = {}
	for _, c in ipairs(MusicTracks.Categories) do
		catIds[c.Id] = true
		check(
			"Categoría con ID válido: " .. c.Id,
			Playlist.SanitizePrefs({ Category = c.Id }, MusicTracks.Defaults).Category == c.Id
		)
	end
	for _, track in ipairs(MusicTracks.Tracks) do
		check("Canción con categoría existente: " .. track.Key, catIds[track.Category] == true)
	end
	local all = Playlist.Resolve(MusicTracks.Tracks, {
		navidad_alegre = 1,
		trineo_veloz = 2,
		aurora_neon = 3,
		fiesta_de_duendes = 4,
		noche_de_nieve = 5,
		villancico_suave = 6,
		gran_noche = 7,
	})
	check("7 canciones propias resueltas", #all == 7)
	check("Filter vacío = todas", #Playlist.Filter(all, "") == 7)
	check("Filter Animada = 3", #Playlist.Filter(all, "Animada") == 3)
	check("Filter Epica = 1", #Playlist.Filter(all, "Epica") == 1)
	check("Filter categoría inexistente = 0", #Playlist.Filter(all, "Nada") == 0)
	check(
		"SanitizePrefs rechaza Category con símbolos",
		Playlist.SanitizePrefs({ Category = "a b!" }, MusicTracks.Defaults).Category == ""
	)
	local d = MusicTracks.Defaults
	check("SanitizePrefs sin datos = valores por defecto", Playlist.SanitizePrefs(nil, d).Volume == d.Volume)
	check("SanitizePrefs limita volumen > 1", Playlist.SanitizePrefs({ Volume = 99 }, d).Volume == 1)
	check("SanitizePrefs limita volumen < 0", Playlist.SanitizePrefs({ Volume = -3 }, d).Volume == 0)
	check("SanitizePrefs rechaza NaN", Playlist.SanitizePrefs({ Volume = 0 / 0 }, d).Volume == d.Volume)
	check("SanitizePrefs rechaza Muted no booleano", Playlist.SanitizePrefs({ Muted = "si" }, d).Muted == d.Muted)
	check("SanitizePrefs acepta Muted true", Playlist.SanitizePrefs({ Muted = true }, d).Muted == true)
	check("SanitizePrefs rechaza Track con símbolos", Playlist.SanitizePrefs({ Track = "a/b;" }, d).Track == d.Track)
	check(
		"SanitizePrefs rechaza Track larguísimo",
		Playlist.SanitizePrefs({ Track = string.rep("a", 200) }, d).Track == d.Track
	)
end

print("== Aspecto por rareza (PetStyle) ==")
local PetStyle = load("shared/PetStyle.luau")
local lastShine, lastSparks = -1, -1
for _, rarityId in ipairs(PetData.RarityOrder) do
	local st = PetStyle.For(rarityId)
	check("PetStyle " .. rarityId .. ": brillo entre 0 y 1", st.Reflectance >= 0 and st.Reflectance <= 1)
	check("PetStyle " .. rarityId .. ": brillo no baja con la rareza", st.Reflectance >= lastShine)
	check("PetStyle " .. rarityId .. ": chispas no bajan con la rareza", st.SparkRate >= lastSparks)
	lastShine, lastSparks = st.Reflectance, st.SparkRate
end
check(
	"PetStyle: Común sin adornos",
	not (PetStyle.For("Common").Gem or PetStyle.For("Common").Belt or PetStyle.For("Common").Halo)
)
check("PetStyle: Legendaria con aureola", PetStyle.For("Legendary").Halo)
check("PetStyle: rareza desconocida = Común", PetStyle.For("Nada") == PetStyle.ByRarity.Common)

print(("%d comprobaciones correctas, %d fallos"):format(passes, failures))
if failures > 0 then
	error("content_test falló")
end
