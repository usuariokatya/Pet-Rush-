-- Hatch.luau
-- Ventana que enseña la mascota obtenida al abrir un huevo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local PetData = require(Shared:WaitForChild("PetData"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Feedback = require(script.Parent.Feedback)
local HUD = require(script.Parent.HUD)
local PetView = require(script.Parent.PetView)
local UI = require(script.Parent.UI)

local Hatch = {}

local token = 0
local popup: Frame? = nil

local function close()
	if popup then
		popup:Destroy()
		popup = nil
	end
end

local function show(info)
	local pet = PetData.Pets[info.PetId]
	local egg = PetData.Eggs[info.EggId]
	if not pet or not egg then
		return
	end
	local rarity = PetData.Rarities[pet.Rarity]

	close()
	token += 1
	local myToken = token

	local frame = UI.Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 320),
		BackgroundColor3 = UI.Colors.Panel,
		ZIndex = 50,
		Parent = HUD.Gui,
	}, { UI.Corner(20), UI.Stroke(rarity.Color, 4) })
	popup = frame

	UI.Label({
		Text = egg.Name,
		TextSize = 16,
		TextColor3 = UI.Colors.Muted,
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromOffset(0, 12),
		ZIndex = 51,
		Parent = frame,
	})

	-- Mascota: modelo 3D si está disponible; si no, el círculo de color de siempre (sin recuadros en blanco).
	local view = PetView.Create(frame, info.PetId, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 130),
		Size = UDim2.fromOffset(20, 20),
		ZIndex = 51,
	})
	TweenService:Create(
		view,
		TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromOffset(130, 130) }
	):Play()

	UI.Label({
		Text = pet.Name,
		Font = Enum.Font.FredokaOne,
		TextSize = 30,
		Size = UDim2.new(1, -20, 0, 36),
		Position = UDim2.fromOffset(10, 206),
		ZIndex = 51,
		Parent = frame,
	})
	UI.Label({
		Text = string.format("%s · +%d%%", rarity.Name, math.floor(rarity.Bonus * 100 + 0.5)),
		TextSize = 18,
		TextColor3 = rarity.Color,
		Size = UDim2.new(1, -20, 0, 24),
		Position = UDim2.fromOffset(10, 244),
		ZIndex = 51,
		Parent = frame,
	})
	UI.Label({
		Text = if info.IsNew then "¡NUEVA!" else "Ya la tenías (copia extra)",
		TextSize = 14,
		TextColor3 = if info.IsNew then UI.Colors.Good else UI.Colors.Muted,
		Size = UDim2.new(1, -20, 0, 20),
		Position = UDim2.fromOffset(10, 274),
		ZIndex = 51,
		Parent = frame,
	})

	local button = UI.Create("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 55,
		Parent = frame,
	})
	button.Activated:Connect(close)

	Feedback.PlaySound("Hatch")

	task.delay(4, function()
		if myToken == token then
			close()
		end
	end)
end

function Hatch.Start()
	Remotes.Event("HatchResult").OnClientEvent:Connect(function(info)
		if type(info) == "table" then
			show(info)
		end
	end)
end

return Hatch
