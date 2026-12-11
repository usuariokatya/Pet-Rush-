-- PetsPanel.luau
-- Inventario de mascotas: equipar, guardar y vender copias.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local PetData = require(Shared:WaitForChild("PetData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Rewards = require(Shared:WaitForChild("Rewards"))

local State = require(script.Parent.State)
local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)

local PetsPanel = {}

local panel
local scroll: ScrollingFrame
local summary: TextLabel

local function act(action: string, petId: string)
	local ok, result = pcall(function()
		return Remotes.Function("PetAction"):InvokeServer(action, petId)
	end)
	if ok and type(result) == "table" then
		HUD.Toast(result.message, result.ok and "good" or "bad")
	else
		HUD.Toast("No se pudo conectar con el servidor.", "bad")
	end
end

local function countEquipped(equipped, petId: string): number
	local n = 0
	for _, id in ipairs(equipped) do
		if id == petId then
			n += 1
		end
	end
	return n
end

local function smallButton(parent: Instance, text: string, x: number, color: Color3, onClick: () -> ())
	local button = UI.Button({
		Text = text,
		TextSize = 14,
		Size = UDim2.fromOffset(82, 34),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, x, 0.5, 0),
		BackgroundColor3 = color,
		ZIndex = 13,
		Parent = parent,
	})
	button.Activated:Connect(onClick)
end

local function render()
	local data = State.Data
	if not data then
		return
	end

	summary.Text =
		string.format("Equipadas %d/%d   ·   Multiplicador x%.2f", #data.Equipped, data.MaxSlots, data.Multiplier)

	local previousPosition = scroll.CanvasPosition
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	-- Ordenar: rareza (mayor primero) y luego nombre.
	local owned = {}
	for petId in pairs(data.Pets) do
		if PetData.Pets[petId] then
			table.insert(owned, petId)
		end
	end
	table.sort(owned, function(a, b)
		local ra = PetData.Rarities[PetData.Pets[a].Rarity].Order
		local rb = PetData.Rarities[PetData.Pets[b].Rarity].Order
		if ra ~= rb then
			return ra > rb
		end
		return PetData.Pets[a].Name < PetData.Pets[b].Name
	end)

	for order, petId in ipairs(owned) do
		local pet = PetData.Pets[petId]
		local rarity = PetData.Rarities[pet.Rarity]
		local count = data.Pets[petId]
		local equippedCount = countEquipped(data.Equipped, petId)
		local level, levelXP, levelNeed = Rewards.PetLevel(data.PetXP and data.PetXP[petId])
		local bonusPercent = math.floor(rarity.Bonus * Rewards.PetBonusFactor(level) * 100 + 0.5)

		local frame = UI.Create("Frame", {
			Size = UDim2.new(1, -8, 0, 64),
			BackgroundColor3 = UI.Colors.PanelLight,
			LayoutOrder = order,
			ZIndex = 12,
			Parent = scroll,
		}, { UI.Corner(12), UI.Stroke(rarity.Color, 2, 0.3) })

		UI.Create("Frame", {
			Size = UDim2.fromOffset(40, 40),
			Position = UDim2.fromOffset(10, 12),
			BackgroundColor3 = pet.Color,
			ZIndex = 13,
			Parent = frame,
		}, { UI.Corner(20), UI.Stroke(rarity.Color, 3) })

		UI.Label({
			Text = pet.Name,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(60, 8),
			Size = UDim2.new(1, -330, 0, 24),
			ZIndex = 13,
			Parent = frame,
		})
		UI.Label({
			Text = string.format(
				"%s · Nv %d%s · +%d%% · x%d%s",
				rarity.Name,
				level,
				if levelNeed > 0 then string.format(" (%d/%d)", levelXP, levelNeed) else " (MAX)",
				bonusPercent,
				count,
				if pet.Exclusive then " · exclusiva" else ""
			),
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextColor3 = rarity.Color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(60, 34),
			Size = UDim2.new(1, -330, 0, 20),
			ZIndex = 13,
			Parent = frame,
		})

		local canEquip = count > equippedCount and #data.Equipped < data.MaxSlots
		local canSell = count > equippedCount

		smallButton(frame, "Vender", -8, canSell and UI.Colors.Warn or UI.Colors.Disabled, function()
			act("Sell", petId)
		end)
		smallButton(frame, "Quitar", -96, equippedCount > 0 and UI.Colors.PanelLight or UI.Colors.Disabled, function()
			act("Unequip", petId)
		end)
		smallButton(frame, "Equipar", -184, canEquip and UI.Colors.Good or UI.Colors.Disabled, function()
			act("Equip", petId)
		end)
	end

	task.defer(function()
		scroll.CanvasPosition = previousPosition
	end)
end

function PetsPanel.Start()
	panel = HUD.CreatePanel("Mascotas", render)

	summary = UI.Label({
		Size = UDim2.new(1, 0, 0, 28),
		TextSize = 16,
		TextColor3 = UI.Colors.Good,
		ZIndex = 12,
		Parent = panel.Content,
	})

	scroll = UI.Create("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(1, 0, 1, -36),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 12,
		Parent = panel.Content,
	}, { UI.List(Enum.FillDirection.Vertical, 8) })

	HUD.AddMenuButton("🐾 Mascotas", panel.Toggle)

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

return PetsPanel
