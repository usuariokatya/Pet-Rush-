-- ServerScript.server.luau
-- Mapa, monedas, caramelos y mascotas. Punto de entrada del servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

-- Configuración
local COIN_VALUE = 1
local CANDY_VALUE = 1
local RESPAWN_TIME = 5

-- Módulo de multiplicadores por rareza de mascota
-- Archivo: MultiplierConfig.luau (ModuleScript, sin .server)
-- MultiplierConfig: ModuleScript en ServerScriptService en builds Rojo;
-- fallback inline para ejecución directa en Studio (script.Parent es Service)
local MultiplierConfig
do
	local ok, mod = pcall(function()
		local inst = script.Parent:FindFirstChild("MultiplierConfig")
		if inst and inst:IsA("ModuleScript") then
			return require(inst)
		end
		return nil
	end)
	if ok and mod then
		MultiplierConfig = mod
	else
		MultiplierConfig = { Common = 1.1, Rare = 1.25, Epic = 1.5, Legendary = 2.0 }
	end
end

-- ============================================
-- THEME: "Christmas" o "Halloween" (cambiar aquí)
-- Fuente de verdad: Theme.luau (ModuleScript) si existe; fallback inline.
-- ============================================
local ACTIVE_THEME = "Christmas"
do
	local ok, ThemeMod = pcall(function()
		local inst = script.Parent:FindFirstChild("Theme")
		if inst and inst:IsA("ModuleScript") then return require(inst) end
		return nil
	end)
	if ok and ThemeMod and ThemeMod.ACTIVE then
		ACTIVE_THEME = ThemeMod.ACTIVE
	end
end

local THEME = {
	Christmas = {
		skyName = "ChristmasSun",
		sunTemperature = 5500,
		bloomName = "ChristmasBloom",
		bloomIntensity = 0.35,
		bloomSize = 24,
		bloomThreshold = 1.2,
		fogName = "ChristmasFog",
		fogStart = 80,
		fogEnd = 350,
		fogColor = Color3.fromRGB(210, 230, 255),
		fogDensity = 0.15,
		musicId = "rbxassetid://1839945406", -- Jingle Bells (APMOfficial, IsPublicDomain=true) Creator Store
		musicName = "ChristmasMusic",
		lanternColor = Color3.fromRGB(255, 240, 180),
		lanternLightColor = Color3.fromRGB(255, 220, 150),
		fenceColor = BrickColor.new("White"),
		treeLeafColor = BrickColor.new("Dark green"),
	},
	Halloween = {
		skyName = "HalloweenSun",
		sunTemperature = 2000,
		bloomName = "HalloweenBloom",
		bloomIntensity = 0.5,
		bloomSize = 20,
		bloomThreshold = 1,
		fogName = "HalloweenFog",
		fogStart = 50,
		fogEnd = 200,
		fogColor = Color3.fromRGB(50, 0, 0),
		fogDensity = 0.3,
		musicId = "rbxassetid://1848354536", -- Relaxed Scene (APMOfficial, IsPublicDomain=true) fallback
		musicName = "HalloweenMusic",
		lanternColor = Color3.fromRGB(255, 170, 0),
		lanternLightColor = Color3.fromRGB(255, 100, 0),
		fenceColor = BrickColor.new("Really black"),
		treeLeafColor = BrickColor.new("Brown"),
	},
}

local T = THEME[ACTIVE_THEME]

-- Configuración de iluminación (según tema)
local Lighting = game:GetService("Lighting")
local sun = Instance.new("Sun")
sun.Name = T.skyName
sun.Temperature = T.sunTemperature
sun.Archivable = false
sun.Parent = Lighting

local bloom = Instance.new("Bloom")
bloom.Name = T.bloomName
bloom.Intensity = T.bloomIntensity
bloom.Size = T.bloomSize
bloom.Threshold = T.bloomThreshold
bloom.Parent = Lighting

local fog = Instance.new("Fog")
fog.Name = T.fogName
fog.Start = T.fogStart
fog.End = T.fogEnd
fog.Color = T.fogColor
fog.Density = T.fogDensity
fog.Parent = Lighting

-- Configuración de la tienda
local SHOP_PRICES = {
	["ComboMultiplier"] = 100, -- Cuesta 100 Candies desbloquear multiplicador
	["ExtraPetSlot"] = 300, -- Cuesta 300 Coins desbloquear slot extra
}

-- AssetIds de modelos 3D personalizados (generados con Blender)
-- Estos IDs se asignan después de importar los .blend a Studio
-- PASO MANUAL: En Studio, haz clic derecho en ScreenGui/Frame -> Insert Object -> Special -> 3D Model
-- Luego asigna el AssetId que te devuelve Studio después de importar cada FBX
-- Formato: "rbxassetid://" .. id_obtenido_desde_Studio
local AssetIds = {
	-- Rellenar con IDs reales tras importar FBX (PetRush/assets/blender/exports/) a Roblox Studio.
	-- Sin IDs reales: se usan partes provisionales con nombre/color navideño (sin IDs falsos).
	PetRenoCommon = nil, PetRenoRare = nil, PetRenoEpic = nil, PetRenoLegendary = nil,
	PetMunecoNieveCommon = nil, PetMunecoNieveRare = nil, PetMunecoNieveEpic = nil, PetMunecoNieveLegendary = nil,
	PetGatoElfoCommon = nil, PetGatoElfoRare = nil, PetGatoElfoEpic = nil, PetGatoElfoLegendary = nil,
	PetBolaNavidadCommon = nil, PetBolaNavidadRare = nil, PetBolaNavidadEpic = nil, PetBolaNavidadLegendary = nil,
	CandyCaneCollectible = nil,
	GiftBoxCollectible = nil,
}

-- DataStore para persistencia de jugador
local DataStoreService = game:GetService("DataStoreService")
local statsDataStore = nil
pcall(function()
	statsDataStore = DataStoreService:GetDataStore("PetRushStats_v1")
end)

local function savePlayerData(player)
	if not statsDataStore then return false end
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then return false end
	local saveData = {
		coins = leaderstats:FindFirstChild("Coins") and leaderstats.Coins.Value or 0,
		candies = leaderstats:FindFirstChild("Candies") and leaderstats.Candies.Value or 0,
		petMultiplier = leaderstats:FindFirstChild("PetMultiplier") and leaderstats.PetMultiplier.Value or 1,
		equippedPet = leaderstats:FindFirstChild("EquippedPet") and leaderstats.EquippedPet.Value or "",
		extraSlots = player:FindFirstChild("ExtraPetSlots") and player.ExtraPetSlots.Value or 0,
		level = leaderstats:FindFirstChild("Level") and leaderstats.Level.Value or 1,
		xp = leaderstats:FindFirstChild("XP") and leaderstats.XP.Value or 0,
	}
	local ok, err = pcall(function()
		statsDataStore:SetAsync(player.UserId .. "_petrush_stats", saveData)
	end)
	if not ok then
		warn("[PetRush] DataStore save failed for " .. player.Name .. ": " .. tostring(err))
	end
	return ok
end

local function loadPlayerData(player)
	if not statsDataStore then return end
	local success, data = pcall(function()
		return statsDataStore:GetAsync(player.UserId .. "_petrush_stats")
	end)
	if success and data then
		local leaderstats = player:FindFirstChild("leaderstats")
		if leaderstats then
			local coins = leaderstats:FindFirstChild("Coins")
			local candies = leaderstats:FindFirstChild("Candies")
			local petMulti = leaderstats:FindFirstChild("PetMultiplier")
			local extraSlots = player:FindFirstChild("ExtraPetSlots")
			local equippedPet = leaderstats:FindFirstChild("EquippedPet")
			
			if coins and data.coins then coins.Value = data.coins end
			if candies and data.candies then candies.Value = data.candies end
			if petMulti and data.petMultiplier then petMulti.Value = data.petMultiplier end
			if extraSlots and data.extraSlots then extraSlots.Value = data.extraSlots end
			if equippedPet and data.equippedPet then equippedPet.Value = data.equippedPet end
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	-- Cargar datos guardados
	loadPlayerData(player)
	
	-- Inicializar datos del jugador
	setupPlayer(player)
	giveStartingPet(player)
	
	-- Guardar datos cuando el jugador se va
	player.CharacterRemoving:Connect(function()
		savePlayerData(player)
	end)
end)

-- Aplicar setup a jugadores ya en el servidor (al cargar el lugar)
for _, player in pairs(Players:GetPlayers()) do
	setupPlayer(player)
	giveStartingPet(player)
	loadPlayerData(player)
end

-- Configuración de Huevos/Cajas de regalo con rarezas definidas (tema activo)
local EGG_CONFIG = {
	["CommonEgg"] = {
		Name = "Caja de Regalo",
		Description = "Caja de regalo con mascota navideña básica",
		CostCoins = 50,
		CostCandies = 0,
		Rarities = {
			Common = 60,
			Rare = 40,
		},
	},
	["RareEgg"] = {
		Name = "Caja de Regalo Especial",
		Description = "Caja especial con mascota navideña rara",
		CostCoins = 200,
		CostCandies = 0,
		Rarities = {
			Rare = 50,
			Epic = 50,
		},
	},
	["EpicEgg"] = {
		Name = "Caja de Regalo Estrella",
		Description = "Caja estrella con mascota navideña épica/legendaria",
		CostCoins = 500,
		CostCandies = 0,
		Rarities = {
			Epic = 60,
			Legendary = 40,
		},
	},
}

-- Flag para asegurar que init solo se ejecuta una vez
local initialized = false

-- Tabla para rastrear mascotas y conexiones por jugador
local playerPets = {}

-- RemoteEvent para la tienda (se crea automáticamente si no existe)
local function getShopRemote()
	local replicatedStorage = game:GetService("ReplicatedStorage")
	local remote = replicatedStorage:FindFirstChild("ShopRemote")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "ShopRemote"
		remote.Parent = replicatedStorage
	end
	return remote
end

-- Crear Floor y SpawnLocation
local function setupMap()
	-- Crear el suelo anclado
	local floor = Instance.new("Part")
	floor.Name = "Floor"
	floor.Size = Vector3.new(100, 1, 100)
	floor.Position = Vector3.new(0, -3, 0)
	floor.Anchored = true
	floor.Material = Enum.Material.Concrete
	floor.Color = BrickColor.new("Sand").Color
	floor.Parent = Workspace

	-- Crear SpawnLocation
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.TeamColor = BrickColor.new("Medium stone grey")
	spawn.Size = Vector3.new(4, 2, 4)
	spawn.Position = Vector3.new(0, 5, 0)
	spawn.Anchored = true
	spawn.Parent = Workspace
end

-- Crear calabazas recolectables (reemplaza monedas para tema Halloween)
-- Usa modelos 3D personalizados en lugar de partes Neon
local function createPumpkins()
	local pumpkinTemplate = Instance.new("Part")
	pumpkinTemplate.Name = "Pumpkin"
	pumpkinTemplate.Size = Vector3.new(1.5, 2, 1.5)
	pumpkinTemplate.Anchored = true
	pumpkinTemplate.CanCollide = true
	pumpkinTemplate.Material = Enum.Material.Glass -- Usar Glass como base hasta importar FBX
	pumpkinTemplate.Color = BrickColor.new("Orange").Color
	
	-- Dar valor a la calabaza mediante un valor de instancia
	local value = Instance.new("IntValue")
	value.Name = "Value"
	value.Value = COIN_VALUE -- Mismo valor que monedas para compatibilidad
	value.Parent = pumpkinTemplate
	
	-- Posicionar calabazas en círculo
	local pumpkinPositions = {}
	for i = 1, 20 do
		local angle = (i / 20) * math.pi * 2
		local radius = 10
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		local pos = Vector3.new(x, 3 + math.random(-0.5, 0.5), z)
		
		local pumpkin = pumpkinTemplate:Clone()
		pumpkin.CFrame = CFrame.new(pos)
		pumpkin.Parent = Workspace
		table.insert(pumpkinPositions, pumpkin)
	end
	return pumpkinPositions
end

-- Crear caramelos
local function createCandies()
	local candyTemplate = Instance.new("Part")
	candyTemplate.Name = "Candy"
	candyTemplate.Size = Vector3.new(1, 1, 1)
	candyTemplate.Shape = Enum.PartType.Ball
	candyTemplate.Anchored = true
	-- Usar Glass como placeholder
	candyTemplate.Material = Enum.Material.Glass
	candyTemplate.Color = BrickColor.new("Red").Color
	candyTemplate.CanCollide = true

	-- Dar valor a la caramelo mediante un valor de instancia
	local value = Instance.new("IntValue")
	value.Name = "Value"
	value.Value = CANDY_VALUE
	value.Parent = candyTemplate

	-- Posicionar caramelos en cuadrícula
	local candyPositions = {}
	for i = 1, 10 do
		local x = (i - 1) % 5 * 3 - 5
		local y = math.floor((i - 1) / 5) * 3 + 3
		local z = 0
		local pos = Vector3.new(x, y, z)

		local candy = candyTemplate:Clone()
		candy.CFrame = CFrame.new(pos)
		candy.Parent = Workspace
		table.insert(candyPositions, candy)
	end
	return candyPositions
end

-- Crear mascota inicial en el mundo (temática)
local function createStarterPet()
	local petTemplate = Instance.new("Part")
	petTemplate.Name = "StarterPet"
	petTemplate.Size = Vector3.new(2, 2, 2)
	petTemplate.Anchored = true
	petTemplate.Material = Enum.Material.SmoothPlastic
	petTemplate.CanCollide = false

	local petName = Instance.new("StringValue")
	petName.Name = "PetName"
	if ACTIVE_THEME == "Christmas" then
		petName.Value = "Reno"
		petTemplate.Color = Color3.fromRGB(139, 90, 43) -- reno marrón
		petTemplate.Shape = Enum.PartType.Ball
	else
		petName.Value = "Pumpkin"
		petTemplate.Color = BrickColor.new("Orange").Color
	end
	petName.Parent = petTemplate

	petTemplate.CFrame = CFrame.new(0, 5, 0)
	petTemplate.Parent = Workspace
end

-- Configurar jugador (líderstats, mascota y datos) - idempotente
local function setupPlayer(player)
	-- Evitar configuración duplicada
	if player:FindFirstChild("leaderstats") then return end

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local coinsValue = Instance.new("IntValue")
	coinsValue.Name = "Coins"
	coinsValue.Value = 0
	coinsValue.Parent = leaderstats

	local candiesValue = Instance.new("IntValue")
	candiesValue.Name = "Candies"
	candiesValue.Value = 0
	candiesValue.Parent = leaderstats

	local petValue = Instance.new("StringValue")
	petValue.Name = "EquippedPet"
	petValue.Value = ""
	petValue.Parent = leaderstats

	local petMultiplierValue = Instance.new("NumberValue")
	petMultiplierValue.Name = "PetMultiplier"
	petMultiplierValue.Value = 1
	petMultiplierValue.Parent = leaderstats

	-- Nivel y XP
	local levelValue = Instance.new("IntValue")
	levelValue.Name = "Level"
	levelValue.Value = 1
	levelValue.Parent = leaderstats

	local xpValue = Instance.new("IntValue")
	xpValue.Name = "XP"
	xpValue.Value = 0
	xpValue.Parent = leaderstats

	local xpToNextValue = Instance.new("IntValue")
	xpToNextValue.Name = "XPToNext"
	xpToNextValue.Value = 100
	xpToNextValue.Parent = leaderstats

	-- Tabla para rastrear mascotas y conexiones por jugador
	playerPets[player] = {}

	-- Configurar conexiones para personaje
	-- Limpiar mascota anterior al reaparecer
	local function onCharacterRemoving(character)
		-- Limpiar la mascota visual si existe en el personaje
		local pet = character:FindFirstChild("StarterPet")
		if pet then
			pet:Destroy()
		end
		-- Limpiar la conexión si existe
		if playerPets[player] then
			playerPets[player]:Disconnect()
			playerPets[player] = nil
		end
	end

	-- Cuando el personaje reaparece, reinicializar la mascota visual
	local function onCharacterAdded(character)
		-- Posicionar la mascota visual sobre el humanoidrootpart
		local visualPet = character:FindFirstChild("VisualPet")
		if visualPet then
			local hrp = character:FindFirstChild("HumanoidRootPart")
			if hrp then
				visualPet.CFrame = hrp.CFrame * CFrame.new(0, 2, 0)
			end
		end
		-- Also position the world pet if it exists
		local pet = character:FindFirstChild("StarterPet")
		if pet then
			local hrp = character:FindFirstChild("HumanoidRootPart")
			if hrp then
				pet.CFrame = hrp.CFrame * CFrame.new(0, 2, 0)
			end
		end
	end

	-- Conectar eventos de personaje
	player.CharacterAdded:Connect(onCharacterAdded)
	-- Limpiar al salir
	player.CharacterRemoving:Connect(onCharacterRemoving)

	-- Configurar leaderstats
	leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local coinsValue = Instance.new("IntValue")
	coinsValue.Name = "Coins"
	coinsValue.Value = 0
	coinsValue.Parent = leaderstats

	local candiesValue = Instance.new("IntValue")
	candiesValue.Name = "Candies"
	candiesValue.Value = 0
	candiesValue.Parent = leaderstats

	local petValue = Instance.new("StringValue")
	petValue.Name = "EquippedPet"
	petValue.Value = ""
	petValue.Parent = leaderstats

	local petMultiplierValue = Instance.new("NumberValue")
	petMultiplierValue.Name = "PetMultiplier"
	petMultiplierValue.Value = 1
	petMultiplierValue.Parent = leaderstats

	-- Nivel y XP
	local levelValue = Instance.new("IntValue")
	levelValue.Name = "Level"
	levelValue.Value = 1
	levelValue.Parent = leaderstats

	local xpValue = Instance.new("IntValue")
	xpValue.Name = "XP"
	xpValue.Value = 0
	xpValue.Parent = leaderstats

	local xpToNextValue = Instance.new("IntValue")
	xpToNextValue.Name = "XPToNext"
	xpToNextValue.Value = 100
	xpToNextValue.Parent = leaderstats
end

-- Lógica de colección de monedas
local function onCoinTouched(coin, player)
	if not coin.Parent then return end

	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end

	local proximity = (coin.Position - character.PrimaryPart.Position).Magnitude
	if proximity > 5 then return end

	-- Evitar colección múltiple
	local alreadyCollected = coin:FindFirstChild("CollectedTag")
	if alreadyCollected then return end

	local tag = Instance.new("BoolValue")
	tag.Name = "CollectedTag"
	tag.Parent = coin

	-- Sumar moneda en servidor
	setupPlayer(player)

	local coins = player.leaderstats:FindFirstChild("Coins")
	if not coins then return end

	local multi = calculateTotalMultiplier(player)
	coins.Value = coins.Value + COIN_VALUE * multi

	-- Ganar XP al recoger moneda
	local level = player.leaderstats:FindFirstChild("Level")
	local xp = player.leaderstats:FindFirstChild("XP")
	local xpToNext = player.leaderstats:FindFirstChild("XPToNext")
	if level and xp and xpToNext then
		xp.Value = xp.Value + 5 * multi -- 5 XP por moneda, modificada por multi
		if xp.Value >= xpToNext.Value then
			xp.Value = xp.Value - xpToNext.Value
			level.Value = level.Value + 1
			xpToNext.Value = xpToNext.Value * 2 -- siguiente nivel cuesta el doble
		end
	end

	-- Efectos visuales y auditivos al recoger
	-- Crear número flotante
	local floatValue = Instance.new("IntValue")
	floatValue.Name = "CoinValue"
	floatValue.Value = COIN_VALUE
	floatValue.Parent = coin

	-- Posicionar número flotante sobre la moneda
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "CoinFloat"
	billboard.Size = UDim2.new(0, 50, 0, 30)
	billboard.StudsOffset = Vector3.new(0, 2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = coin

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.new(1, 0, 1, 0)
	textLabel.BackgroundTransparency = 1
	textLabel.TextColor3 = Color3.fromRGB(255, 255, 0)
	textLabel.TextScaled = true
	textLabel.Text = "+" .. COIN_VALUE
	textLabel.Parent = billboard

-- Reproducir sonido de colección (servidor)
	local sound = Instance.new("Sound")
	sound.Name = "CollectSound"
	sound.SoundId = "rbxassetid://45906511" -- Sound ID: moneda clásica
	sound.Parent = coin
	sound:Play()

	-- Eliminar efectos después de unos segundos
	task.delay(1, function()
		if billboard then billboard:Destroy() end
		if sound then sound:Destroy() end
		if floatValue then floatValue:Destroy() end
	end)

	-- Ocultar moneda y reprogramar
	coin.Transparency = 1
	coin.CanCollide = false

	task.delay(RESPAWN_TIME, function()
		if coin and coin.Parent then
			coin.Transparency = 0
			coin.CanCollide = true
			if tag then tag:Destroy() end
		end
	end)
end

-- Lógica de colección de caramelos
local function onCandyTouched(candy, player)
	if not candy.Parent then return end

	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end

	local proximity = (candy.Position - character.PrimaryPart.Position).Magnitude
	if proximity > 5 then return end

	-- Evitar colección múltiple
	local alreadyCollected = candy:FindFirstChild("CollectedTag")
	if alreadyCollected then return end

	local tag = Instance.new("BoolValue")
	tag.Name = "CollectedTag"
	tag.Parent = candy

	-- Sumar caramelo en servidor
	setupPlayer(player)

	local candies = player.leaderstats:FindFirstChild("Candies")
	if not candies then return end

	local multi = calculateTotalMultiplier(player)
	candies.Value = candies.Value + CANDY_VALUE * multi

	-- Ganar XP al recoger caramelo
	local level = player.leaderstats:FindFirstChild("Level")
	local xp = player.leaderstats:FindFirstChild("XP")
	local xpToNext = player.leaderstats:FindFirstChild("XPToNext")
	if level and xp and xpToNext then
		xp.Value = xp.Value + 10 * multi -- 10 XP por caramelo, modificada por multi
		if xp.Value >= xpToNext.Value then
			xp.Value = xp.Value - xpToNext.Value
			level.Value = level.Value + 1
			xpToNext.Value = xpToNext.Value * 2 -- siguiente nivel cuesta el doble
		end
	end

	-- Efectos visuales y auditivos al recoger
	-- Crear número flotante
	local floatValue = Instance.new("IntValue")
	floatValue.Name = "CandyValue"
	floatValue.Value = CANDY_VALUE
	floatValue.Parent = candy

	-- Posicionar número flotante sobre la caramelo
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "CandyFloat"
	billboard.Size = UDim2.new(0, 50, 0, 30)
	billboard.StudsOffset = Vector3.new(0, 2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = candy

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.new(1, 0, 1, 0)
	textLabel.BackgroundTransparency = 1
	textLabel.TextColor3 = Color3.fromRGB(255, 105, 180)
	textLabel.TextScaled = true
	textLabel.Text = "+" .. CANDY_VALUE
	textLabel.Parent = billboard

-- Reproducir sonido de colección (servidor)
	local sound = Instance.new("Sound")
	sound.Name = "CollectSound"
	sound.SoundId = "rbxassetid://311792765" -- Sound ID: sonido dulce
	sound.Parent = candy
	sound:Play()

	-- Eliminar efectos después de unos segundos
	task.delay(1, function()
		if billboard then billboard:Destroy() end
		if sound then sound:Destroy() end
		if floatValue then floatValue:Destroy() end
	end)

	-- Ocultar caramelo y reprogramar
	candy.Transparency = 1
	candy.CanCollide = false

	task.delay(CANDY_RESPAWN_TIME, function()
		if candy and candy.Parent then
			candy.Transparency = 0
			candy.CanCollide = true
			if tag then tag:Destroy() end
		end
	end)
end

-- Conectar eventos de monedas
local function setupCoinCollection(coinPositions)
	for _, coin in pairs(coinPositions) do
		coin.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if player then
				onCoinTouched(coin, player)
			end
		end)
	end
end

-- Conectar eventos de caramelos
local function setupCandyCollection(candyPositions)
	for _, candy in pairs(candyPositions) do
		candy.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if player then
				onCandyTouched(candy, player)
			end
		end)
	end
end

-- Función para procesar compra en la tienda
local function processShopPurchase(player, purchaseType)
	if purchaseType == "ComboMultiplier" then
		local candies = player.leaderstats:FindFirstChild("Candies")
		if not candies then return false, "No tienes Candies" end

		-- Validar que el jugador tenga suficientes candies
		if candies.Value < SHOP_PRICES["ComboMultiplier"] then
			return false, "No tienes suficientes Candies"
		end

		-- Descontar candies
		candies.Value = candies.Value - SHOP_PRICES["ComboMultiplier"]

		-- Aplicar multiplicador
		player.CookieMultiplier = 1.5 -- Multiplicador de combo

		return true, "Multiplicador desbloqueado: 1.5x"

	elseif purchaseType == "ExtraPetSlot" then
		local slots = player:FindFirstChild("ExtraPetSlots")
		if not slots then
			slots = Instance.new("IntValue")
			slots.Name = "ExtraPetSlots"
			slots.Value = 0 -- 0 = tiene 3 slots base, este valor es extras desbloqueados
			slots.Parent = player
		end

		local coins = player.leaderstats:FindFirstChild("Coins")
		if not coins then return false, "Error: no hay leaderstats" end

		-- Validar que el jugador tenga suficientes coins
		if coins.Value < SHOP_PRICES["ExtraPetSlot"] then
			return false, "No tienes suficientes Coins"
		end

		-- Descontar coins
		coins.Value = coins.Value - SHOP_PRICES["ExtraPetSlot"]

		-- Desbloquear slot extra
		slots.Value = slots.Value + 1

		return true, "¡Slot de mascota extra desbloqueado! Ahora puedes equipar 4 mascotas"
	end

	return false, "Tipo de compra no válido"
end

-- Función para procesar compra de huevo
local function processEggPurchase(player, eggType)
	local egg = EGG_CONFIG[eggType]
	if not egg then return false, "Tipo de huevo no válido" end

	-- Verificar costo en monedas
	local coins = player.leaderstats:FindFirstChild("Coins")
	if not coins then return false, "Error: no hay leaderstats" end

	if coins.Value < egg.CostCoins then
		return false, "No tienes suficientes Coins para comprar este huevo"
	end

	-- Verificar costo en caramelos (si tiene costo)
	if egg.CostCandies then
		local candies = player.leaderstats:FindFirstChild("Candies")
		if not candies then return false, "Error: no hay Candies" end
		if candies.Value < egg.CostCandies then
			return false, "No tienes suficientes Candies para comprar este huevo"
		end
	end

	-- Descontar monedas
	coins.Value = coins.Value - egg.CostCoins

	-- Si tiene costo en caramelos, descontarlos también
	if egg.CostCandies then
		local candies = player.leaderstats:FindFirstChild("Candies")
		candies.Value = candies.Value - egg.CostCandies
	end

	-- Abrir huevo y determinar rareza
	local rarity = determineRarity(egg.Rarities)
	local petName = generatePetName(rarity)

	-- Dar mascota al jugador
	local result = givePetToPlayer(player, petName, rarity)

	return true, "¡Abriste un " .. egg.Name .. " y obtuviste una mascota " .. rarity .. "!"
end

-- Función para calcular el multiplicador total de mascotas equipadas
local function calculateTotalMultiplier(player)
	local multiplier = 1
	local petsFolder = player:FindFirstChild("Pets")
	if not petsFolder then return multiplier end

	for _, child in pairs(petsFolder:GetChildren()) do
		if child:IsA("StringValue") then
			-- Nombre formateado: "PetName (Rarity)"
			local nameText = child.Value
			local rarity = "Common" -- default
			if nameText then
				-- Extraer rareza del string "PetName (Rarity)"
				local parts = nameText:split(" ")
				if #parts >= 2 then
					rarity = parts[#parts]:gsub("%(", ""):gsub("%)", "")
				end
			end
			local rarityMulti = MultiplierConfig[rarity] or 1
			multiplier = multiplier + rarityMulti
		end
	end

	return multiplier
end

-- Función para determinar rareza aleatoria basada en pesos
local function determineRarity(rarityTable)
	local totalWeight = 0
	for rarity, weight in pairs(rarityTable) do
		totalWeight = totalWeight + weight
	end

	local random = math.random(1, totalWeight)
	local currentWeight = 0

	for rarity, weight in pairs(rarityTable) do
		currentWeight = currentWeight + weight
		if random <= currentWeight then
			return rarity
		end
	end

	-- Fallback a Common
	return "Common"
end

-- Función para generar nombre de mascota basado en rareza + tema
local function generatePetName(rarity)
	local themePets = {
		Christmas = {"Reno", "Muneco de Nieve", "Gato Elfo", "Bola de Navidad"},
		Halloween = {"Murcielago", "Fantasma", "Gato Negro", "Calabaza"},
	}
	local suffixes = {
		Common = {"Pequeno", "Amigable", "Suave"},
		Rare = {"Brillante", "Veloz", "Colorido"},
		Epic = {"Magico", "Estelar", "Epico"},
		Legendary = {"Legendario", "Eterno", "Supremo"},
	}
	local names = themePets[ACTIVE_THEME] or themePets.Christmas
	local base = names[math.random(1, #names)]
	local suffix = suffixes[rarity][math.random(1, #suffixes[rarity])]
	return base .. " " .. suffix
end

local function getPetVisualConfig(petName)
	local n = string.lower(petName or "")
	if string.find(n, "reno") then
		return {Color = Color3.fromRGB(139, 90, 43), Shape = Enum.PartType.Block, Size = Vector3.new(1.6,1.6,2.2)}
	elseif string.find(n, "muneco") or string.find(n, "nieve") then
		return {Color = Color3.fromRGB(245, 248, 255), Shape = Enum.PartType.Ball, Size = Vector3.new(1.8,1.8,1.8)}
	elseif string.find(n, "gato") or string.find(n, "elfo") then
		return {Color = Color3.fromRGB(60, 170, 90), Shape = Enum.PartType.Block, Size = Vector3.new(1.4,1.8,1.4)}
	elseif string.find(n, "bola") then
		return {Color = Color3.fromRGB(220, 40, 40), Shape = Enum.PartType.Ball, Size = Vector3.new(1.5,1.5,1.5)}
	end
	return {Color = Color3.fromRGB(255, 200, 120), Shape = Enum.PartType.Ball, Size = Vector3.new(1.4,1.4,1.4)}
end

local function attachPetVisual(player, petName)
	local character = player.Character
	if not character then return end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local existing = character:FindFirstChild("VisualPet")
	if existing then existing:Destroy() end
	local cfg = getPetVisualConfig(petName)
	local petPart = Instance.new("Part")
	petPart.Name = "VisualPet"
	petPart.Size = cfg.Size
	petPart.Shape = cfg.Shape
	petPart.Material = Enum.Material.SmoothPlastic
	petPart.Color = cfg.Color
	petPart.CanCollide = false
	petPart.Anchored = false
	petPart.Parent = character
	petPart.CFrame = hrp.CFrame * CFrame.new(2.2, 1.2, 1.5)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = petPart
	weld.Part1 = hrp
	weld.Parent = petPart
	local label = Instance.new("BillboardGui")
	label.Name = "PetLabel"
	label.Size = UDim2.new(0, 120, 0, 30)
	label.StudsOffset = Vector3.new(0, 1.5, 0)
	label.AlwaysOnTop = true
	label.Parent = petPart
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.new(1,0,1,0)
	tl.BackgroundTransparency = 1
	tl.TextScaled = true
	tl.TextColor3 = Color3.new(1,1,1)
	tl.TextStrokeTransparency = 0.3
	tl.Text = petName or "Mascota"
	tl.Parent = label
end

-- Función para dar mascota al jugador
local function givePetToPlayer(player, petName, rarity)
	-- Crear carpeta de mascotas si no existe
	local petsFolder = player:FindFirstChild("Pets")
	if not petsFolder then
		petsFolder = Instance.new("Folder")
		petsFolder.Name = "Pets"
		petsFolder.Parent = player
	end

	-- Verificar límite de mascotas equipadas
	local equippedCount = 0
	local maxSlots = 3 + (player:FindFirstChild("ExtraPetSlots") and player.ExtraPetSlots.Value or 0)
	for _, child in pairs(petsFolder:GetChildren()) do
		if child:IsA("StringValue") then
			equippedCount = equippedCount + 1
		end
	end

	if equippedCount >= maxSlots then
		local inventory = player:FindFirstChild("PetInventory")
		if not inventory then
			inventory = Instance.new("Folder")
			inventory.Name = "PetInventory"
			inventory.Parent = player
		end
		local petValue = Instance.new("StringValue")
		petValue.Name = "PetName"
		petValue.Value = petName .. " (" .. rarity .. ")"
		petValue.Parent = inventory
		return "inventario"
	end

	local petValue = Instance.new("StringValue")
	petValue.Name = "PetName"
	petValue.Value = petName .. " (" .. rarity .. ")"
	petValue.Parent = petsFolder

	player.leaderstats.EquippedPet.Value = petName
	attachPetVisual(player, petName)

	local petMultiplier = calculateTotalMultiplier(player)
	player.leaderstats.PetMultiplier.Value = petMultiplier

	return "equipado"
end

-- Función para procesar compra de huevo

-- Función para dar mascota inicial al jugador
local function giveStartingPet(player)
	-- Crear carpeta de mascotas si no existe
	local petsFolder = player:FindFirstChild("Pets")
	if not petsFolder then
		petsFolder = Instance.new("Folder")
		petsFolder.Name = "Pets"
		petsFolder.Parent = player
	end

	-- Crear valor de nombre de mascota en la carpeta del jugador
	local petValue = Instance.new("StringValue")
	petValue.Name = "PetName"
	petValue.Value = "Pumpkin" -- Mascota inicial temática Halloween
	petValue.Parent = petsFolder

	-- Equipar la mascota automaticamente
	player.leaderstats.EquippedPet.Value = "Pumpkin"

	-- Actualizar multiplicador de mascotas
	local petMultiplier = calculateTotalMultiplier(player)
	player.leaderstats.PetMultiplier.Value = petMultiplier

	-- Crear parte visual de la mascota que seguirá al jugador
	-- Usar modelo 3D en lugar de parte Neon simple (se importará desde Blender)
	local visualPet = player:FindFirstChild("VisualPet")
	if visualPet then
		visualPet:Destroy()
	end
	
	-- Note: El modelo 3D completo se importará a Studio y referenciará
	-- mediante AssetIds del módulo AssetIds. Por ahora, crear una parte base
	-- que será reemplazada con el modelo real en el paso de integración.
	local visualPet = Instance.new("Part")
	visualPet.Name = "VisualPet"
	visualPet.Size = Vector3.new(2, 2, 2)
	visualPet.Anchored = false
	visualPet.CanCollide = false
	visualPet.Parent = player

	-- Posicionar mascota visual al inicio
	local function positionVisualPet()
		local function onCharacterAdded(character)
			local hrp = character:FindFirstChild("HumanoidRootPart")
			if hrp then
				visualPet.CFrame = hrp.CFrame * CFrame.new(0, 2, 0)
			end
		end
		player.CharacterAdded:Connect(onCharacterAdded)
		local character = player.Character
		if character then
			onCharacterAdded(character)
		end
	end
	positionVisualPet()
end

	-- Actualizar multiplicador de mascotas
	local petMultiplier = calculateTotalMultiplier(player)
	player.leaderstats.PetMultiplier.Value = petMultiplier
end

-- Función para equipar la mascota
local function equipPet(player, petName)
	local equipped = player.leaderstats:FindFirstChild("EquippedPet")
	if not equipped then return end

	-- Evitar equipar la misma mascota dos veces
	if equipped.Value == petName then return end

	equipped.Value = petName
	-- Actualizar multiplicador de mascotas
	local petMultiplier = calculateTotalMultiplier(player)
	player.leaderstats.PetMultiplier.Value = petMultiplier
	print("Mascota equipada: " .. petName)

	-- Aquí podría ir lógica visual para mostrar la mascota
end

-- Función para desequipar la mascota
local function unequipPet(player)
	local equipped = player.leaderstats:FindFirstChild("EquippedPet")
	if not equipped then return end

	equipped.Value = ""
	-- Actualizar multiplicador de mascotas
	local petMultiplier = calculateTotalMultiplier(player)
	player.leaderstats.PetMultiplier.Value = petMultiplier
	print("Mascota desequipada")
end

-- Listeners de evento para la tienda vía RemoteEvent
local function onShopPurchase(player, purchaseType)
	local success, message = processShopPurchase(player, purchaseType)
	local remote = getShopRemote()
	-- Fire client with result
	if remote then
		remote:FireClient(player, success, message)
	end
	return success, message
end

-- Manejador de equipar mascota desde el cliente
local function onEquipPet(player, petName)
	local success, message = equipPet(player, petName)
	local remote = getShopRemote()
	if remote then
		remote:FireClient(player, success, message)
	end
	return success, message
end

-- Manejador de desequipar mascota desde el cliente
local function onUnequipPet(player)
	local success, message = unequipPet(player)
	local remote = getShopRemote()
	if remote then
		remote:FireClient(player, success, message)
	end
	return success, message
end

-- Conexiones de eventos para el panel de mascotas
local function connectPetEventListeners()
	local remote = getShopRemote()
	if remote then
		remote.OnServerEvent:Connect(function(player, action, petName)
			if action == "EquipPet" then
				onEquipPet(player, petName)
			elseif action == "UnequipPet" then
				onUnequipPet(player)
			end
		end)
	end
end

Players.PlayerAdded:Connect(function(player)
	-- Inicializar datos del jugador
	setupPlayer(player)
	giveStartingPet(player)
	-- Conectar eventos del panel de mascotas
	connectPetEventListeners()
end)

-- Aplicar setup a jugadores ya en el servidor (al cargar el lugar)
for _, player in pairs(Players:GetPlayers()) do
	setupPlayer(player)
	giveStartingPet(player)
	-- Conectar eventos del panel de mascotas
	connectPetEventListeners()
end

-- Ejecutar init una sola vez al cargar el servidor
function init()
	-- Configurar mapa
	setupMap()

	-- Crear calabazas y caramelos
	local pumpkinPositions = createPumpkins()
	local candyPositions = createCandies()

	-- Conectar colecciones
	setupCoinCollection(pumpkinPositions)
	setupCandyCollection(candyPositions)

	-- Crear mascota en el mundo
	createStarterPet()

	-- Marcar como inicializado
	initialized = true
end

-- Ejecutar init
init()

-- ============================================
-- Decoración temática (Christmas / Halloween)
-- controlada por ACTIVE_THEME al inicio del script
-- ============================================

local function createThemeTrees()
	if ACTIVE_THEME == "Christmas" then
		-- Árboles de Navidad (tronco + copa)
		for i = 1, 8 do
			local trunk = Instance.new("Part")
			trunk.Name = "ChristmasTreeTrunk"
			trunk.Size = Vector3.new(1, 4, 1)
			trunk.Anchored = true
			trunk.CanCollide = true
			trunk.Material = Enum.Material.Wood
			trunk.Color = BrickColor.new("Brown").Color
			trunk.CFrame = CFrame.new(math.random(-20, 20), 2, math.random(-20, 20))
			trunk.Parent = Workspace

			local leaves = Instance.new("Part")
			leaves.Name = "ChristmasTree"
			leaves.Shape = Enum.PartType.Ball
			leaves.Size = Vector3.new(5, 6, 5)
			leaves.Anchored = true
			leaves.CanCollide = false
			leaves.Material = Enum.Material.Grass
			leaves.Color = T.treeLeafColor.Color
			leaves.CFrame = trunk.CFrame * CFrame.new(0, 4, 0)
			leaves.Parent = Workspace

			local star = Instance.new("Part")
			star.Name = "TreeStar"
			star.Shape = Enum.PartType.Ball
			star.Size = Vector3.new(0.8, 0.8, 0.8)
			star.Anchored = true
			star.CanCollide = false
			star.Material = Enum.Material.Neon
			star.Color = Color3.fromRGB(255, 230, 80)
			star.CFrame = leaves.CFrame * CFrame.new(0, 3.2, 0)
			star.Parent = Workspace
		end
	else
		-- Árboles secos (Halloween)
		for i = 1, 8 do
			local tree = Instance.new("Part")
			tree.Name = "DeadTree"
			tree.Size = Vector3.new(1, 8, 1)
			tree.Anchored = true
			tree.CanCollide = false
			tree.Material = Enum.Material.Wood
			tree.Color = T.treeLeafColor.Color
			tree.CFrame = CFrame.new(math.random(-15, 15), 4, math.random(-15, 15))
			tree.Parent = Workspace
		end
	end
end

local function createFence()
	for i = 1, 16 do
		local fencePart = Instance.new("Part")
		fencePart.Name = "FenceSection"
		fencePart.Size = Vector3.new(1, 5, 0.2)
		fencePart.Anchored = true
		fencePart.CanCollide = true
		fencePart.Material = Enum.Material.Iron
		fencePart.Color = T.fenceColor.Color
		local posX = (i - 1) % 4 * 5 - 15
		local posZ = math.floor((i - 1) / 4) * 5 - 15
		fencePart.CFrame = CFrame.new(posX, 2.5, posZ)
		fencePart.Parent = Workspace
	end
end

local function createLanterns()
	for i = 1, 12 do
		local lantern = Instance.new("Part")
		lantern.Name = "Lantern"
		lantern.Size = Vector3.new(0.5, 1, 0.5)
		lantern.Anchored = true
		lantern.CanCollide = false
		lantern.Material = Enum.Material.Neon
		lantern.Color = T.lanternColor
		local angle = i * 0.5
		local posX = math.cos(angle) * 10
		local posZ = math.sin(angle) * 10
		lantern.CFrame = CFrame.new(posX, 2, posZ)
		lantern.Parent = Workspace

		local light = Instance.new("PointLight")
		light.Parent = lantern
		light.Range = 10
		light.Color = T.lanternLightColor
		light.Brightness = 1
	end
end

local function setupThemeMusic()
	local sound = Instance.new("Sound")
	sound.Name = T.musicName
	sound.SoundId = T.musicId
	sound.Looped = true
	sound.Volume = 0.35
	sound.Parent = Workspace
	sound:Play()
end

local function createSnow()
	if ACTIVE_THEME ~= "Christmas" then return end
	local emitterPart = Instance.new("Part")
	emitterPart.Name = "SnowEmitter"
	emitterPart.Size = Vector3.new(80, 1, 80)
	emitterPart.Position = Vector3.new(0, 40, 0)
	emitterPart.Anchored = true
	emitterPart.CanCollide = false
	emitterPart.Transparency = 1
	emitterPart.Parent = Workspace

	local snow = Instance.new("ParticleEmitter")
	snow.Name = "Snow"
	snow.Texture = "" -- default particle (no external asset required)
	snow.Rate = 80
	snow.Lifetime = NumberRange.new(6, 10)
	snow.Speed = NumberRange.new(2, 4)
	snow.SpreadAngle = Vector2.new(20, 20)
	snow.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	snow.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 0.8),
	})
	snow.Acceleration = Vector3.new(0, -2, 0)
	snow.Parent = emitterPart
end

local function createCandyCanes()
	if ACTIVE_THEME ~= "Christmas" then return end
	for i = 1, 10 do
		local cane = Instance.new("Part")
		cane.Name = "CandyCane"
		cane.Size = Vector3.new(0.4, 4, 0.4)
		cane.Anchored = true
		cane.CanCollide = true
		cane.Material = Enum.Material.SmoothPlastic
		cane.Color = Color3.fromRGB(255, 255, 255)
		local angle = (i / 10) * math.pi * 2
		cane.CFrame = CFrame.new(math.cos(angle) * 18, 2, math.sin(angle) * 18)
		cane.Parent = Workspace

		local stripe = Instance.new("Part")
		stripe.Name = "CandyStripe"
		stripe.Size = Vector3.new(0.45, 0.6, 0.45)
		stripe.Anchored = true
		stripe.CanCollide = false
		stripe.Material = Enum.Material.Neon
		stripe.Color = Color3.fromRGB(220, 30, 30)
		stripe.CFrame = cane.CFrame * CFrame.new(0, 0.5, 0)
		stripe.Parent = Workspace
	end
end

local function createGiftBoxes()
	if ACTIVE_THEME ~= "Christmas" then return end
	local giftColors = {
		Color3.fromRGB(220, 30, 30),
		Color3.fromRGB(30, 160, 60),
		Color3.fromRGB(40, 120, 220),
	}
	for i = 1, 6 do
		local box = Instance.new("Part")
		box.Name = "GiftBox"
		box.Size = Vector3.new(2, 2, 2)
		box.Anchored = true
		box.CanCollide = true
		box.Material = Enum.Material.SmoothPlastic
		box.Color = giftColors[((i - 1) % #giftColors) + 1]
		box.CFrame = CFrame.new(math.random(-15, 15), 1, math.random(-15, 15))
		box.Parent = Workspace

		local ribbon = Instance.new("Part")
		ribbon.Name = "GiftRibbon"
		ribbon.Size = Vector3.new(2.1, 0.2, 0.4)
		ribbon.Anchored = true
		ribbon.CanCollide = false
		ribbon.Material = Enum.Material.Neon
		ribbon.Color = Color3.fromRGB(255, 215, 0)
		ribbon.CFrame = box.CFrame * CFrame.new(0, 1, 0)
		ribbon.Parent = Workspace
	end
end

-- Ejecutar decoración temática
createThemeTrees()
createFence()
createLanterns()
setupThemeMusic()
createSnow()
createCandyCanes()
createGiftBoxes()

-- Efecto Legendary: ParticleEmitter + PointLight
-- Este efecto se aplica en Roblox cuando una mascota es Legendary
-- No use emission de Blender - el efecto se maneja aquí en el servidor
-- Ejemplo de cómo aplicarlo a una parte:
-- local pe = Instance.new("ParticleEmitter")
