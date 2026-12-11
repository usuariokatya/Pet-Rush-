-- PetStyle.luau
-- Aspecto de las mascotas segun su rareza (datos puros, sin Roblox: se prueba con los tests).
-- Se aplica desde codigo sobre cualquier modelo, asi que mejora a TODAS las mascotas sin rehacer ningun FBX.
--   Reflectance : brillo del material (0 = mate, 1 = espejo)
--   GoldTint    : cuanto se mezcla el color de la mascota con dorado (0..1)
--   Gem         : gema flotante sobre la cabeza
--   Belt        : anillo luminoso alrededor del cuerpo
--   Halo        : aureola dorada sobre la cabeza
--   SparkRate   : chispas por segundo (0 = ninguna)
--   LightBoost  : multiplicador de la luz suave de la mascota

local PetStyle = {}

PetStyle.ByRarity = {
	Common = { Reflectance = 0, GoldTint = 0, Gem = false, Belt = false, Halo = false, SparkRate = 0, LightBoost = 1 },
	Rare = { Reflectance = 0.08, GoldTint = 0, Gem = true, Belt = false, Halo = false, SparkRate = 4, LightBoost = 1.5 },
	Epic = { Reflectance = 0.16, GoldTint = 0, Gem = true, Belt = true, Halo = false, SparkRate = 7, LightBoost = 2 },
	Legendary = {
		Reflectance = 0.26,
		GoldTint = 0.15,
		Gem = false,
		Belt = true,
		Halo = true,
		SparkRate = 12,
		LightBoost = 3,
	},
}

function PetStyle.For(rarityId: string)
	return PetStyle.ByRarity[rarityId] or PetStyle.ByRarity.Common
end

return PetStyle
