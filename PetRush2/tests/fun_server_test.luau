-- fun_server_test.luau
-- Prueba de humo de server/Juegos.luau con una API de Roblox SIMULADA (no sustituye a Studio): adviento por dias,
-- esperas, tope diario sin gastar la espera, pesca/angeles, secuencias, ronda de dianas, tobogan, muneco y limpieza.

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
Color3 = { fromRGB = v3, new = v3 }
Random = {
	new = function()
		return {
			NextNumber = function()
				return 0.5
			end,
			NextInteger = function(_, a)
				return a
			end,
		}
	end,
}

-- Tiempo controlado ----------------------------------------------------------------------------------------------
local wall = 1796126400 + 12 * 3600 -- 1 dic 2026, 12:00 UTC
local clock = 1000
local delayed = {}
task = {
	delay = function(_, fn)
		table.insert(delayed, fn)
	end,
}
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
local Players = { PlayerAdded = signal(), PlayerRemoving = signal() }
local services = {
	Players = Players,
	ReplicatedStorage = {
		WaitForChild = function()
			return sharedFolder
		end,
	},
	Workspace = {
		GetServerTimeNow = function()
			return clock
		end,
		FindFirstChild = function()
			return nil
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

modules.Fun = load("shared/Fun.luau")
modules.MapFeatures = load("shared/MapFeatures.luau")
modules.Theme = load("shared/Theme.luau")
modules.Rewards = load("shared/Rewards.luau")
local F = modules.Fun

local texts = {}
modules.Remotes = {
	Event = function()
		return {
			FireClient = function(_, player, text, kind)
				table.insert(player.messages, text)
				table.insert(texts, { text = text, kind = kind })
			end,
		}
	end,
}
local dirty = 0
modules.PlayerData = {
	Get = function(player)
		return player.data
	end,
	MarkDirty = function()
		dirty += 1
	end,
}
modules.Economy = {
	Add = function(player, key, amount)
		player.data[key] = (player.data[key] or 0) + amount
	end,
}
local boostCalls = {}
modules.Boosts = {
	Give = function(_, mult, seconds)
		table.insert(boostCalls, { mult, seconds })
	end,
}
modules.Interactables = {
	Validate = function(player)
		return player.data
	end,
}
local actions = {}
modules.Engagement = {
	RegisterAction = function(name, fn)
		actions[name] = fn
	end,
}

local Juegos = load("server/Juegos.luau")
Juegos.Time = function()
	return wall
end
Juegos.Clock = function()
	return clock
end
Juegos.Date = function(t)
	return os.date("!*t", t)
end
Juegos.Start()
check("Start registra las 3 acciones", actions.SnowThrow and actions.SledEnd and actions.SnowmanSet)

local function newPlayer(name, x, y, z)
	local hrp = {
		Position = v3(x or 0, y or 0, z or 0),
		IsA = function()
			return true
		end,
	}
	local player = {
		Name = name,
		messages = {},
		attrs = {},
		data = { Coins = 0, Candies = 0, World = { Interact = {}, Fun = F.Default() } },
		SetAttribute = function(self, key, value)
			self.attrs[key] = value
		end,
	}
	player.Character = {
		FindFirstChild = function(_, n)
			if n == "HumanoidRootPart" then
				return hrp
			end
		end,
	}
	player.hrp = hrp
	return player
end
local function last(player)
	return player.messages[#player.messages]
end
local function setDate(y, m, d)
	-- Fecha UTC exacta (os.time interpreta la zona local; se compensa)
	local utc = os.time({ year = y, month = m, day = d, hour = 12 })
	local offset = os.time(os.date("*t", utc)) - os.time(os.date("!*t", utc))
	wall = utc + offset
end

print("== Adviento ==")
local p = newPlayer("Ana")
setDate(2026, 12, 1)
Juegos.Do.Advent(p, p.data, 1)
check("1 dic: abre la puerta 1", p.data.Coins >= 50 and p.data.World.Fun.Advent["1"] == true)
local after1 = p.data.Coins
Juegos.Do.Advent(p, p.data, 1)
check("no se abre dos veces", p.data.Coins == after1)
Juegos.Do.Advent(p, p.data, 2)
check("la puerta 2 aun no", p.data.Coins == after1 and p.data.World.Fun.Advent["2"] == nil)
setDate(2026, 12, 6)
Juegos.Do.Advent(p, p.data, 6)
check("puerta 6 da 120", p.data.Coins == after1 + 120, p.data.Coins)
setDate(2026, 12, 24)
Juegos.Do.Advent(p, p.data, 24)
check("puerta 24 da 300", p.data.World.Fun.Advent["24"] == true)
Juegos.Do.Advent(p, p.data, 25)
Juegos.Do.Advent(p, p.data, 0)
Juegos.Do.Advent(p, p.data, "7")
check(
	"puertas invalidas no hacen nada",
	p.data.World.Fun.Advent["25"] == nil and p.data.World.Fun.Advent["0"] == nil and p.data.World.Fun.Advent["7"] == nil
)
setDate(2027, 1, 7)
local before = p.data.Coins
Juegos.Do.Advent(p, p.data, 3)
check("tras el 6 de enero se cierra", p.data.Coins == before)
setDate(2026, 12, 30)
Juegos.Do.Advent(p, p.data, 3)
check("una puerta atrasada aun se abre en la ventana de recuperacion", p.data.World.Fun.Advent["3"] == true)
-- el adviento no cuenta para el tope diario
local q = newPlayer("Bea")
q.data.World.Fun.Coins = F.Caps.Coins
Juegos.Do.Advent(q, q.data, 1)
check("el adviento no depende del tope diario de juegos", q.data.World.Fun.Advent["1"] == true)

print("== Premios fijos y esperas ==")
setDate(2026, 12, 10)
local a = newPlayer("Cris")
Juegos.Do.Ornament(a, a.data)
check("adorno: +15", a.data.Coins == 15)
Juegos.Do.Ornament(a, a.data)
check("adorno: no repite dentro de la espera", a.data.Coins == 15)
wall += F.Cooldowns.Adornos + 1
Juegos.Do.Ornament(a, a.data)
check("adorno: vuelve tras la espera", a.data.Coins == 30)
Juegos.Do.Sock(a, a.data, 2)
check("calcetin 2: 8 caramelos", a.data.Candies == 8)
Juegos.Do.Sock(a, a.data, 2)
check("calcetin 2 en espera", a.data.Candies == 8)
Juegos.Do.Sock(a, a.data, 4)
Juegos.Do.Sock(a, a.data, 0)
Juegos.Do.Sock(a, a.data, "x")
check("calcetines invalidos ignorados", a.data.Candies == 8 and a.data.Coins == 30)
Juegos.Do.Toys(a, a.data)
check("juguetes: +20 caramelos", a.data.Candies == 28)

print("== Tope diario no gasta la espera ==")
local b = newPlayer("Dani")
b.data.World.Fun.Coins = F.Caps.Coins
b.data.World.Fun.Day = math.floor(wall / 86400)
Juegos.Do.Ornament(b, b.data)
check("con el tope lleno no hay premio", b.data.Coins == 0)
check("y no empieza la espera", b.data.World.Interact.Adornos == nil)
check("avisa del tope", string.find(last(b), "tope") ~= nil, last(b))
wall += 86400
Juegos.Do.Ornament(b, b.data)
check("al dia siguiente se puede de nuevo", b.data.Coins == 15)

print("== Pesca y angeles: topes por dia ==")
local f = newPlayer("Eva")
for i = 1, F.Limits.Fish + 3 do
	f.data.World.Interact.Pesca = nil
	Juegos.Do.Fish(f, f.data)
end
check("pesca: maximo 30 al dia", f.data.World.Fun.Fish == F.Limits.Fish, f.data.World.Fun.Fish)
check("pesca: monedas > 0 y <= 30*80", f.data.Coins > 0 and f.data.Coins <= F.Limits.Fish * 80)
Juegos.Do.Fish(f, f.data)
local fishCoins = f.data.Coins
f.data.World.Interact.Pesca = nil
Juegos.Do.Fish(f, f.data)
check("pesca: el 31 no paga", f.data.Coins == fishCoins)
local g = newPlayer("Fer")
for _ = 1, F.Limits.Angels + 3 do
	g.data.World.Interact.Angeles = nil
	Juegos.Do.Angel(g, g.data)
end
check("angeles: maximo 20 al dia", g.data.World.Fun.Angels == F.Limits.Angels and g.data.Coins == 20 * 10, g.data.Coins)
Juegos.Do.Fish(f, f.data)
check("pesca en espera no rompe", true)

print("== Farolas y conos ==")
local h = newPlayer("Gus")
for i = 1, 6 do
	clock += 2
	Juegos.Do.Lamp(h, h.data, i)
end
check("6 farolas en orden: Puntos x2 60 s", #boostCalls == 1 and boostCalls[1][1] == 2 and boostCalls[1][2] == 60)
for i = 1, 6 do
	clock += 2
	Juegos.Do.Lamp(h, h.data, i)
end
check("segunda vuelta dentro de la espera: sin otro boost", #boostCalls == 1)
local h2 = newPlayer("Hana")
Juegos.Do.Lamp(h2, h2.data, 3)
Juegos.Do.Lamp(h2, h2.data, 1)
Juegos.Do.Lamp(h2, h2.data, 3)
check("farolas desordenadas no dan nada", #boostCalls == 1)
local k = newPlayer("Ivo")
for i = 1, 4 do
	clock += 3
	Juegos.Do.Cone(k, k.data, i)
end
check("4 conos en orden: +60", k.data.Coins == 60)
for i = 1, 4 do
	clock += 3
	Juegos.Do.Cone(k, k.data, i)
end
check("repetir el circuito en espera: sin premio", k.data.Coins == 60)
local k2 = newPlayer("Jon")
Juegos.Do.Cone(k2, k2.data, 1)
clock += 50
Juegos.Do.Cone(k2, k2.data, 2)
Juegos.Do.Cone(k2, k2.data, 3)
Juegos.Do.Cone(k2, k2.data, 4)
check("conos tardando >40 s no pagan", k2.data.Coins == 0)

print("== Dianas ==")
local site = F.Sites.DartsStand
local d = newPlayer("Kai", site[1], site[2], site[3])
local hits = { "B", "T", nil, "B" }
local idx = 0
Juegos.Raycast = function()
	idx += 1
	return hits[((idx - 1) % #hits) + 1]
end
check("sin ronda no se puede lanzar", actions.SnowThrow(d, d.data, v3(0, 0, 1)).ok == false)
Juegos.Do.DartsStart(d, d.data)
check("ronda con 10 bolas", d.attrs.TargetBalls == 10)
Juegos.Do.DartsStart(d, d.data)
check("no se abre otra ronda", d.attrs.TargetBalls == 10)
local r = actions.SnowThrow(d, d.data, v3(0, 0, 1))
check("primer lanzamiento: acierto en el centro", r.ok and r.hit == "B" and r.left == 9)
r = actions.SnowThrow(d, d.data, v3(0, 0, 1))
check("demasiado rapido se rechaza", r.ok == false)
clock += 1
check("direccion basura rechazada", actions.SnowThrow(d, d.data, "hola").ok == false)
check("direccion cero rechazada", actions.SnowThrow(d, d.data, v3(0, 0, 0)).ok == false)
d.hrp.Position = v3(site[1] + 100, site[2], site[3])
check("lejos del puesto se rechaza", actions.SnowThrow(d, d.data, v3(0, 0, 1)).ok == false)
d.hrp.Position = v3(site[1], site[2], site[3])
for _ = 1, 9 do
	clock += 1
	actions.SnowThrow(d, d.data, v3(0, 0, 1))
end
check("tras 10 bolas la ronda termina", d.attrs.TargetBalls == nil)
check(
	"pago: 10 bolas, ciclo B,T,X,B => 5B+... dentro del limite",
	d.data.Coins > 0 and d.data.Coins <= F.Darts.MaxCoins,
	d.data.Coins
)
check("la espera de dianas empieza", d.data.World.Interact.Dianas ~= nil)
local payout = d.data.Coins
Juegos.Do.DartsStart(d, d.data)
check("sin nueva ronda en espera", d.attrs.TargetBalls == nil and d.data.Coins == payout)
-- ronda que caduca
local e = newPlayer("Lia", site[1], site[2], site[3])
Juegos.Do.DartsStart(e, e.data)
local pending = #delayed
delayed[pending]()
check("al caducar la ronda termina sin premio", e.attrs.TargetBalls == nil and e.data.Coins == 0)
check("la espera empieza aunque no acierte", e.data.World.Interact.Dianas ~= nil)
-- un lanzamiento tardio con la ronda ya cerrada
check("lanzar tras cerrar se rechaza", actions.SnowThrow(e, e.data, v3(0, 0, 1)).ok == false)

print("== Tobogan ==")
local bot = F.Sites.SledBottom
local s = newPlayer("Max", bot[1], bot[2], bot[3])
check("terminar sin empezar se rechaza", actions.SledEnd(s, s.data).ok == false)
Juegos.Do.SledStart(s, s.data)
check("se marca el inicio", s.attrs.SledStart ~= nil)
clock += 1
check("demasiado rapido se rechaza", actions.SledEnd(s, s.data).ok == false and s.data.Coins == 0)
check("y se limpia el estado", s.attrs.SledStart == nil)
Juegos.Do.SledStart(s, s.data)
clock += F.Sled.Duration + 0.5
s.hrp.Position = v3(bot[1] + 60, bot[2], bot[3])
check("lejos del final se rechaza", actions.SledEnd(s, s.data).ok == false and s.data.Coins == 0)
Juegos.Do.SledStart(s, s.data)
clock += F.Sled.Duration + 0.5
s.hrp.Position = v3(bot[1], bot[2], bot[3])
local res = actions.SledEnd(s, s.data)
check("bajada completa: premio", res.ok and res.rewarded and s.data.Coins == F.Rewards.Tobogan.Coins, s.data.Coins)
Juegos.Do.SledStart(s, s.data)
clock += F.Sled.Duration + 0.5
res = actions.SledEnd(s, s.data)
check(
	"segunda bajada dentro de la espera: ok pero sin premio",
	res.ok and res.rewarded == false and s.data.Coins == F.Rewards.Tobogan.Coins
)
Juegos.Do.SledStart(s, s.data)
clock += F.Sled.MaxSeconds + 5
check("bajada caducada se rechaza", actions.SledEnd(s, s.data).ok == false)

print("== Muneco ==")
local m = newPlayer("Noa", F.Sites.Snowman[1], F.Sites.Snowman[2], F.Sites.Snowman[3])
local opts = { Hat = 1, Scarf = 2, Nose = 3 }
check("sin abrir el panel se rechaza", actions.SnowmanSet(m, m.data, opts).ok == false)
Juegos.Do.SnowmanOpen(m, m.data)
check("el panel se abre", m.attrs.SnowmanPanel ~= nil)
check("opciones raras rechazadas", actions.SnowmanSet(m, m.data, { Hat = 9, Scarf = 1, Nose = 1 }).ok == false)
res = actions.SnowmanSet(m, m.data, opts)
check("decorar: ok y premio 20", res.ok and res.rewarded and m.data.Coins == 20)
check("hay que volver a abrir el panel", actions.SnowmanSet(m, m.data, opts).ok == false)
Juegos.Do.SnowmanOpen(m, m.data)
res = actions.SnowmanSet(m, m.data, opts)
check("cambio muy seguido se rechaza", res.ok == false)
clock += F.Snowman.ChangeGap + 1
Juegos.Do.SnowmanOpen(m, m.data)
res = actions.SnowmanSet(m, m.data, opts)
check("tras la pausa cambia pero la espera impide premio", res.ok and res.rewarded == false and m.data.Coins == 20)
clock += 200
Juegos.Do.SnowmanOpen(m, m.data)
clock += F.Snowman.PanelSeconds + 5
check("panel caducado se rechaza", actions.SnowmanSet(m, m.data, opts).ok == false)
Juegos.Do.SnowmanOpen(m, m.data)
m.hrp.Position = v3(0, 0, 0)
clock += F.Snowman.ChangeGap + 1
check("lejos del muneco se rechaza", actions.SnowmanSet(m, m.data, opts).ok == false)

print("== Arco y limpieza ==")
local c1 = newPlayer("Pau")
local n = #c1.messages
Juegos.Do.Arch(c1, c1.data)
check("arco cambia", #c1.messages == n + 1)
Juegos.Do.Arch(c1, c1.data)
check("arco no se puede spamear", #c1.messages == n + 1)
Players.PlayerRemoving:Fire(c1)
Players.PlayerRemoving:Fire(d)
check("PlayerRemoving no falla", true)
check(
	"no hay monedas negativas ni decimales en ningun jugador",
	(function()
		for _, pl in ipairs({ p, q, a, b, f, g, h, k, d, s, m }) do
			if pl.data.Coins < 0 or pl.data.Coins % 1 ~= 0 or pl.data.Candies < 0 or pl.data.Candies % 1 ~= 0 then
				return false
			end
		end
		return true
	end)()
)

print(string.format("\n%d comprobaciones correctas, %d fallos", passes, failures))
if failures > 0 then
	error("hay fallos")
end
