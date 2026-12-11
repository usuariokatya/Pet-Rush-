-- CollectionPanel.luau
-- Colección (pokédex): todas las mascotas del juego, las descubiertas con su nivel y las
-- que faltan como "?". Una mascota vendida sigue contando como descubierta.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local PetData = require(Shared:WaitForChild("PetData"))
local Rewards = require(Shared:WaitForChild("Rewards"))

local State = require(script.Parent.State)
local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)

local CollectionPanel = {}

local panel
local scroll: ScrollingFrame
local counter: TextLabel

local function render()
	local data = State.Data
	if not data or not panel then
		return
	end
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local discovered = 0
	for i, petId in ipairs(PetData.PetOrder) do
		local pet = PetData.Pets[petId]
		local rarity = PetData.Rarities[pet.Rarity]
		local known = data.Discovered and data.Discovered[petId] == true
		if known then
			discovered += 1
		end
		local owned = data.Pets[petId] or 0
		local level = Rewards.PetLevel(data.PetXP and data.PetXP[petId])

		local tile = UI.Create("Frame", {
			BackgroundColor3 = UI.Colors.PanelLight,
			LayoutOrder = i,
			ZIndex = 12,
			Parent = scroll,
		}, { UI.Corner(12), UI.Stroke(if known then rarity.Color else UI.Colors.Disabled, 2, 0.1) })

		UI.Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 8),
			Size = UDim2.fromOffset(46, 46),
			BackgroundColor3 = if known then pet.Color else UI.Colors.Panel,
			ZIndex = 13,
			Parent = tile,
		}, { UI.Corner(23) })
		UI.Label({
			Text = if known then pet.Name else "???",
			TextSize = 13,
			TextWrapped = true,
			Size = UDim2.new(1, -6, 0, 32),
			Position = UDim2.fromOffset(3, 58),
			ZIndex = 13,
			Parent = tile,
		})
		local sub
		if known then
			sub = string.format(
				"%s%s",
				rarity.Name,
				if owned > 0 then string.format(" · Nv %d · x%d", level, owned) else " · (sin copia)"
			)
		else
			sub = "Sin descubrir"
		end
		if known and pet.Exclusive then
			sub ..= " · exclusiva"
		end
		UI.Label({
			Text = sub,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextColor3 = if known then rarity.Color else UI.Colors.Muted,
			TextWrapped = true,
			Size = UDim2.new(1, -6, 0, 28),
			Position = UDim2.fromOffset(3, 92),
			ZIndex = 13,
			Parent = tile,
		})
	end
	counter.Text = string.format("Descubiertas: %d / %d", discovered, #PetData.PetOrder)
end

function CollectionPanel.Start()
	panel = HUD.CreatePanel("Colección", render)

	counter = UI.Label({
		Text = "",
		TextSize = 16,
		TextColor3 = UI.Colors.Coin,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 24),
		ZIndex = 12,
		Parent = panel.Content,
	})

	scroll = UI.Create("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 1, -30),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 12,
		Parent = panel.Content,
	}, {
		UI.Create("UIGridLayout", {
			CellSize = UDim2.fromOffset(112, 124),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	HUD.AddMenuButton("📖 Colección", panel.Toggle)

	local queued = false
	State.Subscribe(function()
		if queued or not panel.Frame.Visible then
			return
		end
		queued = true
		task.delay(0.1, function()
			queued = false
			if panel.Frame.Visible then
				render()
			end
		end)
	end)
end

return CollectionPanel
