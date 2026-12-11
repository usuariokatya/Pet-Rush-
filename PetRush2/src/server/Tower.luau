-- Tower.luau (servidor)
-- La Torre de 15 niveles. El servidor decide TODO lo que importa; el cliente solo dibuja y muestra botones.
--
--   * Subir: solo desde la entrada (a menos de MaxEntryDistance) y solo a un nivel desbloqueado
--     (el siguiente al ultimo completado, o uno ya completado). Acciones por Engage (Guard + datos listos).
--   * Cada 0.25 s se lee la posicion REAL del personaje (TowerRules.Step): teletransporte (velocidad horizontal
--     imposible) o caida = vuelve al ultimo punto de control; el checkpoint cuenta solo EN ORDEN; la meta solo
--     cuenta con el checkpoint hecho y pasado el tiempo minimo del nivel.
--   * Al completar: se guarda progreso y mejor tiempo (World.Tower) y se entrega la ventaja del nivel.
--     Las permanentes salen del nivel maximo (Stats); las temporales (boost, iman, velocidad) se pueden repetir
--     con espera y tope diario (TowerData.TempCooldown / TempPerDay).
--   * Nada se compra con Robux. Nada hace dano: los peligros del cliente solo empujan.
-- Atributos del jugador (solo para mostrar): TowerLevel (completados), TowerNow (nivel en curso, 0 = ninguno),
-- TowerCP (0/1), TowerStart (hora compartida del inicio).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local TowerData = require(Shared:WaitForChild("TowerData"))
local TowerRules = require(Shared:WaitForChild("TowerRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local PlayerData = require(script.Parent.PlayerData)
local Boosts = require(script.Parent.Boosts)
local Characters = require(script.Parent.Characters)
local Engagement = require(script.Parent.Engagement)

local Tower = {}

local runs: { [Player]: any } = {}
local lastWarn: { [Player]: number } = {}

local ENTRANCE_SPAWN = Vector3.new(TowerData.Entrance.X, 4, TowerData.Entrance.Z)
local ARRIVAL = TowerData.Arrival
local PLAZA = TowerData.PlazaReturn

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

local function teleport(player: Player, pos)
	local hrp = rootOf(player)
	local character = player.Character
	if hrp and character then
		hrp.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(CFrame.new(pos.X, pos.Y, pos.Z))
	end
	local run = runs[player]
	if run then
		run.LastPos = nil
		run.LastT = nil
	end
end

local function setAttributes(player: Player, run)
	player:SetAttribute("TowerNow", if run then run.Level else 0)
	player:SetAttribute("TowerCP", if run then run.CP else 0)
	player:SetAttribute("TowerStart", if run then run.StartedAt else 0)
end

local function endRun(player: Player, toEntrance: boolean)
	runs[player] = nil
	setAttributes(player, nil)
	if toEntrance then
		teleport(player, ENTRANCE_SPAWN)
	end
end

local function beginRun(player: Player, level: number)
	local run = TowerRules.NewRun(level, now())
	runs[player] = run
	setAttributes(player, run)
	teleport(player, TowerData.Layout(level).Spawns[0])
	return run
end

local function returnToCheckpoint(player: Player, run)
	teleport(player, TowerRules.SpawnFor(run))
end

-- Premios ----------------------------------------------------------------------------------------------------------------

local function minutesText(seconds: number): string
	local m = math.ceil(seconds / 60)
	return if m <= 1 then "1 min" else (m .. " min")
end

local function applyTemporary(player: Player, perk)
	if perk.Type == "Boost" then
		Boosts.Give(player, perk.Mult, perk.Seconds)
	elseif perk.Type == "Speed" then
		Boosts.GivePerk(player, "Speed", perk.Amount, perk.Seconds)
		Characters.Refresh(player)
		task.delay(perk.Seconds + 0.5, function()
			Characters.Refresh(player)
		end)
	elseif perk.Type == "Magnet" then
		Boosts.GivePerk(player, "Magnet", perk.Studs, perk.Seconds)
	end
end

local function complete(player: Player, data, run, at: number)
	local level = run.Level
	local info = TowerData.Info[level]
	local elapsed = at - run.StartedAt
	local result = TowerRules.Complete(data.World.Tower, level, elapsed, os.time(), Rewards.DayNumber(os.time()))
	if not result then
		return false
	end
	player:SetAttribute("TowerLevel", data.World.Tower.Level)
	if result.Perk then
		applyTemporary(player, result.Perk)
	end
	if result.First and not TowerData.IsTemporary(info.Perk) then
		Characters.Refresh(player) -- velocidad permanente; el hueco de mascota y las monedas salen de Stats
	end

	local text = string.format("Nivel %d completado: %s (%.1f s).", level, info.Name, result.Seconds)
	if result.First then
		text ..= " Ventaja: " .. TowerData.PerkText(info.Perk) .. "."
	elseif result.Perk then
		text ..= " Ventaja: " .. TowerData.PerkText(result.Perk) .. "."
	elseif TowerData.IsTemporary(info.Perk) then
		local wait = TowerRules.TempWait(data.World.Tower, level, os.time())
		if wait > 0 then
			text ..= " La ventaja vuelve en " .. minutesText(wait) .. "."
		else
			text ..= " Hoy ya has usado todas las ventajas de repetir niveles."
		end
	end
	notify(player, text, "good")
	PlayerData.MarkDirty(player)
	return true
end

-- Acciones del panel (por Engage) --------------------------------------------------------------------------------

local function nearEntrance(player: Player): boolean
	local hrp = rootOf(player)
	if not hrp then
		return false
	end
	local dx, dz = hrp.Position.X - TowerData.Entrance.X, hrp.Position.Z - TowerData.Entrance.Z
	return math.sqrt(dx * dx + dz * dz) <= TowerData.MaxEntryDistance and hrp.Position.Y < 20
end

local function go(player: Player, data, level)
	if not TowerRules.ValidLevel(level) then
		return { ok = false, message = "Nivel no valido." }
	end
	if not TowerRules.Unlocked(data.World.Tower, level) then
		return { ok = false, message = "Completa antes el nivel " .. (data.World.Tower.Level + 1) .. "." }
	end
	if not runs[player] and not nearEntrance(player) then
		return { ok = false, message = "Cruza el portal junto a la Estacion Torre y acercate a la entrada de la Torre." }
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return { ok = false, message = "Ahora no se puede." }
	end
	beginRun(player, level)
	return { ok = true, message = "Nivel " .. level .. ": " .. TowerData.Info[level].Name }
end

local function handler(action: string)
	return function(player: Player, data, arg)
		if action == "TowerGo" then
			return go(player, data, arg)
		end
		local run = runs[player]
		if not run then
			return { ok = false, message = "No estas en la Torre." }
		end
		if action == "TowerCP" then
			returnToCheckpoint(player, run)
			return { ok = true, message = "Vuelves al ultimo punto de control." }
		elseif action == "TowerRestart" then
			beginRun(player, run.Level)
			return { ok = true, message = "Empiezas el nivel de nuevo." }
		elseif action == "TowerExit" then
			endRun(player, true)
			return { ok = true, message = "Has salido de la Torre." }
		end
		return { ok = false, message = "Accion no valida." }
	end
end

-- Portales (mapa principal <-> isla de la Torre) ---------------------------------------------------------------------

local function distanceXZ(player: Player, x: number, z: number): number
	local hrp = rootOf(player)
	if not hrp then
		return math.huge
	end
	local p = hrp.Position
	return math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2)
end

local function onIsland(player: Player): boolean
	local isl = TowerData.Island
	return distanceXZ(player, isl.X, isl.Z) < 400
end

-- direction "in": del portal junto a la estacion a la isla; "out": de la isla a la Plaza. Solo cerca del portal.
function Tower.Travel(player: Player, direction: string): boolean
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not rootOf(player) or not hum or hum.Health <= 0 then
		return false
	end
	if runs[player] then
		notify(player, "Estas en un nivel de la Torre. Pulsa Salir para volver a la entrada.", "warn")
		return false
	end
	if direction == "in" then
		local p = TowerData.PortalIn
		if distanceXZ(player, p.X, p.Z) > TowerData.PortalDistance then
			return false
		end
		teleport(player, Vector3.new(ARRIVAL.X, ARRIVAL.Y, ARRIVAL.Z))
		notify(player, "Bienvenido a la Isla de la Torre. Para volver usa el portal naranja.", "good")
		return true
	elseif direction == "out" then
		local p = TowerData.PortalOut
		if distanceXZ(player, p.X, p.Z) > TowerData.PortalDistance then
			return false
		end
		teleport(player, Vector3.new(PLAZA.X, PLAZA.Y, PLAZA.Z))
		notify(player, "Has vuelto a la Plaza.", "good")
		return true
	end
	return false
end

local function attachPortal(map: Instance, folderName: string, direction: string, action: string, object: string)
	local folder = map:FindFirstChild("Torre")
	local portal = folder and folder:FindFirstChild(folderName)
	local pad = portal and portal:FindFirstChild("Pad")
	if not pad then
		warn("[PetRush] Torre: falta el portal " .. folderName)
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.ClickablePrompt = true
	prompt.Parent = pad
	prompt.Triggered:Connect(function(player)
		Tower.Travel(player, direction)
	end)
end

-- Seguridad: si alguien cae de la isla (no deberia: hay muro) sin estar en una carrera, vuelve a la llegada.
function Tower.RescueVoid(player: Player): boolean
	if runs[player] or not onIsland(player) then
		return false
	end
	local hrp = rootOf(player)
	if hrp and hrp.Position.Y < TowerData.VoidY then
		teleport(player, Vector3.new(ARRIVAL.X, ARRIVAL.Y, ARRIVAL.Z))
		return true
	end
	return false
end

-- Bucle por jugador --------------------------------------------------------------------------------------------------

local function warnLimited(player: Player, text: string)
	local t = os.clock()
	if t - (lastWarn[player] or -10) >= 6 then
		lastWarn[player] = t
		notify(player, text, "warn")
	end
end

local function step(player: Player, run, at: number)
	local hrp = rootOf(player)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local data = PlayerData.Get(player)
	if not hrp or not hum or hum.Health <= 0 or not data or not PlayerData.IsReady(player) then
		return
	end
	local p = hrp.Position
	local events = TowerRules.Step(run, { X = p.X, Y = p.Y, Z = p.Z }, at)
	for _, event in ipairs(events) do
		if event == "teleport" then
			warnLimited(player, "Parece que te saltaste el camino. Vuelves al ultimo punto de control.")
			returnToCheckpoint(player, run)
		elseif event == "fell" then
			warnLimited(player, "Uy, te caiste. Vuelves al ultimo punto de control.")
			returnToCheckpoint(player, run)
		elseif event == "checkpoint" then
			player:SetAttribute("TowerCP", run.CP)
			notify(player, "Punto de control. Si te caes, vuelves aqui.", "good")
		elseif event == "goal_needs_checkpoint" then
			warnLimited(player, "Pasa primero por el punto de control del medio del nivel.")
		elseif event == "complete" then
			if complete(player, data, run, at) then
				if run.Level < TowerData.Levels then
					beginRun(player, run.Level + 1)
				else
					notify(player, "Llegaste a la Cima de la Estrella. Eres una leyenda.", "good")
					endRun(player, true)
				end
			end
			return
		end
	end
end

function Tower.Start()
	Engagement.RegisterAction("TowerGo", handler("TowerGo"))
	Engagement.RegisterAction("TowerCP", handler("TowerCP"))
	Engagement.RegisterAction("TowerRestart", handler("TowerRestart"))
	Engagement.RegisterAction("TowerExit", handler("TowerExit"))

	PlayerData.OnLoaded(function(player)
		local data = PlayerData.Get(player)
		if data and data.World then
			player:SetAttribute("TowerLevel", data.World.Tower.Level)
		end
	end)

	local function track(player: Player)
		player:SetAttribute("TowerLevel", 0)
		setAttributes(player, nil)
		player.CharacterAdded:Connect(function()
			-- Al reaparecer (reset o muerte) se acaba la carrera: el personaje vuelve al spawn normal.
			if runs[player] then
				runs[player] = nil
			end
			setAttributes(player, nil)
		end)
	end
	Players.PlayerAdded:Connect(track)
	for _, player in ipairs(Players:GetPlayers()) do
		track(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		runs[player] = nil
		lastWarn[player] = nil
	end)

	local map = Workspace:FindFirstChild("PetRushMap")
	if map then
		local ok, err = pcall(function()
			attachPortal(map, "Portal_Ida", "in", "Viajar a la isla", "Portal de la Torre")
			attachPortal(map, "Portal_Vuelta", "out", "Volver a la Plaza", "Portal de vuelta")
		end)
		if not ok then
			warn("[PetRush] Torre: portales: " .. tostring(err))
		end
	end

	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in ipairs(Players:GetPlayers()) do
				pcall(Tower.RescueVoid, player)
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(TowerData.TickSeconds)
			local at = now()
			for player, run in pairs(runs) do
				local ok, err = pcall(step, player, run, at)
				if not ok then
					warn("[PetRush] Torre: " .. tostring(err))
				end
			end
		end
	end)
end

return Tower
