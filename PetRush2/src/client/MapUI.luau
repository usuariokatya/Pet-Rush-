-- MapUI.luau (cliente)
-- Interfaz de las funciones del mapa. Solo MUESTRA datos; no decide nada:
--   * Cuenta atrás del boost activo (atributos BoostMult / BoostUntil del jugador, reloj del servidor).
--   * Marcador del parkour (atributos ParkourStage / ParkourBest).
--   * Ventana "Ranking" con tres pestañas, leídas de ReplicatedStorage.PetRushBoards (JSON del servidor).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))
local Boards = require(Shared:WaitForChild("Boards"))

local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)

local MapUI = {}

local player = Players.LocalPlayer
local CFG = MapFeatures.Boards

local panel
local listFrame: ScrollingFrame
local statusLabel: TextLabel
local tabButtons: { [string]: TextButton } = {}
local currentBoard = CFG.Order[1]
local boardsFolder: Folder?

local function decode(board: string)
	if not boardsFolder then
		return {}
	end
	local value = boardsFolder:FindFirstChild(board)
	if not value or not value:IsA("StringValue") then
		return {}
	end
	local ok, result = pcall(function()
		return HttpService:JSONDecode(value.Value)
	end)
	if ok and type(result) == "table" then
		return result
	end
	return {}
end

local function formatValue(board: string, value: number): string
	if board == "Time" then
		return Boards.FormatTime(value)
	elseif board == "Tower" then
		return Boards.FormatTower(value)
	elseif board == "Parkour" then
		return "piso " .. Boards.FormatNumber(value)
	end
	return Boards.FormatNumber(value)
end

local function renderBoard()
	for _, child in ipairs(listFrame:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for board, button in pairs(tabButtons) do
		button.BackgroundColor3 = if board == currentBoard then UI.Colors.Accent else UI.Colors.PanelLight
	end
	local entries = decode(currentBoard)
	statusLabel.Text = if #entries == 0 then "Todavía no hay nadie en este ranking. ¡Sé el primero!" else ""
	for index, entry in ipairs(entries) do
		local isMe = entry.UserId == player.UserId
		local row = UI.Create("Frame", {
			Size = UDim2.new(1, -8, 0, 40),
			BackgroundColor3 = if isMe then UI.Colors.Accent else UI.Colors.PanelLight,
			LayoutOrder = index,
			ZIndex = 12,
			Parent = listFrame,
		}, { UI.Corner(10) })
		UI.Label({
			Text = "#" .. index,
			TextSize = 18,
			Font = Enum.Font.FredokaOne,
			TextColor3 = if index <= 3 then UI.Colors.Coin else UI.Colors.Text,
			Size = UDim2.fromOffset(52, 40),
			Position = UDim2.fromOffset(6, 0),
			ZIndex = 13,
			Parent = row,
		})
		UI.Label({
			Text = tostring(entry.Name),
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(0.5, -60, 1, 0),
			Position = UDim2.fromOffset(60, 0),
			ZIndex = 13,
			Parent = row,
		})
		UI.Label({
			Text = formatValue(currentBoard, tonumber(entry.Value) or 0),
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Right,
			Size = UDim2.new(0.4, -10, 1, 0),
			Position = UDim2.new(0.6, 0, 0, 0),
			ZIndex = 13,
			Parent = row,
		})
	end
end

local function buildPanel()
	panel = HUD.CreatePanel("Ranking", renderBoard)
	local content = panel.Content

	local tabs = UI.Create("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = content,
	}, { UI.List(Enum.FillDirection.Horizontal, 8) })
	for index, board in ipairs(CFG.Order) do
		local button = UI.Button({
			Text = CFG.Titles[board],
			TextSize = 15,
			TextWrapped = true,
			Size = UDim2.new(1 / #CFG.Order, -6, 1, 0),
			LayoutOrder = index,
			ZIndex = 13,
			Parent = tabs,
		})
		button.Activated:Connect(function()
			currentBoard = board
			renderBoard()
		end)
		tabButtons[board] = button
	end

	statusLabel = UI.Label({
		Text = "",
		TextSize = 15,
		TextWrapped = true,
		TextColor3 = UI.Colors.Muted,
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.fromOffset(0, 50),
		ZIndex = 12,
		Parent = content,
	})

	listFrame = UI.Create("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 78),
		Size = UDim2.new(1, 0, 1, -78),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 12,
		Parent = content,
	}, { UI.List(Enum.FillDirection.Vertical, 6) })

	HUD.AddMenuButton("🏆 Ranking", panel.Toggle)
end

local function buildLabels(gui: ScreenGui)
	local boost = UI.Label({
		Name = "BoostLabel",
		Text = "",
		TextSize = 20,
		Font = Enum.Font.FredokaOne,
		TextColor3 = UI.Colors.Good,
		BackgroundColor3 = UI.Colors.Panel,
		BackgroundTransparency = 0.25,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 108),
		Size = UDim2.fromOffset(250, 34),
		Visible = false,
		ZIndex = 6,
		Parent = gui,
	})
	UI.Corner(12).Parent = boost
	HUD.Register("BoostLabel", boost)

	local parkour = UI.Label({
		Name = "ParkourLabel",
		Text = "",
		TextSize = 16,
		BackgroundColor3 = UI.Colors.Panel,
		BackgroundTransparency = 0.25,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(190, 34),
		Visible = false,
		ZIndex = 6,
		Parent = gui,
	})
	UI.Corner(12).Parent = parkour
	HUD.Register("ParkourLabel", parkour)

	task.spawn(function()
		while gui.Parent do
			local mult = player:GetAttribute("BoostMult")
			local untilAt = player:GetAttribute("BoostUntil")
			local left = if type(untilAt) == "number" then untilAt - workspace:GetServerTimeNow() else 0
			if type(mult) == "number" and left > 0 then
				boost.Text = string.format("Puntos x%d · %ds", mult, math.ceil(left))
				HUD.Show("BoostLabel", true)
			else
				HUD.Show("BoostLabel", false)
			end

			local stage = player:GetAttribute("ParkourStage")
			local best = player:GetAttribute("ParkourBest")
			if type(stage) == "number" and stage > 0 then
				parkour.Text = string.format("Parkour: piso %d (mejor %d)", stage, type(best) == "number" and best or 0)
				HUD.Show("ParkourLabel", true)
			else
				HUD.Show("ParkourLabel", false)
			end
			task.wait(0.3)
		end
	end)
end

function MapUI.Start()
	boardsFolder = ReplicatedStorage:WaitForChild("PetRushBoards", 15) :: Folder?
	if not boardsFolder then
		warn("[PetRush] cliente: no existe PetRushBoards; el ranking saldra vacio")
	else
		for _, board in ipairs(CFG.Order) do
			local value = boardsFolder:WaitForChild(board, 5)
			if value and value:IsA("StringValue") then
				value:GetPropertyChangedSignal("Value"):Connect(function()
					if panel and panel.Frame.Visible then
						renderBoard()
					end
				end)
			end
		end
	end
	buildPanel()
	if HUD.Gui then
		buildLabels(HUD.Gui)
	end
end

return MapUI
