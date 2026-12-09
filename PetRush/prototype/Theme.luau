-- Theme.luau
-- Módulo de tema conmutable para Pet Rush!
-- Cambia ACTIVE_THEME a "Christmas" o "Halloween" para alternar.
local Theme = {}

Theme.ACTIVE = "Christmas" -- "Christmas" | "Halloween"

Theme.Presets = {
	Christmas = {
		label = "Navidad",
		musicId = "rbxassetid://1839945406", -- Jingle Bells (APMOfficial, IsPublicDomain=true, Creator Store)
		musicName = "ChristmasMusic",
		sky = { temperature = 5500, tint = Color3.fromRGB(210, 235, 255) },
		fog = { start = 80, end_ = 350, color = Color3.fromRGB(210, 230, 255), density = 0.15 },
		bloom = { intensity = 0.35, size = 24, threshold = 1.2 },
		lantern = { color = Color3.fromRGB(255, 240, 180), light = Color3.fromRGB(255, 220, 150) },
		collectible = "GiftCandy", -- caramelos/bastones
		collectibleColors = { Color3.fromRGB(220, 30, 30), Color3.fromRGB(255, 255, 255) },
		petNames = { "Reno", "MunecoNieve", "GatoElfo", "BolaNavidad" },
	},
	Halloween = {
		label = "Halloween",
		musicId = "rbxassetid://1848354536", -- Relaxed Scene (APMOfficial, IsPublicDomain=true) placeholder
		musicName = "HalloweenMusic",
		sky = { temperature = 2000, tint = Color3.fromRGB(80, 40, 40) },
		fog = { start = 50, end_ = 200, color = Color3.fromRGB(50, 0, 0), density = 0.3 },
		bloom = { intensity = 0.5, size = 20, threshold = 1 },
		lantern = { color = Color3.fromRGB(255, 170, 0), light = Color3.fromRGB(255, 100, 0) },
		collectible = "Pumpkin",
		collectibleColors = { Color3.fromRGB(255, 120, 0), Color3.fromRGB(80, 40, 0) },
		petNames = { "Murcielago", "Fantasma", "Gato_negro", "Calabaza" },
	},
}

function Theme.current()
	return Theme.Presets[Theme.ACTIVE] or Theme.Presets.Christmas
end

return Theme
