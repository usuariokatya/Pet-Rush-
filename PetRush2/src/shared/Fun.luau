-- Fun.luau
-- Los 13 interactivos nuevos del mapa (Plaza, Camino, Lago y Taller): configuración y reglas PURAS
-- (sin Roblox; probadas en tests/fun_test.luau). El servidor (server/Fun.luau) decide y valida todo;
-- el cliente (client/Fun.luau) solo anima y envía peticiones.
--
-- Reglas de diseño:
--   * Todo premio es gratis y lo calcula el servidor (el cliente nunca decide monedas ni caramelos).
--   * Esperas por jugador (se guardan en World.Interact, igual que el cofre) y topes diarios.
--   * Tope diario de monedas de interactivos: Fun.Caps.Coins. El calendario de adviento no cuenta (una vez por puerta).
--   * Los premios con azar (pesca) son gratuitos y no se compran con nada.
--   * Sin sonidos: los efectos son partículas y animaciones (hueco Config.Sounds.* vacío).
-- Todo el texto va SIN símbolos raros (tools/revisar_glifos.py lo vigila).

local Fun = {}

-- Topes diarios (por jugador y día UTC) -------------------------------------------------------------
Fun.Caps = { Coins = 2500, Candies = 300 }
Fun.Limits = { Fish = 30, Angels = 20 } -- pescas y ángeles de nieve por día

-- Identificadores de espera (World.Interact[id] = marca de tiempo de la última vez) ----------------------
Fun.CooldownIds = {
	"Adornos",
	"Farolas",
	"Pesca",
	"Patinaje",
	"Dianas",
	"Tobogan",
	"Muneco",
	"Angeles",
	"Calcetin1",
	"Calcetin2",
	"Calcetin3",
	"Juguetes",
}

Fun.Cooldowns = {
	Adornos = 180,
	Farolas = 900,
	Pesca = 45,
	Patinaje = 600,
	Dianas = 300,
	Tobogan = 120,
	Muneco = 600,
	Angeles = 60,
	Calcetin1 = 1800,
	Calcetin2 = 1800,
	Calcetin3 = 1800,
	Juguetes = 900,
}

-- Premios fijos (el servidor los entrega; el tope diario los recorta si hace falta).
Fun.Rewards = {
	Adornos = { Coins = 15 },
	Patinaje = { Coins = 60 },
	Tobogan = { Coins = 15 },
	Muneco = { Coins = 20 },
	Angeles = { Coins = 10 },
	Calcetin1 = { Coins = 25 },
	Calcetin2 = { Candies = 8 },
	Calcetin3 = { Coins = 60 },
	Juguetes = { Candies = 20 },
}

-- Estado guardado en PlayerData.World.Fun ----------------------------------------------------------------
function Fun.Default()
	return { Day = 0, Coins = 0, Candies = 0, Fish = 0, Angels = 0, Advent = {} }
end

local function clampInt(value: any, lo: number, hi: number): number
	if type(value) ~= "number" or value ~= value then
		return lo
	end
	return math.floor(math.clamp(value, lo, hi))
end

-- Limpia lo que venga del DataStore: solo números dentro de rango y puertas 1..24 con clave de texto.
function Fun.Sanitize(raw: any)
	local state = Fun.Default()
	if type(raw) ~= "table" then
		return state
	end
	state.Day = clampInt(raw.Day, 0, 1e6)
	state.Coins = clampInt(raw.Coins, 0, Fun.Caps.Coins)
	state.Candies = clampInt(raw.Candies, 0, Fun.Caps.Candies)
	state.Fish = clampInt(raw.Fish, 0, Fun.Limits.Fish)
	state.Angels = clampInt(raw.Angels, 0, Fun.Limits.Angels)
	if type(raw.Advent) == "table" then
		for door = 1, 24 do
			if raw.Advent[tostring(door)] == true then
				state.Advent[tostring(door)] = true
			end
		end
	end
	return state
end

-- Si cambió el día, se reinician los contadores diarios.
function Fun.Roll(state, day: number)
	if state.Day ~= day then
		state.Day = day
		state.Coins = 0
		state.Candies = 0
		state.Fish = 0
		state.Angels = 0
	end
end

-- Reserva monedas/caramelos respetando los topes. Devuelve (monedasConcedidas, caramelosConcedidos).
function Fun.Grant(state, day: number, coins: number?, candies: number?): (number, number)
	Fun.Roll(state, day)
	local c = math.max(0, math.floor(coins or 0))
	local k = math.max(0, math.floor(candies or 0))
	c = math.min(c, Fun.Caps.Coins - state.Coins)
	k = math.min(k, Fun.Caps.Candies - state.Candies)
	state.Coins += c
	state.Candies += k
	return c, k
end

-- ¿Queda cupo en un contador diario (Fish o Angels)? Si sí, lo suma.
function Fun.TakeCount(state, day: number, key: string): boolean
	Fun.Roll(state, day)
	local limit = Fun.Limits[key]
	if not limit or state[key] >= limit then
		return false
	end
	state[key] += 1
	return true
end

-- Calendario de adviento ---------------------------------------------------------------------------------
-- Las puertas se abren según la fecha UTC. Solo se abre la puerta N si el día N de diciembre ya llegó.
-- Pasado el 24, las puertas que quedaron sin abrir siguen disponibles hasta CloseAfter (enero).
Fun.Advent = {
	Year = 2026,
	Month = 12,
	Doors = 24,
	CloseYear = 2027,
	CloseMonth = 1,
	CloseDay = 6,
	Rewards = {
		50,
		50,
		50,
		50,
		50,
		120,
		50,
		50,
		50,
		50,
		50,
		120,
		50,
		50,
		50,
		50,
		50,
		120,
		50,
		50,
		50,
		50,
		50,
		300,
	},
}

-- date = { year, month, day } (por ejemplo os.date("!*t", os.time())).
-- Devuelve "open", "future", "opened", "closed" o "invalid".
function Fun.AdventStatus(state, door: any, date: any): string
	if type(door) ~= "number" or door ~= math.floor(door) or door < 1 or door > Fun.Advent.Doors then
		return "invalid"
	end
	if type(date) ~= "table" then
		return "invalid"
	end
	if state.Advent[tostring(door)] == true then
		return "opened"
	end
	local A = Fun.Advent
	local y, m, d = date.year, date.month, date.day
	if y < A.Year or (y == A.Year and m < A.Month) then
		return "future"
	end
	if y == A.Year and m == A.Month then
		if d >= door then
			return "open"
		end
		return "future"
	end
	-- después de diciembre: todo lo que llegó sigue disponible hasta la fecha de cierre
	if y == A.CloseYear and (m < A.CloseMonth or (m == A.CloseMonth and d <= A.CloseDay)) then
		return "open"
	end
	return "closed"
end

function Fun.AdventReward(door: number): number
	return Fun.Advent.Rewards[door] or 0
end

-- Pesca en el hielo --------------------------------------------------------------------------------------
Fun.Fish = {
	{ Id = "Small", Name = "un pez pequeño", Coins = 20, Weight = 60 },
	{ Id = "Medium", Name = "un pez mediano", Coins = 45, Weight = 30 },
	{ Id = "Large", Name = "un pez grande", Coins = 80, Weight = 10 },
}

function Fun.FishRoll(rng)
	local total = 0
	for _, fish in ipairs(Fun.Fish) do
		total += fish.Weight
	end
	local roll = rng:NextNumber() * total
	for _, fish in ipairs(Fun.Fish) do
		roll -= fish.Weight
		if roll <= 0 then
			return fish
		end
	end
	return Fun.Fish[#Fun.Fish]
end

-- Secuencias en orden (farolas mágicas y conos del patinaje) -------------------------------------------------
-- seq = { Next, Start }. Devuelve (nuevaSeq, evento): "start", "progress", "done", "wrong", "expired".
function Fun.NewSeq()
	return { Next = 1, Start = 0 }
end

function Fun.SeqPress(seq, index: number, now: number, total: number, window: number)
	if seq.Next > 1 and now - seq.Start > window then
		-- se acabó el tiempo: solo se puede empezar de nuevo por el 1
		if index == 1 then
			return { Next = 2, Start = now }, "start"
		end
		return Fun.NewSeq(), "expired"
	end
	if index == 1 then
		return { Next = 2, Start = now }, "start"
	end
	if seq.Next > 1 and index == seq.Next then
		if index == total then
			return Fun.NewSeq(), "done"
		end
		return { Next = seq.Next + 1, Start = seq.Start }, "progress"
	end
	return Fun.NewSeq(), "wrong"
end

-- Farolas mágicas (Camino): 6 farolas en orden en 60 s -> Puntos x2 durante 60 s.
Fun.Lamps = { Count = 6, Window = 60, Boost = { Multiplier = 2, Seconds = 60 } }

-- Pista de patinaje (Lago): 4 conos en orden en 40 s.
Fun.Skate = { Cones = 4, Window = 40 }

-- Bolas de nieve contra dianas (Lago) -----------------------------------------------------------------------
Fun.Darts = {
	Balls = 10,
	RoundSeconds = 90, -- la ronda caduca
	ThrowGap = 0.6, -- segundos mínimos entre dos lanzamientos
	MaxRange = 90, -- alcance del rayo (studs)
	MaxDistance = 45, -- el jugador debe estar a menos de esto del puesto
	TargetCoins = 10, -- acierto en la diana
	BullseyeCoins = 15, -- acierto en el centro
	MaxCoins = 150,
}

-- hits: lista de "T" (diana) o "B" (centro). Devuelve las monedas (con tope).
function Fun.DartsReward(hits): number
	local total = 0
	for index, hit in ipairs(hits) do
		if index > Fun.Darts.Balls then
			break
		end
		if hit == "B" then
			total += Fun.Darts.BullseyeCoins
		elseif hit == "T" then
			total += Fun.Darts.TargetCoins
		end
	end
	return math.min(total, Fun.Darts.MaxCoins)
end

-- Dirección enviada por el cliente: tres números finitos, no nula. Devuelve (ok, x, y, z) normalizada.
function Fun.ParseDirection(arg: any): (boolean, number, number, number)
	if type(arg) ~= "table" then
		return false, 0, 0, 0
	end
	local x, y, z = arg.X, arg.Y, arg.Z
	if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return false, 0, 0, 0
	end
	if x ~= x or y ~= y or z ~= z or math.abs(x) > 1e6 or math.abs(y) > 1e6 or math.abs(z) > 1e6 then
		return false, 0, 0, 0
	end
	local length = math.sqrt(x * x + y * y + z * z)
	if length < 1e-3 then
		return false, 0, 0, 0
	end
	return true, x / length, y / length, z / length
end

-- Tobogán de caramelo (Taller) ---------------------------------------------------------------------------------
-- Paseo guiado: el cliente mueve al jugador por la ruta y el servidor comprueba el tiempo y el final.
Fun.Sled = {
	Duration = 5,
	EndTolerance = 16, -- distancia máxima al final al terminar
	MaxSeconds = 40, -- si tarda más, el paseo caduca
	MinFraction = 0.9, -- hay que tardar al menos este % de la duración
}

-- Ruta del trineo: puntos de paso (x, y, z) de arriba a abajo (la pendiente es recta, en 4 tramos).
function Fun.SledWaypoints(top, bottom)
	local list = {}
	for i = 0, 4 do
		local f = i / 4
		table.insert(list, {
			top[1] + (bottom[1] - top[1]) * f,
			top[2] + (bottom[2] - top[2]) * f,
			top[3] + (bottom[3] - top[3]) * f,
		})
	end
	return list
end

-- Posición en el instante t (0..Duration) con arranque y frenada suaves. Devuelve x, y, z.
function Fun.SledAt(waypoints, t: number, duration: number)
	local u = math.clamp(t / duration, 0, 1)
	u = u * u * (3 - 2 * u) -- suavizado
	local count = #waypoints - 1
	local scaled = u * count
	local index = math.min(math.floor(scaled), count - 1)
	local f = scaled - index
	local a, b = waypoints[index + 1], waypoints[index + 2]
	return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f
end

-- Muñeco de nieve decorable (Taller) ---------------------------------------------------------------------------
Fun.Snowman = {
	Hats = { "Rojo", "Verde", "Dorado" },
	Scarves = { "Rojo", "Azul", "Verde" },
	Noses = { "Zanahoria", "Boton", "Piruleta" },
	PanelSeconds = 120, -- tiempo para pulsar "Listo" tras acercarse
	ChangeGap = 20, -- segundos mínimos entre dos cambios del mismo jugador
}

-- Opciones guardadas en el muñeco compartido: tres enteros 1..3. Devuelve (ok, hat, scarf, nose).
function Fun.ParseSnowman(arg: any): (boolean, number, number, number)
	if type(arg) ~= "table" then
		return false, 1, 1, 1
	end
	local function pick(value: any, list): number?
		if type(value) ~= "number" or value ~= math.floor(value) or value < 1 or value > #list then
			return nil
		end
		return value
	end
	local hat = pick(arg.Hat, Fun.Snowman.Hats)
	local scarf = pick(arg.Scarf, Fun.Snowman.Scarves)
	local nose = pick(arg.Nose, Fun.Snowman.Noses)
	if not hat or not scarf or not nose then
		return false, 1, 1, 1
	end
	return true, hat, scarf, nose
end

-- Ángeles de nieve (Taller) y adornos (Plaza) -------------------------------------------------------------------
Fun.Angels = { Hold = 2, Lifetime = 60, MaxFigures = 12 }
Fun.Ornaments = { Slots = 30, Colors = 6 }

-- Posición del adorno k (1..30) alrededor de un pino: 3 capas de 10. Devuelve dx, dy, dz respecto a la base.
function Fun.OrnamentOffset(slot: number)
	local k = (slot - 1) % Fun.Ornaments.Slots
	local layer = math.floor(k / 10) -- 0..2
	local i = k % 10
	local radii = { 6.9, 5.2, 3.5 }
	local heights = { 3.6, 7.0, 10.4 }
	local angle = (i / 10) * math.pi * 2 + layer * 0.31
	return math.cos(angle) * radii[layer + 1], heights[layer + 1], math.sin(angle) * radii[layer + 1]
end

-- Arco de luces cambiantes (Plaza): cada pulsación pasa al siguiente patrón.
Fun.Arch = { Patterns = 4, Bulbs = 13, MinGap = 2 }

function Fun.NextPattern(current: any): number
	local n = if type(current) == "number" then math.floor(current) else 0
	return n % Fun.Arch.Patterns + 1
end

-- Trampolines de nieve (Plaza): solo los calcula el cliente. Datos para los dos lados.
Fun.Trampoline = { Radius = 4.5, Height = 0.7, Boost = 72, Gap = 0.7 }

-- Lugares (todo apoyado en y = 0, la cara de arriba del suelo) ----------------------------------------------------
-- Comprobados contra: anillo de monedas de la Plaza (r 30..60), farolas (r 66 a 22,5 grados + 45 k), camino
-- (z entre -6 y 6), zonas del Lago (monedas r < 34) y del Taller (monedas hasta z 46), tren y torre.
Fun.Sites = {
	Trampolines = { { 47, 0, -47 }, { 40, 0, -54 }, { 54, 0, -40 } },
	Advent = { Position = { -47, 0, -47 }, Cols = 6, Rows = 4 },
	OrnamentTree = { 47, 0, 47 },
	Arch = { 0, 0, -67 },
	-- farolas mágicas, de la Plaza hacia el Lago (junto al camino del este)
	Lamps = { { 90, 0, 15 }, { 102, 0, 15 }, { 114, 0, 15 }, { 126, 0, 15 }, { 138, 0, 15 }, { 150, 0, 15 } },
	-- Lago (centro 200, 0): pesca y patinaje sobre el hielo, dianas en la orilla sur
	Fishing = { 204, 0.4, 16 },
	Cones = { { 185, 0.4, -8 }, { 196, 0.4, -17 }, { 210, 0.4, -14 }, { 217, 0.4, -2 } },
	DartsStand = { 170, 0, 40 },
	DartsTargets = { { 162, 0, 62 }, { 170, 0, 62 }, { 178, 0, 62 } },
	-- Taller (centro -200, 0)
	-- alturas del centro del personaje (HumanoidRootPart): la pendiente va de y 6 (arriba) a 0 (abajo) + 3,2
	SledTop = { -250, 9.2, -2 },
	SledBottom = { -250, 3.2, -50 },
	Snowman = { -228, 0, 50 },
	AngelPatch = { -155, 0, 30 },
	Fireplace = { -156, 0, -46 },
	ToyMachine = { -228, 0, -48 },
}

return Fun
