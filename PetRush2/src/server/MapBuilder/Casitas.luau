-- Casitas.luau
-- Seis casitas nevadas alrededor del Lago Helado (zona "Lago"), con ventanas encendidas,
-- coronas en la puerta, chimeneas con humo y muñecos de nieve entre ellas.
--
-- Medidas (studs) por casita: 14 de ancho x 11 de fondo x 7.5 de pared, tejado a 34°
-- (cumbrera a ~11.2). Están a 46 studs del centro del lago, mirando hacia él, y dejan
-- libre el oeste (ángulo 180°) por donde llega el camino.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Theme = require(Shared:WaitForChild("Theme"))
local Util = require(script.Parent.Util)
local Props = require(script.Parent.Props)

local C = Theme.Colors
local M = Util.Mat

local Casitas = {}

local HOUSE_RADIUS = 46
local ANGLES = { 130, 80, 30, -20, -70, -120 } -- grados; 180° queda libre para el camino

local STYLES = {
	{ Wall = C.Cream, WallMat = M.Plastic, Roof = C.Red },
	{ Wall = C.Brick, WallMat = M.Brick, Roof = C.WoodDark },
	{ Wall = C.Mint, WallMat = M.Plastic, Roof = C.RedDark },
	{ Wall = C.WoodLight, WallMat = M.Planks, Roof = C.Pine },
	{ Wall = C.Pink, WallMat = M.Plastic, Roof = C.Blue },
	{ Wall = C.SnowShade, WallMat = M.Plastic, Roof = C.Brick },
}

local function buildHouse(folder: Instance, origin: CFrame, style, lights: boolean?)
	local W, D, H = 14, 11, 7.5
	local ridge = Props.Gable(folder, origin, {
		W = W,
		D = D,
		H = H,
		Pitch = 34,
		Wall = style.Wall,
		WallMat = style.WallMat,
		Roof = style.Roof,
		RoofMat = M.Plastic,
	})
	local front = -D / 2

	-- puerta, pomo y corona
	Util.Part(
		folder,
		"Puerta",
		Vector3.new(2.6, 4.6, 0.4),
		origin * CFrame.new(0, 2.3 + 0.9, front - 0.1),
		C.WoodDark,
		M.Wood,
		false
	)
	Util.Ball(folder, "Pomo", 0.35, origin * CFrame.new(0.9, 3.2, front - 0.4), C.Gold, M.Metal, false)
	local wreath = origin * CFrame.new(0, 4.4, front - 0.4) * CFrame.Angles(math.rad(90), 0, 0)
	Util.Cylinder(folder, "Corona", 0.8, 0.3, wreath, C.Pine, M.Plastic, false)
	Util.Ball(folder, "LazoCorona", 0.45, origin * CFrame.new(0, 3.75, front - 0.5), C.Red, M.Plastic, false)

	-- ventanas con luz cálida
	for _, x in ipairs({ -3.9, 3.9 }) do
		local base = origin * CFrame.new(x, 4.6, front - 0.05)
		Util.Part(folder, "MarcoVentana", Vector3.new(2.6, 2.6, 0.3), base, C.Snow, M.Plastic, false)
		local pane = Util.Part(
			folder,
			"Cristal",
			Vector3.new(2.0, 2.0, 0.35),
			base * CFrame.new(0, 0, -0.05),
			C.WarmLight,
			M.Neon,
			false
		)
		Util.Part(
			folder,
			"Travesano",
			Vector3.new(0.15, 2.0, 0.4),
			base * CFrame.new(0, 0, -0.1),
			C.Snow,
			M.Plastic,
			false
		)
		Util.Part(
			folder,
			"Travesano",
			Vector3.new(2.0, 0.15, 0.4),
			base * CFrame.new(0, 0, -0.1),
			C.Snow,
			M.Plastic,
			false
		)
		Util.Part(
			folder,
			"NieveAlfeizar",
			Vector3.new(2.8, 0.35, 0.8),
			base * CFrame.new(0, -1.4, -0.3),
			C.Snow,
			M.Snow,
			false
		)
		if x < 0 and lights ~= false then
			Util.Light(pane, C.WarmLight, 20, 1.0)
		end
	end

	-- chimenea en la vertiente trasera
	local roofY = H + ridge - H -- altura de cumbrera sobre la pared
	local chimney = origin * CFrame.new(W / 4, H + roofY / 2 + 1.2, D / 4)
	Util.Part(folder, "Chimenea", Vector3.new(1.6, 5, 1.6), chimney, C.Brick, M.Brick, false)
	Util.Part(
		folder,
		"NieveChimenea",
		Vector3.new(2.0, 0.4, 2.0),
		chimney * CFrame.new(0, 2.7, 0),
		C.Snow,
		M.Snow,
		false
	)
	local smokeSource =
		Util.Part(folder, "Humo", Vector3.new(0.5, 0.5, 0.5), chimney * CFrame.new(0, 3.2, 0), C.Snow, nil, false, 1)
	Props.Smoke(smokeSource)
end

-- Una casita igual que las del Lago, para otros sitios (la isla de la Torre). `lights = false` quita la luz de la
-- ventana (el humo de la chimenea se queda). `styleIndex` 1..6 elige colores de pared y tejado.
function Casitas.House(folder: Instance, origin: CFrame, styleIndex: number, lights: boolean?)
	buildHouse(folder, origin, STYLES[(styleIndex - 1) % #STYLES + 1], lights)
end

function Casitas.Build(root: Instance)
	local folder = Util.Folder(root, "Casitas")
	local zone = Config.ZoneById.Lago
	local center = zone.Center

	for i, degrees in ipairs(ANGLES) do
		local angle = math.rad(degrees)
		local position =
			Vector3.new(center.X + math.cos(angle) * HOUSE_RADIUS, 0, center.Z + math.sin(angle) * HOUSE_RADIUS)
		-- CFrame.lookAt hace que el frente (-Z) apunte al centro del lago
		local origin = CFrame.lookAt(position, Vector3.new(center.X, 0, center.Z))
		buildHouse(folder, origin, STYLES[(i - 1) % #STYLES + 1])
	end

	-- muñecos de nieve entre casitas (r=44, fuera del anillo de aparición)
	for _, degrees in ipairs({ 105, 5, -95 }) do
		local angle = math.rad(degrees)
		local position = Vector3.new(center.X + math.cos(angle) * 43, 0, center.Z + math.sin(angle) * 43)
		local toCenter = math.atan2(-(position.X - center.X), -(position.Z - center.Z))
		Props.Snowman(folder, position, 0.9, toCenter)
	end
end

return Casitas
