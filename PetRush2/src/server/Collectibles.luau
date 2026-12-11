-- Collectibles.luau
-- Monedas y caramelos. La recogida la decide SOLO el servidor, midiendo la
-- distancia al personaje en un bucle (no depende de eventos Touched, que son
-- poco fiables y fueron la causa de que las monedas no reaparecieran).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local Engagement = require(script.Parent.Engagement)
local Boosts = require(script.Parent.Boosts)

local Collectibles = {}

local TAG = "PetRushCollectible"

type Item = {
	Part: BasePart,
	Kind: string, -- "Coin" | "Candy"
	ZoneId: string,
	Home: Instance, -- carpeta donde vive cuando está visible
	Active: boolean,
}

local items: { Item } = {}
local combos: { [Player]: { Count: number, Last: number } } = {}
local rng = Random.new()

local function makeCoin(position: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = "Coin"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.5, 2.6, 2.6) -- el eje del cilindro es X: queda "de canto"
	part.Color = Color3.fromRGB(255, 205, 40)
	part.Material = Enum.Material.Metal
	part.Position = position
	return part
end

-- Colores navideños muy vivos (rojo, verde, dorado, azul hielo, rosa, violeta).
local CANDY_COLORS = {
	Color3.fromRGB(235, 30, 50),
	Color3.fromRGB(20, 175, 70),
	Color3.fromRGB(255, 195, 20),
	Color3.fromRGB(40, 170, 255),
	Color3.fromRGB(255, 60, 160),
	Color3.fromRGB(150, 80, 255),
}
local WHITE = Color3.fromRGB(255, 255, 255)

-- Pieza decorativa del caramelo. Va anclada y SIN soldadura: guarda su posición respecto a la pieza
-- principal en el atributo "Offset" y el cliente (Spin.luau) la mueve junto con ella al girar y flotar.
local function candyPiece(
	parent: BasePart,
	shape: Enum.PartType,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material?
): BasePart
	local piece = Instance.new("Part")
	piece.Name = "CandyPiece"
	piece.Shape = shape
	piece.Size = size
	piece.Color = color
	piece.Material = material or Enum.Material.SmoothPlastic
	piece.Reflectance = 0.08
	piece.Anchored = true
	piece.CanCollide = false
	piece.CanTouch = false
	piece.CanQuery = false
	piece.CastShadow = false
	piece.CFrame = parent.CFrame * offset
	piece:SetAttribute("Offset", offset)
	piece.Parent = parent
	return piece
end

local function newCandyBody(
	shape: Enum.PartType,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	position: Vector3
)
	local part = Instance.new("Part")
	part.Name = "Candy"
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = material
	part.Reflectance = 0.1
	part.Position = position
	part:SetAttribute("Accent", color) -- color con el que salen las chispas al recogerlo
	return part
end

-- 1) Caramelo envuelto: cuerpo de color, aletas del envoltorio y raya blanca brillante.
local function wrappedCandy(position: Vector3, color: Color3): BasePart
	local light = color:Lerp(WHITE, 0.5)
	local part =
		newCandyBody(Enum.PartType.Cylinder, Vector3.new(2.2, 1.7, 1.7), color, Enum.Material.SmoothPlastic, position)
	for _, side in ipairs({ -1, 1 }) do
		local wing =
			candyPiece(part, Enum.PartType.Cylinder, Vector3.new(0.15, 2.4, 2.4), CFrame.new(side * 1.45, 0, 0), light)
		wing.Transparency = 0.15
		candyPiece(part, Enum.PartType.Cylinder, Vector3.new(0.5, 0.6, 0.6), CFrame.new(side * 1.15, 0, 0), color)
	end
	local stripe =
		candyPiece(part, Enum.PartType.Cylinder, Vector3.new(0.4, 1.78, 1.78), CFrame.new(), WHITE, Enum.Material.Neon)
	stripe.Reflectance = 0
	return part
end

-- 2) Gominola: bola translúcida y brillante con puntitos de azúcar.
local function gummyCandy(position: Vector3, color: Color3): BasePart
	local part = newCandyBody(Enum.PartType.Ball, Vector3.new(2.3, 2.3, 2.3), color, Enum.Material.Glass, position)
	part.Transparency = 0.2
	part.Reflectance = 0.2
	candyPiece(
		part,
		Enum.PartType.Ball,
		Vector3.new(1.2, 1.2, 1.2),
		CFrame.new(),
		color:Lerp(WHITE, 0.35),
		Enum.Material.Neon
	).Transparency =
		0.35
	for i = 1, 6 do
		local angle = (i / 6) * math.pi * 2
		local dot = candyPiece(
			part,
			Enum.PartType.Ball,
			Vector3.new(0.28, 0.28, 0.28),
			CFrame.new(math.cos(angle) * 1.1, ((i % 2) - 0.5) * 1.1, math.sin(angle) * 1.1),
			WHITE
		)
		dot.Reflectance = 0
	end
	return part
end

-- 3) Piruleta en espiral: disco con anillos de colores alternos (a las dos caras) y palito.
local function lollipopCandy(position: Vector3, color: Color3): BasePart
	local part =
		newCandyBody(Enum.PartType.Cylinder, Vector3.new(0.5, 2.5, 2.5), color, Enum.Material.SmoothPlastic, position)
	local diameters = { 2.1, 1.6, 1.1, 0.6 }
	for _, side in ipairs({ -1, 1 }) do
		for i, d in ipairs(diameters) do
			local ring = candyPiece(
				part,
				Enum.PartType.Cylinder,
				Vector3.new(0.08, d, d),
				CFrame.new(side * (0.26 + i * 0.025), 0, 0),
				if i % 2 == 1 then WHITE else color
			)
			if i % 2 == 0 then
				ring.Material = Enum.Material.Neon
			end
		end
	end
	-- Palito (el cilindro mide su largo en X: se gira para ponerlo vertical).
	candyPiece(
		part,
		Enum.PartType.Cylinder,
		Vector3.new(1.0, 0.28, 0.28),
		CFrame.new(0, -1.7, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(250, 245, 235)
	)
	return part
end

-- 4) Bastón de caramelo: palo blanco con rayas de color y gancho.
local function caneCandy(position: Vector3, color: Color3): BasePart
	local part =
		newCandyBody(Enum.PartType.Block, Vector3.new(0.7, 3.0, 0.7), WHITE, Enum.Material.SmoothPlastic, position)
	part:SetAttribute("Accent", color)
	for i = 1, 4 do
		candyPiece(
			part,
			Enum.PartType.Block,
			Vector3.new(0.76, 0.4, 0.76),
			CFrame.new(0, -1.15 + (i - 1) * 0.72, 0),
			color
		)
	end
	candyPiece(part, Enum.PartType.Block, Vector3.new(1.3, 0.7, 0.7), CFrame.new(0.3, 1.5, 0), WHITE)
	candyPiece(part, Enum.PartType.Block, Vector3.new(0.76, 0.4, 0.76), CFrame.new(0.55, 1.5, 0), color)
	candyPiece(part, Enum.PartType.Block, Vector3.new(0.7, 0.9, 0.7), CFrame.new(0.65, 0.95, 0), WHITE)
	candyPiece(part, Enum.PartType.Block, Vector3.new(0.76, 0.3, 0.76), CFrame.new(0.65, 0.8, 0), color)
	return part
end

local CANDY_BUILDERS = {
	{ Name = "Wrapped", Build = wrappedCandy },
	{ Name = "Gummy", Build = gummyCandy },
	{ Name = "Lollipop", Build = lollipopCandy },
	{ Name = "Cane", Build = caneCandy },
}

-- Cada caramelo sale de una forma y un color al azar. La pieza principal ("Candy") es la que se recoge.
local function makeCandy(position: Vector3): BasePart
	local color = CANDY_COLORS[rng:NextInteger(1, #CANDY_COLORS)]
	local builder = CANDY_BUILDERS[rng:NextInteger(1, #CANDY_BUILDERS)]
	local ok, part = pcall(builder.Build, position, color)
	if not ok or not part then
		warn("[PetRush] No se pudo crear el caramelo " .. builder.Name .. ": " .. tostring(part))
		part = wrappedCandy(position, color)
	end
	part:SetAttribute("Variant", builder.Name)
	return part
end

local function configure(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	CollectionService:AddTag(part, TAG)
end

local function spawnItems(root: Folder)
	for _, zone in ipairs(Config.Zones) do
		local folder = Instance.new("Folder")
		folder.Name = zone.Id
		folder.Parent = root

		local function add(kind: string, count: number)
			for _ = 1, count do
				local position = Config.RandomSpawnPoint(zone, rng)
				local part = if kind == "Coin" then makeCoin(position) else makeCandy(position)
				configure(part)
				part:SetAttribute("Kind", kind)
				part.Parent = folder
				table.insert(items, {
					Part = part,
					Kind = kind,
					ZoneId = zone.Id,
					Home = folder,
					Active = true,
				})
			end
		end

		add("Coin", Config.Collect.CoinsPerZone)
		add("Candy", Config.Collect.CandiesPerZone)
	end
end

local function collect(player: Player, item: Item)
	local data = PlayerData.Get(player)
	local zone = Config.ZoneById[item.ZoneId]
	if not data or not zone then
		return
	end

	-- Sale del mundo hasta reaparecer (más barato que cambiar transparencias).
	item.Active = false
	local position = item.Part.Position
	local accent = item.Part:GetAttribute("Accent")
	item.Part.Parent = nil

	-- Combo.
	local now = os.clock()
	local combo = combos[player]
	if not combo then
		combo = { Count = 0, Last = 0 }
		combos[player] = combo
	end
	if now - combo.Last <= Config.Combo.WindowSeconds then
		combo.Count = math.min(combo.Count + 1, Config.Combo.MaxCombo)
	else
		combo.Count = 1
	end
	combo.Last = now
	local comboMultiplier = 1 + (combo.Count - 1) * Config.Combo.StepBonus

	-- Recompensa.
	local base = if item.Kind == "Coin" then Config.Collect.CoinValue else Config.Collect.CandyValue
	local xpBase = if item.Kind == "Coin" then Config.Collect.CoinXP else Config.Collect.CandyXP
	local total = base * zone.Multiplier * Stats.PetMultiplier(data) * comboMultiplier
	total *= Rewards.EventMultiplier(os.time()) -- +25% durante el evento navideño
	if item.Kind == "Coin" then
		total *= Stats.CoinMultiplier(data)
	end
	total *= Boosts.Multiplier(player) -- boost gratis temporal (huevos escondidos / parkour)
	local amount = math.max(1, math.floor(total + 0.5))

	Economy.Add(player, if item.Kind == "Coin" then "Coins" else "Candies", amount)
	Economy.AddXP(player, math.max(1, math.floor(xpBase * zone.Multiplier + 0.5)))
	Engagement.OnCollect(player, item.Kind, combo.Count)

	Remotes.Event("Feedback"):FireClient(player, {
		Kind = item.Kind,
		Amount = amount,
		Position = position,
		Accent = accent,
		Combo = combo.Count,
		ComboMultiplier = comboMultiplier,
		ComboWindow = Config.Combo.WindowSeconds,
	})

	-- Reaparición.
	local delay = rng:NextNumber(Config.Collect.RespawnMin, Config.Collect.RespawnMax)
	task.delay(delay, function()
		item.Part.Parent = item.Home
		item.Active = true
	end)
end

function Collectibles.Start(map: Folder)
	local root = map:FindFirstChild("Collectibles")
	assert(root, "El mapa no tiene carpeta Collectibles")
	spawnItems(root :: Folder)

	Players.PlayerRemoving:Connect(function(player)
		combos[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Collect.TickSeconds)

			for _, player in ipairs(Players:GetPlayers()) do
				local data = PlayerData.Get(player)
				local character = player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")

				if data and hrp and humanoid and humanoid.Health > 0 then
					local origin = hrp.Position
					local radius = Stats.PickupRadius(data) + Boosts.PerkAmount(player, "Magnet")
					local radiusSq = radius * radius

					for _, item in ipairs(items) do
						if item.Active and data.Zones[item.ZoneId] then
							local offset = item.Part.Position - origin
							if offset.X * offset.X + offset.Y * offset.Y + offset.Z * offset.Z <= radiusSq then
								collect(player, item)
							end
						end
					end
				end
			end
		end
	end)
end

return Collectibles
