-- ShopPanel.luau
-- Tienda: huevos, mejoras (con slots) y zonas. Solo pide compras; el servidor valida.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local PetData = require(Shared:WaitForChild("PetData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Monetization = require(Shared:WaitForChild("Monetization"))

local State = require(script.Parent.State)
local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)

local ShopPanel = {}

local TABS = {
	{ Id = "Eggs", Text = "🥚 Huevos" },
	{ Id = "Upgrades", Text = "⚡ Mejoras" },
	{ Id = "Zones", Text = "🗺 Zonas" },
	{ Id = "Robux", Text = "💎 Robux" },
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
	onClick: (() -> ())?,
	onInfo: (() -> ())?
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
	if onInfo then
		local info = UI.Button({
			Text = "ℹ Info",
			TextSize = 13,
			Size = UDim2.fromOffset(60, 22),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -160, 0, 6),
			BackgroundColor3 = UI.Colors.PanelLight,
			ZIndex = 14,
			Parent = frame,
		})
		info.Activated:Connect(onInfo)
	end
end

local function percentText(value: number): string
	local text = string.format("%.2f", value)
	text = string.gsub(text, "0+$", "")
	text = string.gsub(text, "%.$", "")
	return text .. "%"
end

-- Ventana con TODAS las mascotas posibles de un huevo y su probabilidad exacta.
local function showOdds(eggId: string, luck: number)
	local egg = PetData.Eggs[eggId]
	local overlay = UI.Create("Frame", {
		Name = "OddsPopup",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		ZIndex = 40,
		Active = true,
		Parent = panel.Frame,
	}, { UI.Corner(18) })

	local box = UI.Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.9, 0, 0.88, 0),
		BackgroundColor3 = UI.Colors.Panel,
		ZIndex = 41,
		Parent = overlay,
	}, { UI.Corner(14), UI.Stroke(UI.Colors.Accent, 2) })

	UI.Label({
		Text = egg.Icon .. " " .. egg.Name .. " · probabilidades",
		TextSize = 22,
		Size = UDim2.new(1, -60, 0, 40),
		Position = UDim2.fromOffset(12, 4),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 42,
		Parent = box,
	})
	local note = if luck > 1 then "Con tu Suerte Navideña activa." else "Sin bonificaciones."
	UI.Label({
		Text = note .. " Los porcentajes suman exactamente 100%.",
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -24, 0, 20),
		Position = UDim2.fromOffset(12, 42),
		ZIndex = 42,
		Parent = box,
	})

	local list = UI.Create("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 68),
		Size = UDim2.new(1, -24, 1, -80),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 42,
		Parent = box,
	}, { UI.List(Enum.FillDirection.Vertical, 4) })

	local order = 0
	for _, row in ipairs(PetData.OddsTable(eggId, luck)) do
		order += 1
		local rarity = PetData.Rarities[row.Rarity]
		UI.Label({
			Text = string.format("%s — %s", rarity.Name, percentText(row.Percent)),
			TextColor3 = rarity.Color,
			TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, 24),
			LayoutOrder = order,
			ZIndex = 43,
			Parent = list,
		})
		for _, pet in ipairs(row.Pets) do
			order += 1
			UI.Label({
				Text = string.format("     %s: %s", PetData.Pets[pet.PetId].Name, percentText(pet.Percent)),
				Font = Enum.Font.GothamMedium,
				TextSize = 14,
				TextColor3 = UI.Colors.Muted,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, 0, 0, 18),
				LayoutOrder = order,
				ZIndex = 43,
				Parent = list,
			})
		end
	end

	local close = UI.Button({
		Text = "✕",
		Size = UDim2.fromOffset(36, 36),
		Position = UDim2.new(1, -46, 0, 6),
		BackgroundColor3 = UI.Colors.Bad,
		ZIndex = 44,
		Parent = box,
	})
	close.Activated:Connect(function()
		overlay:Destroy()
	end)
end

local function renderEggs(data)
	local luck = data.Luck or 1
	for i, eggId in ipairs(PetData.EggOrder) do
		local egg = PetData.Eggs[eggId]
		local odds = {}
		for _, row in ipairs(PetData.OddsTable(eggId, luck)) do
			table.insert(odds, string.format("%s %s", PetData.Rarities[row.Rarity].Name, percentText(row.Percent)))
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
			end,
			function()
				showOdds(eggId, luck)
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

local function robuxRow(order: number, def, owned: boolean, configured: boolean, openPurchase: () -> ())
	local buttonText = if owned then "✔ Tuyo" elseif configured then "Comprar" else "Próximamente"
	row(
		order,
		def.Icon,
		def.Name,
		def.Description,
		buttonText,
		configured and not owned,
		if configured and not owned then openPurchase else nil
	)
end

local function renderRobux(data)
	local order = 0
	for _, key in ipairs(Monetization.PassOrder) do
		local def = Monetization.Passes[key]
		-- La suerte modifica probabilidades: se oculta donde Roblox restringe los objetos aleatorios de pago.
		if not (def.AffectsOdds and data.PaidRandomRestricted) then
			order += 1
			robuxRow(order, def, data.Passes[key] == true, Monetization.IsConfigured(def.PassId), function()
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, def.PassId)
			end)
		end
	end
	for _, key in ipairs(Monetization.ProductOrder) do
		local def = Monetization.Products[key]
		order += 1
		robuxRow(order, def, false, Monetization.IsConfigured(def.ProductId), function()
			MarketplaceService:PromptProductPurchase(Players.LocalPlayer, def.ProductId)
		end)
	end
	order += 1
	UI.Label({
		Text = "Todo lo de esta pestaña es opcional: el juego completo se puede disfrutar gratis. Los huevos solo se compran con monedas del juego.",
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = UI.Colors.Muted,
		TextWrapped = true,
		Size = UDim2.new(1, -8, 0, 44),
		LayoutOrder = order,
		ZIndex = 13,
		Parent = scroll,
	})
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
	elseif currentTab == "Robux" then
		renderRobux(data)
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
			Size = UDim2.new(0.24, 0, 1, 0),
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
