-- Tower.luau (cliente)
-- Interfaz y animacion de la Torre. El cliente NO decide nada que cuente (niveles, tiempos, premios): todo eso es
-- de server/Tower.luau. Aqui solo se hace:
--   * el aviso "Subir a la Torre" en la entrada y el panel con los 15 niveles (boton "Ir" -> Engage "TowerGo"),
--   * la barra de la carrera (nivel, cronometro y botones "Ultimo checkpoint", "Inicio del nivel" y "Salir"),
--   * las partes que se MUEVEN del nivel en el que estas, calculadas con la hora compartida
--     (workspace:GetServerTimeNow()) y shared/TowerData.luau: plataformas que aparecen o se hunden, plataformas en
--     vaiven, bastones que oscilan o giran (solo EMPUJAN; no hacen dano), rachas de viento y trampolines.
-- Los efectos de empuje, viento y trampolin se aplican al personaje LOCAL (es quien tiene su fisica).
-- Todo esto solo se puede comprobar en Studio Play: ver docs/PUBLICAR.md (lista de la Torre).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local TowerData = require(Shared:WaitForChild("TowerData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)
local HUD = require(script.Parent.HUD)

local Tower = {}

local player = Players.LocalPlayer

local panel: any = nil
local rowsFrame: ScrollingFrame? = nil
local summaryLabel: TextLabel? = nil
local runBar: Frame? = nil
local runLabel: TextLabel? = nil

-- Estado de la carrera en este cliente
local activeLevel = 0
local levelFolder: Instance? = nil
local dynamicFolder: Folder? = nil
local moving: { any } = {} -- { Part, Base (CFrame), Platform }
local hazardParts: { any } = {} -- { Part, Hazard }
local windEmitters: { any } = {} -- { Emitter, Wind }
local lastBounce = 0
local lastPush = 0
local rayParams = RaycastParams.new()

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function engage(action: string, arg: any?)
	local ok, result = pcall(function()
		return Remotes.Function("Engage"):InvokeServer(action, arg)
	end)
	if ok and type(result) == "table" then
		if result.ok == false and result.message then
			HUD.Toast(result.message, "warn")
		end
		return result
	end
	return nil
end

local function towerFolder(): Instance?
	local map = Workspace:FindFirstChild("PetRushMap")
	return map and map:FindFirstChild("Torre")
end

-- Panel de niveles ------------------------------------------------------------------------------------------------------

local function permanentText(level: number): string
	local p = TowerData.Permanent(level)
	return string.format(
		"Para siempre: monedas +%d%%, iman +%s, velocidad +%s, huecos de mascota +%d",
		p.CoinPct,
		tostring(p.Magnet),
		tostring(p.Speed),
		p.Slots
	)
end

local function renderPanel()
	local list = rowsFrame
	if not list then
		return
	end
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local data = State.Data
	local world = data and data.World
	local done = world and world.TowerLevel or 0
	local times = world and world.TowerTimes or {}
	if summaryLabel then
		summaryLabel.Text = string.format("Completados: %d de %d. %s", done, TowerData.Levels, permanentText(done))
	end
	for n = 1, TowerData.Levels do
		local info = TowerData.Info[n]
		local unlocked = n <= done + 1
		local row = UI.Create("Frame", {
			Size = UDim2.new(1, -8, 0, 66),
			BackgroundColor3 = if unlocked then UI.Colors.PanelLight else UI.Colors.Panel,
			LayoutOrder = n,
			ZIndex = 12,
			Parent = list,
		}, { UI.Corner(10) })
		UI.Label({
			Text = string.format("%d. %s", n, info.Name),
			TextSize = 17,
			Font = Enum.Font.FredokaOne,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(1, -112, 0, 22),
			Position = UDim2.fromOffset(10, 4),
			ZIndex = 13,
			Parent = row,
		})
		local best = times[tostring(n)]
		local detail = info.Mechanic .. ". " .. TowerData.PerkText(info.Perk)
		if best then
			detail ..= string.format(". Mejor: %.1f s", best)
		end
		UI.Label({
			Text = detail,
			TextSize = 12,
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextColor3 = UI.Colors.Muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, -112, 0, 38),
			Position = UDim2.fromOffset(10, 26),
			ZIndex = 13,
			Parent = row,
		})
		local button = UI.Button({
			Text = if unlocked then "Ir" else "Bloqueado",
			TextSize = 15,
			BackgroundColor3 = if unlocked then UI.Colors.Good else UI.Colors.Disabled,
			AutoButtonColor = unlocked,
			Size = UDim2.fromOffset(92, 46),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			ZIndex = 13,
			Parent = row,
		})
		if unlocked then
			button.Activated:Connect(function()
				local result = engage("TowerGo", n)
				if result and result.ok then
					panel.Close()
				end
			end)
		end
	end
end

local function buildPanel()
	panel = HUD.CreatePanel("Torre", renderPanel)
	local content = panel.Content
	summaryLabel = UI.Label({
		Text = "",
		TextSize = 14,
		TextWrapped = true,
		TextColor3 = UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 40),
		ZIndex = 12,
		Parent = content,
	})
	rowsFrame = UI.Create("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 46),
		Size = UDim2.new(1, 0, 1, -46),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 12,
		Parent = content,
	}, { UI.List(Enum.FillDirection.Vertical, 6) })
	State.Subscribe(function()
		if panel.Frame.Visible then
			renderPanel()
		end
	end)
	HUD.AddMenuButton("Torre", panel.Toggle)
end

-- Entrada ------------------------------------------------------------------------------------------------------------------

local function attachEntrancePrompt()
	task.spawn(function()
		local folder = nil
		for _ = 1, 60 do
			folder = towerFolder()
			if folder then
				break
			end
			task.wait(1)
		end
		local entrance = folder and folder:WaitForChild("Entrada_Torre", 30)
		local pad = entrance and entrance:WaitForChild("Entrada", 30)
		if not pad then
			return
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Subir a la Torre"
		prompt.ObjectText = "Torre de 15 niveles"
		prompt.HoldDuration = 0.3
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = pad
		prompt.Triggered:Connect(function(who)
			if who == player then
				panel.Open()
			end
		end)
	end)
end

-- Barra de la carrera ----------------------------------------------------------------------------------------------

local function buildRunBar()
	if not HUD.Gui then
		return
	end
	runBar = UI.Create("Frame", {
		Name = "TowerRunBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 150),
		Size = UDim2.fromOffset(330, 88),
		BackgroundColor3 = UI.Colors.Panel,
		BackgroundTransparency = 0.2,
		Visible = false,
		ZIndex = 8,
		Parent = HUD.Gui,
	}, { UI.Corner(12) })
	HUD.Register("TowerRunBar", runBar)
	runLabel = UI.Label({
		Text = "",
		TextSize = 16,
		Size = UDim2.new(1, -12, 0, 30),
		Position = UDim2.fromOffset(6, 2),
		ZIndex = 9,
		Parent = runBar,
	})
	local buttons = {
		{ "Ultimo punto", "TowerCP", UI.Colors.Good },
		{ "Inicio del nivel", "TowerRestart", UI.Colors.Warn },
		{ "Salir", "TowerExit", UI.Colors.Bad },
	}
	for index, def in ipairs(buttons) do
		local button = UI.Button({
			Text = def[1],
			TextSize = 14,
			TextWrapped = true,
			BackgroundColor3 = def[3],
			Size = UDim2.new(1 / 3, -8, 0, 46),
			Position = UDim2.new((index - 1) / 3, 5, 0, 34),
			ZIndex = 9,
			Parent = runBar,
		})
		button.Activated:Connect(function()
			engage(def[2])
		end)
	end
end

local function formatTime(seconds: number): string
	seconds = math.max(0, seconds)
	return string.format("%d:%04.1f", seconds // 60, seconds % 60)
end

-- Mundo dinamico del nivel actual -----------------------------------------------------------------------------

local function clearDynamic()
	for _, m in ipairs(moving) do
		local part = m.Part
		if part.Parent then
			part.CFrame = m.Base
			part.Transparency = 0
			part.CanCollide = true
			part.AssemblyLinearVelocity = Vector3.zero
		end
	end
	moving = {}
	hazardParts = {}
	windEmitters = {}
	if dynamicFolder then
		dynamicFolder:Destroy()
		dynamicFolder = nil
	end
	levelFolder = nil
end

local function newPart(parent: Instance, name: string, size: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.Material = material
	part.Parent = parent
	return part
end

local function setupLevel(level: number): boolean
	local folder = towerFolder()
	local lf = folder and folder:FindFirstChild("Nivel_" .. level)
	if not lf then
		return false -- todavia no ha llegado (StreamingEnabled): se reintenta
	end
	levelFolder = lf
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = { lf }
	local layout = TowerData.Layout(level)
	local info = TowerData.Info[level]
	local accent = Color3.fromRGB(info.Accent[1], info.Accent[2], info.Accent[3])

	dynamicFolder = Instance.new("Folder")
	dynamicFolder.Name = "PetRushTowerClient"
	dynamicFolder.Parent = Workspace

	for _, p in ipairs(layout.Platforms) do
		if p.Blink or p.Move then
			local part = lf:FindFirstChild("P" .. p.Index)
			if part and part:IsA("BasePart") then
				table.insert(moving, { Part = part, Base = part.CFrame, Platform = p })
			end
		end
	end
	for _, h in ipairs(layout.Hazards) do
		local length = if h.Arms == 2 then h.Length * 2 else h.Length
		local bar = newPart(dynamicFolder, "Baston", Vector3.new(length, 1.2, 1.2), accent, Enum.Material.Neon)
		local axis = newPart(dynamicFolder, "Eje", Vector3.new(1.6, 2.4, 1.6), Color3.new(1, 1, 1), Enum.Material.Neon)
		axis.CFrame = CFrame.new(h.X, h.Y, h.Z)
		table.insert(hazardParts, { Part = bar, Hazard = h })
	end
	for _, w in ipairs(layout.Winds) do
		local zone = newPart(
			dynamicFolder,
			"Viento",
			Vector3.new(w.SX, 1, w.SZ),
			Color3.fromRGB(255, 255, 255),
			Enum.Material.Neon
		)
		zone.Transparency = 1
		zone.CFrame = CFrame.new(w.X, w.Y + 6, w.Z)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Rate = 40
		emitter.Lifetime = NumberRange.new(1.2, 1.8)
		emitter.Speed = NumberRange.new(1, 2)
		emitter.Acceleration = Vector3.new(w.DirX * w.Strength, 0, w.DirZ * w.Strength)
		emitter.Size = NumberSequence.new(0.7)
		emitter.Transparency = NumberSequence.new(0.35, 1)
		emitter.LightEmission = 0.4
		emitter.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
		emitter.Shape = Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Enabled = false
		emitter.Parent = zone
		table.insert(windEmitters, { Emitter = emitter, Wind = w })
	end
	return true
end

-- Animacion por frame (RenderStepped): solo lo del nivel actual.
local function animate(t: number)
	for _, m in ipairs(moving) do
		local part, p = m.Part, m.Platform
		if p.Move then
			local offset = TowerData.SlideOffset(p.Move, t)
			local velocity = p.Move.Amp
				* math.cos(2 * math.pi * t / p.Move.Period + p.Move.Phase)
				* 2
				* math.pi
				/ p.Move.Period
			part.CFrame = m.Base + Vector3.new(p.Move.AxisX * offset, 0, p.Move.AxisZ * offset)
			-- velocidad de superficie = la de la plataforma: el personaje que esta encima la sigue
			part.AssemblyLinearVelocity = Vector3.new(p.Move.AxisX * velocity, 0, p.Move.AxisZ * velocity)
		elseif p.Blink then
			local visible = TowerData.BlinkVisible(p.Blink, t)
			local warning = TowerData.BlinkWarning(p.Blink, t)
			part.CanCollide = visible
			if not visible then
				part.Transparency = 0.9
			elseif warning and (t * 6) % 1 < 0.5 then
				part.Transparency = 0.6
			else
				part.Transparency = 0
			end
			if p.Blink.Style == "Sink" then
				local sunk = if visible then 0 else 2.5
				part.CFrame = m.Base - Vector3.new(0, sunk, 0)
			end
		end
	end
	for _, h in ipairs(hazardParts) do
		local hz = h.Hazard
		local a = TowerData.HazardAngle(hz, t)
		local center = if hz.Arms == 2 then 0 else hz.Length / 2
		h.Part.CFrame = CFrame.new(hz.X + math.cos(a) * center, hz.Y, hz.Z + math.sin(a) * center)
			* CFrame.Angles(0, -a, 0)
	end
	for _, w in ipairs(windEmitters) do
		w.Emitter.Enabled = TowerData.WindActive(w.Wind, t)
	end
end

-- Efectos sobre el personaje local (Heartbeat).
local function affectCharacter(dt: number, t: number)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not hrp or not hrp:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	local pos = hrp.Position

	-- Trampolines: al aterrizar en una plataforma "Trampolin_*" sales disparado hacia arriba.
	if humanoid.FloorMaterial ~= Enum.Material.Air and t - lastBounce > 0.4 then
		local hit = Workspace:Raycast(pos, Vector3.new(0, -6, 0), rayParams)
		if hit and hit.Instance.Name:sub(1, 9) == "Trampolin" then
			lastBounce = t
			local v = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = Vector3.new(v.X, TowerData.BounceSpeed, v.Z)
		end
	end

	local layout = TowerData.Layout(activeLevel)

	-- Bastones: empujan (nunca hacen dano) y los efectos de tiempo van con la hora compartida.
	if t - lastPush > 0.6 then
		for _, hz in ipairs(layout.Hazards) do
			if TowerData.HazardHit(hz, t, pos.X, pos.Y, pos.Z, 2.6) then
				lastPush = t
				local dx, dz = pos.X - hz.X, pos.Z - hz.Z
				local len = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
				hrp.AssemblyLinearVelocity =
					Vector3.new(dx / len * TowerData.HazardPush, 22, dz / len * TowerData.HazardPush)
				break
			end
		end
	end

	-- Viento: empuje lateral suave mientras dura la racha.
	for _, w in ipairs(layout.Winds) do
		if TowerData.WindActive(w, t) and TowerData.InWind(w, pos.X, pos.Y, pos.Z) then
			local push = w.Strength * dt
			hrp.CFrame += Vector3.new(w.DirX * push * 0.5, 0, w.DirZ * push * 0.5)
			local v = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = v + Vector3.new(w.DirX, 0, w.DirZ) * (w.Strength * 3 * dt)
		end
	end
end

local function onLevelChanged()
	local level = player:GetAttribute("TowerNow")
	level = if type(level) == "number" then level else 0
	if level == activeLevel then
		return
	end
	clearDynamic()
	activeLevel = level
	if runBar then
		runBar.Visible = level > 0
	end
end

function Tower.Start()
	buildPanel()
	buildRunBar()
	attachEntrancePrompt()

	player:GetAttributeChangedSignal("TowerNow"):Connect(onLevelChanged)
	onLevelChanged()

	RunService.RenderStepped:Connect(function()
		if activeLevel <= 0 then
			return
		end
		if not levelFolder then
			if not setupLevel(activeLevel) then
				return
			end
		end
		animate(now())
		if runLabel then
			local startAt = player:GetAttribute("TowerStart")
			local info = TowerData.Info[activeLevel]
			local elapsed = if type(startAt) == "number" and startAt > 0 then now() - startAt else 0
			runLabel.Text = string.format("Nivel %d: %s  %s", activeLevel, info.Name, formatTime(elapsed))
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		if activeLevel > 0 and levelFolder then
			affectCharacter(dt, now())
		end
	end)
end

return Tower
