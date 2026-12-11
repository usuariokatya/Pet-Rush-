-- Config.luau
-- Configuración global de Pet Rush!. Todo lo "balanceable" vive aquí.
-- Se usa tanto en servidor (validación) como en cliente (mostrar precios).

local Theme = require(script.Parent.Theme)

local Config = {}

-- Guardado -------------------------------------------------------------
Config.DataStoreName = "PetRush_v1"
Config.SchemaVersion = 2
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
	Height = 2.4, -- altura (studs) a la que flotan los coleccionables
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
		Icon = "🎯",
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
-- Spawn = área donde aparecen monedas y caramelos: un anillo de radio Min..Max
--         alrededor de (Center + Offset). Está elegida para que NUNCA caiga dentro
--         de árboles, casas, taller ni farolas (lo comprueba tests/map_test.luau).
-- Entrance = dónde cuelga el cartel con el nombre de la zona.
Config.Zones = {
	{
		Id = "Plaza",
		Name = "Plaza Navideña",
		RequiredLevel = 1,
		Cost = 0,
		Multiplier = 1,
		Center = Vector3.new(0, 0, 0),
		Radius = 75,
		GroundColor = Theme.Colors.Snow,
		Spawn = { OffsetX = 0, OffsetZ = 0, Min = 30, Max = 60 },
		Entrance = Vector3.new(0, 17, 68),
	},
	{
		Id = "Lago",
		Name = "Lago Helado",
		RequiredLevel = 5,
		Cost = 500,
		Multiplier = 1.5,
		Center = Vector3.new(200, 0, 0),
		Radius = 60,
		GroundColor = Theme.Colors.SnowShade,
		Spawn = { OffsetX = 0, OffsetZ = 0, Min = 0, Max = 34 },
		Entrance = Vector3.new(136, 15, 0),
	},
	{
		Id = "Taller",
		Name = "Taller de Santa",
		RequiredLevel = 10,
		Cost = 2000,
		Multiplier = 2,
		Center = Vector3.new(-200, 0, 0),
		Radius = 60,
		GroundColor = Theme.Colors.Cream,
		Spawn = { OffsetX = 0, OffsetZ = 18, Min = 0, Max = 28 },
		Entrance = Vector3.new(-136, 15, 0),
	},
}

Config.ZoneById = {}
for _, zone in ipairs(Config.Zones) do
	Config.ZoneById[zone.Id] = zone
end
Config.StartingZone = "Plaza"

-- Punto aleatorio (uniforme en el anillo) donde puede aparecer un coleccionable.
function Config.RandomSpawnPoint(zone, rng: Random): Vector3
	local s = zone.Spawn
	local minSq = s.Min * s.Min
	local maxSq = s.Max * s.Max
	local radius = math.sqrt(minSq + rng:NextNumber() * (maxSq - minSq))
	local angle = rng:NextNumber() * math.pi * 2
	return Vector3.new(
		zone.Center.X + s.OffsetX + math.cos(angle) * radius,
		Config.Collect.Height,
		zone.Center.Z + s.OffsetZ + math.sin(angle) * radius
	)
end

-- Mapa -------------------------------------------------------------------
Config.Map = {
	FloorSize = Vector3.new(600, 1, 320), -- x, grosor, z
	SpawnPosition = Vector3.new(0, 1, 68), -- entrada de la Plaza, mirando al árbol
}

-- Sonidos: deja "" para silenciar. Pon aquí un rbxassetid://... propio
-- (los sonidos antiguos de Roblox pueden estar privados, por eso no se
-- incluye ninguno por defecto).
Config.Sounds = {
	Coin = "",
	Candy = "",
	LevelUp = "",
	Hatch = "",
	TowerCheckpoint = "", -- checkpoint de la torre (vacio: sin sonido hasta que subas uno propio)
	TowerComplete = "", -- nivel de la torre completado
	TrainWhistle = "", -- silbato del tren: pega aqui tu propio sonido (rbxassetid://...) cuando lo subas
}

-- Anti-abuso ---------------------------------------------------------------
Config.RemoteCooldown = 0.15 -- segundos mínimos entre peticiones de un jugador

return Config
