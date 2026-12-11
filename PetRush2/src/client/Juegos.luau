-- Juegos.luau (cliente)
-- Parte del cliente de los 13 interactivos nuevos. Solo ANIMA y envia peticiones; el servidor decide los premios:
--   * Trampolines de nieve de la Plaza (el rebote lo calcula el cliente: no da ningun premio).
--   * Calendario de adviento: pinta de dorado las puertas que ya abriste (solo para ti).
--   * Tobogan de caramelo: mueve a tu personaje por la ruta y al final avisa al servidor (SledEnd).
--   * Bolas de nieve contra dianas: boton "Lanzar" mientras tienes una ronda; manda solo la direccion (SnowThrow).
--   * Muneco de nieve: panel para elegir sombrero, bufanda y nariz (SnowmanSet).
-- Lo que no se puede ver sin Studio (fluidez del tobogan, tamano de los botones en movil) esta marcado como pendiente.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local FunData = require(Shared:WaitForChild("Fun"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local State = require(script.Parent.State)
local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)

local Juegos = {}

local player = Players.LocalPlayer

local function rootAndHumanoid(): (BasePart?, Humanoid?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if hrp and hrp:IsA("BasePart") and humanoid then
		return hrp, humanoid
	end
	return nil, nil
end

local function engage(action: string, arg: any): any
	local ok, result = pcall(function()
		return Remotes.Function("Engage"):InvokeServer(action, arg)
	end)
	if ok and type(result) == "table" then
		return result
	end
	return nil
end

-- Trampolines de nieve ----------------------------------------------------------------------------------------------------
local function startTrampolines()
	local T = FunData.Trampoline
	local pads = FunData.Sites.Trampolines
	local top = T.Height + 0.2
	local last = 0
	RunService.Heartbeat:Connect(function()
		local hrp = rootAndHumanoid()
		if not hrp then
			return
		end
		local pos = hrp.Position
		local c = pads[1]
		-- solo hace cuentas si estas cerca de los trampolines
		if (pos.X - c[1]) ^ 2 + (pos.Z - c[3]) ^ 2 > 40 * 40 then
			return
		end
		local now = os.clock()
		if now - last < T.Gap then
			return
		end
		for _, pad in ipairs(pads) do
			local dx, dz = pos.X - pad[1], pos.Z - pad[3]
			local height = pos.Y - top
			if dx * dx + dz * dz <= T.Radius * T.Radius and height > 1.5 and height < 4.6 then
				local v = hrp.AssemblyLinearVelocity
				if v.Y < 6 then
					last = now
					hrp.AssemblyLinearVelocity = Vector3.new(v.X, T.Boost, v.Z)
				end
				return
			end
		end
	end)
end

-- Calendario de adviento: puertas abiertas en dorado (solo en tu pantalla) -----------------------------------------------
local function applyAdvent(data)
	local opened = data.World and data.World.FunAdvent
	if type(opened) ~= "table" then
		return
	end
	local map = Workspace:FindFirstChild("PetRushMap")
	local juegos = map and map:FindFirstChild("Juegos")
	local folder = juegos and juegos:FindFirstChild("Adviento")
	if not folder then
		return
	end
	for door = 1, FunData.Advent.Doors do
		local part = folder:FindFirstChild("Puerta_" .. door)
		if part and part:IsA("BasePart") then
			local isOpen = opened[tostring(door)] == true
			if isOpen then
				part.Color = UI.Colors.Gold
			end
			local prompt = part:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Enabled = not isOpen
			end
		end
	end
end

-- Tobogan de caramelo --------------------------------------------------------------------------------------------------------
local riding = false

local function startRide()
	if riding then
		return
	end
	local hrp, humanoid = rootAndHumanoid()
	if not hrp or not humanoid then
		return
	end
	riding = true
	local top, bottom = FunData.Sites.SledTop, FunData.Sites.SledBottom
	local waypoints = FunData.SledWaypoints(top, bottom)
	local duration = FunData.Sled.Duration
	local heading = Vector3.new(bottom[1] - top[1], bottom[2] - top[2], bottom[3] - top[3]).Unit
	local wasPlatformStand = humanoid.PlatformStand
	humanoid.PlatformStand = true
	local startedAt = os.clock()
	local connection: RBXScriptConnection? = nil

	local function finish(completed: boolean)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		riding = false
		if humanoid.Parent then
			humanoid.PlatformStand = wasPlatformStand
		end
		if completed then
			local result = engage("SledEnd", nil)
			if result and result.message and result.ok == false then
				HUD.Toast(result.message, "warn")
			end
		end
	end

	connection = RunService.Heartbeat:Connect(function()
		if not hrp.Parent or humanoid.Health <= 0 then
			finish(false)
			return
		end
		local t = os.clock() - startedAt
		local x, y, z = FunData.SledAt(waypoints, t, duration)
		local position = Vector3.new(x, y, z)
		hrp.CFrame = CFrame.lookAt(position, position + heading)
		hrp.AssemblyLinearVelocity = Vector3.zero
		if t >= duration then
			finish(true)
		end
	end)
end

-- Bolas de nieve contra dianas -----------------------------------------------------------------------------------------------------
local throwButton: TextButton? = nil
local lastThrow = 0

local function flyBall(origin: Vector3, direction: Vector3)
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(0.9, 0.9, 0.9)
	ball.Color = UI.Colors.Snow
	ball.Material = Enum.Material.Snow
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.Position = origin
	ball.Parent = Workspace
	local tween =
		TweenService:Create(ball, TweenInfo.new(0.5, Enum.EasingStyle.Linear), { Position = origin + direction * 60 })
	tween:Play()
	Debris:AddItem(ball, 0.6)
end

local function throwBall()
	local now = os.clock()
	if now - lastThrow < FunData.Darts.ThrowGap then
		return
	end
	lastThrow = now
	local hrp = rootAndHumanoid()
	local camera = Workspace.CurrentCamera
	if not hrp or not camera then
		return
	end
	local look = camera.CFrame.LookVector
	flyBall(hrp.Position + Vector3.new(0, 1.5, 0), look)
	local result = engage("SnowThrow", { X = look.X, Y = look.Y, Z = look.Z })
	if not result then
		return
	end
	if result.ok == false then
		if result.message then
			HUD.Toast(result.message, "warn")
		end
	elseif result.hit == "B" then
		HUD.Toast("¡En el centro!", "good")
	elseif result.hit == "T" then
		HUD.Toast("¡Diana!", "good")
	else
		HUD.Toast("Casi... ¡sigue intentándolo!", "warn")
	end
end

local function buildThrowButton()
	if not HUD.Gui then
		return
	end
	local button = UI.Button({
		Name = "DartsThrow",
		Text = "Lanzar bola",
		TextSize = 18,
		Size = UDim2.fromOffset(230, 54),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Visible = false,
		ZIndex = 20,
		Parent = HUD.Gui,
	})
	button.Activated:Connect(throwBall)
	throwButton = button
	HUD.Register("DartsButton", button)
end

local function updateThrowButton()
	local button = throwButton
	if not button then
		return
	end
	local balls = player:GetAttribute("TargetBalls")
	if type(balls) == "number" and balls > 0 then
		button.Text = string.format("Lanzar bola (%d)", balls)
		button.Visible = true
	else
		button.Visible = false
	end
end

-- Muneco de nieve decorable ----------------------------------------------------------------------------------------------------------
local snowmanPanel

local function buildSnowmanPanel()
	snowmanPanel = HUD.CreatePanel("Muñeco de nieve")
	local choice = { Hat = 1, Scarf = 1, Nose = 1 }
	local rows = {
		{ Key = "Hat", Title = "Sombrero", Options = FunData.Snowman.Hats },
		{ Key = "Scarf", Title = "Bufanda", Options = FunData.Snowman.Scarves },
		{ Key = "Nose", Title = "Nariz", Options = FunData.Snowman.Noses },
	}
	local content = snowmanPanel.Content
	UI.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = content,
	})

	for order, row in ipairs(rows) do
		local frame = UI.Create("Frame", {
			Size = UDim2.new(1, 0, 0, 56),
			BackgroundTransparency = 1,
			LayoutOrder = order,
			ZIndex = 12,
			Parent = content,
		})
		UI.Label({
			Text = row.Title,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(0.25, 0, 1, 0),
			ZIndex = 13,
			Parent = frame,
		})
		local buttons = {}
		local function paint()
			for i, button in ipairs(buttons) do
				button.BackgroundColor3 = if choice[row.Key] == i then UI.Colors.Accent else UI.Colors.PanelLight
			end
		end
		for i, name in ipairs(row.Options) do
			local button = UI.Button({
				Text = name,
				TextSize = 15,
				TextWrapped = true,
				Size = UDim2.new(0.25, -6, 1, 0),
				Position = UDim2.new(0.25 + (i - 1) * 0.25, 4, 0, 0),
				ZIndex = 13,
				Parent = frame,
			})
			button.Activated:Connect(function()
				choice[row.Key] = i
				paint()
			end)
			buttons[i] = button
		end
		paint()
	end

	local done = UI.Button({
		Text = "Listo",
		TextSize = 20,
		BackgroundColor3 = UI.Colors.Good,
		Size = UDim2.new(1, 0, 0, 52),
		LayoutOrder = #rows + 1,
		ZIndex = 13,
		Parent = content,
	})
	done.Activated:Connect(function()
		local result = engage("SnowmanSet", { Hat = choice.Hat, Scarf = choice.Scarf, Nose = choice.Nose })
		if result and result.message then
			HUD.Toast(result.message, if result.ok then "good" else "warn")
		end
		if result and result.ok then
			snowmanPanel.Close()
		end
	end)
end

function Juegos.Start()
	startTrampolines()
	buildThrowButton()
	buildSnowmanPanel()

	State.Subscribe(applyAdvent)
	-- si el mapa aun no ha llegado al cliente, se reintenta unos segundos
	task.spawn(function()
		for _ = 1, 10 do
			task.wait(3)
			if State.Data then
				applyAdvent(State.Data)
			end
		end
	end)

	player:GetAttributeChangedSignal("SledStart"):Connect(function()
		if type(player:GetAttribute("SledStart")) == "number" then
			startRide()
		end
	end)
	player:GetAttributeChangedSignal("TargetBalls"):Connect(updateThrowButton)
	player:GetAttributeChangedSignal("SnowmanPanel"):Connect(function()
		if type(player:GetAttribute("SnowmanPanel")) == "number" and snowmanPanel then
			snowmanPanel.Open()
		end
	end)
	updateThrowButton()
end

return Juegos
