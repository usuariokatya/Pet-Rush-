-- Pets.luau
-- Inventario de mascotas: abrir huevos, equipar, desequipar y vender.
-- Los slots y las cantidades se validan aquí; el cliente solo pide acciones.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local PetData = require(Shared:WaitForChild("PetData"))
local Stats = require(Shared:WaitForChild("Stats"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local Guard = require(script.Parent.Guard)
local Engagement = require(script.Parent.Engagement)

local Pets = {}

local rng = Random.new()

-- Publica las mascotas equipadas como atributo: todos los clientes las dibujan.
function Pets.Sync(player: Player)
	local data = PlayerData.Get(player)
	if data then
		player:SetAttribute("EquippedPets", table.concat(data.Equipped, ","))
	end
end

-- Abre un huevo: cobra, sortea y entrega la mascota. Devuelve ok, mensaje.
function Pets.Hatch(player: Player, eggId: string): (boolean, string)
	local egg = PetData.Eggs[eggId]
	local data = PlayerData.Get(player)
	if not egg or not data then
		return false, "Huevo no válido."
	end
	if not Economy.TrySpend(player, "Coins", egg.Cost) then
		return false, ("Te faltan monedas (cuesta %d)."):format(egg.Cost)
	end

	local restricted = player:GetAttribute("PaidRandomRestricted") == true
	local petId = PetData.RollEgg(eggId, rng, Monetization.LuckFor(data, restricted))
	if not petId then
		-- No debería pasar (PetData lo valida al cargar), pero si pasa se devuelve el dinero.
		Economy.Add(player, "Coins", egg.Cost)
		return false, "No se pudo abrir el huevo."
	end

	local isNew = data.Pets[petId] == nil
	data.Pets[petId] = (data.Pets[petId] or 0) + 1
	PlayerData.MarkDirty(player)
	Engagement.OnEgg(player, petId)

	Remotes.Event("HatchResult"):FireClient(player, {
		PetId = petId,
		EggId = eggId,
		IsNew = isNew,
	})
	return true, "¡Huevo abierto!"
end

local function equip(player: Player, petId: string): (boolean, string)
	local data = PlayerData.Get(player)
	if not data or not PetData.Pets[petId] then
		return false, "Mascota no válida."
	end
	if (data.Pets[petId] or 0) <= Stats.EquippedCount(data, petId) then
		return false, "No tienes más copias de esta mascota."
	end
	if #data.Equipped >= Stats.MaxSlots(data) then
		return false, "No tienes slots libres. Quita una mascota o compra un slot."
	end
	table.insert(data.Equipped, petId)
	PlayerData.MarkDirty(player)
	Pets.Sync(player)
	return true, "Mascota equipada."
end

local function unequip(player: Player, petId: string): (boolean, string)
	local data = PlayerData.Get(player)
	if not data then
		return false, "Datos no cargados."
	end
	for i = #data.Equipped, 1, -1 do
		if data.Equipped[i] == petId then
			table.remove(data.Equipped, i)
			PlayerData.MarkDirty(player)
			Pets.Sync(player)
			return true, "Mascota guardada."
		end
	end
	return false, "Esa mascota no está equipada."
end

-- Vende UNA copia que no esté equipada.
local function sell(player: Player, petId: string): (boolean, string)
	local data = PlayerData.Get(player)
	local pet = PetData.Pets[petId]
	if not data or not pet then
		return false, "Mascota no válida."
	end
	local owned = data.Pets[petId] or 0
	if owned <= Stats.EquippedCount(data, petId) then
		return false, "Solo puedes vender copias que no estén equipadas."
	end

	local value = PetData.Rarities[pet.Rarity].SellValue
	if owned == 1 then
		data.Pets[petId] = nil
	else
		data.Pets[petId] = owned - 1
	end
	Economy.Add(player, "Coins", value)
	PlayerData.MarkDirty(player)
	return true, ("Vendida por %d monedas."):format(value)
end

function Pets.Start()
	Remotes.Function("PetAction").OnServerInvoke = function(player, action, petId)
		if not Guard.Allow(player) then
			return { ok = false, message = "Más despacio." }
		end
		if type(action) ~= "string" or type(petId) ~= "string" then
			return { ok = false, message = "Petición no válida." }
		end

		local ok, message
		if action == "Equip" then
			ok, message = equip(player, petId)
		elseif action == "Unequip" then
			ok, message = unequip(player, petId)
		elseif action == "Sell" then
			ok, message = sell(player, petId)
		else
			ok, message = false, "Acción no válida."
		end
		return { ok = ok, message = message }
	end

	PlayerData.OnLoaded(Pets.Sync)
end

return Pets
