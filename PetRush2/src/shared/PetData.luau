-- PetData.luau
-- Rarezas, mascotas y huevos. Datos puros: el servidor decide los resultados.

local PetData = {}

PetData.Rarities = {
	Common = {
		Id = "Common",
		Name = "Común",
		Order = 1,
		Color = Color3.fromRGB(190, 190, 190),
		Bonus = 0.10,
		SellValue = 15,
		Scale = 1.0,
	},
	Rare = {
		Id = "Rare",
		Name = "Rara",
		Order = 2,
		Color = Color3.fromRGB(80, 170, 255),
		Bonus = 0.25,
		SellValue = 60,
		Scale = 1.15,
	},
	Epic = {
		Id = "Epic",
		Name = "Épica",
		Order = 3,
		Color = Color3.fromRGB(190, 100, 255),
		Bonus = 0.50,
		SellValue = 200,
		Scale = 1.3,
	},
	Legendary = {
		Id = "Legendary",
		Name = "Legendaria",
		Order = 4,
		Color = Color3.fromRGB(255, 200, 40),
		Bonus = 1.00,
		SellValue = 800,
		Scale = 1.5,
	},
}
PetData.RarityOrder = { "Common", "Rare", "Epic", "Legendary" }

PetData.Pets = {
	Gominola = { Id = "Gominola", Name = "Gominola", Rarity = "Common", Color = Color3.fromRGB(120, 230, 120) },
	Piruleta = { Id = "Piruleta", Name = "Piruleta", Rarity = "Common", Color = Color3.fromRGB(255, 130, 170) },
	Galletita = { Id = "Galletita", Name = "Galletita", Rarity = "Common", Color = Color3.fromRGB(215, 165, 100) },

	Nubecita = { Id = "Nubecita", Name = "Nubecita", Rarity = "Rare", Color = Color3.fromRGB(235, 245, 255) },
	ConejoMenta = { Id = "ConejoMenta", Name = "Conejo Menta", Rarity = "Rare", Color = Color3.fromRGB(150, 240, 210) },
	GatitoFresa = { Id = "GatitoFresa", Name = "Gatito Fresa", Rarity = "Rare", Color = Color3.fromRGB(255, 95, 120) },

	OsitoChoco = { Id = "OsitoChoco", Name = "Osito Choco", Rarity = "Epic", Color = Color3.fromRGB(120, 75, 50) },
	UnicornioDulce = {
		Id = "UnicornioDulce",
		Name = "Unicornio Dulce",
		Rarity = "Epic",
		Color = Color3.fromRGB(255, 190, 240),
	},
	PinguinoHielo = {
		Id = "PinguinoHielo",
		Name = "Pingüino Hielo",
		Rarity = "Epic",
		Color = Color3.fromRGB(120, 200, 255),
	},

	DragonCaramelo = {
		Id = "DragonCaramelo",
		Name = "Dragón Caramelo",
		Rarity = "Legendary",
		Color = Color3.fromRGB(255, 120, 40),
	},
	FenixMiel = {
		Id = "FenixMiel",
		Name = "Fénix de Miel",
		Rarity = "Legendary",
		Color = Color3.fromRGB(255, 205, 60),
	},
}
PetData.PetOrder = {
	"Gominola",
	"Piruleta",
	"Galletita",
	"Nubecita",
	"ConejoMenta",
	"GatitoFresa",
	"OsitoChoco",
	"UnicornioDulce",
	"PinguinoHielo",
	"DragonCaramelo",
	"FenixMiel",
}
PetData.StarterPet = "Gominola"

-- Huevos: los pesos de cada huevo suman exactamente 100 (se comprueba abajo).
PetData.Eggs = {
	CaramelEgg = {
		Id = "CaramelEgg",
		Name = "Huevo Caramelo",
		Icon = "🥚",
		Cost = 50,
		Weights = { Common = 70, Rare = 25, Epic = 5 },
	},
	PetalEgg = {
		Id = "PetalEgg",
		Name = "Huevo Pétalo",
		Icon = "🌸",
		Cost = 250,
		Weights = { Common = 35, Rare = 45, Epic = 17, Legendary = 3 },
	},
	StarEgg = {
		Id = "StarEgg",
		Name = "Huevo Estrella",
		Icon = "⭐",
		Cost = 1000,
		Weights = { Rare = 40, Epic = 45, Legendary = 15 },
	},
}
PetData.EggOrder = { "CaramelEgg", "PetalEgg", "StarEgg" }

-- Bonus de multiplicador que da una mascota (0.10 = +10%).
function PetData.GetBonus(petId: string): number
	local pet = PetData.Pets[petId]
	if not pet then
		return 0
	end
	return PetData.Rarities[pet.Rarity].Bonus
end

-- Mascotas de una rareza concreta.
function PetData.PetsOfRarity(rarityId: string): { string }
	local list = {}
	for _, petId in ipairs(PetData.PetOrder) do
		if PetData.Pets[petId].Rarity == rarityId then
			table.insert(list, petId)
		end
	end
	return list
end

-- Tirada ponderada. `rng` es un objeto Random (lo aporta el servidor).
function PetData.RollEgg(eggId: string, rng: Random): string?
	local egg = PetData.Eggs[eggId]
	if not egg then
		return nil
	end

	local roll = rng:NextNumber() * 100
	local acc = 0
	local chosenRarity = nil
	for _, rarityId in ipairs(PetData.RarityOrder) do
		local weight = egg.Weights[rarityId]
		if weight then
			acc += weight
			chosenRarity = rarityId -- por si el redondeo no llega a entrar
			if roll < acc then
				break
			end
		end
	end

	local candidates = PetData.PetsOfRarity(chosenRarity)
	return candidates[rng:NextInteger(1, #candidates)]
end

-- Validación al cargar: si algún dato está mal, falla pronto y claro.
for eggId, egg in pairs(PetData.Eggs) do
	local total = 0
	for rarityId, weight in pairs(egg.Weights) do
		assert(PetData.Rarities[rarityId], eggId .. ": rareza desconocida " .. rarityId)
		assert(#PetData.PetsOfRarity(rarityId) > 0, eggId .. ": no hay mascotas " .. rarityId)
		total += weight
	end
	assert(total == 100, eggId .. ": los pesos deben sumar 100 (suman " .. total .. ")")
end
assert(PetData.Pets[PetData.StarterPet], "StarterPet no existe")

return PetData
