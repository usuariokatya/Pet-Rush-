-- Train.luau (servidor)
-- Lógica del Expreso Estrella: subir, bajar, premio por viaje completo y plan B con Seats.
--
-- El tren NO se mueve en el servidor (en modo "Client"): cada cliente lo dibuja con la hora compartida
-- (shared/TrainPath.luau). Aquí solo se decide:
--   * quién puede subir (tren parado en esa estación, distancia, plaza libre),
--   * cuándo puede bajar (solo parado en una estación),
--   * si el viaje cuenta (>= 2 paradas y el pasajero estuvo cerca de su asiento; muestreo cada 1 s),
--   * el premio (espera y tope diario guardados en el perfil: World.Train).
-- Modos de pasajero (MapFeatures.Train.PassengerMode):
--   "Client": atributo TrainSeat en el jugador; client/Train.luau lo mueve cada frame con el CFrame del asiento.
--   "Seat":   plan B. Hay 12 Seats reales que este módulo mueve a SeatMoveHz y el jugador se sienta de verdad.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))
local TrainPath = require(Shared:WaitForChild("TrainPath"))
local TrainRules = require(Shared:WaitForChild("TrainRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local Engagement = require(script.Parent.Engagement)

local Train = {}

local CFG = MapFeatures.Train
local P = TrainPath.Build(CFG)

type Rider = {
	Seat: number,
	Station: string,
	BoardTime: number,
	Samples: number,
	Near: number,
	Far: number,
}

local riders: { [Player]: Rider } = {}
local taken: { [number]: boolean } = {}
local lastTry: { [Player]: number } = {}
local seatParts: { [number]: Seat } = {}
local platforms: { [string]: BasePart } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function notify(player: Player, text: string, kind: string?)
	Remotes.Event("Notify"):FireClient(player, text, kind or "good")
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end

-- Plan B: Seats reales ---------------------------------------------------------------------------------------

local function seatCFrame(seatId: number, t: number): CFrame
	local state = TrainPath.State(P, t)
	local wagon, slot = TrainPath.SeatSlot(CFG, seatId)
	local x, z, dx, dz = TrainPath.UnitPosition(P, state.S, wagon)
	local lx, lz = CFG.SeatLocal[slot][1], CFG.SeatLocal[slot][2]
	local base = CFrame.lookAt(
		Vector3.new(x, CFG.Y + CFG.SeatHeight - 1.5, z),
		Vector3.new(x + dx, CFG.Y + CFG.SeatHeight - 1.5, z + dz)
	)
	return base * CFrame.new(lx, 0, lz)
end

local function buildSeats()
	local world = Workspace:FindFirstChild("PetRushWorld")
	if not world then
		world = Instance.new("Folder")
		world.Name = "PetRushWorld"
		world.Parent = Workspace
	end
	local folder = Instance.new("Folder")
	folder.Name = "TrainSeats"
	folder.Parent = world
	for seatId = 1, TrainPath.SeatCount(CFG) do
		local seat = Instance.new("Seat")
		seat.Name = "Asiento" .. seatId
		seat.Size = Vector3.new(2, 0.4, 2)
		seat.Transparency = 1
		seat.Anchored = true
		seat.CanCollide = false
		seat.CanQuery = false
		seat.CanTouch = false
		seat.CFrame = seatCFrame(seatId, now())
		seat.Parent = folder
		seatParts[seatId] = seat
	end
	task.spawn(function()
		while true do
			task.wait(1 / CFG.SeatMoveHz)
			local t = now()
			for seatId, seat in pairs(seatParts) do
				seat.CFrame = seatCFrame(seatId, t)
			end
		end
	end)
end

-- Subir / bajar -----------------------------------------------------------------------------------------------

local function release(player: Player)
	local rider = riders[player]
	if not rider then
		return
	end
	taken[rider.Seat] = nil
	riders[player] = nil
	player:SetAttribute("TrainSeat", nil)
	if CFG.PassengerMode == "Seat" then
		local seat = seatParts[rider.Seat]
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if seat and humanoid and seat.Occupant == humanoid then
			humanoid.Sit = false
		end
	end
end

local function board(player: Player, stationId: string)
	local data = PlayerData.Get(player)
	if not data or not PlayerData.IsReady(player) or not data.World then
		return
	end
	local t = os.clock()
	if t - (lastTry[player] or 0) < 0.8 then
		return
	end
	lastTry[player] = t
	if riders[player] then
		notify(player, "Ya vas en el tren.", "warn")
		return
	end
	local platform = platforms[stationId]
	local hrp = rootOf(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not platform or not hrp or not humanoid or humanoid.Health <= 0 then
		return
	end
	if (hrp.Position - platform.Position).Magnitude > CFG.BoardDistance then
		return
	end
	local ts = now()
	local ok, why, wait = TrainRules.CanBoard(P, stationId, ts)
	if not ok then
		if why == "closing" then
			notify(player, "El tren esta a punto de salir. Espera al siguiente.", "warn")
		else
			notify(player, string.format("El tren llega en %d segundos.", math.ceil(wait)), "warn")
		end
		return
	end
	local seatId = TrainRules.FreeSeat(CFG, taken)
	if not seatId then
		notify(player, "El tren va lleno. Espera al siguiente.", "warn")
		return
	end
	taken[seatId] = true
	riders[player] = { Seat = seatId, Station = stationId, BoardTime = ts, Samples = 0, Near = 0, Far = 0 }
	player:SetAttribute("TrainSeat", seatId) -- en modo "Client" mueve al pasajero; en "Seat" solo muestra el boton
	if CFG.PassengerMode == "Seat" then
		local seat = seatParts[seatId]
		if seat then
			seat.CFrame = seatCFrame(seatId, ts)
			seat:Sit(humanoid)
		end
	end
	notify(player, "Subes al " .. CFG.Name .. ". Baja en una estacion con el boton.", "good")
end

-- Baja al pasajero. `auto` = se baja solo (tiempo máximo). Devuelve (ok, mensaje).
local function leave(player: Player, auto: boolean?): (boolean, string)
	local rider = riders[player]
	if not rider then
		return false, "No vas en el tren."
	end
	local ts = now()
	local can, stationId = TrainRules.CanLeave(P, ts)
	if not can then
		return false, "Solo puedes bajar con el tren parado en una estacion."
	end

	local complete, why, stops = TrainRules.TripResult(P, {
		BoardTime = rider.BoardTime,
		LeaveTime = ts,
		Samples = rider.Samples,
		Near = rider.Near,
	})
	local data = PlayerData.Get(player)
	local message = "Has bajado del tren."
	if data and data.World and PlayerData.IsReady(player) then
		if complete then
			local day = Rewards.DayNumber(os.time())
			local ok, reason, wait = TrainRules.CanReward(CFG, data.World.Train, day, os.time())
			if ok then
				Economy.Add(player, "Coins", CFG.Reward.Coins)
				Economy.Add(player, "Candies", CFG.Reward.Candies)
				TrainRules.Register(data.World.Train, day, os.time())
				PlayerData.MarkDirty(player)
				message = string.format(
					"Viaje completo (%d paradas): +%d monedas y +%d caramelos.",
					stops,
					CFG.Reward.Coins,
					CFG.Reward.Candies
				)
			elseif reason == "cooldown" then
				message = string.format("Buen viaje. El proximo premio estara listo en %d segundos.", wait)
			else
				message = string.format("Buen viaje. Hoy ya cobraste los %d premios del tren.", CFG.MaxTripsPerDay)
			end
		elseif why == "short" then
			message = string.format("Viaje corto. Recorre al menos %d paradas para ganar premio.", CFG.MinStops)
		end
	end

	-- Primero liberar (el cliente deja de moverlo) y luego colocarlo en el andén.
	release(player)
	local platform = stationId and platforms[stationId]
	if platform then
		-- Un instante despues, para que el cliente ya haya dejado de moverlo cuando llegue el cambio de sitio.
		task.delay(0.3, function()
			local hrp = rootOf(player)
			if hrp and not riders[player] then
				hrp.AssemblyLinearVelocity = Vector3.zero
				player.Character:PivotTo(CFrame.new(platform.Position + Vector3.new(0, 4.2, 0)))
			end
		end)
	end
	if auto then
		message = "Fin del viaje. " .. message
	end
	notify(player, message, "good")
	return true, message
end

-- Muestreo de cada segundo: ¿está el pasajero cerca de su asiento?
local function sampleRiders()
	local ts = now()
	for player, rider in pairs(riders) do
		local hrp = rootOf(player)
		if not hrp or not player.Parent then
			release(player)
		else
			local sx, sy, sz = TrainPath.SeatWorld(P, ts, rider.Seat)
			local distance = (hrp.Position - Vector3.new(sx, sy, sz)).Magnitude
			if ts - rider.BoardTime > 1.5 then -- los primeros instantes dan tiempo al cliente a colocarse
				rider.Samples += 1
				if distance <= CFG.NearDistance then
					rider.Near += 1
					rider.Far = 0
				else
					rider.Far += 1
				end
			end
			if rider.Far >= 8 then
				release(player)
				notify(player, "Te bajaste del tren.", "warn")
			elseif ts - rider.BoardTime > CFG.MaxRideSeconds then
				leave(player, true) -- se baja en la siguiente parada
			end
		end
	end
end

local function connectStation(stationId: string, platform: BasePart)
	platforms[stationId] = platform
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Subir al tren"
	prompt.ObjectText = CFG.Name
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = platform
	prompt.Triggered:Connect(function(player)
		board(player, stationId)
	end)
end

function Train.Start()
	Workspace:SetAttribute("PetRushTrainMode", CFG.PassengerMode)

	local map = Workspace:FindFirstChild("PetRushMap")
	local folder = map and map:FindFirstChild("Tren")
	local stations = folder and folder:FindFirstChild("Estaciones")
	if not stations then
		warn("[PetRush] Tren: no se encontro la carpeta Tren/Estaciones del mapa; el tren no tendra paradas")
		return
	end
	for _, station in ipairs(CFG.Stations) do
		local model = stations:FindFirstChild("Estacion_" .. station.Id)
		local platform = model and model:FindFirstChild("Anden")
		if platform and platform:IsA("BasePart") then
			connectStation(station.Id, platform)
		else
			warn("[PetRush] Tren: falta el anden de " .. station.Id)
		end
	end

	if CFG.PassengerMode == "Seat" then
		buildSeats()
		-- Si el pasajero se levanta del Seat por su cuenta, se le baja (con premio solo si el tren esta parado).
		for seatId, seat in pairs(seatParts) do
			seat:GetPropertyChangedSignal("Occupant"):Connect(function()
				if seat.Occupant == nil then
					for player, rider in pairs(riders) do
						if rider.Seat == seatId then
							local ok = leave(player)
							if not ok then
								release(player)
							end
						end
					end
				end
			end)
		end
	end

	Engagement.RegisterAction("TrainLeave", function(player)
		local ok, message = leave(player)
		return { ok = ok, message = message }
	end)

	Players.PlayerRemoving:Connect(function(player)
		release(player)
		lastTry[player] = nil
	end)
	local function watch(player: Player)
		player.CharacterRemoving:Connect(function()
			release(player)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in ipairs(Players:GetPlayers()) do
		watch(player)
	end

	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(sampleRiders)
			if not ok then
				warn("[PetRush] Tren: " .. tostring(err))
			end
		end
	end)
end

return Train
