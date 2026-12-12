-- IslaData.luau
-- Decoracion de la isla de la Torre (datos y funciones PURAS, sin Roblox). La isla copia el estilo de la Plaza y del
-- Lago: casitas con tejado a dos aguas, bancos, munecos de nieve, regalos de colores y MUY pocas luces.
-- Las posiciones son RELATIVAS al centro de la isla (TowerData.Island); MapBuilder/Torre.luau las construye,
-- client/IslaLuces.luau anima el color de la lampara y los tests (tests/isla_test.luau, tests/map_test.luau)
-- comprueban que no tapan el camino ni los carteles ni la montana del parkour.
--
-- Presupuesto de luces: el mapa usa 48 de las 60 luces que permite map_test; la isla anade como MAXIMO 3
-- (2 farolas calidas en el camino de la llegada y 1 lampara que cambia de color). Todo lo demas brilla con material
-- neon, que no cuesta luz real en movil. Los regalos de aqui son SOLO decoracion: no se pueden abrir ni dan nada.

local IslaData = {}

IslaData.LightBudget = 3

-- Farolas calidas (poste de baston con farol, las mismas de la Plaza), a los lados del camino de la llegada.
IslaData.WarmLampHeight = 9
IslaData.WarmLamps = {
	{ -7, 34 },
	{ 7, 34 },
}

-- Lampara que cambia de color (el cliente la anima con la hora compartida: todos ven el mismo color).
IslaData.ColorLampHeight = 7
IslaData.ColorLamps = {
	{ 22, 22 },
}
IslaData.ColorPeriod = 24 -- segundos para dar una vuelta completa a los colores
IslaData.ColorSaturation = 0.55 -- colores suaves, nada que moleste a la vista
IslaData.ColorValue = 1

-- Radio de la zona despejada alrededor de cada pieza (para los tests y para que los arboles no las tapen).
IslaData.LampClear = 2.5

-- Casitas del mismo estilo que las del Lago (14 x 11 studs): { X, Z, EstiloDeColores 1..6 }. Miran hacia la entrada.
IslaData.HouseRadius = 9.5
IslaData.Houses = {
	{ -52, 14, 1 },
	{ 52, 14, 3 },
}

-- Bancos { X, Z, giro } (miran a +X o -X, hacia el camino) y munecos de nieve { X, Z, escala }.
IslaData.Benches = {
	{ -22, 24, -math.pi / 2 },
	{ 22, 38, math.pi / 2 },
}
IslaData.Snowmen = {
	{ -38, 26, 0.9 },
	{ 38, 26, 0.9 },
}

-- Regalos: 2 grupos de 3 cajas, del tamano de los del Taller (3,5 a 5,5 studs).
-- { X, Z, Size, Yaw, Color, Ribbon } con nombres de Theme.Colors.
IslaData.Gifts = {
	-- oeste
	{ -43, -6, 5.5, 0.3, "Red", "Gold" },
	{ -38.8, -8.8, 4, -0.5, "Blue", "Snow" },
	{ -46.6, -1.4, 3.5, 0.9, "Mint", "Red" },
	-- este
	{ 43, -6, 5.5, -0.4, "Blue", "Gold" },
	{ 38.8, -8.8, 4, 0.6, "Pink", "Snow" },
	{ 46.6, -1.4, 3.5, 0.2, "Gold", "Red" },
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
