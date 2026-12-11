-- Interactables.luau (servidor)
-- Objetos del mapa con ProximityPrompt: cofre, buzón, pozo de los deseos y huevos escondidos.
-- TODO se valida aquí: el cliente solo ve el aviso "Pulsa E / toca". El servidor comprueba:
--   * que el jugador está de verdad cerca (distancia a su personaje),
--   * el cooldown por jugador (guardado en su perfil, sobrevive a salir y volver a entrar),
--   * que sus datos estén cargados, y calcula él mismo el premio.
-- Los premios son gratis y no dependen de ninguna compra.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local Boosts = require(script.Parent.Boosts)

local Interactables = {}

local rng = Random.new()
local lastTry: { [Player]: number } = {}
local MAX_DISTANCE_EXTRA = 8 -- margen sobre MaxActivationDistance por el retraso de red

local function notify(player: Player, text: string, kind: string?)
	Remotes.Event("Notify"):FireClient(player, text, kind or "good")
end

local function minutesText(seconds: number): string
	local minutes = math.ceil(seconds / 60)
	if minutes <= 1 then
		return "menos de un minuto"
	end
	return string.format("%d minutos", minutes)
end

-- Comprueba que el jugador está cerca del objeto y no va demasiado rápido pulsando.
local function validate(player: Player, base: BasePart, maxDistance: number): any
	local data = PlayerData.Get(player)
	if not data or not PlayerData.IsReady(player) or not data.World then
		return nil
	end
	local t = os.clock()
	if t - (lastTry[player] or 0) < 0.8 then
		return nil
	end
	lastTry[player] = t
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return nil
	end
	if (hrp.Position - base.Position).Magnitude > maxDistance + MAX_DISTANCE_EXTRA then
		return nil
	end
	return data
end

-- Lo usa server/Juegos.luau para los interactivos nuevos (misma comprobacion de cercania y ritmo).
Interactables.Validate = validate

local function giveReward(player: Player, reward)
	if reward.Coins and reward.Coins > 0 then
		Economy.Add(player, "Coins", reward.Coins)
	end
	if reward.Candies and reward.Candies > 0 then
		Economy.Add(player, "Candies", reward.Candies)
	end
end

local function rewardText(reward): string
	local parts = {}
	if reward.Coins and reward.Coins > 0 then
		table.insert(parts, string.format("+%d monedas", reward.Coins))
	end
	if reward.Candies and reward.Candies > 0 then
		table.insert(parts, string.format("+%d caramelos", reward.Candies))
	end
	return table.concat(parts, " y ")
end

-- Construcción de los objetos ------------------------------------------------------------------------------

local function part(
	parent: Instance,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = true
	p.CastShadow = false
	p.Parent = parent
	return p
end

local RED = Color3.fromRGB(200, 34, 46)
local GOLD = Color3.fromRGB(255, 205, 60)
local WOOD = Color3.fromRGB(120, 78, 44)
local STONE = Color3.fromRGB(150, 156, 170)
local WHITE = Color3.fromRGB(244, 248, 255)

-- Cada constructor devuelve la pieza BASE (la que lleva el ProximityPrompt) y la altura para el cartel.
local builders = {}

function builders.Chest(model: Model, pos: Vector3)
	local base = part(
		model,
		"Base",
		Enum.PartType.Block,
		Vector3.new(4, 2.4, 2.8),
		CFrame.new(pos + Vector3.new(0, 1.2, 0)),
		RED
	)
	part(
		model,
		"Lid",
		Enum.PartType.Block,
		Vector3.new(4.2, 0.9, 3),
		CFrame.new(pos + Vector3.new(0, 2.7, 0)),
		Color3.fromRGB(160, 24, 36)
	)
	part(
		model,
		"BandA",
		Enum.PartType.Block,
		Vector3.new(0.5, 3.4, 3.1),
		CFrame.new(pos + Vector3.new(-1.2, 1.7, 0)),
		GOLD,
		Enum.Material.Metal
	)
	part(
		model,
		"BandB",
		Enum.PartType.Block,
		Vector3.new(0.5, 3.4, 3.1),
		CFrame.new(pos + Vector3.new(1.2, 1.7, 0)),
		GOLD,
		Enum.Material.Metal
	)
	part(
		model,
		"Lock",
		Enum.PartType.Block,
		Vector3.new(0.7, 0.9, 0.3),
		CFrame.new(pos + Vector3.new(0, 2.3, -1.55)),
		GOLD,
		Enum.Material.Neon
	)
	return base, 4.6
end

function builders.Mailbox(model: Model, pos: Vector3)
	part(model, "Post", Enum.PartType.Block, Vector3.new(0.7, 4, 0.7), CFrame.new(pos + Vector3.new(0, 2, 0)), WOOD)
	local base = part(
		model,
		"Base",
		Enum.PartType.Block,
		Vector3.new(2.6, 1.8, 3.2),
		CFrame.new(pos + Vector3.new(0, 4.6, 0)),
		RED
	)
	part(
		model,
		"Snow",
		Enum.PartType.Block,
		Vector3.new(2.7, 0.4, 3.3),
		CFrame.new(pos + Vector3.new(0, 5.65, 0)),
		WHITE
	)
	part(
		model,
		"Flag",
		Enum.PartType.Block,
		Vector3.new(0.25, 1.2, 0.8),
		CFrame.new(pos + Vector3.new(1.45, 5.2, 0.6)),
		GOLD,
		Enum.Material.Neon
	)
	return base, 7.2
end

function builders.Well(model: Model, pos: Vector3)
	local base = part(
		model,
		"Base",
		Enum.PartType.Cylinder,
		Vector3.new(2.6, 5, 5),
		CFrame.new(pos + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		STONE
	)
	local water = part(
		model,
		"Water",
		Enum.PartType.Cylinder,
		Vector3.new(0.2, 4, 4),
		CFrame.new(pos + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(90, 190, 255),
		Enum.Material.Neon
	)
	water.CanCollide = false
	for _, side in ipairs({ -1, 1 }) do
		part(
			model,
			"Post",
			Enum.PartType.Block,
			Vector3.new(0.5, 4.5, 0.5),
			CFrame.new(pos + Vector3.new(side * 2.2, 4.8, 0)),
			WOOD
		)
	end
	part(model, "Roof", Enum.PartType.Block, Vector3.new(6, 0.6, 3.4), CFrame.new(pos + Vector3.new(0, 7.3, 0)), RED)
	part(
		model,
		"RoofSnow",
		Enum.PartType.Block,
		Vector3.new(6.2, 0.4, 3.6),
		CFrame.new(pos + Vector3.new(0, 7.8, 0)),
		WHITE
	)
	return base, 9
end

local function nameTag(base: BasePart, text: string, height: number, maxDistance: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromOffset(180, 30)
	gui.StudsOffset = Vector3.new(0, height - base.Position.Y + 1, 0)
	gui.MaxDistance = maxDistance
	gui.AlwaysOnTop = false
	gui.Adornee = base
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
	gui.Parent = base
end

local function newPrompt(
	base: BasePart,
	actionText: string,
	objectText: string,
	hold: number,
	distance: number
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.ClickablePrompt = true
	prompt.Parent = base
	return prompt
end

local function buildInteractable(folder: Folder, def)
	local model = Instance.new("Model")
	model.Name = def.Id
	model.Parent = folder
	local build = builders[def.Kind] or builders.Chest
	local base, height = build(model, def.Position)
	model.PrimaryPart = base
	nameTag(base, def.Name, height, 45)
	local prompt = newPrompt(base, def.Prompt, def.Name, 0.5, 10)
	prompt.Triggered:Connect(function(player)
		local data = validate(player, base, prompt.MaxActivationDistance)
		if not data then
			return
		end
		local now = os.time()
		local left = MapFeatures.CooldownLeft(data.World.Interact[def.Id], now, def.Cooldown)
		if left > 0 then
			notify(player, string.format("%s: vuelve en %s.", def.Name, minutesText(left)), "warn")
			return
		end
		data.World.Interact[def.Id] = now
		local reward = def.Reward or MapFeatures.PickWeighted(def.Rewards, rng)
		giveReward(player, reward)
		PlayerData.MarkDirty(player)
		notify(
			player,
			string.format("%s: %s %s.", def.Message, rewardText(reward), "(cada " .. minutesText(def.Cooldown) .. ")"),
			"good"
		)
	end)
end

-- Huevos escondidos ---------------------------------------------------------------------------------------------------

local function countFound(data): number
	local n = 0
	for _, egg in ipairs(MapFeatures.Eggs) do
		if (data.World.Eggs[egg.Id] or 0) > 0 then
			n += 1
		end
	end
	return n
end

local function buildEgg(folder: Folder, def)
	local model = Instance.new("Model")
	model.Name = def.Id
	model.Parent = folder
	local base = part(
		model,
		"Base",
		Enum.PartType.Ball,
		Vector3.new(2.2, 2.9, 2.2),
		CFrame.new(def.Position + Vector3.new(0, 1.5, 0)),
		GOLD,
		Enum.Material.Neon
	)
	base.CanCollide = false
	part(
		model,
		"Band",
		Enum.PartType.Cylinder,
		Vector3.new(0.3, 2.3, 2.3),
		CFrame.new(def.Position + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		RED
	).CanCollide =
		false
	model.PrimaryPart = base

	-- Destellos discretos: se ven de cerca, así es "escondido" pero se puede encontrar.
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(GOLD)
	sparkle.LightEmission = 1
	sparkle.Rate = 3
	sparkle.Lifetime = NumberRange.new(1, 1.8)
	sparkle.Speed = NumberRange.new(0.5, 1.5)
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Parent = base
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 7
	light.Brightness = 0.8
	light.Parent = base

	local prompt = newPrompt(base, "Coger huevo", "Huevo escondido", 0.3, 8)
	prompt.Triggered:Connect(function(player)
		local data = validate(player, base, prompt.MaxActivationDistance)
		if not data then
			return
		end
		local now = os.time()
		local last = data.World.Eggs[def.Id] or 0
		local reward
		if last <= 0 then
			reward = def.First
		elseif def.RepeatCooldown == nil then
			notify(player, "Ya lo encontraste: este secreto solo se encuentra una vez.", "warn")
			return
		else
			local left = MapFeatures.CooldownLeft(last, now, def.RepeatCooldown)
			if left > 0 then
				notify(player, string.format("Este huevo vuelve a aparecer en %s.", minutesText(left)), "warn")
				return
			end
			reward = def.Repeat
		end
		data.World.Eggs[def.Id] = now
		giveReward(player, reward)
		Boosts.Give(player, MapFeatures.EggBoost.Multiplier, reward.BoostSeconds)
		PlayerData.MarkDirty(player)
		notify(player, string.format("%s %s", def.Name .. "!", def.Joke), "good")
		notify(
			player,
			string.format(
				"%s y puntos x%d durante %d segundos.",
				rewardText(reward),
				MapFeatures.EggBoost.Multiplier,
				reward.BoostSeconds
			),
			"good"
		)
		if last <= 0 then
			local found = countFound(data)
			notify(player, string.format("Huevos escondidos: %d de %d.", found, #MapFeatures.Eggs), "good")
			if found == #MapFeatures.Eggs then
				Economy.Add(player, "Coins", 500)
				notify(player, "¡Los encontraste todos! Premio final: +500 monedas.", "good")
			end
		end
	end)
end

function Interactables.Start()
	local folder = Workspace:FindFirstChild("PetRushWorld")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "PetRushWorld"
		folder.Parent = Workspace
	end
	local group = Instance.new("Folder")
	group.Name = "Interactables"
	group.Parent = folder
	for _, def in ipairs(MapFeatures.Interactables) do
		local ok, err = pcall(buildInteractable, group, def)
		if not ok then
			warn("[PetRush] No se pudo crear el objeto " .. def.Id .. ": " .. tostring(err))
		end
	end
	local eggs = Instance.new("Folder")
	eggs.Name = "HuevosEscondidos"
	eggs.Parent = folder
	for _, def in ipairs(MapFeatures.Eggs) do
		local ok, err = pcall(buildEgg, eggs, def)
		if not ok then
			warn("[PetRush] No se pudo crear el huevo " .. def.Id .. ": " .. tostring(err))
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		lastTry[player] = nil
	end)
end

return Interactables
