-- SettingsPanel.luau
-- Ajustes: música (sí/no y volumen), menú en pantalla, calidad de la nieve, cosméticos y ayuda corta.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Remotes = require(Shared:WaitForChild("Remotes"))

local State = require(script.Parent.State)
local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)
local Music = require(script.Parent.Music)
local Quality = require(script.Parent.Quality)

local SettingsPanel = {}

local panel
local scroll: ScrollingFrame

local HELP = {
	"🍬 Camina cerca de las monedas y los caramelos para recogerlos.",
	"Con las monedas abres huevos en la Tienda: ¡consigues mascotas!",
	"🐾 Equipa mascotas en el menú Mascotas: cada una te da un bonus.",
	"🎁 Entra cada día en Diario: regalo, ruleta gratis y misiones.",
	"Las zonas nuevas se desbloquean en la Tienda y dan más recompensas.",
}

local function row(order: number, title: string, subtitle: string): Frame
	local frame = UI.Create("Frame", {
		Size = UDim2.new(1, -8, 0, 64),
		BackgroundColor3 = UI.Colors.PanelLight,
		LayoutOrder = order,
		ZIndex = 12,
		Parent = scroll,
	}, { UI.Corner(12) })
	UI.Label({
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -240, 0, 24),
		ZIndex = 13,
		Parent = frame,
	})
	UI.Label({
		Text = subtitle,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Position = UDim2.fromOffset(12, 32),
		Size = UDim2.new(1, -240, 0, 28),
		ZIndex = 13,
		Parent = frame,
	})
	return frame
end

local function button(parent: Instance, text: string, x: number, width: number, color: Color3, onClick: () -> ())
	local b = UI.Button({
		Text = text,
		TextSize = 15,
		Size = UDim2.fromOffset(width, 40),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, x, 0.5, 0),
		BackgroundColor3 = color,
		ZIndex = 14,
		Parent = parent,
	})
	b.Activated:Connect(onClick)
	return b
end

local function toggleCosmetic(which: string)
	local ok, result = pcall(function()
		return Remotes.Function("Engage"):InvokeServer("ToggleCosmetic", which)
	end)
	if ok and type(result) == "table" then
		HUD.Toast(result.message, if result.ok then "good" else "warn")
	end
end

local function render()
	local data = State.Data
	if not scroll then
		return
	end
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local order = 0

	-- Música
	order += 1
	local music = row(order, "🎵 Música", Music.StatusText() .. ". Se silencia o se activa cuando quieras.")
	button(music, if Music.IsEnabled() then "Silenciar" else "Activar", -8, 100, UI.Colors.Accent, function()
		Music.Toggle()
		render()
	end)

	order += 1
	local volume =
		row(order, "🔊 Volumen", string.format("Música al %d%%", math.floor(Music.GetVolume() * 100 + 0.5)))
	button(volume, "+", -8, 56, UI.Colors.Good, function()
		Music.SetVolume(Music.GetVolume() + 0.1)
		render()
	end)
	button(volume, "-", -72, 56, UI.Colors.PanelLight, function()
		Music.SetVolume(Music.GetVolume() - 0.1)
		render()
	end)

	-- Menú en pantalla (esconder/mostrar botones y contadores; se recuerda entre sesiones)
	order += 1
	local menu = row(
		order,
		"Menú en pantalla",
		"Esconde los botones y contadores. Un botón pequeño a la derecha lo vuelve a mostrar."
	)
	button(menu, if HUD.IsHidden() then "Mostrar" else "Esconder", -8, 100, UI.Colors.PanelLight, function()
		HUD.SetHidden(not HUD.IsHidden(), true)
		render()
	end)

	-- Calidad de la nieve
	order += 1
	local current = Quality.Get()
	local quality = row(order, "Nieve", "Si va lento, baja la cantidad de nieve. Actual: " .. current)
	local nextLevel = "Auto"
	for i, level in ipairs(Quality.Levels) do
		if level.Id == current then
			nextLevel = Quality.Levels[i % #Quality.Levels + 1].Id
		end
	end
	button(quality, "Cambiar", -8, 100, UI.Colors.PanelLight, function()
		Quality.Set(nextLevel)
		render()
	end)

	-- Cosméticos (solo si los tiene)
	for _, item in ipairs({
		{ Key = "Trail", Pass = "GoldenTrail", Name = "Estela dorada" },
		{ Key = "Aura", Pass = "SnowAura", Name = "Aura de nieve" },
	}) do
		order += 1
		local owned = data and data.Passes and data.Passes[item.Pass] == true
		local active = owned and data.Cosmetics and data.Cosmetics[item.Key] ~= false
		local frame =
			row(order, item.Name, if owned then "Solo decoración." else "Se consigue en la Tienda (pestaña Robux).")
		button(
			frame,
			if not owned then "—" elseif active then "Quitar" else "Poner",
			-8,
			100,
			if owned then UI.Colors.PanelLight else UI.Colors.Disabled,
			function()
				if owned then
					toggleCosmetic(item.Key)
				end
			end
		)
	end

	-- Ayuda
	order += 1
	UI.Label({
		Text = "Cómo se juega",
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.FredokaOne,
		TextSize = 20,
		TextColor3 = UI.Colors.Coin,
		Size = UDim2.new(1, -8, 0, 30),
		LayoutOrder = order,
		ZIndex = 13,
		Parent = scroll,
	})
	for _, line in ipairs(HELP) do
		order += 1
		UI.Label({
			Text = line,
			Font = Enum.Font.GothamMedium,
			TextSize = 15,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -8, 0, 36),
			LayoutOrder = order,
			ZIndex = 13,
			Parent = scroll,
		})
	end
end

function SettingsPanel.Start()
	panel = HUD.CreatePanel("Ajustes", render)

	scroll = UI.Create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 12,
		Parent = panel.Content,
	}, { UI.List(Enum.FillDirection.Vertical, 8) })

	HUD.AddMenuButton("Ajustes", panel.Toggle)

	State.Subscribe(function()
		if panel.Frame.Visible then
			render()
		end
	end)
	Music.OnChange(function()
		if panel.Frame.Visible then
			render()
		end
	end)
end

return SettingsPanel
