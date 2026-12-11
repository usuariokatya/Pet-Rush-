-- MusicPanel.luau
-- Menú de música: canción actual, anterior / pausa / siguiente, volumen, silencio y lista para elegir canción.
-- Solo muestra las canciones que de verdad tienen un ID (los huecos libres de MusicTracks no aparecen).

local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)
local Music = require(script.Parent.Music)
local MusicTracks = require(game:GetService("ReplicatedStorage"):WaitForChild("PetRush"):WaitForChild("MusicTracks"))

local MusicPanel = {}

local panel
local scroll: ScrollingFrame

local function card(order: number, height: number): Frame
	return UI.Create("Frame", {
		Size = UDim2.new(1, -8, 0, height),
		BackgroundColor3 = UI.Colors.PanelLight,
		LayoutOrder = order,
		ZIndex = 12,
		Parent = scroll,
	}, { UI.Corner(12) })
end

local function smallButton(parent: Instance, text: string, x: number, width: number, color: Color3, onClick: () -> ())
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

local function render()
	if not scroll then
		return
	end
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local order = 0

	if Music.IsPending() then
		order += 1
		local info = card(order, 80)
		UI.Label({
			Text = "Todavía no hay canciones. Cuando se añadan, aparecerán aquí.",
			Font = Enum.Font.GothamMedium,
			TextSize = 15,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -24, 1, -16),
			ZIndex = 13,
			Parent = info,
		})
		return
	end

	-- Canción actual
	order += 1
	local now = card(order, 76)
	UI.Label({
		Text = "Sonando ahora",
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -24, 0, 16),
		ZIndex = 13,
		Parent = now,
	})
	UI.Label({
		Text = Music.CurrentName() or "-",
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 24),
		Size = UDim2.new(1, -24, 0, 28),
		ZIndex = 13,
		Parent = now,
	})
	UI.Label({
		Text = Music.StatusText(),
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 54),
		Size = UDim2.new(1, -24, 0, 16),
		ZIndex = 13,
		Parent = now,
	})

	-- Controles
	order += 1
	local controls = card(order, 60)
	smallButton(controls, "Siguiente", -8, 110, UI.Colors.Accent, function()
		Music.Next()
	end)
	smallButton(
		controls,
		if Music.IsEnabled() then "Silenciar" else "Activar",
		-126,
		110,
		if Music.IsEnabled() then UI.Colors.PanelLight else UI.Colors.Good,
		function()
			Music.Toggle()
		end
	)
	smallButton(controls, "Anterior", -244, 110, UI.Colors.Accent, function()
		Music.Previous()
	end)

	-- Volumen
	order += 1
	local volume = card(order, 60)
	UI.Label({
		Text = string.format("Volumen: %d%%", math.floor(Music.GetVolume() * 100 + 0.5)),
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -150, 1, 0),
		ZIndex = 13,
		Parent = volume,
	})
	smallButton(volume, "+", -8, 56, UI.Colors.Good, function()
		Music.SetVolume(Music.GetVolume() + 0.1)
	end)
	smallButton(volume, "-", -72, 56, UI.Colors.PanelLight, function()
		Music.SetVolume(Music.GetVolume() - 0.1)
	end)

	-- Estilos (categorias): Todas, Animada, Jazz, Relajada, Epica
	order += 1
	local styles = card(order, 92)
	UI.Label({
		Text = "Estilo",
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 4),
		Size = UDim2.new(1, -24, 0, 22),
		ZIndex = 13,
		Parent = styles,
	})
	local options = { { Id = "", Name = "Todas" } }
	for _, c in ipairs(MusicTracks.Categories) do
		table.insert(options, c)
	end
	local chipWidth = 1 / #options
	for i, option in ipairs(options) do
		local selected = Music.GetCategory() == option.Id
		local chip = UI.Button({
			Text = option.Name,
			TextSize = 14,
			Size = UDim2.new(chipWidth, -6, 0, 44),
			Position = UDim2.new(chipWidth * (i - 1), 3, 0, 36),
			BackgroundColor3 = if selected then UI.Colors.Good else UI.Colors.Accent,
			ZIndex = 14,
			Parent = styles,
		})
		chip.Activated:Connect(function()
			Music.SetCategory(option.Id)
		end)
	end

	-- Lista de canciones
	order += 1
	UI.Label({
		Text = "Canciones",
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -8, 0, 26),
		LayoutOrder = order,
		ZIndex = 13,
		Parent = scroll,
	})
	for _, track in ipairs(Music.CategoryTracks()) do
		order += 1
		local row = card(order, 48)
		local isCurrent = Music.CurrentKey() == track.Key
		UI.Label({
			Text = track.Name,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -140, 1, 0),
			ZIndex = 13,
			Parent = row,
		})
		smallButton(
			row,
			if isCurrent then "Sonando" else "Tocar",
			-8,
			112,
			if isCurrent then UI.Colors.Good else UI.Colors.Accent,
			function()
				if not isCurrent then
					Music.Select(track.Key)
				end
			end
		)
	end
end

function MusicPanel.Start()
	panel = HUD.CreatePanel("Música", render)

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

	HUD.AddMenuButton("🎵 Música", panel.Toggle)

	Music.OnChange(function()
		if panel.Frame.Visible then
			render()
		end
	end)
end

return MusicPanel
