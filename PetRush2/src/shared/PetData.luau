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
-- Mascotas navideñas: nuevas especies (modelos en assets/blender/mascotas/pets_navidad.py).
PetData.Pets.MunecoNieve = {
	Id = "MunecoNieve",
	Name = "Muñeco de Nieve",
	Rarity = "Common",
	Color = Color3.fromRGB(244, 248, 255),
	Model = "muneco",
}
PetData.Pets.RenoRojo = {
	Id = "RenoRojo",
	Name = "Reno Naricita",
	Rarity = "Rare",
	Color = Color3.fromRGB(154, 106, 62),
	Model = "reno",
}
PetData.Pets.GatoElfo = {
	Id = "GatoElfo",
	Name = "Gato Elfo",
	Rarity = "Epic",
	Color = Color3.fromRGB(200, 34, 46),
	Model = "gato_elfo",
}
PetData.Pets.BolaNavidad = {
	Id = "BolaNavidad",
	Name = "Bola de Navidad",
	Rarity = "Legendary",
	Color = Color3.fromRGB(255, 200, 72),
	Model = "bola",
}
-- Exclusiva del Game Pass "Reno Dorado": NO sale de huevos (Exclusive = true).
PetData.Pets.RenoDorado = {
	Id = "RenoDorado",
	Name = "Reno Dorado",
	Rarity = "Legendary",
	Color = Color3.fromRGB(242, 193, 78),
	Model = "reno",
	Exclusive = true,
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
	"MunecoNieve",
	"RenoRojo",
	"GatoElfo",
	"BolaNavidad",
	"RenoDorado",
}
PetData.StarterPet = "Gominola"

-- Huevos: los pesos de cada huevo suman exactamente 100 (se comprueba abajo).
PetData.Eggs = {
	CaramelEgg = {
		Id = "CaramelEgg",
		Name = "Huevo Caramelo",
		Icon = "🍬",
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
		Icon = "🔔",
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
		local pet = PetData.Pets[petId]
		if pet.Rarity == rarityId and not pet.Exclusive then
			table.insert(list, petId)
		end
	end
	return list
end

-- Pesos efectivos de un huevo (suman 100). `luck` >= 1 multiplica el peso de todas las
-- rarezas salvo la más baja del huevo y se vuelve a normalizar a 100. Con luck = 1 son
-- exactamente los pesos del huevo.
function PetData.EffectiveWeights(eggId: string, luck: number?): { [string]: number }
	local egg = PetData.Eggs[eggId]
	local boost = math.clamp(luck or 1, 1, 3)
	local lowest = nil
	for _, rarityId in ipairs(PetData.RarityOrder) do
		if egg.Weights[rarityId] then
			lowest = rarityId
			break
		end
	end
	local raw, total = {}, 0
	for rarityId, weight in pairs(egg.Weights) do
		local value = if rarityId == lowest then weight else weight * boost
		raw[rarityId] = value
		total += value
	end
	local out = {}
	for rarityId, value in pairs(raw) do
		out[rarityId] = value * 100 / total
	end
	return out
end

-- Reparte `total` (entero) entre `values` en proporción, sin perder ni ganar nada
-- (método del mayor resto). Devuelve una lista de enteros que suma exactamente `total`.
function PetData.Apportion(values: { number }, total: number): { number }
	local sum = 0
	for _, v in ipairs(values) do
		sum += v
	end
	local result, remainders, used = {}, {}, 0
	for i, v in ipairs(values) do
		local exact = v * total / sum
		result[i] = math.floor(exact)
		remainders[i] = { Index = i, Fraction = exact - result[i] }
		used += result[i]
	end
	table.sort(remainders, function(a, b)
		if a.Fraction ~= b.Fraction then
			return a.Fraction > b.Fraction
		end
		return a.Index < b.Index
	end)
	for k = 1, total - used do
		local entry = remainders[k]
		result[entry.Index] += 1
	end
	return result
end

-- Tabla de probabilidades PARA MOSTRAR al jugador antes de abrir un huevo.
-- Los porcentajes tienen 2 decimales y suman exactamente 100.00 (por rareza y, dentro de
-- cada rareza, entre sus mascotas). Devuelve { { Rarity, Percent, Pets = { {PetId, Percent} } } }.
function PetData.OddsTable(eggId: string, luck: number?)
	local weights = PetData.EffectiveWeights(eggId, luck)
	local rarityIds, values = {}, {}
	for _, rarityId in ipairs(PetData.RarityOrder) do
		if weights[rarityId] then
			table.insert(rarityIds, rarityId)
			table.insert(values, weights[rarityId])
		end
	end
	local hundredths = PetData.Apportion(values, 10000)

	local rows = {}
	for i, rarityId in ipairs(rarityIds) do
		local petIds = PetData.PetsOfRarity(rarityId)
		local equal = {}
		for _ = 1, #petIds do
			table.insert(equal, 1)
		end
		local shares = PetData.Apportion(equal, hundredths[i])
		local pets = {}
		for k, petId in ipairs(petIds) do
			table.insert(pets, { PetId = petId, Percent = shares[k] / 100 })
		end
		table.insert(rows, { Rarity = rarityId, Percent = hundredths[i] / 100, Pets = pets })
	end
	return rows
end

-- Tirada ponderada. `rng` es un objeto Random (lo aporta el servidor). `luck` opcional.
function PetData.RollEgg(eggId: string, rng: Random, luck: number?): string?
	local egg = PetData.Eggs[eggId]
	if not egg then
		return nil
	end

	local weights = PetData.EffectiveWeights(eggId, luck)
	local roll = rng:NextNumber() * 100
	local acc = 0
	local chosenRarity = nil
	for _, rarityId in ipairs(PetData.RarityOrder) do
		local weight = weights[rarityId]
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
