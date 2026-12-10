-- Config.luau
-- Configuración global de Pet Rush!. Todo lo "balanceable" vive aquí.
-- Se usa tanto en servidor (validación) como en cliente (mostrar precios).

local Config = {}

-- Guardado -------------------------------------------------------------
Config.DataStoreName = "PetRush_v1"
Config.SchemaVersion = 1
Config.AutosaveSeconds = 60
Config.LoadRetries = 3

-- Recolección ----------------------------------------------------------
Config.Collect = {
	CoinValue = 5, -- monedas base por moneda
	CandyValue = 2, -- caramelos base por caramelo
	CoinXP = 4,
	CandyXP = 3,
	BaseRadius = 6, -- studs de alcance sin mejoras
	MagnetRadiusPerLevel = 1.5, -- studs extra por nivel de Imán
	CoinsPerZone = 24,
	CandiesPerZone = 24,
	RespawnMin = 6, -- segundos
	RespawnMax = 10,
	TickSeconds = 0.1, -- frecuencia del bucle de recogida del servidor
}

-- Combo: recoger seguido sube un multiplicador temporal.
Config.Combo = {
	WindowSeconds = 3,
	StepBonus = 0.05, -- +5% por recogida consecutiva
	MaxCombo = 20, -- tope (x2.0)
}

-- Niveles ----------------------------------------------------------------
Config.Level = {
	BaseXP = 100,
	XPPerLevel = 25, -- cada nivel pide 25 XP más que el anterior
	Max = 100,
	RewardCoinsPerLevel = 25, -- al subir al nivel N recibes N*25 monedas
}

function Config.XPForLevel(level: number): number
	return Config.Level.BaseXP + Config.Level.XPPerLevel * (level - 1)
end

-- Mejoras (se pagan con caramelos) --------------------------------------
Config.BaseWalkSpeed = 16

Config.Upgrades = {
	Speed = {
		Id = "Speed",
		Name = "Velocidad",
		Icon = "👟",
		Description = "+1.5 de velocidad por nivel",
		Currency = "Candies",
		BaseCost = 20,
		Growth = 1.6,
		MaxLevel = 10,
		WalkSpeedPerLevel = 1.5,
	},
	Magnet = {
		Id = "Magnet",
		Name = "Imán",
		Icon = "🧲",
		Description = "+1.5 studs de alcance de recogida por nivel",
		Currency = "Candies",
		BaseCost = 30,
		Growth = 1.6,
		MaxLevel = 10,
	},
}
Config.UpgradeOrder = { "Speed", "Magnet" }

function Config.UpgradeCost(upgradeId: string, currentLevel: number): number
	local u = Config.Upgrades[upgradeId]
	return math.floor(u.BaseCost * (u.Growth ^ currentLevel) + 0.5)
end

-- Slots de mascotas (se pagan con monedas) ------------------------------
Config.Slots = {
	Base = 3,
	MaxExtra = 2,
	ExtraCosts = { 300, 1200 }, -- coste del 1.er y 2.º slot extra
}

-- Zonas ------------------------------------------------------------------
-- Cost = monedas para desbloquear de forma permanente.
Config.Zones = {
	{
		Id = "Meadow",
		Name = "Pradera",
		RequiredLevel = 1,
		Cost = 0,
		Multiplier = 1,
		Center = Vector3.new(0, 0, 0),
		Radius = 70,
		GroundColor = Color3.fromRGB(126, 211, 103),
		TreeColor = Color3.fromRGB(70, 160, 70),
	},
	{
		Id = "SweetForest",
		Name = "Bosque Dulce",
		RequiredLevel = 5,
		Cost = 500,
		Multiplier = 1.5,
		Center = Vector3.new(190, 0, 0),
		Radius = 55,
		GroundColor = Color3.fromRGB(255, 160, 200),
		TreeColor = Color3.fromRGB(255, 105, 160),
	},
	{
		Id = "RainbowCave",
		Name = "Cueva Arcoíris",
		RequiredLevel = 10,
		Cost = 2000,
		Multiplier = 2,
		Center = Vector3.new(-190, 0, 0),
		Radius = 55,
		GroundColor = Color3.fromRGB(150, 120, 240),
		TreeColor = Color3.fromRGB(90, 200, 230),
	},
}

Config.ZoneById = {}
for _, zone in ipairs(Config.Zones) do
	Config.ZoneById[zone.Id] = zone
end
Config.StartingZone = "Meadow"

-- Mapa -------------------------------------------------------------------
Config.Map = {
	FloorSize = Vector3.new(560, 1, 300),
	SpawnPosition = Vector3.new(0, 1, 0),
}

-- Sonidos: deja "" para silenciar. Pon aquí un rbxassetid://... propio
-- (los sonidos antiguos de Roblox pueden estar privados, por eso no se
-- incluye ninguno por defecto).
Config.Sounds = {
	Coin = "",
	Candy = "",
	LevelUp = "",
	Hatch = "",
}

-- Anti-abuso ---------------------------------------------------------------
Config.RemoteCooldown = 0.15 -- segundos mínimos entre peticiones de un jugador

return Config
