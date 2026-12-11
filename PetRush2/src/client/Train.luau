-- Train.luau (cliente)
-- El Expreso Estrella. Cada cliente construye y mueve su propio tren con la HORA COMPARTIDA
-- (workspace:GetServerTimeNow()) y shared/TrainPath.luau: todos ven el tren en el mismo sitio sin que el
-- servidor mande posiciones. Sin físicas: solo CFrames anclados.
--
-- Este módulo hace cuatro cosas:
--   1. Dibuja y anima el tren (locomotora + 3 vagones abiertos) con luces, humo y un destello al arrancar.
--   2. Actualiza los carteles de las estaciones ("Próximo tren en N s").
--   3. Pasajero (modo "Client"): cuando el servidor le da un asiento (atributo TrainSeat), mueve su
--      personaje cada frame al CFrame del asiento. Como el personaje es suyo, los demás lo ven viajar.
--   4. Botón "Bajar del tren": pide bajar al servidor, que decide y da el premio.
-- El cliente NO decide premios ni si se puede bajar: eso es del servidor (server/Train.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Theme = require(Shared:WaitForChild("Theme"))
local TrainPath = require(Shared:WaitForChild("TrainPath"))

local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)

local Train = {}

local CFG = MapFeatures.Train
local P = TrainPath.Build(CFG)
local C = Theme.Colors
local player = Players.LocalPlayer

local units: { Model } = {}
local smoke: { ParticleEmitter } = {}
local wasMoving: boolean? = nil
local leaveButton: TextButton? = nil
local seatId: number? = nil
local saved: { [string]: any }? = nil

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- Construcción del tren -----------------------------------------------------------------------------------------

local function add(
	model: Model,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	if shape then
		part.Shape = shape
	end
	part.CFrame = offset
	part.Parent = model
	return part
end

-- Cilindro tumbado a lo largo de Z (la longitud en Z) o del eje X (ruedas).
local function wheel(model: Model, x: number, z: number, color: Color3)
	add(model, "Rueda", Vector3.new(0.5, 2, 2), CFrame.new(x, 1, z), color, Enum.Material.Metal, Enum.PartType.Cylinder)
end

local function light(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end

local function buildLocomotive(): Model
	local m = Instance.new("Model")
	m.Name = "Locomotora"
	add(m, "Base", Vector3.new(5.6, 1, 14), CFrame.new(0, 1.2, 0), C.Charcoal, Enum.Material.Metal)
	m.WorldPivot = CFrame.new() -- el centro del modelo es el origen: PivotTo coloca el centro del coche sobre la vía
	-- caldera: cilindro tumbado a lo largo de Z
	add(
		m,
		"Caldera",
		Vector3.new(8, 4, 4),
		CFrame.new(0, 3.6, -2.4) * CFrame.Angles(0, math.pi / 2, 0),
		C.Red,
		Enum.Material.SmoothPlastic,
		Enum.PartType.Cylinder
	)
	add(
		m,
		"BandaDorada",
		Vector3.new(0.6, 4.2, 4.2),
		CFrame.new(0, 3.6, -3.6) * CFrame.Angles(0, math.pi / 2, 0),
		C.Gold,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	-- cabina
	add(m, "Cabina", Vector3.new(5.4, 4.6, 4.6), CFrame.new(0, 3.9, 4.2), C.RedDark)
	add(m, "TechoCabina", Vector3.new(6, 0.5, 5.4), CFrame.new(0, 6.4, 4.2), C.Gold, Enum.Material.Metal)
	add(m, "Ventana", Vector3.new(5.6, 1.4, 2), CFrame.new(0, 4.6, 4.2), C.WarmLight, Enum.Material.Neon)
	-- chimenea y humo
	add(
		m,
		"Chimenea",
		Vector3.new(2.4, 1.4, 1.4),
		CFrame.new(0, 6.3, -5) * CFrame.Angles(0, 0, math.pi / 2),
		C.Charcoal,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	local puff = add(m, "Humo", Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 7.8, -5), C.Snow)
	puff.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Rate = 6
	emitter.Lifetime = NumberRange.new(2, 3.2)
	emitter.Speed = NumberRange.new(3, 5)
	emitter.SpreadAngle = Vector2.new(12, 12)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, 2, 0)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 4.5) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(Color3.fromRGB(245, 245, 250))
	emitter.LightEmission = 0.1
	emitter.Parent = puff
	table.insert(smoke, emitter)
	-- faro y luces
	local lamp = add(
		m,
		"Faro",
		Vector3.new(1.6, 1.6, 1.6),
		CFrame.new(0, 3.6, -7.1),
		C.WarmLight,
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	light(lamp, C.WarmLight, 45, 2.5)
	add(m, "Parachoques", Vector3.new(5.8, 0.8, 0.8), CFrame.new(0, 1.2, -7.2), C.Gold, Enum.Material.Metal)
	local cab = add(m, "LuzCabina", Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 5.4, 4.2), C.WarmLight)
	cab.Transparency = 1
	light(cab, C.WarmLight, 14, 1.2)
	-- ruedas
	for _, z in ipairs({ -4.5, -1.5, 1.5, 4.5 }) do
		wheel(m, -2.9, z, C.Gold)
		wheel(m, 2.9, z, C.Gold)
	end
	return m
end

local WAGON_COLORS = { C.PineLight, C.Blue, C.Pink }

local function buildWagon(index: number): Model
	local m = Instance.new("Model")
	m.Name = "Vagon" .. index
	local color = WAGON_COLORS[(index - 1) % #WAGON_COLORS + 1]
	add(m, "Suelo", Vector3.new(5.6, 0.5, 14), CFrame.new(0, 1.45, 0), color)
	m.WorldPivot = CFrame.new()
	add(m, "BaseOscura", Vector3.new(5, 0.6, 13), CFrame.new(0, 0.95, 0), C.Charcoal, Enum.Material.Metal)
	for _, side in ipairs({ -1, 1 }) do
		add(m, "Lateral", Vector3.new(0.3, 1.2, 13.4), CFrame.new(side * 2.7, 2.3, 0), color)
		add(
			m,
			"LuzLateral",
			Vector3.new(0.2, 0.4, 12),
			CFrame.new(side * 2.85, 3.1, 0),
			C.WarmLight,
			Enum.Material.Neon
		)
	end
	for _, x in ipairs({ -2.6, 2.6 }) do
		for _, z in ipairs({ -6.4, 6.4 }) do
			add(m, "Poste", Vector3.new(0.35, 4.2, 0.35), CFrame.new(x, 4.3, z), C.WoodDark, Enum.Material.Wood)
		end
	end
	add(m, "Techo", Vector3.new(6, 0.5, 14.4), CFrame.new(0, 6.6, 0), C.Red)
	add(m, "NieveTecho", Vector3.new(6.1, 0.35, 14.5), CFrame.new(0, 6.95, 0), C.Snow, Enum.Material.Snow)
	local lamp = add(
		m,
		"Luz",
		Vector3.new(0.4, 0.4, 0.4),
		CFrame.new(0, 6.1, 0),
		C.WarmLight,
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	light(lamp, C.WarmLight, 16, 1.4)
	for _, slot in ipairs(CFG.SeatLocal) do
		add(
			m,
			"Asiento",
			Vector3.new(1.7, 0.4, 1.7),
			CFrame.new(slot[1], 1.9, slot[2]),
			C.RedDark,
			Enum.Material.Fabric
		)
	end
	for _, z in ipairs({ -4.5, 4.5 }) do
		wheel(m, -2.9, z, C.Gold)
		wheel(m, 2.9, z, C.Gold)
	end
	return m
end

local function buildTrain(parent: Instance)
	units[0] = buildLocomotive()
	for i = 1, CFG.Wagons do
		units[i] = buildWagon(i)
	end
	for i = 0, CFG.Wagons do
		units[i].Parent = parent
	end
end

-- Movimiento ------------------------------------------------------------------------------------------------------

local function unitCFrame(state, unit: number): CFrame
	local x, z, dx, dz = TrainPath.UnitPosition(P, state.S, unit)
	return CFrame.lookAt(Vector3.new(x, CFG.Y, z), Vector3.new(x + dx, CFG.Y, z + dz))
end

local function whistle()
	for _, emitter in ipairs(smoke) do
		emitter:Emit(24)
	end
	local id = Config.Sounds.TrainWhistle
	if id and id ~= "" then
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.Volume = 0.7
		sound.Parent = SoundService
		sound.Ended:Connect(function()
			sound:Destroy()
		end)
		sound:Play()
	end
end

local function updateTrain()
	local state = TrainPath.State(P, now())
	for i = 0, CFG.Wagons do
		local model = units[i]
		if model and model.Parent then
			model:PivotTo(unitCFrame(state, i))
		end
	end
	if wasMoving ~= nil and wasMoving == false and state.Moving then
		whistle() -- acaba de arrancar
	end
	wasMoving = state.Moving
	for _, emitter in ipairs(smoke) do
		emitter.Rate = if state.Moving then 10 else 4
	end
	return state
end

-- Pasajero (modo "Client") -----------------------------------------------------------------------------------

local function humanoidAndRoot(): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and hrp and hrp:IsA("BasePart") then
		return humanoid, hrp
	end
	return nil, nil
end

local function lock(state)
	if not seatId then
		return
	end
	local humanoid, hrp = humanoidAndRoot()
	if not humanoid or not hrp then
		return
	end
	local wagon = TrainPath.SeatSlot(CFG, seatId)
	local sx, sy, sz = TrainPath.SeatWorld(P, now(), seatId)
	local _, _, dx, dz = TrainPath.UnitPosition(P, state.S, wagon)
	hrp.CFrame = CFrame.lookAt(Vector3.new(sx, sy, sz), Vector3.new(sx + dx, sy, sz + dz))
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	if CFG.LockPose == "PlatformStand" then
		humanoid.PlatformStand = true
	else
		humanoid.Sit = true
	end
end

local function startRiding(id: number)
	seatId = id
	local humanoid = humanoidAndRoot()
	if humanoid and not saved then
		saved = { JumpPower = humanoid.JumpPower, JumpHeight = humanoid.JumpHeight }
		humanoid.JumpPower = 0
		humanoid.JumpHeight = 0
	end
end

local function stopRiding()
	seatId = nil
	local humanoid = humanoidAndRoot()
	if humanoid and saved then
		humanoid.JumpPower = saved.JumpPower
		humanoid.JumpHeight = saved.JumpHeight
		humanoid.PlatformStand = false
		humanoid.Sit = false
	end
	saved = nil
end

local function onSeatAttribute()
	if Workspace:GetAttribute("PetRushTrainMode") == "Seat" then
		return
	end
	local value = player:GetAttribute("TrainSeat")
	if type(value) == "number" then
		startRiding(value)
	else
		stopRiding()
	end
end

-- Interfaz --------------------------------------------------------------------------------------------------------

local function secondsText(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	if seconds < 60 then
		return string.format("%d s", seconds)
	end
	return string.format("%d min %02d s", seconds // 60, seconds % 60)
end

local function requestLeave()
	local ok, result = pcall(function()
		return Remotes.Function("Engage"):InvokeServer("TrainLeave")
	end)
	if ok and type(result) == "table" and result.ok == false and result.message then
		HUD.Toast(result.message, "warn")
	end
end

local function buildLeaveButton()
	if not HUD.Gui then
		return
	end
	local button = UI.Button({
		Name = "TrainLeave",
		Text = "Bajar del tren",
		TextSize = 18,
		Size = UDim2.fromOffset(280, 50),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -84),
		Visible = false,
		ZIndex = 20,
		Parent = HUD.Gui,
	})
	button.Activated:Connect(requestLeave)
	leaveButton = button
	HUD.Register("TrainLeave", button)
end

local function updateLeaveButton(state)
	local button = leaveButton
	if not button then
		return
	end
	local riding = seatId ~= nil or player:GetAttribute("TrainSeat") ~= nil
	button.Visible = riding
	if not riding then
		return
	end
	if state.Moving then
		local nextStop = P.Stops[state.NextIndex]
		button.Text = string.format("%s en %s", nextStop.Name, secondsText(state.SecondsToArrival))
		button.BackgroundColor3 = UI.Colors.Disabled
	else
		button.Text = "Bajar del tren"
		button.BackgroundColor3 = UI.Colors.Good
	end
end

local function updateSigns(map: Instance?)
	local folder = map and map:FindFirstChild("Tren")
	local stations = folder and folder:FindFirstChild("Estaciones")
	if not stations then
		return
	end
	local t = now()
	for _, station in ipairs(CFG.Stations) do
		local model = stations:FindFirstChild("Estacion_" .. station.Id)
		if model then
			local wait, stopped, left = TrainPath.NextArrival(P, station.Id, t)
			local text
			if stopped then
				text = string.format("%s\nTren en la estacion (%d s)", station.Name, math.ceil(left))
			else
				text = string.format("%s\nProximo tren en %s", station.Name, secondsText(wait))
			end
			for _, child in ipairs(model:GetChildren()) do
				if child.Name == "Letrero_" .. station.Id then
					local gui = child:FindFirstChildOfClass("SurfaceGui")
					local label = gui and gui:FindFirstChildOfClass("TextLabel")
					if label then
						label.Text = text
					end
				end
			end
		end
	end
end

function Train.Start()
	local folder = Instance.new("Folder")
	folder.Name = "PetRushTrainClient"
	folder.Parent = Workspace
	buildTrain(folder)
	buildLeaveButton()

	player:GetAttributeChangedSignal("TrainSeat"):Connect(onSeatAttribute)
	player.CharacterAdded:Connect(function()
		saved = nil
		seatId = nil
	end)
	onSeatAttribute()

	local map = Workspace:FindFirstChild("PetRushMap") or Workspace:WaitForChild("PetRushMap", 15)

	RunService.RenderStepped:Connect(function()
		local ok, state = pcall(updateTrain)
		if ok then
			lock(state)
		end
	end)

	task.spawn(function()
		while true do
			local state = TrainPath.State(P, now())
			updateLeaveButton(state)
			updateSigns(map)
			task.wait(0.4)
		end
	end)
end

return Train
