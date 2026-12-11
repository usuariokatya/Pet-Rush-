-- Monetization.luau
-- Configuración de Game Passes y Developer Products (Robux) y la lógica PURA de concederlos.
-- Aquí no hay llamadas a Roblox: se puede probar fuera de Studio (tests/content_test.luau).
--
-- IMPORTANTE: los ids están a 0 = "sin configurar". Un id a 0 significa que el botón sale
-- desactivado ("Próximamente") y no se puede comprar nada. Rellénalos desde el Creator
-- Dashboard (ver docs/PUBLICAR.md). No hay nada de pago que bloquee el juego gratis.
--
-- Política de Roblox sobre objetos aleatorios de pago (resumen en docs/MONETIZACION.md):
--  * Los huevos se compran SOLO con monedas del juego, y ningún producto vende monedas.
--  * "Suerte Navideña" modifica probabilidades, así que su efecto se muestra con números
--    y se oculta a jugadores con ArePaidRandomItemsRestricted = true.

local Monetization = {}

Monetization.MaxReceipts = 100 -- cuántos ids de compra recordamos para no duplicar

-- Game Passes (compra única). PassId = 0 hasta que lo rellenes.
Monetization.Passes = {
	DoubleCoins = {
		Id = "DoubleCoins",
		Name = "Monedas dobles",
		Icon = "💰",
		Description = "Ganas el doble de monedas al recoger. Para siempre.",
		PassId = 0,
		PriceHint = 299, -- solo orientativo; el precio real lo pones en el Creator Dashboard
	},
	LuckyEggs = {
		Id = "LuckyEggs",
		Name = "Suerte Navideña",
		Icon = "🍀",
		Description = "Los huevos dan más probabilidad de mascotas raras. Verás las probabilidades exactas en la tienda.",
		PassId = 0,
		PriceHint = 399,
		Luck = 1.5, -- multiplica el peso de las rarezas por encima de la más baja del huevo
		AffectsOdds = true,
	},
	ReindeerGold = {
		Id = "ReindeerGold",
		Name = "Reno Dorado",
		Icon = "🦌",
		Description = "Una mascota legendaria exclusiva. Solo cosmética y de colección: no se vende en huevos.",
		PassId = 0,
		PriceHint = 499,
		PetId = "RenoDorado",
	},
	GoldenTrail = {
		Id = "GoldenTrail",
		Name = "Estela Dorada",
		Icon = "✨",
		Description = "Una estela de destellos dorados al caminar. Solo decoración.",
		PassId = 0,
		PriceHint = 149,
		Cosmetic = "Trail",
	},
	SnowAura = {
		Id = "SnowAura",
		Name = "Aura de Nieve",
		Icon = "❄️",
		Description = "Copos de nieve que giran a tu alrededor. Solo decoración.",
		PassId = 0,
		PriceHint = 149,
		Cosmetic = "Aura",
	},
}
Monetization.PassOrder = { "DoubleCoins", "LuckyEggs", "ReindeerGold", "GoldenTrail", "SnowAura" }

-- Developer Products (se pueden comprar varias veces). ProductId = 0 hasta que lo rellenes.
-- Los caramelos solo sirven para mejoras (Velocidad e Imán), nunca para huevos.
Monetization.Products = {
	CandyPackSmall = {
		Id = "CandyPackSmall",
		Name = "Bolsa de caramelos",
		Icon = "🍬",
		Description = "200 caramelos para mejorar Velocidad e Imán.",
		ProductId = 0,
		PriceHint = 49,
		Candies = 200,
	},
	CandyPackBig = {
		Id = "CandyPackBig",
		Name = "Saco de caramelos",
		Icon = "🎁",
		Description = "1.200 caramelos para mejorar Velocidad e Imán.",
		ProductId = 0,
		PriceHint = 249,
		Candies = 1200,
	},
}
Monetization.ProductOrder = { "CandyPackSmall", "CandyPackBig" }

function Monetization.IsConfigured(id): boolean
	return type(id) == "number" and id > 0 and id == math.floor(id)
end

function Monetization.PassByGameId(passId: number)
	for _, key in ipairs(Monetization.PassOrder) do
		local def = Monetization.Passes[key]
		if Monetization.IsConfigured(def.PassId) and def.PassId == passId then
			return def
		end
	end
	return nil
end

function Monetization.ProductByProductId(productId: number)
	for _, key in ipairs(Monetization.ProductOrder) do
		local def = Monetization.Products[key]
		if Monetization.IsConfigured(def.ProductId) and def.ProductId == productId then
			return def
		end
	end
	return nil
end

-- Lógica pura de datos ---------------------------------------------------------------------

function Monetization.OwnsPass(data, passKey: string): boolean
	return data.Passes ~= nil and data.Passes[passKey] == true
end

-- Concede un pase. Es idempotente: si ya estaba concedido no hace nada y devuelve false.
-- Devuelve true solo la primera vez (así la mascota exclusiva no se duplica).
function Monetization.GrantPass(data, passKey: string): boolean
	local def = Monetization.Passes[passKey]
	if not def then
		return false
	end
	data.Passes = data.Passes or {}
	if data.Passes[passKey] == true then
		return false
	end
	data.Passes[passKey] = true
	if def.PetId then
		data.Pets = data.Pets or {}
		data.Pets[def.PetId] = math.max(1, data.Pets[def.PetId] or 0)
		if data.Discovered then
			data.Discovered[def.PetId] = true
		end
	end
	if def.Cosmetic then
		data.Cosmetics = data.Cosmetics or {}
		if data.Cosmetics[def.Cosmetic] == nil then
			data.Cosmetics[def.Cosmetic] = true -- activo por defecto; el jugador lo puede apagar
		end
	end
	return true
end

function Monetization.HasReceipt(data, purchaseId): boolean
	local key = tostring(purchaseId)
	for _, id in ipairs(data.Receipts or {}) do
		if id == key then
			return true
		end
	end
	return false
end

-- Aplica una compra de producto UNA sola vez por purchaseId.
-- Devuelve "granted" (concedida ahora), "duplicate" (ya estaba) o "unknown" (producto no configurado).
function Monetization.ApplyReceipt(data, purchaseId, productDef): string
	if not productDef then
		return "unknown"
	end
	if Monetization.HasReceipt(data, purchaseId) then
		return "duplicate"
	end

	data.Candies = math.min((data.Candies or 0) + (productDef.Candies or 0), 1e12)

	data.Receipts = data.Receipts or {}
	table.insert(data.Receipts, tostring(purchaseId))
	while #data.Receipts > Monetization.MaxReceipts do
		table.remove(data.Receipts, 1)
	end
	return "granted"
end

-- Multiplicador de suerte efectivo (1 = sin suerte). `restricted` = política de Roblox.
function Monetization.LuckFor(data, restricted: boolean): number
	if restricted then
		return 1
	end
	if Monetization.OwnsPass(data, "LuckyEggs") then
		return Monetization.Passes.LuckyEggs.Luck
	end
	return 1
end

return Monetization
