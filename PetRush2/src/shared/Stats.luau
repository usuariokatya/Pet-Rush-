-- Stats.luau
-- Funciones puras que derivan valores a partir de los datos del jugador.
-- `data` es la tabla de datos guardada (ver PlayerData.luau).

local Config = require(script.Parent.Config)
local PetData = require(script.Parent.PetData)
local Rewards = require(script.Parent.Rewards)

local Stats = {}

-- Slots de mascotas equipables.
function Stats.MaxSlots(data): number
	return Config.Slots.Base + (data.ExtraSlots or 0)
end

-- Multiplicador total de las mascotas equipadas: 1 + suma de bonus.
function Stats.PetMultiplier(data): number
	local total = 1
	local petXP = data.PetXP or {}
	for _, petId in ipairs(data.Equipped) do
		local level = Rewards.PetLevel(petXP[petId])
		total += PetData.GetBonus(petId) * Rewards.PetBonusFactor(level)
	end
	return total
end

-- Multiplicador de monedas por Game Pass (Monedas dobles).
function Stats.CoinMultiplier(data): number
	if data.Passes and data.Passes.DoubleCoins == true then
		return 2
	end
	return 1
end

-- Alcance de recogida en studs.
function Stats.PickupRadius(data): number
	return Config.Collect.BaseRadius + Config.Collect.MagnetRadiusPerLevel * (data.Upgrades.Magnet or 0)
end

-- Velocidad de caminar.
function Stats.WalkSpeed(data): number
	return Config.BaseWalkSpeed + Config.Upgrades.Speed.WalkSpeedPerLevel * (data.Upgrades.Speed or 0)
end

-- Cuántas copias de una mascota hay equipadas.
function Stats.EquippedCount(data, petId: string): number
	local n = 0
	for _, id in ipairs(data.Equipped) do
		if id == petId then
			n += 1
		end
	end
	return n
end

return Stats
