-- HUD.luau
-- Interfaz principal: monedas, caramelos, nivel, combo, botones de menú y avisos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Rewards = require(Shared:WaitForChild("Rewards"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local HudGroups = require(Shared:WaitForChild("HudGroups"))

local State = require(script.Parent.State)
local UI = require(script.Parent.UI)
local Music = require(script.Parent.Music)

local HUD = {}

HUD.Gui = nil :: ScreenGui?

local panels = {}
local coinsLabel: TextLabel
local candiesLabel: TextLabel
local multiplierLabel: TextLabel
local levelLabel: TextLabel
local xpFill: Frame
local comboLabel: TextLabel
local tempBanner: TextLabel
local toastHolder: Frame
local menuHolder: Frame
local bannerLabel: TextLabel
local eventLabel: TextLabel
local narrowScreen = false

local comboToken = 0
local bannerToken = 0

-- Menú escondible: cada pieza se registra por nombre (lista cerrada en shared/HudGroups).
-- Solo las "Hideable" se esconden a la fuerza; las contextuales y los avisos nunca.
local entries: { [string]: { element: GuiObject, group: string, wanted: boolean, forced: boolean } } = {}
local hidden = false
local userTouched = false
local initialApplied = false
local coinsFrame: Frame?
local toggleButton: TextButton?

local function chip(parent: Instance, order: number, color: Color3): TextLabel
	local frame = UI.Create("Frame", {
		Size = UDim2.new(0, 190, 0, 38),
		BackgroundColor3 = UI.Colors.Panel,
		BackgroundTransparency = 0.1,
		LayoutOrder = order,
		Parent = parent,
	}, { UI.Corner(12), UI.Stroke(color, 2, 0.2) })

	return UI.Label({
		Size = UDim2.new(1, -14, 1, 0),
		Position = UDim2.fromOffset(7, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color,
		TextSize = 20,
		Parent = frame,
	})
end

local function build(gui: ScreenGui)
	-- Estadísticas (arriba a la izquierda).
	local stats = UI.Create("Frame", {
		Name = "Stats",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(190, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = gui,
	}, { UI.List(Enum.FillDirection.Vertical, 6) })

	coinsLabel = chip(stats, 1, UI.Colors.Coin)
	candiesLabel = chip(stats, 2, UI.Colors.Candy)
	multiplierLabel = chip(stats, 3, UI.Colors.Good)
	coinsFrame = coinsLabel.Parent :: Frame
	HUD.Register("Coins", coinsFrame :: Frame)
	HUD.Register("Candies", candiesLabel.Parent :: Frame)
	HUD.Register("Multiplier", multiplierLabel.Parent :: Frame)

	tempBanner = UI.Label({
		Name = "TempBanner",
		Size = UDim2.fromOffset(190, 36),
		Text = "! Progreso temporal: no se guardará",
		TextColor3 = UI.Colors.Warn,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 4,
		Visible = false,
		Parent = stats,
	})

	-- Evento navideño: cuenta atrás (se actualiza solo).
	eventLabel = UI.Label({
		Name = "EventChip",
		Size = UDim2.fromOffset(190, 34),
		Text = "",
		TextColor3 = UI.Colors.Snow,
		TextSize = 14,
		TextWrapped = true,
		BackgroundColor3 = UI.Colors.Accent,
		BackgroundTransparency = 0.15,
		LayoutOrder = 5,
		Parent = stats,
	})
	UI.Corner(10).Parent = eventLabel
	HUD.Register("TempBanner", tempBanner)
	HUD.Register("Event", eventLabel)

	-- Nivel y XP (arriba al centro).
	local levelFrame = UI.Create("Frame", {
		Name = "Level",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(260, 52),
		BackgroundColor3 = UI.Colors.Panel,
		BackgroundTransparency = 0.1,
		Parent = gui,
	}, { UI.Corner(14), UI.Stroke(UI.Colors.Xp, 2, 0.2) })

	levelLabel = UI.Label({
		Size = UDim2.new(1, 0, 0, 26),
		Position = UDim2.fromOffset(0, 4),
		TextSize = 17,
		Parent = levelFrame,
	})

	local track = UI.Create("Frame", {
		Position = UDim2.new(0, 12, 0, 34),
		Size = UDim2.new(1, -24, 0, 10),
		BackgroundColor3 = UI.Colors.PanelLight,
		Parent = levelFrame,
	}, { UI.Corner(5) })

	xpFill = UI.Create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = UI.Colors.Xp,
		Parent = track,
	}, { UI.Corner(5) })

	HUD.Register("Level", levelFrame)

	-- Combo.
	comboLabel = UI.Label({
		Name = "Combo",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 72),
		Size = UDim2.fromOffset(300, 30),
		TextSize = 22,
		TextColor3 = UI.Colors.Warn,
		TextStrokeTransparency = 0.4,
		Visible = false,
		Parent = gui,
	})
	HUD.Register("Combo", comboLabel)

	-- Botones de menú (abajo a la izquierda). Si no caben, pasan a otra fila (móvil).
	local camera = workspace.CurrentCamera
	narrowScreen = camera ~= nil and camera.ViewportSize.X < 800
	menuHolder = UI.Create("Frame", {
		Name = "Menu",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
		Size = UDim2.new(1, -170, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		UI.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Wraps = true,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
		}),
	})

	HUD.Register("MenuButtons", menuHolder)

	-- Botón de música/silencio (abajo a la derecha). No reproduce nada si no hay IDs configurados.
	local musicButton = UI.Button({
		Name = "MusicToggle",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -12),
		Size = UDim2.fromOffset(150, 52),
		Text = "🔇 Música: OFF",
		TextSize = 16,
		BackgroundColor3 = UI.Colors.PanelLight,
		ZIndex = 20,
		Parent = gui,
	})
	local function refreshMusicButton()
		if Music.IsPending() then
			musicButton.Text = "🎵 Música: pendiente"
		else
			musicButton.Text = if Music.IsEnabled() then "🔊 Música: ON" else "🔇 Música: OFF"
		end
	end
	HUD.Register("MusicButton", musicButton)
	refreshMusicButton()
	Music.OnChange(refreshMusicButton)
	musicButton.Activated:Connect(function()
		Music.Toggle()
		refreshMusicButton()
		if Music.IsPending() then
			HUD.Toast("Aún no hay canciones añadidas al juego.", "warn")
		end
	end)

	-- Avisos (abajo al centro).
	toastHolder = UI.Create("Frame", {
		Name = "Toasts",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -76),
		Size = UDim2.fromOffset(380, 200),
		BackgroundTransparency = 1,
		ZIndex = 30,
		Parent = gui,
	}, {
		UI.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	HUD.Register("Toasts", toastHolder)

	-- Cartel grande (subida de nivel).
	bannerLabel = UI.Label({
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.28),
		Size = UDim2.fromOffset(520, 70),
		TextSize = 44,
		Font = Enum.Font.FredokaOne,
		TextColor3 = UI.Colors.Coin,
		TextStrokeTransparency = 0.2,
		Visible = false,
		ZIndex = 40,
		Parent = gui,
	})
	HUD.Register("Banner", bannerLabel)

	-- Botón para esconder/mostrar el menú: es lo único que nunca desaparece. Borde derecho, a media altura
	-- (lejos del botón de salto de abajo a la derecha y de la barra superior de Roblox).
	local hudToggle = UI.Button({
		Name = "HudToggle",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(60, 44),
		Text = HudGroups.ButtonText(false),
		TextSize = 13,
		TextWrapped = true,
		BackgroundColor3 = UI.Colors.PanelLight,
		BackgroundTransparency = 0.1,
		ZIndex = 25,
		Parent = gui,
	})
	toggleButton = hudToggle
	hudToggle.Activated:Connect(function()
		HUD.SetHidden(not hidden, true)
	end)
end

local function refresh(data)
	coinsLabel.Text = "$ " .. UI.Format(data.Coins)
	candiesLabel.Text = "🍬 " .. UI.Format(data.Candies)
	multiplierLabel.Text = string.format("🐾 Mascotas x%.2f", data.Multiplier)
	levelLabel.Text =
		string.format("Nivel %d  ·  %s / %s XP", data.Level, UI.Format(data.XP), UI.Format(data.XPNeeded))
	tempBanner.Visible = data.Persistent == false

	-- La primera vez que llega el estado se aplica lo guardado (salvo que el jugador ya haya tocado el botón).
	if not initialApplied and not userTouched and type(data.Ui) == "table" then
		initialApplied = true
		HUD.SetHidden(data.Ui.HudHidden == true, false)
	end

	local ratio = math.clamp(data.XP / math.max(1, data.XPNeeded), 0, 1)
	TweenService:Create(xpFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(ratio, 1) }):Play()
end

-- API pública ----------------------------------------------------------------

function HUD.Toast(text: string, kind: string?)
	local color = UI.Colors.Text
	if kind == "good" then
		color = UI.Colors.Good
	elseif kind == "bad" then
		color = UI.Colors.Bad
	elseif kind == "warn" then
		color = UI.Colors.Warn
	end

	local label = UI.Label({
		Size = UDim2.fromOffset(360, 36),
		BackgroundColor3 = UI.Colors.Panel,
		BackgroundTransparency = 0.1,
		Text = text,
		TextColor3 = color,
		TextSize = 16,
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 31,
		Parent = toastHolder,
	})
	UI.Corner(10).Parent = label
	UI.Padding(6).Parent = label

	task.delay(3, function()
		if not label.Parent then
			return
		end
		local tween =
			TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 })
		tween:Play()
		tween.Completed:Wait()
		label:Destroy()
	end)
end

function HUD.Banner(text: string)
	bannerToken += 1
	local token = bannerToken
	bannerLabel.Text = text
	bannerLabel.TextTransparency = 0
	bannerLabel.TextStrokeTransparency = 0.2
	bannerLabel.Visible = true
	task.delay(2.5, function()
		if token ~= bannerToken then
			return
		end
		local tween =
			TweenService:Create(bannerLabel, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 })
		tween:Play()
		tween.Completed:Wait()
		if token == bannerToken then
			bannerLabel.Visible = false
		end
	end)
end

function HUD.SetCombo(count: number, multiplier: number, window: number)
	comboToken += 1
	local token = comboToken
	if count < 2 then
		HUD.Show("Combo", false)
		return
	end
	comboLabel.Text = string.format("COMBO x%d  (+%d%%)", count, math.floor((multiplier - 1) * 100 + 0.5))
	HUD.Show("Combo", true)
	task.delay(window, function()
		if token == comboToken then
			HUD.Show("Combo", false)
		end
	end)
end

-- Registro del menú escondible ---------------------------------------------------------------------------

local function applyEntry(entry)
	if HudGroups.ForcedHidden(entry.group, hidden) then
		entry.element.Visible = false
		entry.forced = true
	elseif entry.forced then
		entry.element.Visible = entry.wanted
		entry.forced = false
	end
end

-- Registra una pieza del HUD con el nombre de la lista (shared/HudGroups). Un nombre desconocido se trata
-- como "Always": nunca se esconde.
function HUD.Register(name: string, element: GuiObject)
	local group = HudGroups.GroupOf(name)
	if not group then
		warn("[PetRush] HUD.Register: pieza desconocida " .. tostring(name))
		group = HudGroups.Group.Always
	end
	local entry = { element = element, group = group :: string, wanted = element.Visible, forced = false }
	entries[name] = entry
	applyEntry(entry)
end

-- Para piezas que cambian su propia visibilidad (combo, etiquetas de boost): dice si el dueño las quiere
-- ver, y el menú escondido manda sobre eso solo si la pieza es "Hideable".
function HUD.Show(name: string, wanted: boolean)
	local entry = entries[name]
	if not entry then
		return
	end
	entry.wanted = wanted
	if HudGroups.ForcedHidden(entry.group, hidden) then
		entry.element.Visible = false
		entry.forced = true
	else
		entry.element.Visible = wanted
		entry.forced = false
	end
end

function HUD.IsHidden(): boolean
	return hidden
end

-- Esconde o muestra el menú. persist = true guarda la elección en el perfil (acción SetUi del servidor).
function HUD.SetHidden(value: boolean, persist: boolean?)
	hidden = value == true
	for _, entry in pairs(entries) do
		applyEntry(entry)
	end

	local size = HudGroups.CoinSize(hidden)
	if coinsFrame then
		coinsFrame.Size = UDim2.fromOffset(size.Width, size.Height)
		coinsLabel.TextSize = size.TextSize
	end
	if toggleButton then
		toggleButton.Text = HudGroups.ButtonText(hidden)
	end
	if hidden then
		for _, panel in ipairs(panels) do
			panel.Close()
		end
	end

	if persist then
		userTouched = true
		task.spawn(function()
			-- Si el servidor no responde, la elección sigue valiendo en esta sesión.
			pcall(function()
				return Remotes.Function("Engage"):InvokeServer("SetUi", hidden)
			end)
		end)
	end
end

function HUD.AddMenuButton(text: string, onClick: () -> ())
	local button = UI.Button({
		Size = if narrowScreen then UDim2.fromOffset(104, 46) else UDim2.fromOffset(128, 52),
		TextSize = if narrowScreen then 14 else 17,
		TextWrapped = true,
		Text = text,
		LayoutOrder = #menuHolder:GetChildren(),
		Parent = menuHolder,
	})
	button.Activated:Connect(onClick)
	return button
end

-- Crea un panel central (ventana). Solo uno abierto a la vez.
function HUD.CreatePanel(title: string, onOpen: (() -> ())?)
	-- En pantallas estrechas (móvil) la ventana ocupa casi todo el ancho.
	local camera = workspace.CurrentCamera
	local narrow = camera ~= nil and camera.ViewportSize.X < 800

	local frame = UI.Create("Frame", {
		Name = title .. "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = if narrow then UDim2.fromScale(0.96, 0.82) else UDim2.fromScale(0.62, 0.74),
		BackgroundColor3 = UI.Colors.Panel,
		Visible = false,
		ZIndex = 10,
		Parent = HUD.Gui,
	}, {
		UI.Corner(18),
		UI.Stroke(UI.Colors.Accent, 3),
		UI.Create("UISizeConstraint", { MinSize = Vector2.new(340, 320), MaxSize = Vector2.new(780, 580) }),
	})

	UI.Label({
		Text = title,
		Font = Enum.Font.FredokaOne,
		TextSize = 28,
		Size = UDim2.new(1, -70, 0, 50),
		Position = UDim2.fromOffset(16, 6),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 11,
		Parent = frame,
	})

	local content = UI.Create("Frame", {
		Position = UDim2.fromOffset(16, 62),
		Size = UDim2.new(1, -32, 1, -78),
		BackgroundTransparency = 1,
		ZIndex = 11,
		Parent = frame,
	})

	local panel = { Frame = frame, Content = content }

	function panel.Close()
		frame.Visible = false
	end

	function panel.Open()
		for _, other in ipairs(panels) do
			if other ~= panel then
				other.Frame.Visible = false
			end
		end
		frame.Visible = true
		if onOpen then
			onOpen()
		end
	end

	function panel.Toggle()
		if frame.Visible then
			panel.Close()
		else
			panel.Open()
		end
	end

	local close = UI.Button({
		Text = "X",
		Size = UDim2.fromOffset(40, 40),
		Position = UDim2.new(1, -52, 0, 10),
		BackgroundColor3 = UI.Colors.Bad,
		ZIndex = 12,
		Parent = frame,
	})
	close.Activated:Connect(panel.Close)

	table.insert(panels, panel)
	return panel
end

function HUD.Start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = UI.Create("ScreenGui", {
		Name = "PetRushHUD",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 5,
		Parent = playerGui,
	})
	HUD.Gui = gui

	build(gui)
	State.Subscribe(refresh)

	-- Cuenta atrás del evento (usa el reloj del servidor, no el del jugador).
	task.spawn(function()
		while gui.Parent do
			local status = Rewards.EventStatus(workspace:GetServerTimeNow())
			if status.Phase == "active" then
				eventLabel.Text = string.format(
					"🎄 Navidad: quedan %s · +%d%%",
					Rewards.FormatDuration(status.SecondsLeft),
					Rewards.Event.Bonus * 100
				)
			elseif status.Phase == "before" then
				eventLabel.Text = "🎄 Navidad en " .. Rewards.FormatDuration(status.SecondsLeft)
			else
				eventLabel.Text = "🎄 ¡Feliz Navidad!"
			end
			task.wait(20)
		end
	end)
end

return HUD
