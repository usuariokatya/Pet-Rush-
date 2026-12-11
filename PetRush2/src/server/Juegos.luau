-- Juegos.luau (servidor)
-- Los 13 interactivos nuevos: calendario de adviento, trampolines (solo cliente), arbol de adornos, arco de luces,
-- farolas magicas, pesca, patinaje, dianas, tobogan, muneco decorable, angeles de nieve, calcetines y maquina de
-- juguetes. Las piezas fijas las construye MapBuilder/Juegos; aqui se anaden los avisos de proximidad y se decide TODO:
--   * cercania real del jugador a la pieza (distancia a su personaje),
--   * esperas por jugador (World.Interact) y topes diarios (World.Fun, shared/Fun.luau),
--   * el premio lo calcula el servidor; el cliente solo ve el aviso y anima.
-- Todos los premios son gratis y no dependen de ninguna compra. La logica de las reglas esta en shared/Fun.luau.
--
-- Los "efectos" visuales (luces, adornos, figuras) van en Juegos.Effects: Start() los rellena con Instancias;
-- las pruebas (tests/fun_server_test.luau) los dejan vacios y comprueban solo la logica.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local FunData = require(Shared:WaitForChild("Fun"))
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local Theme = require(Shared:WaitForChild("Theme"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local Boosts = require(script.Parent.Boosts)
local Interactables = require(script.Parent.Interactables)
local Engagement = require(script.Parent.Engagement)

local Juegos = {}

local rng = Random.new()

-- Reloj y fecha sustituibles en las pruebas.
Juegos.Time = os.time
Juegos.Clock = os.clock
Juegos.Date = function(t: number)
	return os.date("!*t", t)
end
-- Rayo contra las dianas: devuelve "B" (centro), "T" (diana) o nil. Start() lo sustituye por el real.
Juegos.Raycast = function(_origin, _direction, _range)
	return nil
end
-- Efectos visuales: se rellena en Start(). nombre -> function(...)
Juegos.Effects = {}

local function fx(name: string, ...)
	local f = Juegos.Effects[name]
	if f then
		f(...)
	end
end

local function notify(player: Player, text: string, kind: string?)
	Remotes.Event("Notify"):FireClient(player, text, kind or "good")
end

local function minutesText(seconds: number): string
	local minutes = math.ceil(seconds / 60)
	if minutes <= 1 then
		return "menos de un minuto"
	end
	return string.format("%d minutos", minutes)
end

local function day(): number
	return Rewards.DayNumber(Juegos.Time())
end

local function funState(data)
	if not data.World.Fun then
		data.World.Fun = FunData.Default()
	end
	return data.World.Fun
end

-- Resto de espera (segundos) de un interactivo.
local function cooldownLeft(data, id: string): number
	return MapFeatures.CooldownLeft(data.World.Interact[id], Juegos.Time(), FunData.Cooldowns[id])
end

local function startCooldown(data, id: string)
	data.World.Interact[id] = Juegos.Time()
end

-- Entrega un premio respetando el tope diario. Devuelve (monedas, caramelos) concedidos.
-- Si pedias algo y el tope lo deja en 0, avisa y devuelve (0, 0): quien llama NO debe empezar la espera.
local function pay(player: Player, data, coins: number?, candies: number?): (number, number)
	local c, k = FunData.Grant(funState(data), day(), coins, candies)
	if (coins or 0) + (candies or 0) > 0 and c + k == 0 then
		notify(player, "Hoy ya has llegado al tope de premios de los juegos. ¡Mañana hay más!", "warn")
		return 0, 0
	end
	if c > 0 then
		Economy.Add(player, "Coins", c)
	end
	if k > 0 then
		Economy.Add(player, "Candies", k)
	end
	PlayerData.MarkDirty(player)
	return c, k
end

local function rewardText(c: number, k: number): string
	local parts = {}
	if c > 0 then
		table.insert(parts, string.format("+%d monedas", c))
	end
	if k > 0 then
		table.insert(parts, string.format("+%d caramelos", k))
	end
	return table.concat(parts, " y ")
end

-- Premio fijo con espera: lo usan adornos, calcetines, maquina de juguetes, muneco... Devuelve true si se dio.
local function fixedReward(player: Player, data, id: string, message: string): boolean
	local left = cooldownLeft(data, id)
	if left > 0 then
		notify(player, string.format("%s: vuelve en %s.", message, minutesText(left)), "warn")
		return false
	end
	local reward = FunData.Rewards[id]
	local c, k = pay(player, data, reward.Coins, reward.Candies)
	if c + k == 0 then
		return false
	end
	startCooldown(data, id)
	PlayerData.MarkDirty(player)
	notify(player, string.format("%s %s", message, rewardText(c, k)), "good")
	return true
end

-- Posicion del personaje.
local function rootOf(player: Player): BasePart?
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end

-- Distancia (studs) del personaje a un punto {x, y, z} de shared/Fun.luau.
local function distanceTo(player: Player, site): number
	local hrp = rootOf(player)
	if not hrp then
		return math.huge
	end
	local p = hrp.Position
	local dx, dy, dz = p.X - site[1], p.Y - site[2], p.Z - site[3]
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Estado en memoria por jugador (no se guarda: son secuencias de segundos) -----------------------------------------
local lampSeq: { [Player]: any } = {}
local skateSeq: { [Player]: any } = {}
local rounds: { [Player]: any } = {}
local sleds: { [Player]: any } = {}
local snowmanOpen: { [Player]: number } = {}
local snowmanLast: { [Player]: number } = {}
local archLast = -1e9
local ornamentNext = 0
local archPattern = 0

Juegos.Do = {}

-- 2) Calendario de adviento --------------------------------------------------------------------------------------------------
function Juegos.Do.Advent(player: Player, data, door: number)
	local state = funState(data)
	local status = FunData.AdventStatus(state, door, Juegos.Date(Juegos.Time()))
	if status == "invalid" then
		return
	elseif status == "opened" then
		notify(player, string.format("Ya abriste la puerta %d. ¡Qué ganas de ver la siguiente!", door), "warn")
		return
	elseif status == "future" then
		notify(player, string.format("La puerta %d se abre el día %d de diciembre. ¡Paciencia!", door, door), "warn")
		return
	elseif status == "closed" then
		notify(player, "El calendario de adviento ya terminó. ¡Hasta el año que viene!", "warn")
		return
	end
	local coins = FunData.AdventReward(door)
	state.Advent[tostring(door)] = true
	Economy.Add(player, "Coins", coins)
	PlayerData.MarkDirty(player)
	notify(player, string.format("Puerta %d del calendario: +%d monedas.", door, coins), "good")
	fx("AdventDoor", door)
end

-- 3) Arbol de adornos ---------------------------------------------------------------------------------------------------------------
function Juegos.Do.Ornament(player: Player, data)
	if not fixedReward(player, data, "Adornos", "Has colgado un adorno en el arbol:") then
		return
	end
	ornamentNext = ornamentNext % FunData.Ornaments.Slots + 1
	fx("Ornament", ornamentNext, (ornamentNext - 1) % FunData.Ornaments.Colors + 1)
end

-- 4) Farolas magicas -----------------------------------------------------------------------------------------------------------------
function Juegos.Do.Lamp(player: Player, data, index: number)
	local seq, event = FunData.SeqPress(
		lampSeq[player] or FunData.NewSeq(),
		index,
		Juegos.Clock(),
		FunData.Lamps.Count,
		FunData.Lamps.Window
	)
	lampSeq[player] = seq
	if event == "wrong" or event == "expired" then
		notify(player, "Las farolas se encienden en orden: empieza por la número 1 y tienes 60 segundos.", "warn")
		return
	end
	fx("LampLit", index)
	if event == "start" then
		notify(player, "¡Farola 1 encendida! Sigue con la 2, la 3...", "good")
	elseif event == "progress" then
		notify(player, string.format("¡Farola %d encendida!", index), "good")
	elseif event == "done" then
		local left = cooldownLeft(data, "Farolas")
		if left > 0 then
			notify(player, string.format("¡Las 6 farolas! El premio vuelve en %s.", minutesText(left)), "warn")
			return
		end
		startCooldown(data, "Farolas")
		Boosts.Give(player, FunData.Lamps.Boost.Multiplier, FunData.Lamps.Boost.Seconds)
		PlayerData.MarkDirty(player)
		notify(player, "¡Las 6 farolas brillan! Puntos x2 durante 60 segundos.", "good")
	end
end

-- 5) Arco de luces cambiantes ---------------------------------------------------------------------------------------------
function Juegos.Do.Arch(player: Player, _data)
	local t = Juegos.Clock()
	if t - archLast < FunData.Arch.MinGap then
		return
	end
	archLast = t
	archPattern = FunData.NextPattern(archPattern)
	fx("ArchPattern", archPattern)
	notify(player, "¡Las luces del arco han cambiado!", "good")
end

-- 6) Pesca en el hielo -----------------------------------------------------------------------------------------------------------
function Juegos.Do.Fish(player: Player, data)
	local left = cooldownLeft(data, "Pesca")
	if left > 0 then
		notify(player, string.format("El agujero está tranquilo: vuelve en %d segundos.", math.ceil(left)), "warn")
		return
	end
	local state = funState(data)
	FunData.Roll(state, day())
	if state.Fish >= FunData.Limits.Fish then
		notify(player, "Hoy ya has pescado muchísimo. ¡Los peces descansan hasta mañana!", "warn")
		return
	end
	local fish = FunData.FishRoll(rng)
	local c = pay(player, data, fish.Coins, 0)
	if c == 0 then
		return
	end
	FunData.TakeCount(state, day(), "Fish")
	startCooldown(data, "Pesca")
	notify(player, string.format("¡Has pescado %s! +%d monedas.", fish.Name, c), "good")
	fx("FishCaught", fish.Id)
end

-- 7) Pista de patinaje -------------------------------------------------------------------------------------------------------------
function Juegos.Do.Cone(player: Player, data, index: number)
	local seq, event = FunData.SeqPress(
		skateSeq[player] or FunData.NewSeq(),
		index,
		Juegos.Clock(),
		FunData.Skate.Cones,
		FunData.Skate.Window
	)
	skateSeq[player] = seq
	if event == "wrong" or event == "expired" then
		notify(player, "Pasa por los conos en orden: empieza por el número 1 y tienes 40 segundos.", "warn")
		return
	elseif event == "start" then
		notify(player, "¡Cono 1! Ahora el 2, el 3 y el 4.", "good")
	elseif event == "progress" then
		notify(player, string.format("¡Cono %d!", index), "good")
	elseif event == "done" then
		fixedReward(player, data, "Patinaje", "¡Pista de patinaje completada!")
	end
end

-- 8) Bolas de nieve contra dianas ----------------------------------------------------------------------------------------------------------
local function endRound(player: Player, token: number)
	local round = rounds[player]
	if not round or round.Token ~= token then
		return
	end
	rounds[player] = nil
	player:SetAttribute("TargetBalls", nil)
	local data = PlayerData.Get(player)
	if not data or not data.World then
		return
	end
	local coins = FunData.DartsReward(round.Hits)
	startCooldown(data, "Dianas")
	if coins > 0 then
		local c = pay(player, data, coins, 0)
		if c > 0 then
			notify(
				player,
				string.format(
					"¡Fin de la ronda! Aciertos: %d de %d. +%d monedas.",
					round.Score,
					FunData.Darts.Balls,
					c
				),
				"good"
			)
			return
		end
	end
	notify(player, string.format("¡Fin de la ronda! Aciertos: %d de %d.", round.Score, FunData.Darts.Balls), "good")
end

function Juegos.Do.DartsStart(player: Player, data)
	local left = cooldownLeft(data, "Dianas")
	if left > 0 then
		notify(player, string.format("Las dianas se están poniendo a punto: vuelve en %s.", minutesText(left)), "warn")
		return
	end
	if rounds[player] then
		notify(player, "Ya tienes una ronda en marcha. ¡Lanza tus bolas!", "warn")
		return
	end
	local token = (Juegos._token or 0) + 1
	Juegos._token = token
	rounds[player] = {
		Token = token,
		Balls = FunData.Darts.Balls,
		Hits = {},
		Score = 0,
		Last = -1e9,
		Start = Juegos.Clock(),
	}
	player:SetAttribute("TargetBalls", FunData.Darts.Balls)
	notify(
		player,
		string.format("¡Ronda de dianas! Tienes %d bolas de nieve. Apunta y pulsa Lanzar.", FunData.Darts.Balls),
		"good"
	)
	task.delay(FunData.Darts.RoundSeconds, function()
		endRound(player, token)
	end)
end

-- Accion "SnowThrow": el cliente solo manda la direccion; el servidor traza el rayo.
local function snowThrow(player: Player, _data, arg)
	local round = rounds[player]
	if not round then
		return { ok = false, message = "No tienes ninguna ronda de dianas en marcha." }
	end
	local t = Juegos.Clock()
	if t - round.Start > FunData.Darts.RoundSeconds + 2 then
		endRound(player, round.Token)
		return { ok = false, message = "La ronda ya terminó." }
	end
	if distanceTo(player, FunData.Sites.DartsStand) > FunData.Darts.MaxDistance then
		return { ok = false, message = "Acércate al puesto de bolas de nieve." }
	end
	if t - round.Last < FunData.Darts.ThrowGap then
		return { ok = false, message = "Más despacio." }
	end
	local valid, dx, dy, dz = FunData.ParseDirection(arg)
	if not valid then
		return { ok = false, message = "Dirección no válida." }
	end
	local hrp = rootOf(player)
	if not hrp then
		return { ok = false }
	end
	round.Last = t
	round.Balls -= 1
	local p = hrp.Position
	local origin = Vector3.new(p.X + dx * 1.5, p.Y + 1.5 + dy * 1.5, p.Z + dz * 1.5)
	local hit = Juegos.Raycast(origin, Vector3.new(dx, dy, dz), FunData.Darts.MaxRange)
	table.insert(round.Hits, hit or "X")
	if hit then
		round.Score += 1
	end
	player:SetAttribute("TargetBalls", round.Balls)
	local result = { ok = true, hit = hit, left = round.Balls }
	if round.Balls <= 0 then
		endRound(player, round.Token)
	end
	return result
end

-- 9) Tobogan de caramelo -----------------------------------------------------------------------------------------------------------------
function Juegos.Do.SledStart(player: Player, data)
	local entry = sleds[player]
	if entry and Juegos.Clock() - entry.Start < FunData.Sled.MaxSeconds then
		return
	end
	local left = cooldownLeft(data, "Tobogan")
	if left > 0 then
		notify(
			player,
			string.format("¡Puedes deslizarte igualmente! El premio vuelve en %s.", minutesText(left)),
			"warn"
		)
	end
	sleds[player] = { Start = Juegos.Clock() }
	player:SetAttribute("SledStart", Workspace:GetServerTimeNow())
end

local function sledEnd(player: Player, data, _arg)
	local entry = sleds[player]
	if not entry then
		return { ok = false, message = "No estabas en el tobogán." }
	end
	sleds[player] = nil
	player:SetAttribute("SledStart", nil)
	local elapsed = Juegos.Clock() - entry.Start
	if elapsed > FunData.Sled.MaxSeconds then
		return { ok = false, message = "El paseo ha caducado." }
	end
	if elapsed < FunData.Sled.Duration * FunData.Sled.MinFraction then
		return { ok = false, message = "Has bajado demasiado rápido." }
	end
	if distanceTo(player, FunData.Sites.SledBottom) > FunData.Sled.EndTolerance then
		return { ok = false, message = "Tienes que llegar al final del tobogán." }
	end
	local ok = fixedReward(player, data, "Tobogan", "¡Qué paseo tan divertido!")
	return { ok = true, rewarded = ok }
end

-- 10) Muneco de nieve decorable ----------------------------------------------------------------------------------------------------------------
function Juegos.Do.SnowmanOpen(player: Player, _data)
	snowmanOpen[player] = Juegos.Clock()
	player:SetAttribute("SnowmanPanel", Juegos.Clock())
end

local function snowmanSet(player: Player, data, arg)
	local opened = snowmanOpen[player]
	if not opened or Juegos.Clock() - opened > FunData.Snowman.PanelSeconds then
		return { ok = false, message = "Acércate al muñeco de nieve y pulsa Decorar." }
	end
	if distanceTo(player, FunData.Sites.Snowman) > 30 then
		return { ok = false, message = "Te has alejado del muñeco." }
	end
	local valid, hat, scarf, nose = FunData.ParseSnowman(arg)
	if not valid then
		return { ok = false, message = "Elección no válida." }
	end
	local t = Juegos.Clock()
	if t - (snowmanLast[player] or -1e9) < FunData.Snowman.ChangeGap then
		return { ok = false, message = "Espera unos segundos para volver a cambiarlo." }
	end
	snowmanLast[player] = t
	snowmanOpen[player] = nil
	fx("Snowman", hat, scarf, nose)
	local rewarded = fixedReward(player, data, "Muneco", "¡Muñeco decorado!")
	if not rewarded then
		notify(player, "¡El muñeco luce genial!", "good")
	end
	return { ok = true, message = "Muñeco decorado.", rewarded = rewarded }
end

-- 11) Angeles de nieve --------------------------------------------------------------------------------------------------------------------------
function Juegos.Do.Angel(player: Player, data)
	local left = cooldownLeft(data, "Angeles")
	if left > 0 then
		notify(player, string.format("Deja que se asiente la nieve: vuelve en %d segundos.", math.ceil(left)), "warn")
		return
	end
	local state = funState(data)
	FunData.Roll(state, day())
	if state.Angels >= FunData.Limits.Angels then
		notify(player, "Hoy ya has hecho muchos ángeles de nieve. ¡Mañana más!", "warn")
		return
	end
	local c = pay(player, data, FunData.Rewards.Angeles.Coins, 0)
	if c == 0 then
		return
	end
	FunData.TakeCount(state, day(), "Angels")
	startCooldown(data, "Angeles")
	notify(player, string.format("¡Qué ángel de nieve tan bonito! +%d monedas.", c), "good")
	local hrp = rootOf(player)
	if hrp then
		fx("Angel", hrp.Position.X, hrp.Position.Z)
	end
end

-- 12) Calcetines de la chimenea y 13) maquina de juguetes ------------------------------------------------------------------------------------------
function Juegos.Do.Sock(player: Player, data, index: number)
	if index ~= 1 and index ~= 2 and index ~= 3 then
		return
	end
	fixedReward(player, data, "Calcetin" .. index, "Calcetín " .. index .. ":")
end

function Juegos.Do.Toys(player: Player, data)
	local ok = fixedReward(player, data, "Juguetes", "La máquina de Santa fabricó un juguete:")
	if ok then
		fx("Toy", rng:NextInteger(1, 5))
	end
end

-- Construccion de avisos y efectos -------------------------------------------------------------------------------------------------------------------
local function newPrompt(
	base: BasePart,
	action: string,
	object: string,
	hold: number,
	distance: number
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.ClickablePrompt = true
	prompt.Parent = base
	return prompt
end

-- Conecta un aviso: valida cercania y ritmo, y llama al manejador con los datos del jugador.
local function connect(base: BasePart?, action: string, object: string, hold: number, distance: number, handler)
	if not base then
		warn("[PetRush] Juegos: falta una pieza para '" .. object .. "'")
		return
	end
	local prompt = newPrompt(base, action, object, hold, distance)
	prompt.Triggered:Connect(function(player)
		local data = Interactables.Validate(player, base, prompt.MaxActivationDistance)
		if not data then
			return
		end
		local ok, err = pcall(handler, player, data)
		if not ok then
			warn("[PetRush] Juegos: " .. object .. ": " .. tostring(err))
		end
	end)
end

local function find(parent: Instance?, ...: string): Instance?
	local node = parent
	for _, name in ipairs({ ... }) do
		node = node and node:FindFirstChild(name)
	end
	return node
end

local C = Theme.Colors

-- Colores del arco (cada patron da un color a cada bombilla).
local function archColor(pattern: number, i: number): Color3
	if pattern == 1 then
		return Theme.Bulbs[(i - 1) % #Theme.Bulbs + 1]
	elseif pattern == 2 then
		return if i % 2 == 0 then C.Red else C.PineLight
	elseif pattern == 3 then
		return if i % 2 == 0 then C.Blue else C.Snow
	end
	return C.Gold
end

local function setupEffects(map: Instance)
	local juegos = map:FindFirstChild("Juegos")
	if not juegos then
		return
	end
	local E = Juegos.Effects

	local arch = juegos:FindFirstChild("ArcoLuces")
	E.ArchPattern = function(pattern)
		if not arch then
			return
		end
		for i = 1, FunData.Arch.Bulbs do
			local bulb = arch:FindFirstChild("Bombilla_" .. i)
			if bulb and bulb:IsA("BasePart") then
				bulb.Color = archColor(pattern, i)
			end
		end
	end

	local lamps = juegos:FindFirstChild("Farolas")
	local lampToken: { [number]: number } = {}
	E.LampLit = function(index)
		local bulb = find(lamps, "Farola_" .. index, "Bulbo")
		if not (bulb and bulb:IsA("BasePart")) then
			return
		end
		lampToken[index] = (lampToken[index] or 0) + 1
		local token = lampToken[index]
		bulb.Material = Enum.Material.Neon
		bulb.Color = C.Gold
		task.delay(FunData.Lamps.Window, function()
			if lampToken[index] == token then
				bulb.Material = Enum.Material.Glass
				bulb.Color = C.SnowShade
			end
		end)
	end

	local ornamentFolder = find(juegos, "ArbolAdornos", "Adornos")
	local treePos = FunData.Sites.OrnamentTree
	local slots: { [number]: BasePart } = {}
	E.Ornament = function(slot, colorIndex)
		if not ornamentFolder then
			return
		end
		if slots[slot] then
			slots[slot]:Destroy()
		end
		local dx, dy, dz = FunData.OrnamentOffset(slot)
		local ball = Instance.new("Part")
		ball.Name = "Adorno"
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.new(0.9, 0.9, 0.9)
		ball.Color = Theme.Bulbs[colorIndex]
		ball.Material = Enum.Material.Neon
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanQuery = false
		ball.CanTouch = false
		ball.CastShadow = false
		ball.Position = Vector3.new(treePos[1] + dx, treePos[2] + dy, treePos[3] + dz)
		ball.Parent = ornamentFolder
		slots[slot] = ball
	end

	local snow = juegos:FindFirstChild("Muneco")
	E.Snowman = function(hat, scarf, nose)
		if not snow then
			return
		end
		local hats = { C.Red, C.PineLight, C.Gold }
		local scarves = { C.Red, C.Blue, C.PineLight }
		for _, name in ipairs({ "Sombrero", "AlaSombrero" }) do
			local part = snow:FindFirstChild(name)
			if part then
				part.Color = hats[hat]
			end
		end
		local bufanda = snow:FindFirstChild("Bufanda")
		if bufanda then
			bufanda.Color = scarves[scarf]
		end
		local nariz = snow:FindFirstChild("Nariz")
		if nariz then
			if nose == 1 then
				nariz.Size = Vector3.new(0.4, 0.4, 1.4)
				nariz.Color = C.Carrot
			elseif nose == 2 then
				nariz.Size = Vector3.new(0.6, 0.6, 0.4)
				nariz.Color = C.Charcoal
			else
				nariz.Size = Vector3.new(0.7, 0.7, 1)
				nariz.Color = C.Pink
			end
		end
	end

	local figures = find(juegos, "Angeles", "Figuras")
	local alive: { Instance } = {}
	E.Angel = function(x, z)
		if not figures then
			return
		end
		local c = FunData.Sites.AngelPatch
		x = math.clamp(x, c[1] - 6, c[1] + 6)
		z = math.clamp(z, c[3] - 6, c[3] + 6)
		local model = Instance.new("Model")
		model.Name = "Angel"
		local function piece(name: string, size: Vector3, offset: Vector3, shape: Enum.PartType?)
			local p = Instance.new("Part")
			p.Name = name
			if shape then
				p.Shape = shape
			end
			p.Size = size
			p.Position = Vector3.new(x, 0.3, z) + offset
			p.Color = C.SnowShade
			p.Material = Enum.Material.Snow
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Parent = model
		end
		piece("Cuerpo", Vector3.new(1.2, 0.2, 2.4), Vector3.new(0, 0, 0))
		piece("Cabeza", Vector3.new(1, 0.2, 1), Vector3.new(0, 0, -1.7), Enum.PartType.Ball)
		piece("AlaIzq", Vector3.new(2.2, 0.15, 0.7), Vector3.new(-1.5, 0, -0.3))
		piece("AlaDer", Vector3.new(2.2, 0.15, 0.7), Vector3.new(1.5, 0, -0.3))
		model.Parent = figures
		table.insert(alive, model)
		while #alive > FunData.Angels.MaxFigures do
			local oldest = table.remove(alive, 1)
			if oldest then
				oldest:Destroy()
			end
		end
		task.delay(FunData.Angels.Lifetime, function()
			if model.Parent then
				model:Destroy()
			end
		end)
	end

	local toys = find(juegos, "Juguetes", "Juguetes")
	E.Toy = function(colorIndex)
		if not toys then
			return
		end
		local site = FunData.Sites.ToyMachine
		local toy = Instance.new("Part")
		toy.Name = "Juguete"
		toy.Size = Vector3.new(1.2, 1.2, 1.2)
		toy.Color = Theme.Bulbs[colorIndex]
		toy.Material = Enum.Material.Plastic
		toy.Anchored = true
		toy.CanCollide = false
		toy.CanQuery = false
		toy.CanTouch = false
		toy.Position = Vector3.new(site[1], 1.9, site[3] - 4.2)
		toy.Parent = toys
		task.delay(5, function()
			toy:Destroy()
		end)
	end

	-- Rayo contra las dianas: solo "ve" las piezas de las dianas.
	local darts = juegos:FindFirstChild("Dianas")
	if darts then
		local include = {}
		for _, d in ipairs(darts:GetChildren()) do
			if d:IsA("Folder") then
				table.insert(include, d)
			end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = include
		Juegos.Raycast = function(origin, direction, range)
			local result = Workspace:Raycast(origin, direction * range, params)
			if not result then
				return nil
			end
			local name = result.Instance.Name
			if name == "Centro" then
				return "B"
			elseif name == "Diana" or name == "Aro" then
				return "T"
			end
			return nil
		end
	end
end

local function setupPrompts(map: Instance)
	local juegos = map:FindFirstChild("Juegos")
	if not juegos then
		warn("[PetRush] Juegos: no se encontro la carpeta Juegos del mapa; los interactivos nuevos no funcionaran")
		return
	end
	for door = 1, FunData.Advent.Doors do
		connect(
			find(juegos, "Adviento", "Puerta_" .. door) :: BasePart?,
			"Abrir puerta " .. door,
			"Calendario de adviento",
			0.3,
			10,
			function(player, data)
				Juegos.Do.Advent(player, data, door)
			end
		)
	end
	connect(
		find(juegos, "ArbolAdornos", "Cesta") :: BasePart?,
		"Colgar adorno",
		"Arbol de adornos",
		0.4,
		10,
		Juegos.Do.Ornament
	)
	connect(
		find(juegos, "ArcoLuces", "Interruptor") :: BasePart?,
		"Cambiar luces",
		"Arco de luces",
		0.3,
		10,
		Juegos.Do.Arch
	)
	for i = 1, FunData.Lamps.Count do
		connect(
			find(juegos, "Farolas", "Farola_" .. i, "Base") :: BasePart?,
			"Encender farola " .. i,
			"Farola magica",
			0.2,
			9,
			function(player, data)
				Juegos.Do.Lamp(player, data, i)
			end
		)
	end
	connect(find(juegos, "Pesca", "Agujero") :: BasePart?, "Pescar", "Agujero en el hielo", 3, 9, Juegos.Do.Fish)
	for i = 1, FunData.Skate.Cones do
		connect(
			find(juegos, "Patinaje", "Cono_" .. i) :: BasePart?,
			"Pasar por el cono " .. i,
			"Pista de patinaje",
			0.2,
			10,
			function(player, data)
				Juegos.Do.Cone(player, data, i)
			end
		)
	end
	connect(
		find(juegos, "Dianas", "Puesto") :: BasePart?,
		"Jugar a las dianas",
		"Bolas de nieve",
		0.4,
		10,
		Juegos.Do.DartsStart
	)
	connect(
		find(juegos, "Tobogan", "Salida") :: BasePart?,
		"Deslizarse",
		"Tobogan de caramelo",
		0.4,
		10,
		Juegos.Do.SledStart
	)
	connect(find(juegos, "Muneco", "Cuerpo") :: BasePart?, "Decorar", "Muneco de nieve", 0.4, 14, Juegos.Do.SnowmanOpen)
	connect(
		find(juegos, "Angeles", "Parche") :: BasePart?,
		"Hacer un angel de nieve",
		"Nieve fresca",
		FunData.Angels.Hold,
		12,
		Juegos.Do.Angel
	)
	for i = 1, 3 do
		connect(
			find(juegos, "Chimenea", "Calcetin_" .. i) :: BasePart?,
			"Mirar el calcetin",
			"Chimenea",
			0.4,
			10,
			function(player, data)
				Juegos.Do.Sock(player, data, i)
			end
		)
	end
	connect(
		find(juegos, "Juguetes", "Boton") :: BasePart?,
		"Fabricar un juguete",
		"Maquina de Santa",
		0.4,
		10,
		Juegos.Do.Toys
	)
end

-- Acciones del cliente (pasan por Guard y la comprobacion de datos cargados de Engage).
function Juegos.RegisterActions()
	Engagement.RegisterAction("SnowThrow", snowThrow)
	Engagement.RegisterAction("SledEnd", sledEnd)
	Engagement.RegisterAction("SnowmanSet", snowmanSet)
end

function Juegos.Start()
	Juegos.RegisterActions()
	local map = Workspace:FindFirstChild("PetRushMap")
	if map then
		local ok, err = pcall(setupEffects, map)
		if not ok then
			warn("[PetRush] Juegos: efectos: " .. tostring(err))
		end
		local ok2, err2 = pcall(setupPrompts, map)
		if not ok2 then
			warn("[PetRush] Juegos: avisos: " .. tostring(err2))
		end
	else
		warn("[PetRush] Juegos: no existe PetRushMap")
	end
	Players.PlayerRemoving:Connect(function(player)
		lampSeq[player] = nil
		skateSeq[player] = nil
		rounds[player] = nil
		sleds[player] = nil
		snowmanOpen[player] = nil
		snowmanLast[player] = nil
	end)
end

return Juegos
