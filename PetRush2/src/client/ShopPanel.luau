-- ShopPanel.luau
-- Tienda: huevos, mejoras (con slots) y zonas. Solo pide compras; el servidor valida.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local PetData = require(Shared:WaitForChild("PetData"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local State = require(script.Parent.State)
local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)

local ShopPanel = {}

local TABS = {
	{ Id = "Eggs", Text = "🥚 Huevos" },
	{ Id = "Upgrades", Text = "⚡ Mejoras" },
	{ Id = "Zones", Text = "🗺 Zonas" },
}

local currentTab = "Eggs"
local panel
local scroll: ScrollingFrame
local tabButtons = {}

local function buy(kind: string, id: string?)
	local ok, result = pcall(function()
		return Remotes.Function("Purchase"):InvokeServer(kind, id)
	end)
	if ok and type(result) == "table" then
		HUD.Toast(result.message, result.ok and "good" or "bad")
	else
		HUD.Toast("No se pudo conectar con el servidor.", "bad")
	end
end

local function row(
	order: number,
	icon: string,
	title: string,
	subtitle: string,
	buttonText: string,
	enabled: boolean,
	onClick: (() -> ())?
)
	local frame = UI.Create("Frame", {
		Size = UDim2.new(1, -8, 0, 76),
		BackgroundColor3 = UI.Colors.PanelLight,
		LayoutOrder = order,
		ZIndex = 12,
		Parent = scroll,
	}, { UI.Corner(12) })

	UI.Label({
		Text = icon,
		TextSize = 34,
		Size = UDim2.new(0, 56, 1, 0),
		ZIndex = 13,
		Parent = frame,
	})
	UI.Label({
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(60, 8),
		Size = UDim2.new(1, -220, 0, 24),
		ZIndex = 13,
		Parent = frame,
	})
	UI.Label({
		Text = subtitle,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Position = UDim2.fromOffset(60, 34),
		Size = UDim2.new(1, -220, 0, 38),
		ZIndex = 13,
		Parent = frame,
	})

	local button = UI.Button({
		Text = buttonText,
		TextSize = 16,
		Size = UDim2.fromOffset(140, 46),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		BackgroundColor3 = enabled and UI.Colors.Accent or UI.Colors.Disabled,
		ZIndex = 13,
		Parent = frame,
	})
	if onClick then
		button.Activated:Connect(onClick)
	end
end

local function renderEggs(data)
	for i, eggId in ipairs(PetData.EggOrder) do
		local egg = PetData.Eggs[eggId]
		local odds = {}
		for _, rarityId in ipairs(PetData.RarityOrder) do
			local weight = egg.Weights[rarityId]
			if weight then
				table.insert(odds, string.format("%s %d%%", PetData.Rarities[rarityId].Name, weight))
			end
		end
		row(
			i,
			egg.Icon,
			egg.Name,
			table.concat(odds, " · "),
			"🪙 " .. UI.Format(egg.Cost),
			data.Coins >= egg.Cost,
			function()
				buy("Egg", eggId)
			end
		)
	end
end

local function renderUpgrades(data)
	local order = 0
	for _, upgradeId in ipairs(Config.UpgradeOrder) do
		order += 1
		local def = Config.Upgrades[upgradeId]
		local level = data.Upgrades[upgradeId] or 0
		local maxed = level >= def.MaxLevel
		local cost = Config.UpgradeCost(upgradeId, level)
		row(
			order,
			def.Icon,
			string.format("%s  (%d/%d)", def.Name, level, def.MaxLevel),
			def.Description,
			maxed and "MÁXIMO" or ("🍬 " .. UI.Format(cost)),
			not maxed and data.Candies >= cost,
			if maxed
				then nil
				else function()
					buy("Upgrade", upgradeId)
				end
		)
	end

	order += 1
	local nextSlot = data.ExtraSlots + 1
	local slotsMaxed = data.ExtraSlots >= Config.Slots.MaxExtra
	local slotCost = Config.Slots.ExtraCosts[nextSlot] or 0
	row(
		order,
		"🐾",
		string.format("Slot de mascota  (%d/%d)", data.ExtraSlots, Config.Slots.MaxExtra),
		string.format("Equipa una mascota más. Ahora: %d slots.", data.MaxSlots),
		slotsMaxed and "MÁXIMO" or ("🪙 " .. UI.Format(slotCost)),
		not slotsMaxed and data.Coins >= slotCost,
		if slotsMaxed
			then nil
			else function()
				buy("Slot", nil)
			end
	)
end

local function renderZones(data)
	for i, zone in ipairs(Config.Zones) do
		local unlocked = data.Zones[zone.Id] == true
		local subtitle = string.format("Recompensas x%s", tostring(zone.Multiplier))
		if zone.RequiredLevel > 1 then
			subtitle ..= string.format(" · Nivel %d", zone.RequiredLevel)
		end

		local buttonText
		local enabled
		local onClick = nil
		if unlocked then
			buttonText = "✔ Tuya"
			enabled = false
		else
			buttonText = "🪙 " .. UI.Format(zone.Cost)
			enabled = data.Level >= zone.RequiredLevel and data.Coins >= zone.Cost
			onClick = function()
				buy("Zone", zone.Id)
			end
		end
		row(i, "🗺", zone.Name, subtitle, buttonText, enabled, onClick)
	end
end

local function render()
	local data = State.Data
	if not data then
		return
	end

	local previousPosition = scroll.CanvasPosition
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	if currentTab == "Eggs" then
		renderEggs(data)
	elseif currentTab == "Upgrades" then
		renderUpgrades(data)
	else
		renderZones(data)
	end

	for tabId, button in pairs(tabButtons) do
		button.BackgroundColor3 = if tabId == currentTab then UI.Colors.Accent else UI.Colors.PanelLight
	end

	task.defer(function()
		scroll.CanvasPosition = previousPosition
	end)
end

function ShopPanel.Start()
	panel = HUD.CreatePanel("Tienda", render)

	local tabs = UI.Create("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = panel.Content,
	}, { UI.List(Enum.FillDirection.Horizontal, 8) })

	for i, tab in ipairs(TABS) do
		local button = UI.Button({
			Text = tab.Text,
			Size = UDim2.new(0.32, 0, 1, 0),
			TextSize = 16,
			LayoutOrder = i,
			ZIndex = 13,
			Parent = tabs,
		})
		button.Activated:Connect(function()
			currentTab = tab.Id
			render()
		end)
		tabButtons[tab.Id] = button
	end

	scroll = UI.Create("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 0, 1, -48),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 12,
		Parent = panel.Content,
	}, { UI.List(Enum.FillDirection.Vertical, 8) })

	HUD.AddMenuButton("🛒 Tienda", panel.Toggle)

	-- Redibujar (con un pequeño margen) cuando cambian los datos y el panel está abierto.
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

return ShopPanel
