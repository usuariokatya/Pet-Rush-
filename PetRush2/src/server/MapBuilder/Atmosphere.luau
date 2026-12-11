-- Atmosphere.luau
-- Ambiente de atardecer navideño: cielo azul violáceo con estrellas, bruma suave,
-- brillo (Bloom) para las luces Neon y un toque de color frío.
-- Se aplica una sola vez desde MapBuilder.Build().

local Lighting = game:GetService("Lighting")

local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("PetRush"):WaitForChild("Theme"))

local Atmosphere = {}

local TAG = "PetRushAmbiente"

local function fresh(className: string): Instance
	-- borra el de una ejecución anterior y crea uno nuevo
	local previous = Lighting:FindFirstChild(TAG .. className)
	if previous then
		previous:Destroy()
	end
	local instance = Instance.new(className)
	instance.Name = TAG .. className
	instance.Parent = Lighting
	return instance
end

function Atmosphere.Apply()
	local C = Theme.Colors

	Lighting.ClockTime = 18.2
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(70, 80, 130)
	Lighting.OutdoorAmbient = Color3.fromRGB(110, 120, 170)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 190, 160)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.ExposureCompensation = 0.15 -- un poco más luminoso para que la nieve se vea blanca
	Lighting.ShadowSoftness = 0.3

	local air = fresh("Atmosphere") :: Atmosphere
	air.Density = 0.32
	air.Offset = 0.2
	air.Color = C.Dusk
	air.Decay = C.Night
	air.Glare = 0
	air.Haze = 1.6

	local sky = fresh("Sky") :: Sky
	sky.StarCount = 3000
	sky.SunAngularSize = 8
	sky.MoonAngularSize = 14

	local bloom = fresh("BloomEffect") :: BloomEffect
	bloom.Intensity = 0.6
	bloom.Size = 28
	bloom.Threshold = 1.1

	-- Desenfoque muy suave al fondo: da profundidad barata (no se nota de cerca).
	local depth = fresh("DepthOfFieldEffect") :: DepthOfFieldEffect
	depth.FarIntensity = 0.12
	depth.FocusDistance = 90
	depth.InFocusRadius = 70
	depth.NearIntensity = 0

	local color = fresh("ColorCorrectionEffect") :: ColorCorrectionEffect
	color.Saturation = 0.12
	color.Contrast = 0.06
	color.TintColor = Color3.fromRGB(235, 242, 255)
end

return Atmosphere
