-- tower_server_test.luau
-- Prueba de humo de server/Tower.luau con una API de Roblox SIMULADA (no sustituye a Studio): subir a un nivel,
-- checkpoint, caidas, teletransporte, meta con tiempo minimo, premios, ventajas temporales y acciones del panel.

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
local function v3(x, y, z)
	return { X = x, Y = y, Z = z }
end
Vector3 = { new = v3, zero = v3(0, 0, 0) }
CFrame = {
	new = function(x, y, z)
		return { Position = v3(x, y, z) }
	end,
}
Color3 = { fromRGB = v3, new = v3 }

-- Tiempo y bucles --------------------------------------------------------------------------------------------------
local now = 1000
local waiting = {}
task = {
	spawn = function(fn, ...)
		local co = coroutine.create(fn)
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			print("  error en task.spawn: " .. tostring(err))
		end
		return co
	end,
	wait = function()
		table.insert(waiting, coroutine.running())
		coroutine.yield()
		return 0
	end,
	delay = function() end,
}
local function tick()
	local list = waiting
	waiting = {}
	for _, co in ipairs(list) do
		local ok, err = coroutine.resume(co)
		if not ok then
			print("  error en el bucle: " .. tostring(err))
		end
	end
end
local function advance(seconds)
	now += seconds
	tick()
end

local function signal()
	local handlers = {}
	return {
		Connect = function(_, fn)
			table.insert(handlers, fn)
			return { Disconnect = function() end }
		end,
		Fire = function(_, ...)
			for _, fn in ipairs(handlers) do
				fn(...)
			end
		end,
	}
end

local modules = {}
local sharedFolder = {
	WaitForChild = function(_, name)
		return modules[name]
	end,
}
local players = {}
local Players = { PlayerAdded = signal(), PlayerRemoving = signal() }
function Players:GetPlayers()
	return players
end
local services = {
	Players = Players,
	ReplicatedStorage = {
		WaitForChild = function()
			return sharedFolder
		end,
	},
	Workspace = {
		GetServerTimeNow = function()
			return now
		end,
		FindFirstChild = function()
			return nil -- sin mapa: los avisos de los portales se prueban llamando a Tower.Travel
		end,
	},
}
game = {
	GetService = function(_, name)
		return services[name]
	end,
}
require = function(m)
	return m
end
local function load(path)
	script = { Parent = modules }
	return loadmod(path)()
end

modules.TowerPath = load("shared/TowerPath.luau")
modules.TowerData = load("shared/TowerData.luau")
modules.TowerRules = load("shared/TowerRules.luau")
modules.Rewards = {
	DayNumber = function(t)
		return math.floor(t / 86400)
	end,
}
local TowerData = modules.TowerData

-- Modulos del servidor simulados ---------------------------------------------------------------------------------
local fired = {}
modules.Remotes = {
	Event = function()
		return {
			FireClient = function(_, player, text, kind)
				table.insert(player.messages, text)
				table.insert(fired, { player = player.Name, text = text, kind = kind })
			end,
		}
	end,
}
local dirty, loadedHandler = 0, nil
modules.PlayerData = {
	Get = function(player)
		return player.data
	end,
	IsReady = function(player)
		return player.ready ~= false
	end,
	MarkDirty = function()
		dirty += 1
	end,
	OnLoaded = function(fn)
		loadedHandler = fn
	end,
}
local boostCalls, perkCalls, refreshCalls = {}, {}, 0
modules.Boosts = {
	Give = function(_, mult, seconds)
		table.insert(boostCalls, { mult, seconds })
	end,
	GivePerk = function(_, kind, amount, seconds)
		table.insert(perkCalls, { kind, amount, seconds })
	end,
}
modules.Characters = {
	Refresh = function()
		refreshCalls += 1
	end,
}
local actions = {}
modules.Engagement = {
	RegisterAction = function(name, fn)
		actions[name] = fn
	end,
}

local Tower = load("server/Tower.luau")
Tower.Start()

local function newPlayer(name)
	local hrp = {
		Position = v3(0, 4, 68),
		AssemblyLinearVelocity = v3(0, 0, 0),
		IsA = function()
			return true
		end,
	}
	local humanoid = { Health = 100 }
	local player = {
		Name = name,
		messages = {},
		attrs = {},
		hrp = hrp,
		humanoid = humanoid,
		CharacterAdded = signal(),
		data = { World = { Tower = modules.TowerRules.Default() } },
	}
	player.Character = {
		FindFirstChild = function(_, n)
			if n == "HumanoidRootPart" then
				return hrp
			end
		end,
		FindFirstChildOfClass = function()
			return humanoid
		end,
		PivotTo = function(_, cf)
			hrp.Position = cf.Position
		end,
	}
	function player:SetAttribute(k, v)
		self.attrs[k] = v
	end
	function player:GetAttribute(k)
		return self.attrs[k]
	end
	table.insert(players, player)
	Players.PlayerAdded:Fire(player)
	return player
end

local function act(name, player, arg)
	return actions[name](player, player.data, arg)
end
local function place(player, pos)
	player.hrp.Position = v3(pos.X, pos.Y, pos.Z)
end
local E = TowerData.Entrance
-- Camina hasta `pos` en pasos de 9 studs cada 0,25 s (36 studs/s: velocidad realista, nunca teletransporte).
local function walkTo(player, pos)
	local startLevel = player.attrs.TowerNow
	for _ = 1, 40 do
		if player.attrs.TowerNow ~= startLevel then
			return -- la meta se alcanzo por el camino: ya estas en el nivel siguiente
		end
		local p = player.hrp.Position
		local dx, dy, dz = pos.X - p.X, pos.Y - p.Y, pos.Z - p.Z
		local d = math.sqrt(dx * dx + dz * dz)
		if d <= 9 then
			place(player, pos)
			advance(0.25)
			return
		end
		place(player, { X = p.X + dx / d * 9, Y = pos.Y, Z = p.Z + dz / d * 9 })
		advance(0.25)
	end
end

-- Recorre todos los descansos de un nivel en orden.
local function walkCheckpoints(player, layout)
	for i = 1, #layout.Checkpoints do
		walkTo(player, layout.Spawns[i])
	end
end

-- Acciones registradas --------------------------------------------------------------------------------------------------
print("== Subir ==")
local a = newPlayer("Ana")
check(
	"registra TowerGo, TowerCP, TowerRestart y TowerExit",
	actions.TowerGo and actions.TowerCP and actions.TowerRestart and actions.TowerExit
)
check("el atributo TowerNow arranca en 0", a.attrs.TowerNow == 0 and a.attrs.TowerLevel == 0)
check("lejos de la entrada no se puede subir", act("TowerGo", a, 1).ok == false)
place(a, { X = E.X, Y = 3, Z = E.Z + 5 })
for _, bad in ipairs({ 0, 16, 2.5, "1", false }) do
	check("nivel no valido " .. tostring(bad), act("TowerGo", a, bad).ok == false)
end
check("nivel 3 bloqueado", act("TowerGo", a, 3).ok == false and a.attrs.TowerNow == 0)
local r = act("TowerGo", a, 1)
local L1 = TowerData.Layout(1)
check("nivel 1: sube", r.ok and a.attrs.TowerNow == 1 and a.attrs.TowerCP == 0 and a.attrs.TowerStart == now)
check("te coloca en la salida del nivel 1", a.hrp.Position.Y == L1.Spawns[0].Y and a.hrp.Position.X == L1.Spawns[0].X)

print("== Carrera ==")
advance(0.25)
check("en la salida no pasa nada", a.attrs.TowerCP == 0 and a.attrs.TowerNow == 1)
-- checkpoint
walkTo(a, L1.Spawns[1])
check("el checkpoint se guarda en orden", a.attrs.TowerCP == 1)
-- caida: vuelve al checkpoint
place(a, { X = L1.Spawns[1].X + 5, Y = TowerData.FallBelowY(L1, 1) - 2, Z = L1.Spawns[1].Z })
advance(0.25)
check(
	"una caida devuelve al ultimo checkpoint",
	a.hrp.Position.X == L1.Spawns[1].X and a.hrp.Position.Y == L1.Spawns[1].Y
)
-- teletransporte (primero una muestra normal tras volver, luego el salto imposible)
advance(0.25)
place(a, { X = L1.Spawns[1].X + 150, Y = L1.Spawns[1].Y, Z = L1.Spawns[1].Z })
advance(0.25)
check("el teletransporte devuelve al checkpoint", a.hrp.Position.X == L1.Spawns[1].X)
-- meta demasiado pronto: reiniciamos con Restart para tener StartedAt reciente
check(
	"Inicio del nivel: nueva carrera",
	act("TowerRestart", a).ok and a.attrs.TowerCP == 0 and a.attrs.TowerStart == now
)
walkCheckpoints(a, L1)
walkTo(a, L1.GoalSpawn)
check("la meta antes del tiempo minimo no completa", a.data.World.Tower.Level == 0 and a.attrs.TowerNow == 1)
-- completar con tiempo: se aleja de la meta, espera y vuelve andando
walkTo(a, L1.Spawns[#L1.Checkpoints])
advance(10)
local before = dirty
walkTo(a, L1.GoalSpawn)
check("meta con checkpoint y tiempo: nivel 1 completado", a.data.World.Tower.Level == 1 and a.attrs.TowerLevel == 1)
check("guarda el mejor tiempo", a.data.World.Tower.Times["1"] ~= nil and a.data.World.Tower.Times["1"] >= 6)
check(
	"entrega la ventaja del nivel 1 (puntos x2, 120 s)",
	#boostCalls == 1 and boostCalls[1][1] == 2 and boostCalls[1][2] == 120
)
check("marca el perfil como modificado", dirty > before)
check("pasa al nivel 2 automaticamente", a.attrs.TowerNow == 2 and a.attrs.TowerCP == 0)
check(
	"aviso de nivel completado",
	(function()
		for _, m in ipairs(a.messages) do
			if m:find("Nivel 1 completado") then
				return true
			end
		end
		return false
	end)()
)
check("aparece en la salida del nivel 2", a.hrp.Position.Y == TowerData.Layout(2).Spawns[0].Y)

print("== Acciones del panel ==")
walkTo(a, TowerData.Layout(2).Spawns[1])
place(a, { X = 0, Y = TowerData.Layout(2).Spawns[0].Y + 4, Z = 0 })
check("Ultimo punto de control", act("TowerCP", a).ok and a.hrp.Position.X == TowerData.Layout(2).Spawns[1].X)
check(
	"Salir devuelve a la entrada",
	act("TowerExit", a).ok and a.attrs.TowerNow == 0 and a.hrp.Position.Y == 4 and a.hrp.Position.X == E.X
)
check(
	"sin carrera no hay checkpoint ni reinicio",
	act("TowerCP", a).ok == false and act("TowerRestart", a).ok == false and act("TowerExit", a).ok == false
)
check("no puede saltar al nivel 4 con 1 completado", act("TowerGo", a, 4).ok == false)
check("puede volver a jugar el nivel 1 y el 2", act("TowerGo", a, 1).ok and act("TowerGo", a, 2).ok)
act("TowerExit", a)

print("== Reaparecer y estados raros ==")
act("TowerGo", a, 1)
a.CharacterAdded:Fire({})
check("al reaparecer se acaba la carrera", a.attrs.TowerNow == 0)
place(a, { X = E.X, Y = 3, Z = E.Z })
act("TowerGo", a, 1)
a.humanoid.Health = 0
place(a, L1.Spawns[1])
advance(0.25)
check("un personaje sin vida no avanza", a.attrs.TowerCP == 0)
a.humanoid.Health = 100
a.ready = false
advance(0.25)
check("sin datos cargados no avanza", a.attrs.TowerCP == 0)
a.ready = true
act("TowerExit", a)

print("== Subir hasta la cima ==")
local b = newPlayer("Beto")
place(b, { X = E.X, Y = 3, Z = E.Z })
boostCalls, perkCalls, refreshCalls = {}, {}, 0
local ok = true
for level = 1, 15 do
	local layout = TowerData.Layout(level)
	if level == 1 then
		if not act("TowerGo", b, 1).ok then
			ok = false
		end
	end
	if b.attrs.TowerNow ~= level then
		ok = false
		break
	end
	advance(0.25)
	walkCheckpoints(b, layout)
	advance(layout.MinSeconds)
	walkTo(b, layout.GoalSpawn)
end
check("completa los 15 niveles en orden", ok and b.data.World.Tower.Level == 15)
check("al terminar sale de la torre", b.attrs.TowerNow == 0 and b.hrp.Position.X == E.X)
check(
	"mensaje final de la cima",
	(function()
		for _, m in ipairs(b.messages) do
			if m:find("Cima de la Estrella") then
				return true
			end
		end
		return false
	end)()
)
local boosts = 0
for _, c in ipairs(boostCalls) do
	boosts += 1
	check("boost razonable x" .. c[1] .. " " .. c[2] .. " s", c[1] <= 3 and c[2] <= 300)
end
check("5 boosts (niveles 1, 3, 9, 11 y 13)", boosts == 5, boosts)
check(
	"2 ventajas de cantidad temporales (velocidad nivel 5, iman nivel 7)",
	#perkCalls == 2 and perkCalls[1][1] == "Speed" and perkCalls[2][1] == "Magnet",
	#perkCalls
)
check("refresca el personaje con las ventajas de velocidad", refreshCalls >= 3)
check(
	"las 15 mejores marcas guardadas",
	(function()
		local n = 0
		for _ in pairs(b.data.World.Tower.Times) do
			n += 1
		end
		return n == 15
	end)()
)

print("== Sin trampas ==")
local c = newPlayer("Carla")
place(c, { X = E.X, Y = 3, Z = E.Z })
act("TowerGo", c, 1)
-- rodea el checkpoint (a +30 studs al este) y llega a la meta sin pasar por el
local g1, s1 = TowerData.Layout(1).GoalSpawn, TowerData.Layout(1).Spawns[0]
walkTo(c, { X = s1.X + 30, Y = s1.Y, Z = s1.Z })
walkTo(c, { X = s1.X + 30, Y = g1.Y, Z = g1.Z })
walkTo(c, g1)
advance(40)
walkTo(c, g1)
check("ir directo a la meta sin el checkpoint no completa", c.data.World.Tower.Level == 0 and c.attrs.TowerNow == 1)
check(
	"avisa de que falta el punto de control",
	c.messages[#c.messages]:find("punto de control") ~= nil,
	c.messages[#c.messages]
)
c.data.World.Tower.Level = 0
check(
	"no se puede saltar al nivel 2 sin completar el 1",
	act("TowerGo", c, 2).ok == false or c.attrs.TowerNow == 2 and false
)

print("== Portales e isla ==")
local PI, PO, AR, PZ = TowerData.PortalIn, TowerData.PortalOut, TowerData.Arrival, TowerData.PlazaReturn
local t = newPlayer("Tere")
t.data.World.Tower.Level = 4
place(t, { X = 0, Y = 4, Z = 68 })
check("lejos del portal de ida no viaja", Tower.Travel(t, "in") == false and t.hrp.Position.Z == 68)
check(
	"la antigua entrada (150, -128) ya no sirve para subir",
	(function()
		place(t, { X = 150, Y = 3, Z = -128 })
		return act("TowerGo", t, 1).ok == false and t.attrs.TowerNow == 0
	end)()
)
place(t, { X = PI.X + 4, Y = 3, Z = PI.Z })
check("junto al portal de ida viaja a la isla", Tower.Travel(t, "in") == true)
check(
	"llegas al punto de llegada de la isla",
	t.hrp.Position.X == AR.X and t.hrp.Position.Z == AR.Z and t.hrp.Position.Y == AR.Y
)
check("avisa de la llegada", t.messages[#t.messages]:find("Isla de la Torre") ~= nil, t.messages[#t.messages])
check("desde la isla el portal de ida no funciona", Tower.Travel(t, "in") == false and t.hrp.Position.X == AR.X)
check("en la llegada aun no se puede salir (el portal de vuelta esta aparte)", Tower.Travel(t, "out") == false)
check("el progreso guardado no cambia al viajar", t.data.World.Tower.Level == 4)
check(
	"desde la llegada se llega andando a la entrada de la Torre",
	(function()
		place(t, { X = E.X, Y = 3, Z = E.Z + 5 })
		return act("TowerGo", t, 4).ok and t.attrs.TowerNow == 4
	end)()
)
check(
	"en plena carrera los portales no funcionan",
	(function()
		place(t, { X = PO.X, Y = 3, Z = PO.Z })
		local before = t.hrp.Position.X
		return Tower.Travel(t, "out") == false and t.attrs.TowerNow == 4 and t.hrp.Position.X == before
	end)()
)
check(
	"Salir de la carrera te deja en la entrada de la isla",
	(function()
		local ok = act("TowerExit", t).ok
		return ok and t.attrs.TowerNow == 0 and t.hrp.Position.X == E.X and t.hrp.Position.Z == E.Z
	end)()
)
place(t, { X = PO.X - 3, Y = 3, Z = PO.Z + 2 })
check("junto al portal de vuelta se vuelve a la Plaza", Tower.Travel(t, "out") == true)
check("llegas a la Plaza", t.hrp.Position.X == PZ.X and t.hrp.Position.Z == PZ.Z and t.hrp.Position.Y == PZ.Y)
check("el progreso sigue intacto tras ida y vuelta", t.data.World.Tower.Level == 4)
check("direccion desconocida no hace nada", Tower.Travel(t, "otro") == false and Tower.Travel(t, nil) == false)
check(
	"el portal de vuelta lejos no sirve",
	(function()
		place(t, { X = PO.X + 100, Y = 3, Z = PO.Z })
		return Tower.Travel(t, "out") == false
	end)()
)
local dead = newPlayer("Dani")
place(dead, { X = PI.X, Y = 3, Z = PI.Z })
dead.humanoid.Health = 0
check("un personaje sin vida no viaja", Tower.Travel(dead, "in") == false)

print("== Caida al vacio de la isla ==")
local v = newPlayer("Vera")
place(v, { X = TowerData.Island.X + 20, Y = TowerData.VoidY - 10, Z = TowerData.Island.Z + 20 })
check(
	"en el vacio de la isla (sin carrera) vuelves a la llegada",
	Tower.RescueVoid(v) == true and v.hrp.Position.Y == AR.Y
)
place(v, { X = 0, Y = -50, Z = 0 })
check("en el mapa principal no actua", Tower.RescueVoid(v) == false and v.hrp.Position.Y == -50)
place(v, { X = TowerData.Island.X, Y = 10, Z = TowerData.Island.Z })
check("en la isla sobre el suelo no actua", Tower.RescueVoid(v) == false)
local w = newPlayer("Wanda")
place(w, { X = E.X, Y = 3, Z = E.Z })
act("TowerGo", w, 1)
place(w, { X = TowerData.Island.X, Y = TowerData.VoidY - 10, Z = TowerData.Island.Z })
check("en carrera no actua (la red y el checkpoint se ocupan)", Tower.RescueVoid(w) == false)

print(("\n%d comprobaciones correctas, %d fallos"):format(passes, failures))
if failures > 0 then
	error("tower_server_test fallo")
end
