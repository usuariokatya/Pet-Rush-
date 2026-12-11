-- tests/content_test.luau
-- Pruebas de la lógica PURA del contenido (sin Roblox): monetización, probabilidades de
-- huevos, recompensas diarias, misiones, logros, ruleta, evento y nivel de mascotas.
-- Ejecutar con el arnés de tests/README.md.

local failures, passes = 0, 0
local function check(name, cond, detail)
	if cond then
		passes += 1
	else
		failures += 1
		print("  FALLO: " .. name .. (detail and (" -> " .. tostring(detail)) or ""))
	end
end

warn = function() end
Vector3 = {
	new = function(x, y, z)
		return { X = x, Y = y, Z = z }
	end,
}
Color3 = {
	fromRGB = function(r, g, b)
		return { R = r, G = g, B = b }
	end,
	new = function(r, g, b)
		return { R = r, G = g, B = b }
	end,
}

local modules = {}
require = function(m)
	return m
end
local function load(path)
	script = { Parent = modules }
	return loadmod(path)()
end

modules.Theme = load("shared/Theme.luau")
modules.Config = load("shared/Config.luau")
modules.PetData = load("shared/PetData.luau")
modules.Stats = load("shared/Stats.luau")
local PetData, Monetization, Stats = modules.PetData, load("shared/Monetization.luau"), modules.Stats
modules.Monetization = Monetization

local function newRng(seed)
	local s = seed
	return {
		NextNumber = function()
			s = (s * 1664525 + 1013904223) % 4294967296
			return s / 4294967296
		end,
		NextInteger = function(self, a, b)
			return a + math.floor(self:NextNumber() * (b - a + 1))
		end,
	}
end

----------------------------------------------------------------------------------------
print("== Probabilidades de huevos ==")
for _, eggId in ipairs(PetData.EggOrder) do
	for _, luck in ipairs({ 1, 1.5, 2.5 }) do
		local rows = PetData.OddsTable(eggId, luck)
		local totalHundredths = 0
		local petsOk = true
		for _, row in ipairs(rows) do
			totalHundredths += math.floor(row.Percent * 100 + 0.5)
			local sub = 0
			for _, pet in ipairs(row.Pets) do
				sub += math.floor(pet.Percent * 100 + 0.5)
			end
			if sub ~= math.floor(row.Percent * 100 + 0.5) then
				petsOk = false
			end
		end
		check(
			("%s suerte %.1f: porcentajes suman 100.00"):format(eggId, luck),
			totalHundredths == 10000,
			totalHundredths
		)
		check(("%s suerte %.1f: pesos por mascota suman lo de su rareza"):format(eggId, luck), petsOk)
	end
end
do
	local base = PetData.EffectiveWeights("CaramelEgg", 1)
	check("suerte 1 deja los pesos originales", base.Common == 70 and base.Rare == 25 and base.Epic == 5)
	local lucky = PetData.EffectiveWeights("CaramelEgg", 1.5)
	check("suerte sube Rara y Épica", lucky.Rare > 25 and lucky.Epic > 5)
	check("suerte baja la Común", lucky.Common < 70)
	local total = 0
	for _, w in pairs(lucky) do
		total += w
	end
	check("pesos con suerte suman 100", math.abs(total - 100) < 1e-9, total)
end
do
	local counts = { Rare = 0, Epic = 0, Legendary = 0, Common = 0 }
	local rng = newRng(7)
	local N = 100000
	for _ = 1, N do
		local petId = PetData.RollEgg("PetalEgg", rng, 1.5)
		counts[PetData.Pets[petId].Rarity] += 1
	end
	local expected = PetData.EffectiveWeights("PetalEgg", 1.5)
	check(
		"tirada con suerte respeta los pesos efectivos (±1%)",
		math.abs(counts.Legendary / N * 100 - expected.Legendary) < 1
			and math.abs(counts.Common / N * 100 - expected.Common) < 1
	)
end
do
	local exclusiveDrops = false
	local rng = newRng(99)
	for _ = 1, 20000 do
		for _, eggId in ipairs(PetData.EggOrder) do
			local petId = PetData.RollEgg(eggId, rng, 3)
			if PetData.Pets[petId].Exclusive then
				exclusiveDrops = true
			end
		end
	end
	check("las mascotas exclusivas NUNCA salen de huevos", not exclusiveDrops)
	check("Reno Dorado existe y es exclusiva", PetData.Pets.RenoDorado and PetData.Pets.RenoDorado.Exclusive == true)
end
do
	local r = PetData.Apportion({ 1, 1, 1 }, 100)
	check("Apportion reparte 100 entre 3 sin perder nada", r[1] + r[2] + r[3] == 100 and r[1] == 34)
end

----------------------------------------------------------------------------------------
print("== Monetización ==")
do
	local data = { Candies = 10, Pets = {}, Passes = {}, Receipts = {}, Cosmetics = {} }
	check("ids a 0 = sin configurar", not Monetization.IsConfigured(Monetization.Passes.DoubleCoins.PassId))
	check("PassByGameId con id sin configurar = nil", Monetization.PassByGameId(0) == nil)

	check("primera concesión de pase = true", Monetization.GrantPass(data, "DoubleCoins") == true)
	check(
		"segunda concesión del mismo pase = false (idempotente)",
		Monetization.GrantPass(data, "DoubleCoins") == false
	)
	check("OwnsPass", Monetization.OwnsPass(data, "DoubleCoins"))
	check("pase desconocido = false", Monetization.GrantPass(data, "NoExiste") == false)
	check("DoubleCoins duplica monedas", Stats.CoinMultiplier(data) == 2)
	check("sin pase, x1", Stats.CoinMultiplier({ Passes = {} }) == 1)

	Monetization.GrantPass(data, "ReindeerGold")
	check("Reno Dorado entra al inventario una vez", data.Pets.RenoDorado == 1)
	data.Pets.RenoDorado = 1
	Monetization.GrantPass(data, "ReindeerGold")
	check("Reno Dorado no se duplica", data.Pets.RenoDorado == 1)

	Monetization.GrantPass(data, "GoldenTrail")
	check("cosmético activo por defecto", data.Cosmetics.Trail == true)

	check("suerte sin pase = 1", Monetization.LuckFor(data, false) == 1)
	Monetization.GrantPass(data, "LuckyEggs")
	check("suerte con pase = 1.5", Monetization.LuckFor(data, false) == 1.5)
	check("suerte con restricción regional = 1", Monetization.LuckFor(data, true) == 1)
end
do
	-- Productos: se simula un id configurado sin tocar la config real.
	local product = { Id = "Test", ProductId = 123, Candies = 200 }
	local data = { Candies = 0, Receipts = {} }
	check("compra nueva = granted", Monetization.ApplyReceipt(data, 5001, product) == "granted")
	check("caramelos sumados", data.Candies == 200)
	check("misma compra = duplicate", Monetization.ApplyReceipt(data, 5001, product) == "duplicate")
	check("duplicado no suma", data.Candies == 200)
	check("otra compra = granted", Monetization.ApplyReceipt(data, 5002, product) == "granted" and data.Candies == 400)
	check("producto desconocido = unknown", Monetization.ApplyReceipt(data, 5003, nil) == "unknown")
	check("unknown no suma ni apunta recibo", data.Candies == 400 and not Monetization.HasReceipt(data, 5003))

	for i = 1, Monetization.MaxReceipts + 20 do
		Monetization.ApplyReceipt(data, 10000 + i, product)
	end
	check("lista de recibos con tope", #data.Receipts == Monetization.MaxReceipts)
	check("los recientes se recuerdan", Monetization.HasReceipt(data, 10000 + Monetization.MaxReceipts + 20))
end

print(("%d comprobaciones correctas, %d fallos"):format(passes, failures))
if failures > 0 then
	error("content_test falló")
end
