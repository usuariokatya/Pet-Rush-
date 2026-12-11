-- Feedback.luau
-- Números flotantes, partículas, sonido, combo, subida de nivel y avisos.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local HUD = require(script.Parent.HUD)
local UI = require(script.Parent.UI)

local Feedback = {}

local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

-- Reproduce un sonido si hay un id configurado en Config.Sounds.
function Feedback.PlaySound(name: string)
	local id = Config.Sounds[name]
	if not id or id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = 0.6
	sound.Parent = SoundService
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	sound:Play()
	Debris:AddItem(sound, 5)
end

local function floatingNumber(kind: string, amount: number, position: Vector3, accent: Color3?)
	local color = if kind == "Coin" then UI.Colors.Coin else UI.Colors.Candy
	local icon = if kind == "Coin" then "$" else "🍬"

	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.5
	anchor.Position = position + Vector3.new(0, 1.5, 0)
	anchor.Parent = Workspace

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150, 44)
	gui.AlwaysOnTop = true
	gui.Adornee = anchor
	gui.Parent = anchor

	local label = UI.Label({
		Size = UDim2.fromScale(1, 1),
		Text = string.format("+%s %s", UI.Format(amount), icon),
		TextColor3 = color,
		TextSize = 28,
		Font = Enum.Font.FredokaOne,
		TextStrokeTransparency = 0.3,
		Parent = gui,
	})

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SPARKLE_TEXTURE
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.Speed = NumberRange.new(6, 12)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(0.7, 0)
	emitter.LightEmission = 0.6
	emitter.Parent = anchor
	emitter:Emit(10)

	-- Caramelo: chispas más grandes con el color del caramelo y un destello dorado.
	if kind == "Candy" then
		local candyColor = if typeof(accent) == "Color3" then accent else color
		local confetti = Instance.new("ParticleEmitter")
		confetti.Texture = SPARKLE_TEXTURE
		confetti.Rate = 0
		confetti.Lifetime = NumberRange.new(0.6, 1.1)
		confetti.Speed = NumberRange.new(8, 16)
		confetti.SpreadAngle = Vector2.new(180, 180)
		confetti.Acceleration = Vector3.new(0, -14, 0)
		confetti.Color = ColorSequence.new(candyColor, Color3.new(1, 1, 1))
		confetti.Size = NumberSequence.new(1.1, 0)
		confetti.LightEmission = 0.8
		confetti.Rotation = NumberRange.new(0, 360)
		confetti.RotSpeed = NumberRange.new(-180, 180)
		confetti.Parent = anchor
		confetti:Emit(22)
		local gold = Instance.new("ParticleEmitter")
		gold.Texture = SPARKLE_TEXTURE
		gold.Rate = 0
		gold.Lifetime = NumberRange.new(0.3, 0.6)
		gold.Speed = NumberRange.new(2, 5)
		gold.SpreadAngle = Vector2.new(180, 180)
		gold.Color = ColorSequence.new(Color3.fromRGB(255, 225, 120))
		gold.Size = NumberSequence.new(2.2, 0)
		gold.LightEmission = 1
		gold.Parent = anchor
		gold:Emit(4)
	end

	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(anchor, info, { Position = anchor.Position + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1.3)
end

function Feedback.Start()
	Remotes.Event("Feedback").OnClientEvent:Connect(function(info)
		if type(info) ~= "table" then
			return
		end
		floatingNumber(info.Kind, info.Amount, info.Position, info.Accent)
		Feedback.PlaySound(info.Kind)
		HUD.SetCombo(info.Combo, info.ComboMultiplier, info.ComboWindow)
	end)

	Remotes.Event("LevelUp").OnClientEvent:Connect(function(info)
		HUD.Banner(string.format("¡NIVEL %d!", info.Level))
		HUD.Toast(string.format("Recompensa de nivel: +%s monedas", UI.Format(info.RewardCoins)), "good")
		Feedback.PlaySound("LevelUp")
	end)

	Remotes.Event("Notify").OnClientEvent:Connect(function(text, kind)
		if type(text) == "string" then
			HUD.Toast(text, kind)
		end
	end)
end

return Feedback
