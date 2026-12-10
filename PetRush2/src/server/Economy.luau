-- Economy.luau
-- Única vía para cambiar monedas, caramelos y XP. Toda validación pasa por aquí.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerData = require(script.Parent.PlayerData)

local Economy = {}

local CURRENCIES = { Coins = true, Candies = true }

local function clampAmount(amount: number): number
	if type(amount) ~= "number" or amount ~= amount then
		return 0
	end
	return math.max(0, math.floor(amount))
end

function Economy.Add(player: Player, currency: string, amount: number)
	assert(CURRENCIES[currency], "moneda desconocida: " .. tostring(currency))
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	amount = clampAmount(amount)
	if amount == 0 then
		return
	end
	data[currency] = math.min(data[currency] + amount, 1e12)
	PlayerData.MarkDirty(player)
end

function Economy.CanAfford(player: Player, currency: string, amount: number): boolean
	local data = PlayerData.Get(player)
	return data ~= nil and data[currency] >= amount
end

-- Cobra si hay saldo. Devuelve true si se cobró.
function Economy.TrySpend(player: Player, currency: string, amount: number): boolean
	assert(CURRENCIES[currency], "moneda desconocida: " .. tostring(currency))
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	amount = clampAmount(amount)
	if data[currency] < amount then
		return false
	end
	data[currency] -= amount
	PlayerData.MarkDirty(player)
	return true
end

function Economy.AddXP(player: Player, amount: number)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	amount = clampAmount(amount)
	if amount == 0 then
		return
	end

	if data.Level >= Config.Level.Max then
		return
	end

	data.XP += amount
	local leveledTo = nil
	while data.Level < Config.Level.Max and data.XP >= Config.XPForLevel(data.Level) do
		data.XP -= Config.XPForLevel(data.Level)
		data.Level += 1
		leveledTo = data.Level
		data.Coins += Config.Level.RewardCoinsPerLevel * data.Level
	end
	if data.Level >= Config.Level.Max then
		data.XP = 0
	end

	PlayerData.MarkDirty(player)

	if leveledTo then
		Remotes.Event("LevelUp"):FireClient(player, {
			Level = leveledTo,
			RewardCoins = Config.Level.RewardCoinsPerLevel * leveledTo,
		})
	end
end

return Economy
