-- tests/logic_test.luau
-- Prueba de la lógica del servidor fuera de Roblox, con stubs mínimos de la API.
-- Cubre: datos de config, probabilidades de huevos, niveles, guardado/carga,
-- saneado de datos corruptos, modo temporal y flujos de compra/mascotas.
--
-- Ejecutar con el arnés de tests/README.md. No sustituye la prueba en Studio.

local failures = 0
local passes = 0

local function check(name, condition, detail)
	if condition then
		passes += 1
	else
		failures += 1
		print("  FALLO: " .. name .. (detail and (" -> " .. tostring(detail)) or ""))
	end
end

local function near(a, b, tol)
	return math.abs(a - b) <= tol
end

-- Stubs de la API de Roblox ------------------------------------------------------------

warn = function() end -- silenciar avisos esperados (DataStore caído)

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

local pending = {}
task = {
	wait = function()
		table.insert(pending, coroutine.running())
		coroutine.yield()
		return 0
	end,
	spawn = function(fn, ...)
		local co = coroutine.create(fn)
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			print("  error en task.spawn: " .. tostring(err))
		end
		return co
	end,
	delay = function() end,
	defer = function() end,
}

local function pump(times)
	for _ = 1, times or 5 do
		local current = pending
		pending = {}
		for _, co in ipairs(current) do
			if coroutine.status(co) == "suspended" then
				local ok, err = coroutine.resume(co)
				if not ok then
					print("  error en corutina: " .. tostring(err))
				end
			end
		end
	end
end

-- Instance.new mínimo: registra hijos al asignar Parent.
local function newInstance(className)
	local data = { ClassName = className, Children = {} }
	return setmetatable({}, {
		__index = function(_, key)
			if key == "FindFirstChild" then
				return function(self, name)
					for _, child in ipairs(data.Children) do
						if child.Name == name then
							return child
						end
					end
					return nil
				end
			end
			return data[key]
		end,
		__newindex = function(self, key, value)
			if key == "Parent" and value then
				table.insert(getmetatable(value).__data.Children, self)
			end
			data[key] = value
		end,
		__data = data,
	})
end
Instance = { new = newInstance }
Random = {
	new = function()
		return {
			NextNumber = function()
				return math.random()
			end,
			NextInteger = function(_, a, b)
				return math.random(a, b)
			end,
		}
	end,
}

-- DataStore falso respaldado por una tabla.
local backing = {}
local datastoreFails = false
local fakeStore = {
	GetAsync = function(_, key)
		if datastoreFails then
			error("DataStore no disponible")
		end
		return backing[key]
	end,
	UpdateAsync = function(_, key, fn)
		if datastoreFails then
			error("DataStore no disponible")
		end
		backing[key] = fn(backing[key])
	end,
}

local events = {}
local fired = {}
local remoteFunctions = {}

local Remotes = {
	Event = function(name)
		return {
			FireClient = function(_, player, ...)
				table.insert(fired, { Name = name, Player = player, Args = { ... } })
			end,
		}
	end,
	Function = function(name)
		remoteFunctions[name] = remoteFunctions[name] or {}
		return remoteFunctions[name]
	end,
}

local playerAdded, playerRemoving
local function signal(setter)
	return {
		Connect = function(_, fn)
			setter(fn)
			return { Disconnect = function() end }
		end,
	}
end

local services = {
	DataStoreService = {
		GetDataStore = function()
			return fakeStore
		end,
	},
	Players = {
		PlayerAdded = signal(function(fn)
			playerAdded = fn
		end),
		PlayerRemoving = signal(function(fn)
			playerRemoving = fn
		end),
		GetPlayers = function()
			return {}
		end,
	},
	Workspace = {
		FindFirstChild = function()
			return nil
		end,
	},
}

local modules = {}
local Shared = {
	WaitForChild = function(_, name)
		return modules[name]
	end,
}
services.ReplicatedStorage = {
	WaitForChild = function(_, name)
		if name == "PetRush" then
			return Shared
		end
	end,
}

game = {
	GetService = function(_, name)
		return services[name]
	end,
	BindToClose = function() end,
}
workspace = services.Workspace

require = function(m)
	return m
end

local function load(path, siblings)
	script = { Parent = siblings or modules }
	return loadmod(path)()
end

-- Módulos compartidos --------------------------------------------------------------------

print("== Config / PetData / Stats ==")
modules.Theme = load("shared/Theme.luau")
local Config = load("shared/Config.luau")
modules.Config = Config
local PetData = load("shared/PetData.luau")
modules.PetData = PetData
modules.Rewards = load("shared/Rewards.luau")
modules.TowerPath = load("shared/TowerPath.luau")
modules.TowerData = load("shared/TowerData.luau")
modules.TowerRules = load("shared/TowerRules.luau")
modules.HudGroups = load("shared/HudGroups.luau")
modules.Fun = load("shared/Fun.luau")
local Stats = load("shared/Stats.luau")
modules.Stats = Stats
modules.Monetization = load("shared/Monetization.luau")
modules.MusicTracks = load("shared/MusicTracks.luau")
modules.MusicPlaylist = load("shared/MusicPlaylist.luau")
modules.MapFeatures = load("shared/MapFeatures.luau")
modules.Remotes = Remotes
Config.RemoteCooldown = 0 -- los tests disparan peticiones seguidas

check("PetData carga y valida los huevos", PetData ~= nil)
check("XP nivel 1 = 100", Config.XPForLevel(1) == 100)
check("XP nivel 2 = 125", Config.XPForLevel(2) == 125)
check("coste Velocidad nivel 0 = 20", Config.UpgradeCost("Speed", 0) == 20)
check("coste Velocidad nivel 1 = 32", Config.UpgradeCost("Speed", 1) == 32)

-- Probabilidades de huevos: 200.000 tiradas por huevo.
local rng = {
	NextNumber = function()
		return math.random()
	end,
	NextInteger = function(_, a, b)
		return math.random(a, b)
	end,
}
math.randomseed(42)
for eggId, egg in pairs(PetData.Eggs) do
	local counts = {}
	local N = 200000
	for _ = 1, N do
		local petId = PetData.RollEgg(eggId, rng)
		local rarity = PetData.Pets[petId].Rarity
		counts[rarity] = (counts[rarity] or 0) + 1
	end
	for rarityId in pairs(PetData.Rarities) do
		local expected = egg.Weights[rarityId] or 0
		local actual = (counts[rarityId] or 0) / N * 100
		check(
			string.format("%s: %s ~ %d%% (real %.2f%%)", eggId, rarityId, expected, actual),
			near(actual, expected, 0.8)
		)
	end
end

local equippedSample =
	{ Equipped = { "Gominola", "DragonCaramelo" }, ExtraSlots = 2, Upgrades = { Speed = 4, Magnet = 2 } }
check("multiplicador mascotas = 2.1", near(Stats.PetMultiplier(equippedSample), 2.1, 1e-9))
check("slots máximos = 5", Stats.MaxSlots(equippedSample) == 5)
check("radio de recogida = 9", near(Stats.PickupRadius(equippedSample), 9, 1e-9))
check("velocidad = 22", near(Stats.WalkSpeed(equippedSample), 22, 1e-9))

-- Servidor ----------------------------------------------------------------------------------

print("== PlayerData ==")
local PlayerData = load("server/PlayerData.luau")
local serverModules = { PlayerData = PlayerData }
local Economy = load("server/Economy.luau", serverModules)
serverModules.Economy = Economy
local Guard = load("server/Guard.luau", serverModules)
serverModules.Guard = Guard
local Engagement = load("server/Engagement.luau", serverModules)
serverModules.Engagement = Engagement
serverModules.Boosts = {
	PerkAmount = function()
		return 0
	end,
} -- las ventajas temporales se prueban en tower_server_test
local Characters = load("server/Characters.luau", serverModules)
serverModules.Characters = Characters
local Pets = load("server/Pets.luau", serverModules)
serverModules.Pets = Pets
local Zones = load("server/Zones.luau", serverModules)
serverModules.Zones = Zones
local Shop = load("server/Shop.luau", serverModules)

PlayerData.Start()
Pets.Start()
Shop.Start()

local function makePlayer(userId, name)
	local p = newInstance("Player")
	p.UserId = userId
	p.Name = name
	p.Parent = newInstance("DataModel")
	p.attributes = {}
	p.SetAttribute = function(self, key, value)
		self.attributes[key] = value
	end
	p.GetAttribute = function(self, key)
		return self.attributes[key]
	end
	return p
end

-- Nuevo jugador: carga con DataStore OK.
local alice = makePlayer(1, "Alice")
-- newInstance usa data[key]; Parent se almacena en data.Parent (la tabla {} de arriba)
task.spawn(playerAdded, alice)
pump(10)
check("jugador nuevo tiene perfil", PlayerData.IsReady(alice))
check("jugador nuevo es persistente", PlayerData.IsPersistent(alice))
local data = PlayerData.Get(alice)
check("empieza con 0 monedas", data.Coins == 0)
check("empieza con la mascota inicial", data.Pets.Gominola == 1 and data.Equipped[1] == "Gominola")
check("empieza solo con la Pradera", data.Zones.Plaza == true and data.Zones.Lago == nil)

-- Economía y niveles.
Economy.Add(alice, "Coins", 100)
check("Add suma monedas", data.Coins == 100)
check("TrySpend cobra si hay saldo", Economy.TrySpend(alice, "Coins", 30) and data.Coins == 70)
check("TrySpend rechaza si no hay saldo", not Economy.TrySpend(alice, "Coins", 9999) and data.Coins == 70)
check("TrySpend ignora importes negativos como 0", Economy.TrySpend(alice, "Coins", -50) and data.Coins == 70)
Economy.Add(alice, "Coins", 0 / 0)
check("Add ignora NaN", data.Coins == 70)

Economy.AddXP(alice, 100)
check("100 XP sube a nivel 2", data.Level == 2 and data.XP == 0)
check("subir de nivel da monedas (2*25)", data.Coins == 70 + 50)
local levelUps = 0
for _, f in ipairs(fired) do
	if f.Name == "LevelUp" then
		levelUps += 1
	end
end
check("se avisa al cliente de la subida", levelUps == 1)
Economy.AddXP(alice, 125 + 150 + 7)
check("XP grande sube varios niveles", data.Level == 4 and data.XP == 7, "nivel " .. data.Level .. " xp " .. data.XP)

-- Guardado y recarga.
data.Coins = 1234
PlayerData.MarkDirty(alice)
check("Save devuelve true", PlayerData.Save(alice, true) == true)
check("el DataStore tiene los datos", backing["Player_1"] ~= nil and backing["Player_1"].Coins == 1234)
playerRemoving(alice)
local alice2 = makePlayer(1, "Alice")
task.spawn(playerAdded, alice2)
pump(10)
check("la recarga conserva monedas", PlayerData.Get(alice2).Coins == 1234)
check("la recarga conserva nivel", PlayerData.Get(alice2).Level == 4)

-- Mundo (interactivos, huevos, parkour, tiempo jugado).
print("== Mundo ==")
local wd = PlayerData.Get(alice2)
check("perfil tiene World", wd.World ~= nil and wd.World.Played == 0 and wd.World.Parkour.Best == 0)
wd.World.Played = 90
wd.World.Interact.CofrePlaza = 1700000000
wd.World.Eggs.HuevoSecreto = 1700000001
wd.World.Parkour.Best = 30
wd.World.Train.Day = 20800
wd.World.Train.Trips = 3
wd.World.Train.LastReward = 1700000500
check(
	"perfil nuevo tiene World.Tower a cero",
	wd.World.Tower ~= nil and wd.World.Tower.Level == 0 and next(wd.World.Tower.Times) == nil
)
wd.World.Tower.Level = 10
wd.World.Tower.Times["3"] = 41.5
wd.World.Tower.Last["3"] = 1700000600
check("perfil nuevo tiene World.Train a cero", PlayerData.Get(alice2).World.Train ~= nil)
PlayerData.MarkDirty(alice2)
check("Save con World ok", PlayerData.Save(alice2, true) == true)
local saved = backing["Player_1"].World
check(
	"el DataStore guarda el mundo",
	saved ~= nil
		and saved.Played == 90
		and saved.Interact.CofrePlaza == 1700000000
		and saved.Eggs.HuevoSecreto == 1700000001
		and saved.Parkour.Best == 30
)
check(
	"el DataStore guarda el tren",
	saved.Train.Day == 20800 and saved.Train.Trips == 3 and saved.Train.LastReward == 1700000500
)
local wsnap = PlayerData.Snapshot(alice2).World
check("la instantanea resume el mundo", wsnap.Played == 90 and wsnap.EggsFound == 1 and wsnap.ParkourBest == 30)
check(
	"el DataStore guarda la torre (claves de texto)",
	saved.Tower.Level == 10 and saved.Tower.Times["3"] == 41.5 and saved.Tower.Last["3"] == 1700000600
)
check(
	"la instantanea incluye la torre",
	wsnap.TowerLevel == 10 and wsnap.TowerTimes["3"] == 41.5 and wsnap.TowerLast["3"] == 1700000600
)
check(
	"el nivel 10 de la torre da +1 hueco de mascota",
	PlayerData.Snapshot(alice2).MaxSlots == Stats.MaxSlots({ ExtraSlots = PlayerData.Get(alice2).ExtraSlots }) + 1
)

-- Datos corruptos.
print("== Datos corruptos ==")
backing["Player_2"] = {
	Coins = -5,
	Candies = "mucho",
	Level = 99999,
	Pets = { Foo = 3, Gominola = 2, Nubecita = -1 },
	Equipped = { "Gominola", "Gominola", "Gominola", "Foo", "Gominola" },
	ExtraSlots = 99,
	Upgrades = { Speed = 999, Magnet = "x" },
	Zones = { Lago = true, Fake = true },
	World = {
		Played = -50,
		Interact = { CofrePlaza = "ayer", IdFalso = 5, BuzonTaller = 1700000000, Pesca = 1700000001, Calcetin2 = "x" },
		Fun = { Day = -3, Coins = 9e9, Candies = "x", Fish = 99, Advent = { ["5"] = true, ["99"] = true, [7] = true } },
		Eggs = { HuevoFalso = 1, HuevoBosque = 99999999999999 },
		Parkour = { Best = 999999 },
		Train = { Day = "x", Trips = 99999, LastReward = -4 },
		Tower = { Level = 9999, Times = { ["2"] = -5, ["20"] = 7, [4] = 9 }, Last = "x", Day = -1, TempToday = 1e9 },
	},
}
local bob = makePlayer(2, "Bob")
task.spawn(playerAdded, bob)
pump(10)
local bd = PlayerData.Get(bob)
check("monedas negativas -> 0", bd.Coins == 0)
check("tipo incorrecto -> 0", bd.Candies == 0)
check("nivel limitado al máximo", bd.Level == Config.Level.Max)
check("mascotas inventadas eliminadas", bd.Pets.Foo == nil and bd.Pets.Nubecita == nil and bd.Pets.Gominola == 2)
check("slots extra limitados", bd.ExtraSlots == Config.Slots.MaxExtra)
check("equipadas no superan copias poseídas", #bd.Equipped == 2, #bd.Equipped)
check(
	"mejora limitada al nivel máximo",
	bd.Upgrades.Speed == Config.Upgrades.Speed.MaxLevel and bd.Upgrades.Magnet == 0
)
check(
	"zonas falsas eliminadas, válidas conservadas",
	bd.Zones.Fake == nil and bd.Zones.Lago == true and bd.Zones.Plaza == true
)

-- DataStore caído: modo temporal.
print("== DataStore caído ==")
datastoreFails = true
local carol = makePlayer(3, "Carol")
task.spawn(playerAdded, carol)
pump(20)
check("con DataStore caído sigue habiendo perfil", PlayerData.IsReady(carol))
check("el perfil es temporal", not PlayerData.IsPersistent(carol))
local before = backing["Player_3"]
check("Save no guarda datos temporales", PlayerData.Save(carol, true) == false)
datastoreFails = false
check("no se escribió nada en el DataStore", backing["Player_3"] == before and backing["Player_3"] == nil)

-- Tienda y mascotas.
print("== Tienda y mascotas ==")
local purchase = remoteFunctions.Purchase.OnServerInvoke
local petAction = remoteFunctions.PetAction.OnServerInvoke
local d = PlayerData.Get(alice2)
d.Coins, d.Candies = 100000, 100000

local r = purchase(alice2, "Upgrade", "Speed")
check("comprar mejora funciona", r.ok and d.Upgrades.Speed == 1 and d.Candies == 100000 - 20, r.message)
r = purchase(alice2, "Upgrade", "Nope")
check("mejora inexistente rechazada", not r.ok)
for _ = 1, 20 do
	purchase(alice2, "Upgrade", "Magnet")
end
check("mejora se detiene en el máximo", d.Upgrades.Magnet == Config.Upgrades.Magnet.MaxLevel)

r = purchase(alice2, "Slot")
check("slot extra 1 cuesta 300", r.ok and d.ExtraSlots == 1)
purchase(alice2, "Slot")
r = purchase(alice2, "Slot")
check("no se pasa del máximo de slots", not r.ok and d.ExtraSlots == Config.Slots.MaxExtra)

r = purchase(alice2, "Zone", "Taller")
check("zona bloqueada por nivel baja", d.Level >= Config.ZoneById.Taller.RequiredLevel or not r.ok)
d.Level = 10
local coinsBefore = d.Coins
r = purchase(alice2, "Zone", "Lago")
check("desbloquear zona cobra y desbloquea", r.ok and d.Zones.Lago and d.Coins == coinsBefore - 500, r.message)
r = purchase(alice2, "Zone", "Lago")
check("no se puede comprar una zona dos veces", not r.ok)

d.Coins = 10
r = purchase(alice2, "Egg", "StarEgg")
check("huevo sin saldo rechazado y sin cobrar", not r.ok and d.Coins == 10)
d.Coins = 5000
local totalBefore = 0
for _, n in pairs(d.Pets) do
	totalBefore += n
end
r = purchase(alice2, "Egg", "CaramelEgg")
local totalAfter = 0
for _, n in pairs(d.Pets) do
	totalAfter += n
end
check("abrir huevo cobra 50 y da una mascota", r.ok and d.Coins == 4950 and totalAfter == totalBefore + 1, r.message)

r = purchase(alice2, 123, "x")
check("tipos incorrectos rechazados", not r.ok)
r = purchase(alice2, "Egg", {})
check("id no-string rechazado", not r.ok)

-- Equipar / vender.
d.Pets = { Gominola = 2, Piruleta = 1 }
d.Equipped = { "Gominola" }
d.ExtraSlots = 0
r = petAction(alice2, "Equip", "Piruleta")
check("equipar mascota", r.ok and #d.Equipped == 2)
r = petAction(alice2, "Equip", "Gominola")
check("equipar 2.ª copia", r.ok and #d.Equipped == 3)
r = petAction(alice2, "Equip", "Gominola")
check("sin slots libres no equipa", not r.ok and #d.Equipped == 3)
r = petAction(alice2, "Sell", "Piruleta")
check("no se vende una mascota equipada", not r.ok and d.Pets.Piruleta == 1)
petAction(alice2, "Unequip", "Piruleta")
local c0 = d.Coins
r = petAction(alice2, "Sell", "Piruleta")
check("vender copia no equipada da monedas", r.ok and d.Pets.Piruleta == nil and d.Coins == c0 + 15, r.message)
r = petAction(alice2, "Equip", "Piruleta")
check("no se equipa una mascota que ya no se tiene", not r.ok)
r = petAction(alice2, "Hack", "Gominola")
check("acción desconocida rechazada", not r.ok)
check("el atributo de mascotas equipadas se publica", alice2.attributes.EquippedPets == "Gominola,Gominola")

-- Engagement (recompensa diaria, ruleta, misiones) ------------------------------------------------
print("== Engagement ==")
Engagement.Start()
local engage = remoteFunctions.Engage.OnServerInvoke
check("abrir un huevo anotó el huevo en los totales", (d.Totals.Egg or 0) >= 1, d.Totals.Egg)
local coinsBeforeDaily = d.Coins
r = engage(alice2, "ClaimDaily")
check("regalo diario concede monedas", r.ok and d.Coins == coinsBeforeDaily + 100, r.message)
r = engage(alice2, "ClaimDaily")
check("no se reclama dos veces el mismo día", not r.ok)
local beforeSpin = d.Coins + d.Candies
r = engage(alice2, "SpinWheel")
check("la ruleta gratis da algo", r.ok and d.Coins + d.Candies > beforeSpin and type(r.index) == "number", r.message)
r = engage(alice2, "SpinWheel")
check("la ruleta solo una vez al día", not r.ok)
r = engage(alice2, "ClaimMission", 1)
check("misión sin completar no se reclama", not r.ok)
r = engage(alice2, "ClaimMission", "x")
check("índice de misión no numérico rechazado", not r.ok)
r = engage(alice2, "ToggleCosmetic", "Trail")
check("cosmético sin pase rechazado", not r.ok)
r = engage(alice2, "Hack")
check("acción de engagement desconocida rechazada", not r.ok)
r = engage(alice2, 5)
check("acción no-string rechazada", not r.ok)
d.Totals.Coin = 600
engage(alice2, "ClaimDaily")
local snap = PlayerData.Snapshot(alice2)
check("la instantánea trae 3 misiones", #snap.Missions == 3)
check("la instantánea trae el estado del regalo diario", snap.Daily ~= nil and snap.Daily.CanClaim == false)

-- Música: preferencias guardadas ---------------------------------------------------------------
print("== Mundo corrupto ==")
local bw = PlayerData.Get(bob).World
check("World: tiempo negativo pasa a 0", bw.Played == 0)
check(
	"World: ids falsos y textos se descartan",
	bw.Interact.IdFalso == nil and bw.Interact.CofrePlaza == nil and bw.Interact.BuzonTaller == 1700000000
)
check(
	"World: los interactivos nuevos conservan su espera y se descarta lo roto",
	bw.Interact.Pesca == 1700000001 and bw.Interact.Calcetin2 == nil
)
check(
	"World: Fun acotado (tope, dia, adviento solo 1..24 con clave de texto)",
	bw.Fun.Day == 0
		and bw.Fun.Coins == 2500
		and bw.Fun.Candies == 0
		and bw.Fun.Fish == 30
		and bw.Fun.Advent["5"] == true
		and bw.Fun.Advent["99"] == nil
		and bw.Fun.Advent[7] == nil
)
check(
	"La instantanea trae las puertas del adviento abiertas",
	PlayerData.Snapshot(bob).World ~= nil and PlayerData.Snapshot(bob).World.FunAdvent["5"] == true
)
check(
	"World: huevos falsos fuera y marca enorme acotada",
	bw.Eggs.HuevoFalso == nil and bw.Eggs.HuevoBosque ~= nil and bw.Eggs.HuevoBosque <= 4e9
)
check("World: parkour acotado al maximo", bw.Parkour.Best == 400)
check("World: tren corrupto acotado", bw.Train.Day == 0 and bw.Train.Trips == 1000 and bw.Train.LastReward == 0)
check(
	"World: torre corrupta acotada (nivel max 15, tiempos sanos, sin claves numericas)",
	bw.Tower.Level == 15
		and bw.Tower.Times["2"] == nil
		and bw.Tower.Times["20"] == nil
		and bw.Tower.Times[4] == nil
		and next(bw.Tower.Last) == nil
		and bw.Tower.Day == 0
		and bw.Tower.TempToday == 1000
)

print("== Preferencias de música ==")
check("por defecto la música está activa", snap.Music ~= nil and snap.Music.Muted == false)
r = engage(alice2, "SetMusic", { Muted = true, Volume = 0.5, Track = "trineo_veloz" })
check("SetMusic responde ok", r.ok)
snap = PlayerData.Snapshot(alice2)
check(
	"la instantánea trae la música guardada",
	snap.Music.Muted == true and snap.Music.Volume == 0.5 and snap.Music.Track == "trineo_veloz"
)
r = engage(alice2, "SetMusic", { Muted = "x", Volume = 500, Track = "../../mal" })
snap = PlayerData.Snapshot(alice2)
check(
	"SetMusic limpia datos malos",
	snap.Music.Muted == true and snap.Music.Volume == 1 and snap.Music.Track == "trineo_veloz"
)
r = engage(alice2, "SetMusic", "texto")
snap = PlayerData.Snapshot(alice2)
check("SetMusic con basura no rompe nada", r.ok and snap.Music.Volume == 1)

print("== Menu escondible (SetUi) ==")
check("por defecto el menu se ve", snap.Ui ~= nil and snap.Ui.HudHidden == false)
r = engage(alice2, "SetUi", true)
snap = PlayerData.Snapshot(alice2)
check("SetUi true se guarda", r.ok and snap.Ui.HudHidden == true)
for _, junk in ipairs({ "true", 1, 0, {}, { HudHidden = true } }) do
	r = engage(alice2, "SetUi", junk)
	snap = PlayerData.Snapshot(alice2)
	check("SetUi rechaza " .. type(junk), r.ok == false and snap.Ui.HudHidden == true)
end
r = engage(alice2, "SetUi", nil)
check("SetUi sin valor se rechaza", r.ok == false and PlayerData.Snapshot(alice2).Ui.HudHidden == true)
check("Save con Ui ok", PlayerData.Save(alice2, true) == true)
check("el DataStore guarda Ui", backing["Player_1"].Ui ~= nil and backing["Player_1"].Ui.HudHidden == true)
playerRemoving(alice2)
local alice3 = makePlayer(1, "Alice")
task.spawn(playerAdded, alice3)
pump(10)
check("la recarga recuerda el menu escondido", PlayerData.Snapshot(alice3).Ui.HudHidden == true)
r = engage(alice3, "SetUi", false)
check("SetUi false lo vuelve a mostrar", r.ok and PlayerData.Snapshot(alice3).Ui.HudHidden == false)
PlayerData.Save(alice3, true)
backing["Player_1"].Ui = { HudHidden = "si", Extra = 5 }
playerRemoving(alice3)
local alice4 = makePlayer(1, "Alice")
task.spawn(playerAdded, alice4)
pump(10)
check(
	"Ui corrupto en el DataStore se sanea",
	PlayerData.Snapshot(alice4).Ui.HudHidden == false and PlayerData.Snapshot(alice4).Ui.Extra == nil
)

print(string.format("\n%d comprobaciones correctas, %d fallos", passes, failures))
if failures > 0 then
	error("hay fallos")
end
