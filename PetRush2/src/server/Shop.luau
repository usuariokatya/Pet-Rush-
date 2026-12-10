-- Shop.luau
-- Compras: huevos, mejoras, slots de mascota y zonas. Todo validado en servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local Pets = require(script.Parent.Pets)
local Zones = require(script.Parent.Zones)
local Characters = require(script.Parent.Characters)
local Guard = require(script.Parent.Guard)

local Shop = {}

local function buyUpgrade(player: Player, upgradeId: string): (boolean, string)
	local def = Config.Upgrades[upgradeId]
	local data = PlayerData.Get(player)
	if not def or not data then
		return false, "Mejora no válida."
	end

	local level = data.Upgrades[upgradeId] or 0
	if level >= def.MaxLevel then
		return false, "Ya está al nivel máximo."
	end

	local cost = Config.UpgradeCost(upgradeId, level)
	if not Economy.TrySpend(player, def.Currency, cost) then
		return false, ("Te faltan caramelos (cuesta %d)."):format(cost)
	end

	data.Upgrades[upgradeId] = level + 1
	PlayerData.MarkDirty(player)
	if upgradeId == "Speed" then
		Characters.Refresh(player)
	end
	return true, ("%s mejorada al nivel %d."):format(def.Name, level + 1)
end

local function buySlot(player: Player): (boolean, string)
	local data = PlayerData.Get(player)
	if not data then
		return false, "Datos no cargados."
	end
	if data.ExtraSlots >= Config.Slots.MaxExtra then
		return false, "Ya tienes todos los slots."
	end

	local cost = Config.Slots.ExtraCosts[data.ExtraSlots + 1]
	if not Economy.TrySpend(player, "Coins", cost) then
		return false, ("Te faltan monedas (cuesta %d)."):format(cost)
	end

	data.ExtraSlots += 1
	PlayerData.MarkDirty(player)
	return true, "¡Slot de mascota desbloqueado!"
end

function Shop.Start()
	Remotes.Function("Purchase").OnServerInvoke = function(player, kind, id)
		if not Guard.Allow(player) then
			return { ok = false, message = "Más despacio." }
		end
		if not PlayerData.IsReady(player) then
			return { ok = false, message = "Tus datos aún se están cargando." }
		end
		if type(kind) ~= "string" or (id ~= nil and type(id) ~= "string") then
			return { ok = false, message = "Petición no válida." }
		end

		local ok, message
		if kind == "Egg" and id then
			ok, message = Pets.Hatch(player, id)
		elseif kind == "Upgrade" and id then
			ok, message = buyUpgrade(player, id)
		elseif kind == "Slot" then
			ok, message = buySlot(player)
		elseif kind == "Zone" and id then
			ok, message = Zones.Unlock(player, id)
		else
			ok, message = false, "Compra no válida."
		end
		return { ok = ok, message = message }
	end
end

return Shop
