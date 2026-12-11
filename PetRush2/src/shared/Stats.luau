-- Stats.luau
-- Funciones puras que derivan valores a partir de los datos del jugador.
-- `data` es la tabla de datos guardada (ver PlayerData.luau).

local Config = require(script.Parent.Config)
local PetData = require(script.Parent.PetData)
local Rewards = require(script.Parent.Rewards)
local TowerData = require(script.Parent.TowerData)

local Stats = {}

-- Slots de mascotas equipables.
-- Ventajas permanentes de la Torre (se derivan del nivel maximo completado; datos sin World = sin ventajas).
local function tower(data)
	local world = data.World
	local t = world and world.Tower
	return TowerData.Permanent(t and t.Level or 0)
end

function Stats.MaxSlots(data): number
	return Config.Slots.Base + (data.ExtraSlots or 0) + tower(data).Slots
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
	local base = 1
	if data.Passes and data.Passes.DoubleCoins == true then
		base = 2
	end
	return base * (1 + tower(data).CoinPct / 100)
end

-- Alcance de recogida en studs.
function Stats.PickupRadius(data): number
	return Config.Collect.BaseRadius
		+ Config.Collect.MagnetRadiusPerLevel * (data.Upgrades.Magnet or 0)
		+ tower(data).Magnet
end

-- Velocidad de caminar.
function Stats.WalkSpeed(data): number
	return Config.BaseWalkSpeed
		+ Config.Upgrades.Speed.WalkSpeedPerLevel * (data.Upgrades.Speed or 0)
		+ tower(data).Speed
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
