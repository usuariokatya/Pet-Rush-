-- DailyPanel.luau
-- Ventana "Diario": regalo diario con racha, ruleta gratuita, misiones del día, logros y evento.
-- Solo pide acciones al servidor (Engage); el servidor decide y entrega todo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Rewards = require(Shared:WaitForChild("Rewards"))

local State = require(script.Parent.State)
local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)

local DailyPanel = {}

local panel
local scroll: ScrollingFrame
local spinning = false
local spinText: string? = nil -- texto temporal mientras gira la ruleta

local function engage(action: string, arg: any?)
	local ok, result = pcall(function()
		return Remotes.Function("Engage"):InvokeServer(action, arg)
	end)
	if ok and type(result) == "table" then
		return result
	end
	return { ok = false, message = "No se pudo conectar con el servidor." }
end

local order = 0
local function nextOrder(): number
	order += 1
	return order
end

local function header(text: string)
	UI.Label({
		Text = text,
		TextSize = 20,
		Font = Enum.Font.FredokaOne,
		TextColor3 = UI.Colors.Coin,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -8, 0, 30),
		LayoutOrder = nextOrder(),
		ZIndex = 13,
		Parent = scroll,
	})
end

local function card(height: number): Frame
	return UI.Create("Frame", {
		Size = UDim2.new(1, -8, 0, height),
		BackgroundColor3 = UI.Colors.PanelLight,
		LayoutOrder = nextOrder(),
		ZIndex = 12,
		Parent = scroll,
	}, { UI.Corner(12) })
end

local function rewardText(reward): string
	local parts = {}
	if reward.Coins then
		table.insert(parts, UI.Format(reward.Coins) .. " monedas")
	end
	if reward.Candies then
		table.insert(parts, UI.Format(reward.Candies) .. "🍬")
	end
	if reward.XP then
		table.insert(parts, reward.XP .. " XP")
	end
	return table.concat(parts, " ")
end

-- Evento navideño con cuenta atrás ------------------------------------------------------------
local function renderEvent()
	local status = Rewards.EventStatus(workspace:GetServerTimeNow())
	local box = card(58)
	local text
	if status.Phase == "active" then
		text = string.format(
			"🎄 ¡Evento de Navidad! +%d%% de monedas y caramelos. Termina en %s.",
			Rewards.Event.Bonus * 100,
			Rewards.FormatDuration(status.SecondsLeft)
		)
	elseif status.Phase == "before" then
		text = "🎄 El evento de Navidad empieza en " .. Rewards.FormatDuration(status.SecondsLeft)
	else
		text = "🎄 ¡Feliz Navidad! El evento ha terminado. ¡Gracias por jugar!"
	end
	UI.Label({
		Text = text,
		TextSize = 15,
		TextWrapped = true,
		TextColor3 = UI.Colors.Good,
		Size = UDim2.new(1, -20, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		ZIndex = 13,
		Parent = box,
	})
end

-- Regalo diario ---------------------------------------------------------------------------------
local function renderDaily(data)
	header("🎁 Regalo diario")
	local box = card(150)

	local tiles = UI.Create("Frame", {
		Size = UDim2.new(1, -20, 0, 78),
		Position = UDim2.fromOffset(10, 8),
		BackgroundTransparency = 1,
		ZIndex = 13,
		Parent = box,
	}, { UI.List(Enum.FillDirection.Horizontal, 6) })

	local daily = data.Daily
	for i, reward in ipairs(Rewards.DailyCycle) do
		local isToday = i == daily.NextIndex and daily.CanClaim
		local done = (not daily.CanClaim and i == daily.CurrentIndex) or (i < daily.CurrentIndex and not daily.CanClaim)
		UI.Create("Frame", {
			Size = UDim2.new(1 / #Rewards.DailyCycle, -6, 1, 0),
			BackgroundColor3 = if isToday then UI.Colors.Accent else UI.Colors.Panel,
			LayoutOrder = i,
			ZIndex = 14,
			Parent = tiles,
		}, {
			UI.Corner(8),
			UI.Label({
				Text = string.format("Día %d\n%s%s", i, rewardText(reward), if done then "\nOK" else ""),
				TextSize = 11,
				TextWrapped = true,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 15,
			}),
		})
	end

	local button = UI.Button({
		Text = if daily.CanClaim then "🎁 Reclamar regalo" else "OK Vuelve mañana",
		Size = UDim2.new(0, 220, 0, 44),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		BackgroundColor3 = if daily.CanClaim then UI.Colors.Good else UI.Colors.Disabled,
		ZIndex = 14,
		Parent = box,
	})
	UI.Label({
		Text = string.format("Racha: %d día(s)", data.DailyStreak or 0),
		TextSize = 13,
		Font = Enum.Font.GothamMedium,
		TextColor3 = UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(150, 20),
		Position = UDim2.new(0, 12, 1, -30),
		ZIndex = 14,
		Parent = box,
	})
	if daily.CanClaim then
		button.Activated:Connect(function()
			local result = engage("ClaimDaily")
			HUD.Toast(result.message, if result.ok then "good" else "warn")
		end)
	end
end

-- Ruleta gratuita -----------------------------------------------------------------------------------
local function spinAnimation(finalIndex: number)
	spinning = true
	local n = #Rewards.Wheel
	local steps = 22 + finalIndex
	for step = 1, steps do
		spinText = "🎡 " .. Rewards.Wheel[(step - 1) % n + 1].Label
		if panel.Frame.Visible then
			DailyPanel.Render()
		end
		task.wait(0.04 + step * 0.006)
	end
	spinText = "🎡 " .. Rewards.Wheel[finalIndex].Label
	spinning = false
	DailyPanel.Render()
	task.delay(2.5, function()
		spinText = nil
		if panel.Frame.Visible then
			DailyPanel.Render()
		end
	end)
end

local function renderWheel(data)
	header("🎡 Ruleta diaria gratis")
	local box = card(118)

	local odds = {}
	for _, segment in ipairs(Rewards.Wheel) do
		table.insert(odds, string.format("%s %d%%", segment.Label, segment.Weight))
	end
	UI.Label({
		Text = spinText or "Una tirada gratis al día. Premios: " .. table.concat(odds, " · "),
		TextSize = if spinText then 24 else 12,
		Font = if spinText then Enum.Font.FredokaOne else Enum.Font.GothamMedium,
		TextColor3 = if spinText then UI.Colors.Coin else UI.Colors.Muted,
		TextWrapped = true,
		Size = UDim2.new(1, -20, 0, 60),
		Position = UDim2.fromOffset(10, 4),
		ZIndex = 13,
		Parent = box,
	})

	local canSpin = data.CanSpin and not spinning
	local button = UI.Button({
		Text = if data.CanSpin then "🎡 Girar gratis" else "OK Vuelve mañana",
		Size = UDim2.new(0, 220, 0, 40),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		BackgroundColor3 = if canSpin then UI.Colors.Good else UI.Colors.Disabled,
		ZIndex = 14,
		Parent = box,
	})
	if canSpin then
		button.Activated:Connect(function()
			if spinning then
				return
			end
			local result = engage("SpinWheel")
			if result.ok and result.index then
				task.spawn(spinAnimation, result.index)
				task.delay(2.2, function()
					HUD.Toast(result.message, "good")
				end)
			else
				HUD.Toast(result.message, "warn")
			end
		end)
	end
end

-- Misiones ----------------------------------------------------------------------------------------------
local function renderMissions(data)
	header("📋 Misiones de hoy")
	for index, mission in ipairs(data.Missions or {}) do
		local def = Rewards.MissionDef(mission.Id)
		if def then
			local box = card(62)
			UI.Label({
				Text = def.Name,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextSize = 16,
				Size = UDim2.new(1, -170, 0, 24),
				Position = UDim2.fromOffset(12, 6),
				ZIndex = 13,
				Parent = box,
			})
			local track = UI.Create("Frame", {
				Size = UDim2.new(1, -184, 0, 12),
				Position = UDim2.fromOffset(12, 38),
				BackgroundColor3 = UI.Colors.Panel,
				ZIndex = 13,
				Parent = box,
			}, { UI.Corner(6) })
			UI.Create("Frame", {
				Size = UDim2.fromScale(math.clamp(mission.Progress / def.Target, 0, 1), 1),
				BackgroundColor3 = UI.Colors.Xp,
				ZIndex = 14,
				Parent = track,
			}, { UI.Corner(6) })

			local complete = mission.Progress >= def.Target
			local text
			if mission.Claimed then
				text = "OK Hecha"
			elseif complete then
				text = "Reclamar " .. rewardText(def.Reward)
			else
				text = string.format("%d/%d · %s", mission.Progress, def.Target, rewardText(def.Reward))
			end
			local button = UI.Button({
				Text = text,
				TextSize = 13,
				TextWrapped = true,
				Size = UDim2.fromOffset(150, 44),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				BackgroundColor3 = if complete and not mission.Claimed then UI.Colors.Good else UI.Colors.Disabled,
				ZIndex = 14,
				Parent = box,
			})
			if complete and not mission.Claimed then
				button.Activated:Connect(function()
					local result = engage("ClaimMission", index)
					HUD.Toast(result.message, if result.ok then "good" else "warn")
				end)
			end
		end
	end
end

-- Logros ----------------------------------------------------------------------------------------------------
local function renderAchievements(data)
	local done = 0
	for _, def in ipairs(Rewards.Achievements) do
		if data.Achievements and data.Achievements[def.Id] then
			done += 1
		end
	end
	header(string.format("🏆 Logros (%d/%d)", done, #Rewards.Achievements))
	for _, def in ipairs(Rewards.Achievements) do
		local unlocked = data.Achievements and data.Achievements[def.Id] == true
		local box = card(46)
		UI.Label({
			Text = string.format("%s %s", if unlocked then "🏆" else "🔒", def.Name),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = 15,
			TextColor3 = if unlocked then UI.Colors.Coin else UI.Colors.Muted,
			Size = UDim2.new(0.5, 0, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			ZIndex = 13,
			Parent = box,
		})
		UI.Label({
			Text = def.Description,
			Font = Enum.Font.GothamMedium,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextSize = 12,
			TextColor3 = UI.Colors.Muted,
			TextWrapped = true,
			Size = UDim2.new(0.5, -20, 1, 0),
			Position = UDim2.new(0.5, 0, 0, 0),
			ZIndex = 13,
			Parent = box,
		})
	end
end

function DailyPanel.Render()
	local data = State.Data
	if not data or not panel then
		return
	end
	local previous = scroll.CanvasPosition
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	order = 0

	renderEvent()
	renderDaily(data)
	renderWheel(data)
	renderMissions(data)
	renderAchievements(data)

	task.defer(function()
		scroll.CanvasPosition = previous
	end)
end

function DailyPanel.Start()
	panel = HUD.CreatePanel("Diario", DailyPanel.Render)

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

	HUD.AddMenuButton("🎁 Diario", panel.Toggle)

	local queued = false
	State.Subscribe(function()
		if queued or not panel.Frame.Visible or spinning then
			return
		end
		queued = true
		task.delay(0.1, function()
			queued = false
			if panel.Frame.Visible then
				DailyPanel.Render()
			end
		end)
	end)
end

return DailyPanel
