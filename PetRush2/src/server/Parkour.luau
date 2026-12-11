-- Parkour.luau (servidor)
-- RETIRADO: la espiral fue sustituida por la Torre de 15 niveles (server/Tower.luau). Este archivo ya no se
-- arranca (init.server.luau); se conserva solo como referencia.
-- Parkour en espiral que CRECE según suben los jugadores (hasta MapFeatures.Parkour.MaxStages pisos).
-- Cada piso sale de ParkourGen.Stage (determinista y probado fuera de Roblox).
--
-- Anti-trampas (todo en el servidor; el cliente solo muestra números):
--   * El piso lo decide el servidor con un rayo hacia abajo desde el personaje (no hay RemoteEvent).
--   * Solo se sube de 1 en 1 (o 2 si se salta una plataforma): ParkourGen.Accept. Saltarse más = ignorado,
--     y si se repite, el jugador vuelve a su último punto de control.
--   * Velocidad horizontal > MaxSpeed (teletransporte) = vuelve a su último punto de control.
--   * Si cae muy por debajo de su piso, vuelve al último punto de control (cada CheckpointEvery pisos).
--   * Premios SOLO por mejorar la marca personal y en múltiplos de CheckpointEvery. Son gratis.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))
local ParkourGen = require(Shared:WaitForChild("ParkourGen"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local Boosts = require(script.Parent.Boosts)

local Parkour = {}

local CFG = MapFeatures.Parkour
local PLAZA = Vector3.new(0, 4, 68)
local STAND = 3.5 -- altura del HumanoidRootPart sobre el suelo de la plataforma

local stagesFolder: Folder
local built = -1 -- último piso construido
local raycast = RaycastParams.new()
local states: { [Player]: any } = {}

local function notify(player: Player, text: string, kind: string?)
	Remotes.Event("Notify"):FireClient(player, text, kind or "good")
end

local function topPosition(n: number): Vector3
	local s = ParkourGen.Stage(CFG, n)
	return Vector3.new(s.X, s.Y, s.Z)
end

local function teleportTo(player: Player, position: Vector3)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(CFrame.new(position))
		local st = states[player]
		if st then
			st.LastPos = position
			st.LastT = os.clock()
		end
	end
end

local function returnToCheckpoint(player: Player)
	local st = states[player]
	local cp = if st then ParkourGen.CheckpointFor(st.Run, CFG.CheckpointEvery) else 0
	teleportTo(player, topPosition(cp) + Vector3.new(0, STAND, 0))
end

-- Construcción de pisos ---------------------------------------------------------------------------------------

local function leavePrompt(parent: BasePart)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Volver a la plaza"
	prompt.ObjectText = "Parkour"
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	prompt.Triggered:Connect(function(player)
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") and (hrp.Position - parent.Position).Magnitude <= 20 then
			local st = states[player]
			if st then
				st.Run = 0
			end
			player:SetAttribute("ParkourStage", 0)
			teleportTo(player, PLAZA)
		end
	end)
end

local function buildStage(n: number)
	local s = ParkourGen.Stage(CFG, n)
	local part = Instance.new("Part")
	part.Name = "Piso" .. n
	part.Anchored = true
	part.Size = Vector3.new(s.Size, CFG.Thickness, s.Size)
	part.CFrame = CFrame.new(s.X, s.Y - CFG.Thickness / 2, s.Z) * CFrame.Angles(0, s.Yaw, 0)
	part:SetAttribute("Stage", n)
	if n == 0 or s.IsCheckpoint then
		part.Color = Color3.fromRGB(255, 205, 60)
		part.Material = Enum.Material.Neon
	else
		part.Color = Color3.fromHSV((n * 0.037) % 1, 0.55, 1)
		part.Material = Enum.Material.SmoothPlastic
	end
	part.CastShadow = false
	part.Parent = stagesFolder

	if n == 0 or s.IsCheckpoint then
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 20
		gui.Parent = part
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = if n == 0 then "SALIDA" else tostring(n)
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.TextColor3 = Color3.fromRGB(120, 24, 24)
		label.Parent = gui
		leavePrompt(part)
	end
end

local function growTo(target: number)
	target = math.min(target, CFG.MaxStages)
	local count = 0
	while built < target and count < CFG.BuildPerTick do
		built += 1
		local ok, err = pcall(buildStage, built)
		if not ok then
			warn("[PetRush] Parkour: error al construir el piso " .. built .. ": " .. tostring(err))
		end
		count += 1
	end
end

-- Bucle por jugador ------------------------------------------------------------------------------------------

local function inRegion(position: Vector3): boolean
	local dx, dz = position.X - CFG.Center.X, position.Z - CFG.Center.Z
	return math.sqrt(dx * dx + dz * dz) <= CFG.Radius + CFG.Size + 4
end

local function reward(player: Player, data, run: number)
	local previous = data.World.Parkour.Best
	if run <= previous then
		return
	end
	data.World.Parkour.Best = run
	player:SetAttribute("ParkourBest", run)
	local milestones = ParkourGen.NewMilestones(previous, run, CFG.CheckpointEvery)
	for _, m in ipairs(milestones) do
		local coins = CFG.MilestoneCoins * (m / CFG.CheckpointEvery)
		Economy.Add(player, "Coins", coins)
		Boosts.Give(player, CFG.BoostMultiplier, CFG.BoostSeconds)
		notify(
			player,
			string.format(
				"Parkour piso %d: +%d monedas y puntos x%d durante %d s.",
				m,
				coins,
				CFG.BoostMultiplier,
				CFG.BoostSeconds
			),
			"good"
		)
	end
	if run >= CFG.MaxStages then
		notify(player, "Llegaste a lo mas alto del parkour. ¡Eres una leyenda!", "good")
	end
	PlayerData.MarkDirty(player)
end

local function step(player: Player, st, now: number)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not hrp or not hrp:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	local position = hrp.Position
	local data = PlayerData.Get(player)
	if not data or not PlayerData.IsReady(player) or not data.World then
		return
	end

	-- Teletransporte: velocidad horizontal imposible entre dos lecturas.
	if st.LastPos then
		local dist = ParkourGen.Distance({ X = position.X, Z = position.Z }, { X = st.LastPos.X, Z = st.LastPos.Z })
		if st.Run > 0 and ParkourGen.IsTeleport(dist, now - st.LastT, CFG.MaxSpeed) then
			warn(
				string.format(
					"[PetRush] Parkour: movimiento sospechoso de %s (%.0f studs/s), vuelve al punto de control",
					player.Name,
					dist / (now - st.LastT)
				)
			)
			notify(player, "Parece que te saltaste el camino. Vuelves al ultimo punto de control.", "warn")
			returnToCheckpoint(player)
			return
		end
	end
	st.LastPos = position
	st.LastT = now

	if not inRegion(position) then
		if st.Run ~= 0 then
			st.Run = 0
			player:SetAttribute("ParkourStage", 0)
		end
		return
	end

	-- Caída lejos: vuelve al punto de control.
	if st.Run > 0 then
		local floorY = ParkourGen.Stage(CFG, st.Run).Y
		if position.Y < floorY - CFG.FallMargin and position.Y > CFG.Center.Y + 6 then
			returnToCheckpoint(player)
			return
		end
	end

	-- Piso bajo los pies (rayo solo contra el parkour).
	local result = Workspace:Raycast(position, Vector3.new(0, -8, 0), raycast)
	local seen = result and result.Instance:GetAttribute("Stage")
	if type(seen) == "number" then
		local newRun, why = ParkourGen.Accept(st.Run, seen, CFG.MaxSkip, CFG.MaxStages)
		if why == "ok" then
			st.Run = newRun
			st.Strikes = 0
			player:SetAttribute("ParkourStage", newRun)
			reward(player, data, newRun)
		elseif why == "skip" then
			st.Strikes = (st.Strikes or 0) + 1
			if st.Strikes >= 3 then
				st.Strikes = 0
				notify(
					player,
					"Ese piso esta demasiado lejos de tu progreso. Vuelves al ultimo punto de control.",
					"warn"
				)
				returnToCheckpoint(player)
			end
		else
			st.Strikes = 0
		end
		-- Si vuelve al suelo bajo (piso 0), el recorrido se reinicia.
		if seen == 0 and st.Run ~= 0 then
			st.Run = 0
			player:SetAttribute("ParkourStage", 0)
		end
	elseif st.Run > 0 and position.Y <= CFG.Center.Y + 4 then
		-- Está en el suelo del mapa (cayó): nuevo recorrido.
		st.Run = 0
		player:SetAttribute("ParkourStage", 0)
	end
end

function Parkour.Start()
	local world = Workspace:FindFirstChild("PetRushWorld")
	if not world then
		world = Instance.new("Folder")
		world.Name = "PetRushWorld"
		world.Parent = Workspace
	end
	stagesFolder = Instance.new("Folder")
	stagesFolder.Name = "Parkour"
	stagesFolder.Parent = world
	raycast.FilterType = Enum.RaycastFilterType.Include
	raycast.FilterDescendantsInstances = { stagesFolder }

	growTo(0)
	for _ = 1, 8 do
		growTo(CFG.Ahead)
	end

	PlayerData.OnLoaded(function(loaded)
		local data = PlayerData.Get(loaded)
		if data and data.World then
			loaded:SetAttribute("ParkourBest", data.World.Parkour.Best)
		end
	end)

	local function track(player: Player)
		states[player] = { Run = 0, Strikes = 0 }
		player:SetAttribute("ParkourStage", 0)
		player:SetAttribute("ParkourBest", 0)
		player.CharacterAdded:Connect(function()
			local st = states[player]
			if st then
				st.Run = 0
				st.LastPos = nil
				st.Strikes = 0
			end
			player:SetAttribute("ParkourStage", 0)
		end)
	end
	Players.PlayerAdded:Connect(track)
	for _, player in ipairs(Players:GetPlayers()) do
		track(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(CFG.TickSeconds)
			local now = os.clock()
			local highest = 0
			for player, st in pairs(states) do
				local ok, err = pcall(step, player, st, now)
				if not ok then
					warn("[PetRush] Parkour: " .. tostring(err))
				end
				highest = math.max(highest, st.Run)
			end
			growTo(highest + CFG.Ahead)
		end
	end)
end

return Parkour
