-- train_server_test.luau
-- Prueba de humo de server/Train.luau con una API de Roblox simulada: subir, muestreo, bajar, premio, límites,
-- plazas llenas y pasajeros que se alejan. No sustituye la prueba en Studio (el movimiento real del cliente
-- y la física no se simulan aquí).

local passes, failures = 0, 0
local function check(name, cond, detail)
	if cond then
		passes += 1
	else
		failures += 1
		print("  FALLO: " .. name .. (detail and (" -> " .. tostring(detail)) or ""))
	end
end

-- API simulada ------------------------------------------------------------------------------------------------
local V = {}
V.__index = function(t, k)
	if k == "Magnitude" then
		return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
	end
	return rawget(V, k)
end
V.__add = function(a, b)
	return setmetatable({ X = a.X + b.X, Y = a.Y + b.Y, Z = a.Z + b.Z }, V)
end
V.__sub = function(a, b)
	return setmetatable({ X = a.X - b.X, Y = a.Y - b.Y, Z = a.Z - b.Z }, V)
end
Vector3 = {
	new = function(x, y, z)
		return setmetatable({ X = x, Y = y, Z = z }, V)
	end,
}
Vector3.zero = Vector3.new(0, 0, 0)
Color3 = {
	fromRGB = function(r, g, b)
		return { R = r, G = g, B = b }
	end,
	new = function(r, g, b)
		return { R = r, G = g, B = b }
	end,
}
CFrame = {
	new = function(v)
		return { Position = v }
	end,
}
Enum = setmetatable({}, {
	__index = function()
		return setmetatable({}, {
			__index = function(_, k)
				return k
			end,
		})
	end,
})
warn = function() end
require = function(m)
	return m
end

local threads = {}
task = {
	spawn = function(f)
		local co = coroutine.create(f)
		coroutine.resume(co)
		table.insert(threads, co)
	end,
	wait = function()
		coroutine.yield()
	end,
	delay = function(_, f)
		f() -- sin espera en la prueba
	end,
}
local function tick()
	for _, co in ipairs(threads) do
		if coroutine.status(co) == "suspended" then
			coroutine.resume(co)
		end
	end
end

local now = 0
local function signal()
	local s = { handlers = {} }
	function s:Connect(fn)
		table.insert(self.handlers, fn)
		return { Disconnect = function() end }
	end
	return s
end

local platforms = {}
local function platformFor(id, x, z)
	local part = {
		Position = Vector3.new(x, 1, z),
		IsA = function()
			return true
		end,
	}
	platforms[id] = part
	return part
end

local P -- se rellena tras cargar TrainPath
local modules = {}
local sharedFolder = {
	WaitForChild = function(_, name)
		return modules[name]
	end,
}
local workspaceAttrs = {}
local map
local Workspace = {
	GetServerTimeNow = function()
		return now
	end,
	SetAttribute = function(_, k, v)
		workspaceAttrs[k] = v
	end,
	FindFirstChild = function(_, name)
		if name == "PetRushMap" then
			return map
		end
	end,
}
local players = {}
local Players = {
	PlayerAdded = signal(),
	PlayerRemoving = signal(),
	GetPlayers = function()
		return players
	end,
}
local services = {
	Players = Players,
	ReplicatedStorage = {
		WaitForChild = function()
			return sharedFolder
		end,
	},
	Workspace = Workspace,
}
game = {
	GetService = function(_, name)
		return services[name]
	end,
}
Instance = {
	new = function(className)
		local obj = { ClassName = className, Triggered = signal() }
		return obj
	end,
}

local function load(path)
	script = { Parent = modules }
	return loadmod(path)()
end

-- Módulos reales
modules.Theme = load("shared/Theme.luau")
modules.Config = load("shared/Config.luau")
modules.MapFeatures = load("shared/MapFeatures.luau")
modules.TrainPath = load("shared/TrainPath.luau")
modules.TrainRules = load("shared/TrainRules.luau")
modules.Rewards = { DayNumber = math.floor }
local cfg = modules.MapFeatures.Train
P = modules.TrainPath.Build(cfg)

-- Módulos del servidor simulados
local added = {}
modules.Remotes = {
	Event = function()
		return {
			FireClient = function(_, player, text)
				table.insert(player.messages, text)
			end,
		}
	end,
}
modules.PlayerData = {
	Get = function(player)
		return player.data
	end,
	IsReady = function()
		return true
	end,
	MarkDirty = function() end,
}
modules.Economy = {
	Add = function(player, kind, amount)
		table.insert(added, { player = player.Name, kind = kind, amount = amount })
	end,
}
local actions = {}
modules.Engagement = {
	RegisterAction = function(name, fn)
		actions[name] = fn
	end,
}

-- Mapa con andenes
local function folderWith(children)
	return {
		FindFirstChild = function(_, name)
			return children[name]
		end,
	}
end
local stationFolders = {}
for _, stop in ipairs(P.Stops) do
	local info = modules.TrainPath.StationInfo(P, stop.Id)
	stationFolders["Estacion_" .. stop.Id] =
		folderWith({ Anden = platformFor(stop.Id, info.X + info.NX * 7.8, info.Z + info.NZ * 7.8) })
end
map = folderWith({ Tren = folderWith({ Estaciones = folderWith(stationFolders) }) })

local function newPlayer(name, id)
	local hrp = {
		Position = Vector3.new(0, 0, 0),
		IsA = function()
			return true
		end,
		AssemblyLinearVelocity = Vector3.zero,
	}
	local player = {
		Name = name,
		UserId = id,
		Parent = true,
		messages = {},
		attrs = {},
		data = { World = { Train = { Day = 0, Trips = 0, LastReward = 0 } } },
		CharacterRemoving = signal(),
		hrp = hrp,
	}
	player.Character = {
		FindFirstChild = function(_, n)
			if n == "HumanoidRootPart" then
				return hrp
			end
		end,
		FindFirstChildOfClass = function()
			return { Health = 100 }
		end,
		PivotTo = function(_, cf)
			hrp.Position = cf.Position
			player.pivoted = cf.Position
		end,
	}
	function player:SetAttribute(k, v)
		self.attrs[k] = v
	end
	function player:GetAttribute(k)
		return self.attrs[k]
	end
	table.insert(players, player)
	return player
end

-- Arrancar el módulo (los ProximityPrompt se guardan en su andén para poder dispararlos)
Instance.new = function(className)
	local obj = { ClassName = className, Triggered = signal() }
	return setmetatable(obj, {
		__newindex = function(t, k, v)
			rawset(t, k, v)
			if k == "Parent" and className == "ProximityPrompt" then
				v.prompt = t
			end
		end,
	})
end
script = { Parent = modules }
local Train = loadmod("server/Train.luau")()
Train.Start()
local leave = actions.TrainLeave
check("Start registra la acción TrainLeave", leave ~= nil)
check("Start publica el modo de pasajero", workspaceAttrs.PetRushTrainMode == "Client")

local plaza = P.Stops[3]
local lago = P.Stops[4]
local torre = P.Stops[1]
local function placeAtPlatform(player, id)
	local p = platforms[id].Position
	player.hrp.Position = Vector3.new(p.X, p.Y + 3, p.Z)
end
local function board(player, id)
	-- el prompt es el último Instance creado para esa estación: lo buscamos por la plataforma
	platforms[id].prompt.Triggered.handlers[1](player)
end

-- 1. No se sube lejos del andén ------------------------------------------------------------------------------------
print("== Subir ==")
local ana = newPlayer("Ana", 1)
now = plaza.DwellStart + 2
ana.hrp.Position = Vector3.new(0, 0, 0)
board(ana, "Plaza")
check("lejos del andén no se sube", ana:GetAttribute("TrainSeat") == nil)

placeAtPlatform(ana, "Plaza")
now = plaza.DwellEnd + 5
Players.PlayerRemoving.handlers[1](ana) -- reinicia el límite de pulsaciones
board(ana, "Plaza")
check("con el tren en marcha no se sube", ana:GetAttribute("TrainSeat") == nil)
check("aviso de espera", #ana.messages > 0)

-- esperar a que pase el rate limit del jugador (0.8 s de reloj real: lo saltamos borrando su registro)
Players.PlayerRemoving.handlers[1](ana)
now = plaza.DwellStart + 2 + P.LapSeconds
placeAtPlatform(ana, "Plaza")
board(ana, "Plaza")
check(
	"con el tren parado se sube y recibe asiento 1",
	ana:GetAttribute("TrainSeat") == 1,
	ana:GetAttribute("TrainSeat")
)

-- 2. Viaje de 2 paradas con el pasajero pegado a su asiento -------------------------------------------------------
print("== Viaje ==")
local t0 = now
local function ride(player, seat, untilTime, near)
	while now < untilTime do
		now += 1
		local x, y, z = modules.TrainPath.SeatWorld(P, now, seat)
		if near then
			player.hrp.Position = Vector3.new(x, y, z)
		else
			player.hrp.Position = Vector3.new(x + 80, y, z)
		end
		tick()
	end
end
local torreArrival = torre.DwellStart + 3 + math.ceil((t0 - torre.DwellStart) / P.LapSeconds) * P.LapSeconds
while torreArrival < t0 do
	torreArrival += P.LapSeconds
end
-- Plaza -> Lago -> Torre: dos llegadas
ride(ana, 1, torreArrival, true)
local state = modules.TrainPath.State(P, now)
check("llegó parado a la Torre", not state.Moving and state.Station == "Torre", state.Station)
local rollBefore = #added
local result = leave(ana)
check("bajar parado en la estación funciona", result.ok == true, result.message)
check("al bajar se libera el asiento", ana:GetAttribute("TrainSeat") == nil)
check(
	"recibió 40 monedas y 5 caramelos",
	#added == rollBefore + 2 and added[#added - 1].amount == 40 and added[#added].amount == 5
)
check("el contador diario sube a 1", ana.data.World.Train.Trips == 1)
check("lo coloca en el andén", ana.pivoted ~= nil)

-- 3. Segundo viaje inmediato: sin premio por la espera ---------------------------------------------------------------
print("== Espera y tope ==")
placeAtPlatform(ana, "Torre")
Players.PlayerRemoving.handlers[1](ana) -- reinicia el límite de pulsaciones
board(ana, "Torre")
check("vuelve a subir en la Torre (parada de 10 s)", ana:GetAttribute("TrainSeat") ~= nil)
local seatNow = ana:GetAttribute("TrainSeat")
ride(ana, seatNow, now + 5, true)
local movingNow = modules.TrainPath.State(P, now)
check("tras 5 s sigue la parada o arranca", movingNow ~= nil)
-- avanzar hasta que esté en marcha
while not modules.TrainPath.State(P, now + 3).Moving do
	now += 1
end
now += 6
local rejected = leave(ana)
check("no se puede bajar con el tren en marcha", rejected.ok == false)
check("sigue sentado", ana:GetAttribute("TrainSeat") == seatNow)

-- 4. Pasajero que se aleja: lo bajan sin premio ------------------------------------------------------------------------
print("== Pasajero lejos ==")
local before = #added
ride(ana, seatNow, now + 12, false)
check("tras muchas muestras lejos se le baja", ana:GetAttribute("TrainSeat") == nil)
check("sin premio por irse del asiento", #added == before)

-- 5. Tren lleno -----------------------------------------------------------------------------------------------------------
print("== Plazas ==")
now = plaza.DwellStart + 3 + 20 * P.LapSeconds
local crowd = {}
for i = 1, 13 do
	local p = newPlayer("P" .. i, 100 + i)
	placeAtPlatform(p, "Plaza")
	board(p, "Plaza")
	-- cada jugador tiene su propio límite de pulsaciones, no hay que reiniciar nada
	crowd[i] = p
end
local seated = 0
local ids = {}
for _, p in ipairs(crowd) do
	local s = p:GetAttribute("TrainSeat")
	if s then
		seated += 1
		ids[s] = (ids[s] or 0) + 1
	end
end
check("solo caben 12 pasajeros", seated == 12, seated)
local unique = true
for _, n in pairs(ids) do
	if n > 1 then
		unique = false
	end
end
check("ningún asiento repetido", unique)
check("el decimotercero recibe aviso", #crowd[13].messages > 0)

print(string.format("\n%d comprobaciones correctas, %d fallos", passes, failures))
if failures > 0 then
	error("hay fallos")
end
