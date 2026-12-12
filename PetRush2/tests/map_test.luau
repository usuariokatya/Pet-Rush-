-- tests/map_test.luau
-- Simulación del mapa FUERA de Roblox: ejecuta MapBuilder.Build() entero contra una
-- API de Roblox falsa y estricta (solo acepta propiedades, clases y Enums reales que el
-- mapa usa; una errata hace fallar la prueba). Comprueba que no hay avisos, que el número
-- de piezas y luces es razonable y que ningún sólido cae sobre los coleccionables.
--
-- NO sustituye ver el mapa en Studio Play: no renderiza nada ni mide rendimiento real.

local failures, passes = 0, 0
local function check(name, cond, detail)
	if cond then
		passes += 1
	else
		failures += 1
		print("  FALLO: " .. name .. (detail and (" -> " .. tostring(detail)) or ""))
	end
end

local warnings = {}
warn = function(...)
	table.insert(warnings, table.concat({ ... }, " "))
end

-- Vector3 ------------------------------------------------------------------------
local V3 = {}
V3.__index = function(t, k)
	if k == "Magnitude" then
		return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
	elseif k == "Unit" then
		local m = math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
		return setmetatable({ X = t.X / m, Y = t.Y / m, Z = t.Z / m }, V3)
	elseif k == "Cross" then
		return function(a, b)
			return setmetatable({ X = a.Y * b.Z - a.Z * b.Y, Y = a.Z * b.X - a.X * b.Z, Z = a.X * b.Y - a.Y * b.X }, V3)
		end
	elseif k == "Lerp" then
		return function(a, b, t)
			return setmetatable({ X = a.X + (b.X - a.X) * t, Y = a.Y + (b.Y - a.Y) * t, Z = a.Z + (b.Z - a.Z) * t }, V3)
		end
	elseif k == "Dot" then
		return function(a, b)
			return a.X * b.X + a.Y * b.Y + a.Z * b.Z
		end
	end
	return V3[k]
end
local function v3(x, y, z)
	assert(type(x) == "number" and type(y) == "number" and type(z) == "number", "Vector3.new con valores no numericos")
	return setmetatable({ X = x, Y = y, Z = z }, V3)
end
V3.__add = function(a, b)
	return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
V3.__sub = function(a, b)
	return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
V3.__unm = function(a)
	return v3(-a.X, -a.Y, -a.Z)
end
V3.__mul = function(a, b)
	if type(a) == "number" then
		return v3(a * b.X, a * b.Y, a * b.Z)
	elseif type(b) == "number" then
		return v3(a.X * b, a.Y * b, a.Z * b)
	end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b)
	if type(b) == "number" then
		return v3(a.X / b, a.Y / b, a.Z / b)
	end
	return v3(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end
V3.__eq = function(a, b)
	return a.X == b.X and a.Y == b.Y and a.Z == b.Z
end
Vector3 = { new = v3 }
Vector2 = {
	new = function(x, y)
		return { X = x, Y = y }
	end,
}
Color3 = {
	new = function(r, g, b)
		return { R = r, G = g, B = b, _c3 = true }
	end,
	fromRGB = function(r, g, b)
		return { R = r / 255, G = g / 255, B = b / 255, _c3 = true }
	end,
}
UDim2 = {
	fromScale = function(x, y)
		return { _udim2 = true, x, y }
	end,
	fromOffset = function(x, y)
		return { _udim2 = true, x, y }
	end,
}
NumberRange = {
	new = function(a, b)
		return { Min = a, Max = b or a }
	end,
}
NumberSequenceKeypoint = {
	new = function(t, v)
		return { Time = t, Value = v }
	end,
}
NumberSequence = {
	new = function(a, b)
		return { _ns = true, a, b }
	end,
}
ColorSequence = {
	new = function(a, b)
		return { _cs = true, a, b }
	end,
}

-- CFrame (posición + matriz de rotación por columnas right/up/back) ---------------------
local CF = {}
CF.__index = function(t, k)
	if k == "Position" then
		return v3(t.x, t.y, t.z)
	elseif k == "LookVector" then
		return v3(-t.r13, -t.r23, -t.r33)
	end
	return CF[k]
end
local function cf(x, y, z, r)
	r = r or { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
	return setmetatable({
		x = x,
		y = y,
		z = z,
		r11 = r[1],
		r12 = r[2],
		r13 = r[3],
		r21 = r[4],
		r22 = r[5],
		r23 = r[6],
		r31 = r[7],
		r32 = r[8],
		r33 = r[9],
	}, CF)
end
local function isCF(t)
	return getmetatable(t) == CF
end
CF.__mul = function(a, b)
	if isCF(b) then
		local x = a.x + a.r11 * b.x + a.r12 * b.y + a.r13 * b.z
		local y = a.y + a.r21 * b.x + a.r22 * b.y + a.r23 * b.z
		local z = a.z + a.r31 * b.x + a.r32 * b.y + a.r33 * b.z
		return cf(x, y, z, {
			a.r11 * b.r11 + a.r12 * b.r21 + a.r13 * b.r31,
			a.r11 * b.r12 + a.r12 * b.r22 + a.r13 * b.r32,
			a.r11 * b.r13 + a.r12 * b.r23 + a.r13 * b.r33,
			a.r21 * b.r11 + a.r22 * b.r21 + a.r23 * b.r31,
			a.r21 * b.r12 + a.r22 * b.r22 + a.r23 * b.r32,
			a.r21 * b.r13 + a.r22 * b.r23 + a.r23 * b.r33,
			a.r31 * b.r11 + a.r32 * b.r21 + a.r33 * b.r31,
			a.r31 * b.r12 + a.r32 * b.r22 + a.r33 * b.r32,
			a.r31 * b.r13 + a.r32 * b.r23 + a.r33 * b.r33,
		})
	end
	return v3(
		a.x + a.r11 * b.X + a.r12 * b.Y + a.r13 * b.Z,
		a.y + a.r21 * b.X + a.r22 * b.Y + a.r23 * b.Z,
		a.z + a.r31 * b.X + a.r32 * b.Y + a.r33 * b.Z
	)
end
function CF.PointToObjectSpace(a, p)
	local dx, dy, dz = p.X - a.x, p.Y - a.y, p.Z - a.z
	return v3(
		a.r11 * dx + a.r21 * dy + a.r31 * dz,
		a.r12 * dx + a.r22 * dy + a.r32 * dz,
		a.r13 * dx + a.r23 * dy + a.r33 * dz
	)
end
CFrame = {
	new = function(x, y, z)
		if y == nil then
			return cf(x.X, x.Y, x.Z)
		end
		assert(type(x) == "number" and type(y) == "number" and type(z) == "number", "CFrame.new invalido")
		return cf(x, y, z)
	end,
	Angles = function(rx, ry, rz)
		local cx, sx, cy, sy, cz, sz =
			math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
		return cf(0, 0, 0, {
			cy * cz,
			-cy * sz,
			sy,
			cx * sz + cz * sx * sy,
			cx * cz - sx * sy * sz,
			-cy * sx,
			sx * sz - cx * cz * sy,
			cz * sx + cx * sy * sz,
			cx * cy,
		})
	end,
	lookAt = function(at, target)
		local look = (target - at).Unit
		local back = -look
		local right = v3(0, 1, 0):Cross(back)
		if right.Magnitude < 1e-6 then
			right = v3(1, 0, 0)
		end
		right = right.Unit
		local up = back:Cross(right)
		return cf(at.X, at.Y, at.Z, {
			right.X,
			up.X,
			back.X,
			right.Y,
			up.Y,
			back.Y,
			right.Z,
			up.Z,
			back.Z,
		})
	end,
}

-- Enums estrictos --------------------------------------------------------------------
local function enum(name, members)
	local set = {}
	for _, m in ipairs(members) do
		set[m] = "Enum." .. name .. "." .. m
	end
	return setmetatable(set, {
		__index = function(_, k)
			error("Enum." .. name .. "." .. tostring(k) .. " no existe")
		end,
	})
end
Enum = {
	Material = enum("Material", {
		"Plastic",
		"SmoothPlastic",
		"Neon",
		"Snow",
		"Ice",
		"Glacier",
		"Wood",
		"WoodPlanks",
		"Cobblestone",
		"Brick",
		"Metal",
		"Fabric",
		"Slate",
		"Glass",
		"Concrete",
		"Granite",
		"Sand",
		"Grass",
	}),
	PartType = enum("PartType", { "Ball", "Block", "Cylinder", "Wedge" }),
	SurfaceType = enum("SurfaceType", { "Smooth", "Studs", "Inlet" }),
	NormalId = enum("NormalId", { "Top", "Bottom", "Front", "Back", "Left", "Right" }),
	Font = enum("Font", { "FredokaOne", "GothamBold", "SourceSans" }),
	SurfaceGuiSizingMode = enum("SurfaceGuiSizingMode", { "PixelsPerStud", "FixedSize" }),
}

-- Random determinista --------------------------------------------------------------------
Random = {
	new = function(seed)
		local s = (seed or 12345) * 2654435761 % 4294967296
		local function nextf()
			s = (s * 1664525 + 1013904223) % 4294967296
			return s / 4294967296
		end
		return {
			NextNumber = function(_, a, b)
				if a == nil then
					return nextf()
				end
				return a + (b - a) * nextf()
			end,
			NextInteger = function(_, a, b)
				return a + math.floor(nextf() * (b - a + 1))
			end,
		}
	end,
}

-- Instance estricta ----------------------------------------------------------------------
local BASE = { "Name", "Parent" }
local function props(...)
	local set = {}
	for _, p in ipairs(BASE) do
		set[p] = true
	end
	for _, p in ipairs({ ... }) do
		set[p] = true
	end
	return set
end
local PART_PROPS = {
	"Size",
	"CFrame",
	"Color",
	"Material",
	"Anchored",
	"CanCollide",
	"CanQuery",
	"CanTouch",
	"CastShadow",
	"AssemblyLinearVelocity",
	"CustomPhysicalProperties",
	"TopSurface",
	"BottomSurface",
	"Transparency",
	"Shape",
	"Reflectance",
}
local function withPart(...)
	local list = { table.unpack(PART_PROPS) }
	for _, p in ipairs({ ... }) do
		table.insert(list, p)
	end
	return props(table.unpack(list))
end
local CLASSES = {
	Part = withPart(),
	SpawnLocation = withPart("Neutral", "Duration", "AllowTeamChangeOnTouch"),
	Folder = props(),
	PointLight = props("Color", "Range", "Brightness", "Shadows", "Enabled"),
	SurfaceGui = props("Face", "SizingMode", "PixelsPerStud", "LightInfluence", "AlwaysOnTop"),
	BillboardGui = props("Size", "AlwaysOnTop", "MaxDistance", "Adornee", "StudsOffset", "LightInfluence"),
	TextLabel = props(
		"Size",
		"BackgroundTransparency",
		"Text",
		"TextColor3",
		"Font",
		"TextScaled",
		"TextStrokeTransparency",
		"TextStrokeColor3",
		"Position"
	),
	ParticleEmitter = props(
		"Texture",
		"Rate",
		"Lifetime",
		"Speed",
		"SpreadAngle",
		"EmissionDirection",
		"Acceleration",
		"Size",
		"Transparency",
		"Color",
		"RotSpeed",
		"Rotation",
		"LightEmission",
		"Drag"
	),
	Atmosphere = props("Density", "Offset", "Color", "Decay", "Glare", "Haze"),
	Sky = props("StarCount", "SunAngularSize", "MoonAngularSize"),
	BloomEffect = props("Intensity", "Size", "Threshold"),
	DepthOfFieldEffect = props("FarIntensity", "FocusDistance", "InFocusRadius", "NearIntensity"),
	ColorCorrectionEffect = props("Saturation", "Contrast", "TintColor", "Brightness"),
}
local LIGHTING_PROPS = {
	ClockTime = true,
	Brightness = true,
	Ambient = true,
	OutdoorAmbient = true,
	ColorShift_Top = true,
	GlobalShadows = true,
	EnvironmentDiffuseScale = true,
	EnvironmentSpecularScale = true,
	ExposureCompensation = true,
	ShadowSoftness = true,
}

local allInstances = {}
local function makeInstance(className, allowed, strict)
	local data = { ClassName = className, Name = className, Children = {} }
	local obj = {}
	local methods = {}
	function methods.FindFirstChild(_, name)
		for _, c in ipairs(data.Children) do
			if c.Name == name then
				return c
			end
		end
	end
	methods.WaitForChild = methods.FindFirstChild
	function methods.Destroy(self)
		local p = data.Parent
		if p then
			local kids = getmetatable(p).__data.Children
			for i, c in ipairs(kids) do
				if c == self then
					table.remove(kids, i)
					break
				end
			end
		end
	end
	function methods.GetChildren()
		return data.Children
	end
	function methods.GetService(_, name)
		return methods._services[name]
	end
	return setmetatable(obj, {
		__data = data,
		__index = function(_, k)
			if methods[k] then
				return methods[k]
			end
			if data[k] ~= nil then
				return data[k]
			end
			for _, c in ipairs(data.Children) do
				if c.Name == k then
					return c
				end
			end
			return nil
		end,
		__newindex = function(self, k, v)
			if strict and not allowed[k] then
				error(("%s no tiene la propiedad '%s' (o no la admite este mock)"):format(className, tostring(k)), 2)
			end
			if k == "Parent" and v then
				if data.Parent then
					methods.Destroy(self)
				end
				table.insert(getmetatable(v).__data.Children, self)
			end
			data[k] = v
		end,
	})
end
Instance = {
	new = function(className)
		local allowed = CLASSES[className]
		if not allowed then
			error("Clase no admitida por el mock: " .. tostring(className))
		end
		local inst = makeInstance(className, allowed, true)
		table.insert(allInstances, inst)
		return inst
	end,
}

-- Servicios y jerarquía de módulos -------------------------------------------------------
local lighting = makeInstance("Lighting", LIGHTING_PROPS, true)
local workspaceObj = makeInstance("Workspace", props(), false)
local replicated = makeInstance("ReplicatedStorage", props(), false)
local services = { Lighting = lighting, ReplicatedStorage = replicated, Workspace = workspaceObj }
game = {
	GetService = function(_, name)
		return assert(services[name], "servicio no simulado: " .. name)
	end,
}
workspace = workspaceObj

local moduleNodes = {}
local function moduleNode(name, path, parent)
	local node = makeInstance("ModuleScript", props(), false)
	node.Name = name
	if parent then
		node.Parent = parent
	end
	moduleNodes[node] = { path = path }
	return node
end

local sharedFolder = makeInstance("Folder", props(), false)
sharedFolder.Name = "PetRush"
sharedFolder.Parent = replicated
local nodeConfig = moduleNode("Config", "shared/Config.luau", sharedFolder)
local nodeTheme = moduleNode("Theme", "shared/Theme.luau", sharedFolder)
local nodeMapFeatures = moduleNode("MapFeatures", "shared/MapFeatures.luau", sharedFolder)
local nodeTrainPath = moduleNode("TrainPath", "shared/TrainPath.luau", sharedFolder)
local nodeTowerPath = moduleNode("TowerPath", "shared/TowerPath.luau", sharedFolder)
local nodeTowerData = moduleNode("TowerData", "shared/TowerData.luau", sharedFolder)
local nodeFun = moduleNode("Fun", "shared/Fun.luau", sharedFolder)
local nodeMapClear = moduleNode("MapClear", "shared/MapClear.luau", sharedFolder)
local nodeIslaData = moduleNode("IslaData", "shared/IslaData.luau", sharedFolder)

local mb = moduleNode("MapBuilder", "server/MapBuilder/init.luau", nil)
local nodeArboles
for _, n in ipairs({
	"Util",
	"Props",
	"Plaza",
	"Camino",
	"Casitas",
	"Lago",
	"Taller",
	"Arboles",
	"Nieve",
	"Tren",
	"Torre",
	"Juegos",
	"Atmosphere",
}) do
	local node = moduleNode(n, "server/MapBuilder/" .. n .. ".luau", mb)
	if n == "Arboles" then
		nodeArboles = node
	end
end

local cache = {}
require = function(node)
	if cache[node] then
		return cache[node]
	end
	local info = assert(moduleNodes[node], "require de un modulo desconocido")
	local previous = script
	script = node
	local result = loadmod(info.path)()
	script = previous
	cache[node] = result
	return result
end

-- Ejecutar el mapa -----------------------------------------------------------------------
script = mb
local MapBuilder = require(mb)
script = mb -- Build() usa script.<Modulo> en tiempo de ejecución
local started = os.clock()
local map = MapBuilder.Build()
local elapsed = os.clock() - started

local Config = require(nodeConfig)

-- Resultados básicos
-- Tren: vía y estaciones
do
	local tren = map:FindFirstChild("Tren")
	local estaciones = tren and tren:FindFirstChild("Estaciones")
	local via = tren and tren:FindFirstChild("Via")
	check("el mapa tiene Tren/Via y Tren/Estaciones", via ~= nil and estaciones ~= nil)
	local withPlatform, withSigns = 0, 0
	for _, st in ipairs(estaciones and estaciones:GetChildren() or {}) do
		if st:FindFirstChild("Anden") then
			withPlatform += 1
		end
		local signs = 0
		for _, c in ipairs(st:GetChildren()) do
			if c.Name:sub(1, 8) == "Letrero_" then
				signs += 1
			end
		end
		if signs == 2 then
			withSigns += 1
		end
	end
	check("4 estaciones, todas con andén", withPlatform == 4, withPlatform)
	check("cada estación tiene 2 carteles", withSigns == 4, withSigns)
	local rails = 0
	for _, c in ipairs(via and via:GetChildren() or {}) do
		if c.Name == "Riel" then
			rails += 1
		end
	end
	check("la vía tiene raíles", rails > 150, rails)
end
check("Build() devuelve una carpeta", map ~= nil and map.ClassName == "Folder")
check("sin avisos al construir (warn)", #warnings == 0, warnings[1])
check("existe SpawnLocation", map:FindFirstChild("SpawnLocation") ~= nil)
check("existe carpeta Collectibles", map:FindFirstChild("Collectibles") ~= nil)
for _, name in ipairs({
	"Plaza",
	"Camino",
	"Casitas",
	"Lago",
	"Taller",
	"Arboles",
	"Nieve",
	"Tren",
	"Torre",
	"Juegos",
	"Limites",
	"Carteles",
}) do
	check("existe carpeta " .. name, map:FindFirstChild(name) ~= nil)
end
check("Atmosphere aplicada (ClockTime)", lighting.ClockTime == 18.2)
check("workspace contiene PetRushMap", workspace:FindFirstChild("PetRushMap") == map)

-- Recorrer todo
local parts, lights, emitters, solids = 0, 0, 0, {}
local function walk(inst)
	for _, c in ipairs(inst.Children) do
		if c.ClassName == "Part" or c.ClassName == "SpawnLocation" then
			parts += 1
			if c.CanCollide and c.Transparency ~= 1 then
				table.insert(solids, c)
			end
		elseif c.ClassName == "PointLight" then
			lights += 1
		elseif c.ClassName == "ParticleEmitter" then
			emitters += 1
		end
		walk(c)
	end
end
walk(map)
print(
	("  piezas=%d  luces=%d  emisores=%d  solidos=%d  tiempo=%.2fs"):format(parts, lights, emitters, #solids, elapsed)
)
check("piezas < 4000", parts < 4000, parts)
check("luces <= 60", lights <= 60, lights)
check("emisores de nieve = 10 + humo", emitters >= 10 and emitters <= 30, emitters)

-- Ninguna pieza de colisión ni de luz fuera del suelo (+20 de margen). La nieve queda arriba.
local size = Config.Map.FloorSize
local outside = 0
local ISLAND = require(nodeTowerData).Island
local function onIsland(p)
	return (p.X - ISLAND.X) ^ 2 + (p.Z - ISLAND.Z) ^ 2 <= (ISLAND.Radius + 6) ^ 2
end
local function scan(inst)
	for _, c in ipairs(inst.Children) do
		if c.ClassName == "Part" and c.Name ~= "Muro" and not onIsland(c.CFrame.Position) then
			local p = c.CFrame.Position
			-- La isla de la Torre (suelo, salas, arboles, portal de vuelta) se comprueba aparte.
			local badY = p.Y < -2 or p.Y > 120
			if math.abs(p.X) > size.X / 2 + 20 or math.abs(p.Z) > size.Z / 2 + 20 or badY then
				outside += 1
				print("  fuera de rango: " .. c.Name .. " en " .. p.X .. "," .. p.Y .. "," .. p.Z)
			end
		end
		scan(c)
	end
end
scan(map)
check("todas las piezas dentro del mapa", outside == 0, outside)

-- Los coleccionables no deben quedar dentro de nada sólido
local function insideSolid(point, margin)
	for _, s in ipairs(solids) do
		if s.Name ~= "Suelo" then
			local l = s.CFrame:PointToObjectSpace(point)
			local hx, hy, hz = s.Size.X / 2 + margin, s.Size.Y / 2 + margin, s.Size.Z / 2 + margin
			local hit
			if s.Shape == Enum.PartType.Cylinder then
				hit = math.abs(l.X) <= hx and (l.Y * l.Y + l.Z * l.Z) <= (hy * hy)
			elseif s.Shape == Enum.PartType.Ball then
				hit = (l.X * l.X + l.Y * l.Y + l.Z * l.Z) <= hx * hx
			else
				hit = math.abs(l.X) <= hx and math.abs(l.Y) <= hy and math.abs(l.Z) <= hz
			end
			if hit then
				return s
			end
		end
	end
	return nil
end

local rng = Random.new(2026)
for _, zone in ipairs(Config.Zones) do
	local bad, firstBad = 0, nil
	for _ = 1, 5000 do
		local p = Config.RandomSpawnPoint(zone, rng)
		local s = insideSolid(p, 0.8)
		if s then
			bad += 1
			firstBad = firstBad or (s.Name .. " @ " .. math.floor(p.X) .. "," .. math.floor(p.Z))
		end
	end
	check(
		("zona %s: 0 de 5000 coleccionables dentro de piezas sólidas"):format(zone.Id),
		bad == 0,
		bad .. " (p.ej. " .. tostring(firstBad) .. ")"
	)
end

local sp = map:FindFirstChild("SpawnLocation")
check(
	"el punto de aparición no está dentro de un sólido",
	insideSolid(Vector3.new(sp.CFrame.Position.X, 3, sp.CFrame.Position.Z), 1.0) == nil
)

-- Torre: 15 salas con 16 plataformas y red, entrada libre y todo dentro del mapa
do
	local TowerData = require(nodeTowerData)
	local torre = map:FindFirstChild("Torre")
	check(
		"el mapa tiene la carpeta Torre con la entrada",
		torre ~= nil and torre:FindFirstChild("Entrada_Torre") ~= nil
	)
	local levels, goodLevels, maxY, minX, maxX, minZ, maxZ = 0, 0, 0, 1e9, -1e9, 1e9, -1e9
	for _, lf in ipairs(torre and torre:GetChildren() or {}) do
		if lf.Name:sub(1, 6) == "Nivel_" then
			levels += 1
			local platforms, nets = 0, 0
			for _, c in ipairs(lf:GetChildren()) do
				if c.Name:match("^P%d+$") or c.Name:match("^Trampolin_%d+$") then
					platforms += 1
				elseif c.Name == "Red" then
					nets += 1
				end
				local p = c.CFrame and c.CFrame.Position
				if p then
					maxY = math.max(maxY, p.Y)
					minX, maxX = math.min(minX, p.X - c.Size.X / 2), math.max(maxX, p.X + c.Size.X / 2)
					minZ, maxZ = math.min(minZ, p.Z - c.Size.Z / 2), math.max(maxZ, p.Z + c.Size.Z / 2)
				end
			end
			local n = tonumber(lf.Name:sub(7))
			local path = require(nodeTowerPath)
			if n <= path.Built then
				if platforms == path.Curve[n].Platforms and nets == 0 then
					goodLevels += 1
				end
			elseif platforms == 16 and nets == 1 then
				goodLevels += 1
			end
		end
	end
	check("15 niveles construidos", levels == 15, levels)
	check("niveles 1 a 3: camino sin red; niveles 4 a 15: 16 plataformas y 1 red", goodLevels == 15, goodLevels)
	check(
		"la torre llega a su altura prevista (cima de 15 niveles)",
		maxY > TowerData.BaseOf(15) and maxY < TowerData.BaseOf(15) + 60,
		maxY
	)
	check(
		"las salas caben dentro de la isla (X y Z, dentro del muro)",
		minX > TowerData.Island.X - TowerData.Island.WallRadius
			and maxX < TowerData.Island.X + TowerData.Island.WallRadius
			and minZ > TowerData.Island.Z - TowerData.Island.WallRadius
			and maxZ < TowerData.Island.Z + TowerData.Island.WallRadius,
		minX .. "," .. maxX .. "," .. minZ .. "," .. maxZ
	)
	-- la entrada no solapa con ninguna otra pieza solida del suelo (nivel del suelo)
	local pad = torre:FindFirstChild("Entrada_Torre"):FindFirstChild("Entrada")
	local clash = nil
	for _, s in ipairs(solids) do
		if
			s ~= pad
			and s.Name ~= "Suelo"
			and s.Parent ~= torre:FindFirstChild("Entrada_Torre")
			and s.CFrame.Position.Y < 8
		then
			local l = s.CFrame:PointToObjectSpace(Vector3.new(pad.CFrame.Position.X, 0.6, pad.CFrame.Position.Z))
			if
				math.abs(l.X) <= s.Size.X / 2 + 7
				and math.abs(l.Z) <= s.Size.Z / 2 + 7
				and math.abs(l.Y) <= s.Size.Y / 2 + 2
			then
				clash = s.Name
			end
		end
	end
	check("la entrada de la Torre no solapa con otras piezas del suelo", clash == nil, clash)
end
-- Juegos: los 13 interactivos nuevos tienen sus piezas, apoyadas en el suelo y dentro del mapa
do
	local FunData = require(nodeFun)
	local juegos = map:FindFirstChild("Juegos")
	check("el mapa tiene la carpeta Juegos", juegos ~= nil)
	local function sub(...)
		local node = juegos
		for _, name in ipairs({ ... }) do
			node = node and node:FindFirstChild(name)
		end
		return node
	end
	local doors = 0
	for n = 1, 24 do
		if sub("Adviento", "Puerta_" .. n) then
			doors += 1
		end
	end
	check("calendario con 24 puertas", doors == 24, doors)
	local lamps, cones, socks, pads = 0, 0, 0, 0
	for i = 1, FunData.Lamps.Count do
		if sub("Farolas", "Farola_" .. i, "Base") and sub("Farolas", "Farola_" .. i, "Bulbo") then
			lamps += 1
		end
	end
	for i = 1, FunData.Skate.Cones do
		if sub("Patinaje", "Cono_" .. i) then
			cones += 1
		end
	end
	for i = 1, 3 do
		if sub("Chimenea", "Calcetin_" .. i) then
			socks += 1
		end
	end
	for i = 1, #FunData.Sites.Trampolines do
		if sub("Trampolines", "Trampolin_" .. i) then
			pads += 1
		end
	end
	check("6 farolas magicas", lamps == FunData.Lamps.Count, lamps)
	check("4 conos de patinaje", cones == FunData.Skate.Cones, cones)
	check("3 calcetines", socks == 3, socks)
	check("3 trampolines", pads == 3, pads)
	local needed = {
		{ "ArbolAdornos", "Cesta" },
		{ "ArbolAdornos", "Adornos" },
		{ "ArcoLuces", "Interruptor" },
		{ "Pesca", "Agujero" },
		{ "Dianas", "Puesto" },
		{ "Dianas", "Diana_1", "Diana" },
		{ "Dianas", "Diana_1", "Centro" },
		{ "Dianas", "Diana_3", "Aro" },
		{ "Tobogan", "Salida" },
		{ "Muneco", "Cuerpo" },
		{ "Muneco", "Sombrero" },
		{ "Muneco", "Bufanda" },
		{ "Muneco", "Nariz" },
		{ "Angeles", "Parche" },
		{ "Angeles", "Figuras" },
		{ "Juguetes", "Boton" },
		{ "Juguetes", "Juguetes" },
	}
	for _, path in ipairs(needed) do
		check("Juegos tiene " .. table.concat(path, "/"), sub(table.unpack(path)) ~= nil)
	end
	local bulbs = 0
	for i = 1, FunData.Arch.Bulbs do
		if sub("ArcoLuces", "Bombilla_" .. i) then
			bulbs += 1
		end
	end
	check("el arco tiene sus bombillas", bulbs == FunData.Arch.Bulbs, bulbs)

	-- todas las piezas dentro del suelo y ninguna por debajo de el
	local lowest, count = 1e9, 0
	local function walk(node)
		for _, c in ipairs(node:GetChildren()) do
			if c.CFrame and c.Size then
				count += 1
				-- el cilindro de Roblox tiene el eje en X (Util.Cylinder lo gira 90 grados)
				local halfHeight = if c.Shape == Enum.PartType.Cylinder then c.Size.X / 2 else c.Size.Y / 2
				lowest = math.min(lowest, c.CFrame.Position.Y - halfHeight)
			end
			walk(c)
		end
	end
	walk(juegos)
	check("Juegos construye piezas (menos de 400)", count > 100 and count < 400, count)
	check("ninguna pieza de Juegos queda bajo el suelo", lowest > -0.3, lowest)

	-- el pino de los adornos y los demas puntos fijos no se pisan entre si
	local sites = FunData.Sites
	local points = {
		Advent = sites.Advent.Position,
		Arbol = sites.OrnamentTree,
		Arco = sites.Arch,
		Tramp1 = sites.Trampolines[1],
		Tramp2 = sites.Trampolines[2],
		Tramp3 = sites.Trampolines[3],
	}
	local minDist, pair = 1e9, ""
	local names = {}
	for name in pairs(points) do
		table.insert(names, name)
	end
	table.sort(names)
	for i = 1, #names do
		for j = i + 1, #names do
			local a, b = points[names[i]], points[names[j]]
			local d = math.sqrt((a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2)
			-- los 3 trampolines estan pegados a proposito (7 a 12 studs entre si)
			local skip = names[i]:sub(1, 5) == "Tramp" and names[j]:sub(1, 5) == "Tramp"
			if not skip and d < minDist then
				minDist, pair = d, names[i] .. "-" .. names[j]
			end
		end
	end
	check("los juegos de la Plaza no se pisan (>= 30 studs)", minDist >= 30, pair .. " " .. minDist)

	-- los puntos de la Plaza quedan fuera del anillo de monedas (r 30..60) y dentro del mapa
	for name, p in pairs(points) do
		local r = math.sqrt(p[1] ^ 2 + p[3] ^ 2)
		check("fuera del anillo de monedas de la Plaza: " .. name, r > 62 and r < 75, r)
	end
end

-- Isla de la Torre: aparte, lejos del suelo principal y de las zonas reservadas, con portales de ida y de vuelta
do
	local TowerData = require(nodeTowerData)
	local MapFeatures = require(nodeMapFeatures)
	local I = TowerData.Island
	local torre = map:FindFirstChild("Torre")
	local isla = torre:FindFirstChild("Isla")
	check("existe la isla de la Torre", isla ~= nil)

	-- lejos del suelo principal (el suelo llega a x = 300) y de las zonas reservadas
	local gap = I.X - I.Radius - size.X / 2
	check("la isla esta a mas de 800 studs del borde del suelo principal", gap > 800, gap)
	for name, r in pairs(MapFeatures.Reserved) do
		local d = math.sqrt((I.X - r.X) ^ 2 + (I.Z - r.Z) ^ 2)
		check("la isla no toca la zona reservada " .. name, d > r.Radius + I.Radius + 300, d)
		-- ademas la torre (cima) queda muy por debajo de su altura
		check(
			"la cima de la torre queda por debajo de la altura reservada de " .. name,
			TowerData.BaseOf(TowerData.Levels) + 100 < r.Y - 500,
			r.Y
		)
	end
	check(
		"la zona reservada de la arena sigue en Y 1200, Z -2400",
		MapFeatures.Reserved.Arena.Y == 1200 and MapFeatures.Reserved.Arena.Z == -2400
	)
	check(
		"la zona reservada del tycoon sigue en Y 1800, Z 2400",
		MapFeatures.Reserved.Tycoon.Y == 1800 and MapFeatures.Reserved.Tycoon.Z == 2400
	)

	-- suelo y muro
	local suelo = isla and isla:FindFirstChild("Suelo")
	check(
		"el suelo de la isla tiene la cara de arriba en y = 0 y colisiona",
		suelo ~= nil and math.abs(suelo.CFrame.Position.Y + suelo.Size.X / 2) < 1e-6 and suelo.CanCollide,
		suelo and (suelo.CFrame.Position.Y + suelo.Size.X / 2)
	)
	local walls, minH, maxGap = 0, 1e9, 0
	local angles = {}
	for _, c in ipairs(isla and isla:GetChildren() or {}) do
		if c.Name:sub(1, 5) == "Muro_" then
			walls += 1
			minH = math.min(minH, c.Size.Y)
			check("el muro colisiona: " .. c.Name, c.CanCollide)
			local p = c.CFrame.Position
			table.insert(angles, math.atan2(p.Z - I.Z, p.X - I.X))
		end
	end
	table.sort(angles)
	for i = 1, #angles do
		local nextA = angles[i % #angles + 1] + (if i == #angles then 2 * math.pi else 0)
		maxGap = math.max(maxGap, (nextA - angles[i]) * I.WallRadius)
	end
	check("la isla tiene un muro continuo (>= 24 tramos)", walls >= 24, walls)
	check("el muro es mas alto que un salto (>= 9 studs)", minH >= 9, minH)
	check("entre dos tramos del muro no queda hueco (separacion <= ancho del tramo)", maxGap <= 20, maxGap)

	-- todo lo que no es el muro, la roca ni arboles queda dentro del muro
	local inside = true
	for _, c in ipairs(isla and isla:GetChildren() or {}) do
		if c.Name:sub(1, 5) ~= "Muro_" and c.Name ~= "Suelo" then
			local p = c.CFrame.Position
			if (p.X - I.X) ^ 2 + (p.Z - I.Z) ^ 2 > I.WallRadius ^ 2 then
				inside = false
			end
		end
	end
	check("las piezas de la isla quedan dentro del muro", inside)

	-- puntos de la isla
	local function inIsland(p, margin)
		return (p.X - I.X) ^ 2 + (p.Z - I.Z) ^ 2 <= (I.WallRadius - margin) ^ 2
	end
	check("la entrada esta dentro de la isla", inIsland(TowerData.Entrance, 10))
	check("la llegada esta dentro de la isla", inIsland(TowerData.Arrival, 10))
	check("el portal de vuelta esta dentro de la isla", inIsland(TowerData.PortalOut, 10))
	local function dist(a, b)
		return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
	end
	check(
		"la llegada esta a mas de 12 studs del portal de vuelta (no se pisan)",
		dist(TowerData.Arrival, TowerData.PortalOut) > 12
	)
	check(
		"la llegada esta a mas de 20 studs de la entrada de la Torre",
		dist(TowerData.Arrival, TowerData.Entrance) > 20
	)
	-- portales
	local ida = torre:FindFirstChild("Portal_Ida")
	local vuelta = torre:FindFirstChild("Portal_Vuelta")
	check(
		"existen el portal de ida y el de vuelta con su Pad y su Cartel",
		ida ~= nil
			and vuelta ~= nil
			and ida:FindFirstChild("Pad") ~= nil
			and ida:FindFirstChild("Cartel") ~= nil
			and vuelta:FindFirstChild("Pad") ~= nil
			and vuelta:FindFirstChild("Cartel") ~= nil
	)
	local TrainPath = require(nodeTrainPath)
	local P = TrainPath.Build(MapFeatures.Train)
	local info = TrainPath.StationInfo(P, "Torre")
	local anden = {
		X = info.X + info.NX * MapFeatures.Train.PlatformOffset,
		Z = info.Z + info.NZ * MapFeatures.Train.PlatformOffset,
	}
	local dAnden = dist(TowerData.PortalIn, anden)
	check(
		"el portal de ida esta junto a la Estacion Torre (<= 30 studs del anden)",
		dAnden <= 30 and dAnden >= 12,
		dAnden
	)
	check(
		"el portal de ida esta en el suelo principal",
		math.abs(TowerData.PortalIn.X) < size.X / 2 - 10 and math.abs(TowerData.PortalIn.Z) < size.Z / 2 - 10
	)
	check(
		"la vuelta lleva a la Plaza (junto al arco de entrada)",
		dist(TowerData.PlazaReturn, Config.Map.SpawnPosition) <= 12
	)
	check(
		"la distancia de uso de los portales es razonable (8..30)",
		TowerData.PortalDistance >= 8 and TowerData.PortalDistance <= 30
	)
	-- los carteles de los portales y de la entrada miran hacia donde llegas
	local function faces(part, target)
		local cf = part.CFrame
		local dx, dz = target.X - cf.Position.X, target.Z - cf.Position.Z
		local len = math.sqrt(dx * dx + dz * dz)
		return (cf.LookVector.X * dx + cf.LookVector.Z * dz) / len
	end
	check(
		"el cartel del portal de ida mira hacia la estacion",
		faces(ida.Cartel, { X = anden.X, Z = anden.Z }) > 0.8,
		faces(ida.Cartel, anden)
	)
	check("el cartel del portal de vuelta mira hacia la llegada", faces(vuelta.Cartel, TowerData.Arrival) > 0.8)
	check("el cartel de la entrada mira hacia la llegada", faces(torre.Entrada_Torre.Cartel, TowerData.Arrival) > 0.8)
	-- el tren y su estacion siguen intactos
	local estaciones = map.Tren:FindFirstChild("Estaciones")
	local torreStation = estaciones and estaciones:FindFirstChild("Estacion_Torre")
	check(
		"la Estacion Torre del tren sigue construida con su anden",
		torreStation ~= nil and torreStation:FindFirstChild("Anden") ~= nil
	)
	check("las 4 estaciones siguen en su sitio", estaciones ~= nil and #estaciones:GetChildren() == 4)
end

-- Despejado: ningun arbol (ni ningun prop alto) tapa un cartel, un panel, una puerta del calendario ni un aviso
do
	local MapClear = require(nodeMapClear)
	local Arboles = require(nodeArboles)

	-- reglas puras con casos inventados
	local sign = { X = 0, Z = 0, NX = 0, NZ = 1, Half = 3 } -- mira hacia +Z
	check("MapClear: un arbol delante del cartel lo tapa", MapClear.BlocksSign({ X = 0, Z = 8, R = 5 }, sign))
	check("MapClear: un arbol detras del cartel no lo tapa", not MapClear.BlocksSign({ X = 0, Z = -12, R = 5 }, sign))
	check("MapClear: un arbol muy a un lado no lo tapa", not MapClear.BlocksSign({ X = 20, Z = 6, R = 5 }, sign))
	check(
		"MapClear: un arbol lejos delante (mas de 14 + radio) no lo tapa",
		not MapClear.BlocksSign({ X = 0, Z = 25, R = 5 }, sign)
	)
	check("MapClear: el follaje que roza el pasillo lo tapa", MapClear.BlocksSign({ X = 8, Z = 6, R = 5 }, sign))
	check(
		"MapClear: un arbol encima de un aviso lo tapa",
		MapClear.BlocksPoint({ X = 3, Z = 0, R = 5 }, { X = 0, Z = 0 })
	)
	check(
		"MapClear: un arbol lejos de un aviso no lo tapa",
		not MapClear.BlocksPoint({ X = 20, Z = 0, R = 5 }, { X = 0, Z = 0 })
	)
	check("MapClear: radio del follaje = 4,6 por la escala", math.abs(MapClear.TreeRadius(2) - 9.2) < 1e-9)

	-- carteles y avisos del mapa construido
	local signs, points = Arboles.Targets(map)
	check("se han encontrado los carteles del mapa (>= 40: estaciones, calendario, entrada...)", #signs >= 40, #signs)
	check("se han encontrado los avisos del mapa (>= 40 puntos)", #points >= 40, #points)
	local doors = 0
	local adv = map.Juegos.Adviento
	for _, c in ipairs(adv:GetChildren()) do
		if c.Name:match("^Puerta_%d+$") then
			doors += 1
		end
	end
	check("las 24 puertas del calendario estan entre los carteles protegidos", doors == 24 and #signs >= 24)

	-- arboles construidos (el pino de adornos va aparte: es el arbol del juego)
	local trees = {}
	local function collect(inst)
		for _, c in ipairs(inst.Children) do
			if c.ClassName == "Part" and c.Name == "Tronco" and inst.Name ~= "ArbolAdornos" then
				local p = c.CFrame.Position
				table.insert(trees, { X = p.X, Z = p.Z, R = MapClear.TreeRadius(MapClear.ScaleFromTrunk(c.Size.X)) })
			end
			collect(c)
		end
	end
	collect(map)
	check("hay arboles suficientes (>= 150)", #trees >= 150, #trees)
	local blocked, what = 0, nil
	for _, t in ipairs(trees) do
		local isBlocked, by = MapClear.Blocked(t, signs, points)
		if isBlocked then
			blocked += 1
			what = ("arbol en %.1f,%.1f tapa %.1f,%.1f"):format(t.X, t.Z, by.X, by.Z)
			print("  tapa: " .. what)
		end
	end
	check("ningun arbol tapa un cartel, un panel, una puerta del calendario ni un aviso", blocked == 0, what)
	local rep = Arboles.Report
	print(("  arboles puestos=%d  movidos=%d  quitados=%d"):format(rep.Placed, #rep.Moved, #rep.Removed))
	if MAP_MOVED then
		for _, m in ipairs(rep.Moved) do
			print(("  movido (%.0f,%.0f) -> (%.0f,%.0f) s=%.2f"):format(m.From.X, m.From.Z, m.To.X, m.To.Z, m.Scale))
		end
	end
	check("se movieron arboles (no se quitaron): quitados <= 12", #rep.Removed <= 12, #rep.Removed)
	check("el informe de arboles cuadra con los construidos", #trees >= rep.Placed, rep.Placed .. " vs " .. #trees)

	-- el calendario: lo que hay delante de las 24 puertas esta libre de props altos
	local panel = adv:FindFirstChild("Panel")
	local look = panel.CFrame.LookVector
	local pos = panel.CFrame.Position
	local blockers = {}
	for _, s2 in ipairs(solids) do
		local p = s2.CFrame.Position
		local dx, dz = p.X - pos.X, p.Z - pos.Z
		local t = dx * look.X + dz * look.Z -- el frente del panel (-Z local) es su LookVector
		local l = dx * look.Z - dz * look.X
		-- Delante de las puertas hay 14 studs de pasillo; ningun solido de mas de 3 studs de alto dentro
		-- (sin contar las piezas del propio calendario, el suelo ni las piezas bajas).
		if
			s2.Parent ~= adv
			and s2.Name ~= "Suelo"
			and s2.Size.Y > 3
			and t > 1
			and t < MapClear.SignDepth
			and math.abs(l) < 9
		then
			table.insert(blockers, s2.Name .. "@" .. string.format("%.0f,%.0f", p.X, p.Z))
		end
	end
	check("delante del calendario no hay solidos altos", #blockers == 0, table.concat(blockers, " "))
end

-- Los interactivos nuevos (Juegos) no se solapan con ninguna pieza solida de otra zona (casitas, taller, arboles...)
do
	local function foot(c)
		local p = c.CFrame.Position
		if c.Shape == Enum.PartType.Cylinder then
			return p.X, p.Z, c.Size.Y / 2, p.Y - c.Size.X / 2, p.Y + c.Size.X / 2
		elseif c.Shape == Enum.PartType.Ball then
			return p.X, p.Z, c.Size.X / 2, p.Y - c.Size.X / 2, p.Y + c.Size.X / 2
		end
		return p.X, p.Z, math.min(c.Size.X, c.Size.Z) / 2, p.Y - c.Size.Y / 2, p.Y + c.Size.Y / 2
	end
	local function isUnder(inst, name)
		local n = inst.Parent
		while n do
			if n.Name == name then
				return true
			end
			n = n.Parent
		end
		return false
	end
	local mine, others = {}, {}
	for _, c in ipairs(solids) do
		if c.Name ~= "Suelo" and c.Name ~= "Muro" and c.Size.Y > 0.3 then
			table.insert(if isUnder(c, "Juegos") then mine else others, c)
		end
	end
	local clashes = {}
	for _, a in ipairs(mine) do
		local ax, az, ar, ay0, ay1 = foot(a)
		for _, b in ipairs(others) do
			local bx, bz, br, by0, by1 = foot(b)
			if ay1 > by0 + 0.2 and by1 > ay0 + 0.2 and (ax - bx) ^ 2 + (az - bz) ^ 2 < (ar + br) ^ 2 * 0.64 then
				table.insert(clashes, a.Parent.Name .. "/" .. a.Name .. " x " .. b.Parent.Name .. "/" .. b.Name)
			end
		end
	end
	check("ninguna pieza solida de Juegos se solapa con otra zona", #clashes == 0, clashes[1])
end

-- Decoracion de la isla: farolas, lamparas que cambian de color y regalos grandes, sin tapar carteles ni avisos
do
	local IslaData = require(nodeIslaData)
	local MapClear = require(nodeMapClear)
	local Arboles = require(nodeArboles)
	local TowerData = require(nodeTowerData)
	local isl = TowerData.Island
	local deco = map.Torre:FindFirstChild("Decoracion")
	check("existe la decoracion de la isla", deco ~= nil)
	local farolas = deco and deco:FindFirstChild("Farolas")
	local lamparas = deco and deco:FindFirstChild("Lamparas")
	local regalos = deco and deco:FindFirstChild("Regalos")
	check("existen Farolas, Lamparas y Regalos", farolas ~= nil and lamparas ~= nil and regalos ~= nil)

	-- luces: solo las del presupuesto (2 farolas + 1 lampara)
	local lights = 0
	local function countLights(inst)
		for _, c in ipairs(inst.Children) do
			if c.ClassName == "PointLight" then
				lights += 1
			end
			countLights(c)
		end
	end
	countLights(deco)
	check(
		"la decoracion usa solo 3 luces reales (2 farolas y 1 lampara)",
		lights <= IslaData.LightBudget and lights == 3,
		lights
	)
	local torreLights = 0
	local function countAll(inst)
		for _, c in ipairs(inst.Children) do
			if c.ClassName == "PointLight" then
				torreLights += 1
			end
			countAll(c)
		end
	end
	countAll(map.Torre)
	check("toda la Torre (isla, casitas, camino y salas) tiene solo 3 luces reales", torreLights == 3, torreLights)

	-- lamparas: cada una con su Globo neon y su luz (el cliente les cambia el color)
	local good = 0
	for i = 1, #IslaData.ColorLamps do
		local lamp = lamparas and lamparas:FindFirstChild("Lampara_" .. i)
		local globe = lamp and lamp:FindFirstChild("Globo")
		local light = nil
		for _, c in ipairs(globe and globe:GetChildren() or {}) do
			if c.ClassName == "PointLight" then
				light = c
			end
		end
		if globe and light and globe.Material == Enum.Material.Neon then
			good += 1
		end
	end
	check("la lampara de color tiene su Globo neon con luz", good == #IslaData.ColorLamps, good)

	-- regalos grandes
	local boxes, big = 0, true
	for _, c in ipairs(regalos and regalos:GetChildren() or {}) do
		if c.Name == "Regalo" then
			boxes += 1
			if c.Size.X < 3.5 then
				big = false
			end
		end
	end
	check("estan todos los regalos (" .. #IslaData.Gifts .. ") y son grandes", boxes == #IslaData.Gifts and big, boxes)

	-- ninguna pieza de la decoracion tapa un cartel ni un aviso (mismas reglas que los arboles)
	local signs, points = Arboles.Targets(map)
	local blockedBy = nil
	local items = {}
	for _, p in ipairs(IslaData.WarmLamps) do
		table.insert(items, { X = isl.X + p[1], Z = isl.Z + p[2], R = IslaData.LampClear })
	end
	for _, p in ipairs(IslaData.ColorLamps) do
		table.insert(items, { X = isl.X + p[1], Z = isl.Z + p[2], R = IslaData.LampClear })
	end
	for _, g in ipairs(IslaData.Gifts) do
		table.insert(items, { X = isl.X + g[1], Z = isl.Z + g[2], R = IslaData.GiftRadius(g[3]) })
	end
	local nFixed = #items
	for _, h in ipairs(IslaData.Houses) do
		table.insert(items, { X = isl.X + h[1], Z = isl.Z + h[2], R = IslaData.HouseRadius, House = true })
	end
	for _, b in ipairs(IslaData.Benches) do
		table.insert(items, { X = isl.X + b[1], Z = isl.Z + b[2], R = 3.4 })
	end
	for _, sn in ipairs(IslaData.Snowmen) do
		table.insert(items, { X = isl.X + sn[1], Z = isl.Z + sn[2], R = 2 })
	end
	for _, it in ipairs(items) do
		local blocked, by = MapClear.Blocked(it, signs, points)
		if blocked then
			-- los puntos de la propia decoracion (que Arboles anade para apartar arboles) no cuentan
			local self = false
			if by and by.NX == nil then
				for _, other in ipairs(items) do
					local reach = if other.House then 6 else 0.1
					if (by.X - other.X) ^ 2 + (by.Z - other.Z) ^ 2 < reach * reach then
						self = true
					end
				end
			end
			if not self then
				blockedBy = ("%.1f,%.1f tapa %.1f,%.1f"):format(it.X, it.Z, by.X, by.Z)
			end
		end
	end
	check("la decoracion no tapa carteles ni avisos de proximidad", blockedBy == nil, blockedBy)

	-- ni pisa los cristales de hielo
	local clash = nil
	for _, c in ipairs(map.Torre.Isla:GetChildren()) do
		if c.Name:sub(1, 8) == "Cristal_" then
			local p = c.CFrame.Position
			for _, it in ipairs(items) do
				if math.sqrt((p.X - it.X) ^ 2 + (p.Z - it.Z) ^ 2) < it.R + 3 then
					clash = c.Name
				end
			end
		end
	end
	check("la decoracion no pisa los cristales de hielo", clash == nil, clash)

	-- casitas, bancos y munecos construidos; montana y camino
	local function childrenNamed(parent, prefix)
		local n = 0
		for _, c in ipairs(parent and parent:GetChildren() or {}) do
			if c.Name:sub(1, #prefix) == prefix then
				n += 1
			end
		end
		return n
	end
	local casitas = deco and deco:FindFirstChild("Casitas")
	check(
		"hay las casitas de la isla (con su puerta y chimenea)",
		childrenNamed(casitas, "Puerta") == #IslaData.Houses and childrenNamed(casitas, "Chimenea") == #IslaData.Houses
	)
	local adornos = deco and deco:FindFirstChild("Adornos")
	check("hay bancos y munecos de nieve", childrenNamed(adornos, "Asiento") == #IslaData.Benches)
	local mont = map.Torre:FindFirstChild("Montana")
	check(
		"hay montana dulce con estrella",
		mont ~= nil and mont:FindFirstChild("Estrella") ~= nil and childrenNamed(mont, "Anillo_") >= 10
	)
	local noCollide = true
	for _, c in ipairs(mont and mont:GetChildren() or {}) do
		if c.CanCollide then
			noCollide = false
		end
	end
	check("la montana no tiene colision (si caes, vuelves al descanso)", noCollide)
	local nivel1 = map.Torre:FindFirstChild("Nivel_1")
	check(
		"el nivel 1 tiene bancos en sus descansos",
		childrenNamed(nivel1, "Asiento") == #require(nodeTowerData).Layout(1).Checkpoints
	)

	-- sin sorpresas con los pinos de la isla
	local rep = Arboles.Report
	local islandRemoved = 0
	for _, r in ipairs(rep.Removed) do
		if (r.X - isl.X) ^ 2 + (r.Z - isl.Z) ^ 2 < 90 ^ 2 then
			islandRemoved += 1
		end
	end
	check("no se han quitado pinos de la isla por la decoracion (<= 3)", islandRemoved <= 3, islandRemoved)
end

print(("%d comprobaciones correctas, %d fallos"):format(passes, failures))
if failures > 0 then
	error("map_test falló")
end
