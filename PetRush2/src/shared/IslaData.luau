-- IslaData.luau
-- Decoracion de la isla de la Torre (datos y funciones PURAS, sin Roblox): farolas con luz calida, lamparas que
-- cambian de color y regalos decorativos grandes. Las posiciones son RELATIVAS al centro de la isla
-- (TowerData.Island); MapBuilder/Torre.luau las construye, client/IslaLuces.luau anima el color y los tests
-- (tests/isla_test.luau, tests/map_test.luau) comprueban que no tapan el camino ni los carteles.
--
-- Presupuesto de luces: el mapa usa 48 de las 60 luces que permite map_test; la isla anade como MAXIMO 10
-- (6 farolas + 4 lamparas). Todo lo demas brilla con material neon, que no cuesta luz real en movil.
-- Los regalos de aqui son SOLO decoracion: no se pueden abrir ni dan nada.

local IslaData = {}

IslaData.LightBudget = 10

-- Farolas calidas (poste de baston con farol), a los lados del camino de la llegada a la entrada de la Torre.
IslaData.WarmLampHeight = 9
IslaData.WarmLamps = {
	{ -7, 34 },
	{ 7, 34 },
	{ -9.5, 22 },
	{ 9.5, 22 },
	{ -10, 9 },
	{ 10, 9 },
}

-- Lamparas que cambian de color (el cliente las anima con la hora compartida: todos ven el mismo color).
IslaData.ColorLampHeight = 7
IslaData.ColorLamps = {
	{ -17, 14 },
	{ 17, 14 },
	{ -17, -16 },
	{ 17, -16 },
}
IslaData.ColorPeriod = 24 -- segundos para dar una vuelta completa a los colores
IslaData.ColorSaturation = 0.55 -- colores suaves, nada que moleste a la vista
IslaData.ColorValue = 1

-- Radio de la zona despejada alrededor de cada pieza (para los tests y para que los arboles no las tapen).
IslaData.LampClear = 2.5

-- Regalos: 5 grupos de 2 o 3 cajas grandes. { X, Z, Size, Yaw, Color, Ribbon } con nombres de Theme.Colors.
IslaData.Gifts = {
	-- oeste
	{ -50, -14, 7, 0.3, "Red", "Gold" },
	{ -45.2, -17.2, 5, -0.5, "Blue", "Snow" },
	{ -53.5, -9.2, 4, 0.9, "Mint", "Red" },
	-- este
	{ 50, 14, 7, -0.4, "Blue", "Gold" },
	{ 54.8, 10.8, 5, 0.6, "Pink", "Snow" },
	{ 46.5, 18.8, 4, 0.2, "Gold", "Red" },
	-- norte
	{ 14, -50, 7, 0.1, "Pink", "Snow" },
	{ 18.8, -53.2, 5, -0.7, "Gold", "Blue" },
	-- sur (detras de la llegada)
	{ 14, 50, 7, 0.5, "Mint", "Red" },
	{ 18.8, 46.8, 5, 0.9, "Red", "Snow" },
	-- oeste-sur, cerca del portal de vuelta (sin tapar su cartel)
	{ -40, 22, 6, -0.2, "Gold", "Red" },
	{ -35.2, 25.2, 4.5, 0.4, "Blue", "Gold" },
}
IslaData.GiftReach = 9.5 -- las cajas de un grupo caben dentro de este radio de su centro

-- Radio que ocupa una caja de lado `size` girada (diagonal / 2).
function IslaData.GiftRadius(size: number): number
	return size * 0.7072
end

-- Posicion absoluta a partir de una relativa.
function IslaData.World(center, rx: number, rz: number): (number, number)
	return center.X + rx, center.Z + rz
end

-- HSV (0..1) a RGB (0..1), sin Color3 para poder probarlo fuera de Roblox.
function IslaData.HsvToRgb(h: number, s: number, v: number): (number, number, number)
	h = h % 1
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	i = i % 6
	if i == 0 then
		return v, t, p
	elseif i == 1 then
		return q, v, p
	elseif i == 2 then
		return p, v, t
	elseif i == 3 then
		return p, q, v
	elseif i == 4 then
		return t, p, v
	end
	return v, p, q
end

-- Color de la lampara `index` (1..#ColorLamps) en el instante `t` (workspace:GetServerTimeNow()).
-- Cada lampara va desfasada una cuarta parte de la vuelta; sin saltos bruscos.
function IslaData.LampRGB(index: number, t: number): (number, number, number)
	local phase = (t / IslaData.ColorPeriod) + (index - 1) / #IslaData.ColorLamps
	return IslaData.HsvToRgb(phase, IslaData.ColorSaturation, IslaData.ColorValue)
end

return IslaData
