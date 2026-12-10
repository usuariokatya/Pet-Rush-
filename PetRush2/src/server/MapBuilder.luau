-- MapBuilder.luau
-- Construye el mapa y la iluminación por código (no depende de nada hecho a mano en Studio).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))

local MapBuilder = {}

local function newPart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance
)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildTree(position: Vector3, color: Color3, parent: Instance)
	local height = 6 + (position.X * 7 + position.Z * 13) % 4
	local trunk = newPart(
		"Trunk",
		Vector3.new(height, 1.6, 1.6),
		CFrame.new(position + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(120, 80, 50),
		Enum.Material.Wood,
		parent
	)
	trunk.Shape = Enum.PartType.Cylinder

	local crown = newPart(
		"Crown",
		Vector3.new(7, 7, 7),
		CFrame.new(position + Vector3.new(0, height + 2, 0)),
		color,
		Enum.Material.SmoothPlastic,
		parent
	)
	crown.Shape = Enum.PartType.Ball
end

local function buildZoneLabel(zone, parent: Instance)
	local anchor = newPart(
		"Label_" .. zone.Id,
		Vector3.new(1, 1, 1),
		CFrame.new(zone.Center + Vector3.new(0, 22, 0)),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		parent
	)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(300, 80)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 250
	gui.Adornee = anchor
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	if zone.Cost > 0 then
		label.Text = ("%s\nNivel %d · %d monedas · x%s"):format(
			zone.Name,
			zone.RequiredLevel,
			zone.Cost,
			tostring(zone.Multiplier)
		)
	else
		label.Text = ("%s\nZona inicial · x%s"):format(zone.Name, tostring(zone.Multiplier))
	end
	label.Parent = gui
end

local function buildLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.5
	Lighting.Ambient = Color3.fromRGB(120, 120, 140)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 160)
	Lighting.GlobalShadows = true

	if not Lighting:FindFirstChild("PetRushAtmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "PetRushAtmosphere"
		atmosphere.Density = 0.25
		atmosphere.Haze = 0.6
		atmosphere.Color = Color3.fromRGB(255, 220, 235)
		atmosphere.Parent = Lighting
	end
	if not Lighting:FindFirstChild("PetRushBloom") then
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "PetRushBloom"
		bloom.Intensity = 0.3
		bloom.Size = 24
		bloom.Threshold = 1.2
		bloom.Parent = Lighting
	end
end

function MapBuilder.Build(): Folder
	local old = Workspace:FindFirstChild("PetRushMap")
	if old then
		old:Destroy()
	end

	local map = Instance.new("Folder")
	map.Name = "PetRushMap"

	-- Suelo general.
	local floorSize = Config.Map.FloorSize
	newPart(
		"Floor",
		floorSize,
		CFrame.new(0, -floorSize.Y / 2, 0),
		Color3.fromRGB(245, 230, 200),
		Enum.Material.Sand,
		map
	)

	-- Discos de zona + árboles + carteles.
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = map

	local rng = Random.new(1234) -- semilla fija: el mapa es igual en cada servidor
	for _, zone in ipairs(Config.Zones) do
		local disc = newPart(
			"Zone_" .. zone.Id,
			Vector3.new(0.2, zone.Radius * 2, zone.Radius * 2),
			CFrame.new(zone.Center + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			zone.GroundColor,
			Enum.Material.Grass,
			map
		)
		disc.Shape = Enum.PartType.Cylinder

		-- Árboles en el borde del disco (los coleccionables aparecen más adentro).
		for i = 1, 14 do
			local angle = (i / 14) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
			local r = zone.Radius - rng:NextNumber(1.5, 4)
			local pos = zone.Center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
			buildTree(pos, zone.TreeColor, decor)
		end

		buildZoneLabel(zone, decor)
	end

	-- Punto de aparición en el centro de la Pradera.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Config.Map.SpawnPosition - Vector3.new(0, 0.5, 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(255, 255, 255)
	spawn.Material = Enum.Material.Neon
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = map

	local collectibles = Instance.new("Folder")
	collectibles.Name = "Collectibles"
	collectibles.Parent = map

	map.Parent = Workspace
	buildLighting()
	return map
end

return MapBuilder
