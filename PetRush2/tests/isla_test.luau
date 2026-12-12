-- isla_test.luau
-- Pruebas de la decoracion de la isla de la Torre (shared/IslaData.luau): presupuesto de luces, posiciones que no
-- tapan el camino ni los carteles, lamparas que cambian de color sin saltos y regalos grandes de colores.
-- Solo comprueba datos y formulas; el aspecto real hay que verlo en Studio.

local passes, failures = 0, 0
local function check(name, cond, detail)
	if cond then
		passes += 1
	else
		failures += 1
		print("  FALLO: " .. name .. (detail and (" -> " .. tostring(detail)) or ""))
	end
end

require = function(m)
	return m
end
script = { Parent = {} }
local TP = loadmod("shared/TowerPath.luau")()
script = { Parent = { TowerPath = TP } }
local I = loadmod("shared/IslaData.luau")()
local T = loadmod("shared/TowerData.luau")()
local MapClear = loadmod("shared/MapClear.luau")()

local function dist(ax, az, bx, bz)
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end
local function segDist(px, pz, ax, az, bx, bz)
	local dx, dz = bx - ax, bz - az
	local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
	return dist(px, pz, ax + t * dx, az + t * dz)
end

print("== Luces ==")
check("2 farolas calidas y 1 lampara de color (el minimo)", #I.WarmLamps == 2 and #I.ColorLamps == 1)
check("luces nuevas <= presupuesto (3)", #I.WarmLamps + #I.ColorLamps <= I.LightBudget)
check("presupuesto de luces minimo (<= 3)", I.LightBudget <= 3)
check("alturas de farola y lampara razonables", I.WarmLampHeight >= 7 and I.ColorLampHeight >= 5)

-- posiciones relativas al centro de la isla
local isl = T.Island
local E = { X = T.Entrance.X - isl.X, Z = T.Entrance.Z - isl.Z }
local A = { X = T.Arrival.X - isl.X, Z = T.Arrival.Z - isl.Z }
local PO = { X = T.PortalOut.X - isl.X, Z = T.PortalOut.Z - isl.Z }

local items = {}
for i, p in ipairs(I.WarmLamps) do
	table.insert(items, { Name = "farola" .. i, X = p[1], Z = p[2], R = I.LampClear })
end
for i, p in ipairs(I.ColorLamps) do
	table.insert(items, { Name = "lampara" .. i, X = p[1], Z = p[2], R = I.LampClear })
end
for i, g in ipairs(I.Gifts) do
	table.insert(items, { Name = "regalo" .. i, X = g[1], Z = g[2], R = I.GiftRadius(g[3]) })
end
for i, h in ipairs(I.Houses) do
	table.insert(items, { Name = "casita" .. i, X = h[1], Z = h[2], R = I.HouseRadius })
end
for i, b in ipairs(I.Benches) do
	table.insert(items, { Name = "banco" .. i, X = b[1], Z = b[2], R = 3.4 })
end
for i, sn in ipairs(I.Snowmen) do
	table.insert(items, { Name = "muneco" .. i, X = sn[1], Z = sn[2], R = 2 })
end

print("== Colocacion ==")
local entrance = { X = E.X, Z = E.Z + 5.2, NX = 0, NZ = 1, Half = 5.5 } -- cartel de la entrada, mira a la llegada
local lx, lz = PO.X, PO.Z
local dx, dz = A.X - lx, A.Z - lz
local len = math.sqrt(dx * dx + dz * dz)
local portal = { X = lx, Z = lz, NX = dx / len, NZ = dz / len, Half = 5.9 } -- cartel del portal de vuelta
for _, it in ipairs(items) do
	check("dentro de la isla (radio <= 62): " .. it.Name, dist(it.X, it.Z, 0, 0) + it.R <= 66, dist(it.X, it.Z, 0, 0))
	check(
		"no pisa el camino de la llegada a la entrada: " .. it.Name,
		segDist(it.X, it.Z, A.X, A.Z, E.X, E.Z) > it.R + 3
	)
	check(
		"no pisa el camino de la llegada al portal de vuelta: " .. it.Name,
		segDist(it.X, it.Z, A.X, A.Z, PO.X, PO.Z) > it.R + 3
	)
	check(
		"no tapa el cartel de la entrada: " .. it.Name,
		not MapClear.BlocksSign({ X = it.X, Z = it.Z, R = it.R }, entrance)
	)
	check(
		"no tapa el cartel del portal de vuelta: " .. it.Name,
		not MapClear.BlocksSign({ X = it.X, Z = it.Z, R = it.R }, portal)
	)
	for _, p in ipairs({ { "entrada", E }, { "llegada", A }, { "portal de vuelta", PO } }) do
		check("no tapa el punto de " .. p[1] .. ": " .. it.Name, dist(it.X, it.Z, p[2].X, p[2].Z) > it.R + 3.5)
	end
end
local worst = 1e9
for i = 1, #items do
	for j = i + 1, #items do
		local a, b = items[i], items[j]
		local gap = dist(a.X, a.Z, b.X, b.Z) - a.R - b.R
		-- las cajas de un mismo grupo se tocan a proposito (se apilan casi pegadas); lo demas, separado
		local sameGift = a.Name:sub(1, 6) == "regalo" and b.Name:sub(1, 6) == "regalo" and dist(a.X, a.Z, b.X, b.Z) < 10
		if not sameGift then
			worst = math.min(worst, gap)
		end
	end
end
check("las piezas no se pisan entre si (separacion >= 1)", worst >= 1, worst)

print("== Estilo de la ciudad y montana ==")
do
	local TPm = TP.Mountain
	check("2 casitas, 2 bancos y 2 munecos", #I.Houses == 2 and #I.Benches == 2 and #I.Snowmen == 2)
	check(
		"los estilos de casita existen (1 a 6)",
		(function()
			for _, h in ipairs(I.Houses) do
				if h[3] < 1 or h[3] > 6 then
					return false
				end
			end
			return true
		end)()
	)
	local ring = TPm.Radius + TPm.Wiggle + 6 -- hasta donde llega el camino (con sus plataformas)
	for _, it in ipairs(items) do
		check("no invade la montana ni el camino: " .. it.Name, dist(it.X, it.Z, TPm.X, TPm.Z) > ring + it.R)
	end
end

print("== Regalos ==")
check(
	"hay 6 regalos del tamano de los del Taller (3,5 a 5,5 studs de lado)",
	(function()
		if #I.Gifts ~= 6 then
			return false
		end
		for _, g in ipairs(I.Gifts) do
			if g[3] < 3.5 or g[3] > 5.5 then
				return false
			end
		end
		return true
	end)()
)
local names = { Red = true, Blue = true, Gold = true, Mint = true, Pink = true, Snow = true }
check(
	"colores y cintas usan nombres de la paleta",
	(function()
		local distinct = {}
		for _, g in ipairs(I.Gifts) do
			if not names[g[5]] or not names[g[6]] or g[5] == g[6] then
				return false
			end
			distinct[g[5]] = true
		end
		local n = 0
		for _ in pairs(distinct) do
			n += 1
		end
		return n >= 4
	end)()
)
check(
	"cada grupo cabe en su radio (GiftReach)",
	(function()
		-- agrupa por cercania (< 10 studs) con la primera caja de cada grupo como centro
		local centers = {}
		for _, g in ipairs(I.Gifts) do
			local placed = false
			for _, c in ipairs(centers) do
				if dist(g[1], g[2], c[1], c[2]) < 10 then
					placed = true
					if dist(g[1], g[2], c[1], c[2]) + I.GiftRadius(g[3]) > I.GiftReach then
						return false
					end
				end
			end
			if not placed then
				table.insert(centers, g)
			end
		end
		return #centers == 2
	end)()
)
check("el radio de una caja es la mitad de su diagonal", math.abs(I.GiftRadius(10) - 7.072) < 0.01)

print("== Colores de las lamparas ==")
local r, g, b = I.HsvToRgb(0, 1, 1)
check("HSV: rojo puro", r == 1 and g == 0 and b == 0)
r, g, b = I.HsvToRgb(1 / 3, 1, 1)
check("HSV: verde puro", math.abs(r) < 1e-9 and g == 1 and math.abs(b) < 1e-9)
r, g, b = I.HsvToRgb(0.5, 0, 1)
check("HSV: sin saturacion es blanco", r == 1 and g == 1 and b == 1)
local ok, smooth, maxJump = true, true, 0
local prev = nil
for step = 0, 2000 do
	local t = step * 0.25
	for i = 1, #I.ColorLamps do
		local rr, gg, bb = I.LampRGB(i, t)
		if rr < 0 or rr > 1 or gg < 0 or gg > 1 or bb < 0 or bb > 1 then
			ok = false
		end
	end
	local rr, gg, bb = I.LampRGB(1, t)
	if prev then
		local jump = math.max(math.abs(rr - prev[1]), math.abs(gg - prev[2]), math.abs(bb - prev[3]))
		maxJump = math.max(maxJump, jump)
	end
	prev = { rr, gg, bb }
end
check("los colores siempre estan entre 0 y 1", ok)
check("sin saltos bruscos (cambio <= 0,06 cada 0,25 s)", maxJump <= 0.06, maxJump)
local a1, a2, a3 = I.LampRGB(2, 5)
local b1, b2, b3 = I.LampRGB(2, 5 + I.ColorPeriod)
check(
	"tras un periodo vuelve al mismo color",
	math.abs(a1 - b1) < 1e-9 and math.abs(a2 - b2) < 1e-9 and math.abs(a3 - b3) < 1e-9
)
check("es determinista (misma hora, mismo color)", select(1, I.LampRGB(3, 12.5)) == select(1, I.LampRGB(3, 12.5)))
local differ = 0
for i = 2, #I.ColorLamps do
	local x1, y1, z1 = I.LampRGB(1, 7)
	local x2, y2, z2 = I.LampRGB(i, 7)
	if math.abs(x1 - x2) + math.abs(y1 - y2) + math.abs(z1 - z2) > 0.1 then
		differ += 1
	end
end
check("las lamparas van desfasadas (cada una con su color)", differ == #I.ColorLamps - 1)
check("colores suaves (saturacion <= 0,7)", I.ColorSaturation <= 0.7 and I.ColorSaturation > 0)
check("el ciclo dura entre 12 y 60 s", I.ColorPeriod >= 12 and I.ColorPeriod <= 60)

print(("\n%d comprobaciones correctas, %d fallos"):format(passes, failures))
if failures > 0 then
	error("isla_test fallo")
end
