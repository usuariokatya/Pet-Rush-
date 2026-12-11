-- MapFeatures.luau
-- Configuración de las funciones nuevas del mapa: objetos interactivos, huevos escondidos, parkour y rankings.
-- Todo el texto va SIN símbolos raros (tools/revisar_glifos.py lo vigila). Las recompensas son GRATIS:
-- ninguna ventaja de este archivo se compra con Robux (ver docs/CUMPLIMIENTO.md).

local MapFeatures = {}

-- Suelo del mapa: la cara de arriba está en y = 0 (el suelo mide 1 de grosor y su centro está en y = -0.5).
-- Antes estos objetos estaban a 0.5 y flotaban medio stud; ahora se apoyan en el suelo.
MapFeatures.GroundY = 0

-- Objetos interactivos (ProximityPrompt) ---------------------------------------------------------------
-- Cooldown en SEGUNDOS por jugador (se guarda en su perfil, así que sigue contando aunque salga y vuelva a entrar).
-- Kind: "Chest" (cofre), "Mailbox" (buzón) o "Well" (pozo de deseos).
MapFeatures.Interactables = {
	{
		Id = "CofrePlaza",
		Name = "Cofre de regalos",
		Prompt = "Abrir cofre",
		Kind = "Chest",
		Position = Vector3.new(62, 0, 40),
		Cooldown = 300,
		Reward = { Coins = 120, Candies = 10 },
		Message = "El cofre estaba lleno de regalos",
	},
	{
		Id = "BuzonTaller",
		Name = "Buzón de Santa",
		Prompt = "Mirar el buzón",
		Kind = "Mailbox",
		Position = Vector3.new(-200, 0, 52),
		Cooldown = 420,
		Reward = { Coins = 80, Candies = 30 },
		Message = "Una carta de Santa con caramelos",
	},
	{
		Id = "PozoLago",
		Name = "Pozo de los deseos",
		Prompt = "Pedir un deseo",
		Kind = "Well",
		Position = Vector3.new(200, 0, 52),
		Cooldown = 600,
		-- El pozo da un premio de esta lista (el servidor elige al azar; el cliente no decide nada).
		Rewards = {
			{ Coins = 100, Candies = 5, Weight = 5 },
			{ Coins = 250, Candies = 20, Weight = 3 },
			{ Coins = 600, Candies = 60, Weight = 1 },
		},
		Message = "El deseo se cumplió",
	},
}

-- Huevos escondidos (zonas ocultas) --------------------------------------------------------------------
-- La primera vez dan un premio grande y "Puntos x3" un rato. Después se pueden volver a encontrar
-- cada RepeatCooldown segundos con un premio pequeño (o nunca, si RepeatCooldown es nil).
MapFeatures.EggBoost = { Multiplier = 3 }
MapFeatures.Eggs = {
	{
		Id = "HuevoRinconNorte",
		Name = "Huevo del Rincón Nevado",
		Position = Vector3.new(-285, 0, -148),
		First = { Coins = 200, Candies = 25, BoostSeconds = 60 },
		Repeat = { Coins = 30, Candies = 3, BoostSeconds = 20 },
		RepeatCooldown = 1800,
		Joke = "Estaba escondido tras un montón de nieve. ¡Qué sigiloso!",
	},
	{
		Id = "HuevoEsquinaSur",
		Name = "Huevo de la Esquina Fría",
		Position = Vector3.new(282, 0, 148),
		First = { Coins = 200, Candies = 25, BoostSeconds = 60 },
		Repeat = { Coins = 30, Candies = 3, BoostSeconds = 20 },
		RepeatCooldown = 1800,
		Joke = "Un muñeco de nieve lo estaba vigilando. ¡Se ha quedado de piedra!",
	},
	{
		Id = "HuevoBosque",
		Name = "Huevo del Bosque de Pinos",
		Position = Vector3.new(-140, 0, 150),
		First = { Coins = 250, Candies = 30, BoostSeconds = 60 },
		Repeat = { Coins = 35, Candies = 4, BoostSeconds = 20 },
		RepeatCooldown = 1800,
		Joke = "Los renos lo escondieron aquí. ¡Les ganaste!",
	},
	{
		Id = "HuevoRocas",
		Name = "Huevo de las Rocas Heladas",
		Position = Vector3.new(255, 0, -140),
		First = { Coins = 250, Candies = 30, BoostSeconds = 60 },
		Repeat = { Coins = 35, Candies = 4, BoostSeconds = 20 },
		RepeatCooldown = 1800,
		Joke = "¡Brrr! Estaba helado. Ahora tú tienes los puntos calentitos.",
	},
	{
		Id = "HuevoSecreto",
		Name = "Huevo Secreto de Santa",
		Position = Vector3.new(0, 0, 150),
		First = { Coins = 400, Candies = 50, BoostSeconds = 90 },
		RepeatCooldown = nil, -- solo la primera vez
		Joke = "Santa dice: ¡shhh! Este es nuestro secreto.",
	},
}

-- Parkour (ESPIRAL ANTIGUA, RETIRADA) -----------------------------------------------------------------
-- Sustituida por la Torre de 15 niveles (shared/TowerData.luau, server/Tower.luau). Esta configuracion y
-- ParkourGen se conservan solo porque los tests las usan; server/Parkour.luau ya no se arranca.
-- Una espiral de plataformas que crece mientras los jugadores suben. Pensado para móvil: plataformas grandes,
-- huecos pequeños y subidas suaves (el salto normal de Roblox alcanza unos 7 studs de alto y 8 de largo).
MapFeatures.Parkour = {
	Center = Vector3.new(100, 0.5, -112),
	Radius = 24, -- radio de la espiral
	Size = 10, -- lado de cada plataforma
	CheckpointSize = 14, -- lado de las plataformas de punto de control
	Thickness = 1.2,
	Rise = 1.6, -- cuánto sube cada plataforma
	MinGap = 2.5, -- hueco entre bordes (studs)
	MaxGap = 5.0,
	MaxStages = 400, -- tope por rendimiento: "infinito" en la práctica, pero con un límite sano
	CheckpointEvery = 10,
	Ahead = 30, -- plataformas ya construidas por delante del jugador más alto
	BuildPerTick = 8,
	MaxSkip = 2, -- se acepta subir 1 piso, o 2 si se salta una plataforma; más es trampa
	MaxSpeed = 70, -- studs/s horizontales: por encima es teletransporte
	TickSeconds = 0.25,
	FallMargin = 40, -- si cae más de esto bajo su piso, vuelve al punto de control
	-- Premio al llegar por primera vez (en su mejor marca) a un múltiplo de CheckpointEvery:
	MilestoneCoins = 25, -- por cada 10 pisos (piso 30 = 75 monedas)
	BoostMultiplier = 2,
	BoostSeconds = 60,
}

-- Rankings (OrderedDataStore) ----------------------------------------------------------------------------
MapFeatures.Boards = {
	-- "Parkour" es el ranking de la espiral antigua (retirada): se conserva el nombre pero ya no se muestra.
	Names = {
		Points = "PetRush_Points_v1",
		Time = "PetRush_Time_v1",
		Parkour = "PetRush_Parkour_v1",
		Tower = "PetRush_Tower_v1",
	},
	Order = { "Points", "Time", "Tower" },
	Titles = { Points = "Puntos recogidos", Time = "Tiempo jugado", Parkour = "Parkour", Tower = "Torre" },
	Top = 10,
	WriteInterval = 120, -- segundos mínimos entre escrituras de un mismo jugador (cuida los límites de DataStore)
	RefreshSeconds = 90, -- cada cuánto se lee el top
	QueueSpacing = 1.0, -- segundos entre peticiones a DataStore
	MaxRetries = 3,
}

-- Tren navideño "Expreso Estrella" -----------------------------------------------------------------------
-- Vía cerrada en forma de óvalo centrado en (0,0). La posición del tren sale SOLO de la hora compartida
-- (workspace:GetServerTimeNow()) con shared/TrainPath.luau: el servidor y todos los clientes calculan lo mismo,
-- sin físicas y sin mandar posiciones por la red. Todo premio y toda comprobación son del servidor.
-- U = ángulo (grados) del punto de la vía donde está la parada: x = A cos(U), z = -B sin(U).
MapFeatures.Train = {
	Name = "Expreso Estrella",
	A = 275, -- semieje en X (studs)
	B = 125, -- semieje en Z (studs)
	Y = 0, -- altura de la cara de arriba del suelo (el suelo mide 1 de grosor y su centro está en y = -0.5)
	Speed = 24, -- studs/s de crucero
	Ramp = 3, -- segundos de aceleración y de frenado
	Dwell = 10, -- segundos parado en cada estación
	UnitSpacing = 16, -- distancia entre el centro de cada coche (locomotora + vagones)
	Wagons = 3,
	-- Orden por ángulo creciente: el tren las recorre en este orden.
	Stations = {
		{ Id = "Torre", Name = "Estacion Torre", U = 57 },
		{ Id = "Taller", Name = "Estacion Taller", U = 136.6 },
		{ Id = "Plaza", Name = "Estacion Plaza", U = 270 },
		{ Id = "Lago", Name = "Estacion Lago", U = 316.6 },
	},
	PlatformOffset = 7.8, -- distancia del centro de la vía al centro del andén (hacia fuera)
	-- Asientos (por vagón): posiciones locales { x, z } sobre el coche. 4 por vagón = 12 plazas.
	SeatLocal = { { -1.6, -2.6 }, { 1.6, -2.6 }, { -1.6, 2.6 }, { 1.6, 2.6 } },
	SeatHeight = 3.2, -- altura de la HumanoidRootPart sobre la plataforma del vagón sentado
	-- Subir y bajar
	BoardCutoff = 2, -- no se puede subir si quedan menos segundos de parada
	LeaveGrace = 1.5, -- margen de red al bajar justo al arrancar
	BoardDistance = 22, -- el jugador debe estar a esta distancia del andén para subir
	-- Premio (todo se comprueba en el servidor)
	MinStops = 2, -- paradas que debe haber recorrido para que cuente como viaje completo
	NearDistance = 14, -- el pasajero debe estar a menos de esto de su asiento (muestreo de 1 s)
	MinNearRatio = 0.85, -- fracción de muestras cercanas necesaria
	MaxRideSeconds = 300, -- se baja solo en la siguiente estación
	Reward = { Coins = 40, Candies = 5 },
	RewardCooldown = 120, -- segundos entre dos premios
	MaxTripsPerDay = 8,
	-- "Client": el cliente mueve al pasajero con el CFrame del asiento cada frame (los demás lo ven viajar).
	-- "Seat": plan B. El servidor mueve Seats reales a 20 Hz y el pasajero se sienta de verdad.
	PassengerMode = "Client",
	-- Postura del pasajero en modo "Client": "Sit" (sentado) o "PlatformStand" (si en Studio se ve raro).
	LockPose = "Sit",
	SeatMoveHz = 20, -- solo modo "Seat"
}

-- Cuántos segundos jugados se suman cada vez (bucle de tiempo jugado).
MapFeatures.PlayedTickSeconds = 30

-- Boosts (ventajas temporales GRATIS, nunca se venden)
-- Zonas lejanas ya reservadas (cada una es un volumen alrededor de su centro; nada mas debe construirse dentro).
-- Arena de la batalla de nieve (Y 1200, Z -2400) e isla tycoon (Y 1800, Z 2400). La isla de la Torre
-- (shared/TowerData.luau) esta en otro sitio: lo comprueba tests/map_test.luau.
MapFeatures.Reserved = {
	Arena = { X = 0, Y = 1200, Z = -2400, Radius = 700 },
	Tycoon = { X = 0, Y = 1800, Z = 2400, Radius = 900 },
}

MapFeatures.Boost = { MaxSeconds = 300 } -- la Torre da hasta 5 min (shared/TowerData.luau)

-- Resto de segundos de espera (0 si ya se puede).
function MapFeatures.CooldownLeft(lastTime: number?, now: number, cooldown: number?): number
	if type(lastTime) ~= "number" or lastTime <= 0 or cooldown == nil then
		return 0
	end
	return math.max(0, lastTime + cooldown - now)
end

-- "Puntos recogidos" = monedas + caramelos recogidos (contadores de logros).
function MapFeatures.PointsOf(totals): number
	if type(totals) ~= "table" then
		return 0
	end
	local coin = if type(totals.Coin) == "number" then totals.Coin else 0
	local candy = if type(totals.Candy) == "number" then totals.Candy else 0
	return math.max(0, math.floor(coin + candy))
end

-- Elige un premio según pesos (rng:NextNumber()). Devuelve la tabla elegida.
function MapFeatures.PickWeighted(list, rng)
	local total = 0
	for _, entry in ipairs(list) do
		total += entry.Weight or 1
	end
	local roll = rng:NextNumber() * total
	for _, entry in ipairs(list) do
		roll -= entry.Weight or 1
		if roll <= 0 then
			return entry
		end
	end
	return list[#list]
end

return MapFeatures
