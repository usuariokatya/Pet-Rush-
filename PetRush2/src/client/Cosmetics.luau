-- Cosmetics.luau
-- Dibuja las estelas y auras de los Game Passes cosméticos para TODOS los jugadores.
-- El servidor publica los atributos "CosmeticTrail" y "CosmeticAura" en cada jugador;
-- aquí solo se muestran. Son decoración: no cambian nada de la jugabilidad.

local Players = game:GetService("Players")

local Cosmetics = {}

local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local GOLD = Color3.fromRGB(255, 200, 72)
local SNOW = Color3.fromRGB(244, 248, 255)

local TRAIL_NAME = "PetRushTrail"
local AURA_NAME = "PetRushAura"

local function clear(character: Model, name: string)
	for _, child in ipairs(character:GetDescendants()) do
		if child.Name == name then
			child:Destroy()
		end
	end
end

local function applyTrail(character: Model, enabled: boolean)
	clear(character, TRAIL_NAME)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not enabled or not root then
		return
	end

	local top = Instance.new("Attachment")
	top.Name = TRAIL_NAME
	top.Position = Vector3.new(0, 0.9, 0)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Name = TRAIL_NAME
	bottom.Position = Vector3.new(0, -2.2, 0)
	bottom.Parent = root

	local trail = Instance.new("Trail")
	trail.Name = TRAIL_NAME
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Lifetime = 0.7
	trail.MinLength = 0.1
	trail.LightEmission = 0.8
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(GOLD, Color3.fromRGB(255, 120, 60))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Parent = root
end

local function applyAura(character: Model, enabled: boolean)
	clear(character, AURA_NAME)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not enabled or not root then
		return
	end

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = AURA_NAME
	emitter.Texture = SPARKLES
	emitter.Color = ColorSequence.new(SNOW)
	emitter.LightEmission = 0.5
	emitter.Rate = 14
	emitter.Lifetime = NumberRange.new(1.4, 2.2)
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-60, 60)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.3, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = root
end

local function refresh(player: Player)
	local character = player.Character
	if not character then
		return
	end
	applyTrail(character, player:GetAttribute("CosmeticTrail") == true)
	applyAura(character, player:GetAttribute("CosmeticAura") == true)
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("CosmeticTrail"):Connect(function()
		refresh(player)
	end)
	player:GetAttributeChangedSignal("CosmeticAura"):Connect(function()
		refresh(player)
	end)
	player.CharacterAdded:Connect(function(character)
		-- Espera a que exista la raíz del personaje antes de colgar los efectos.
		character:WaitForChild("HumanoidRootPart", 10)
		refresh(player)
	end)
	refresh(player)
end

function Cosmetics.Start()
	for _, player in ipairs(Players:GetPlayers()) do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
end

return Cosmetics
