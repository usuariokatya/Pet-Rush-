-- Nieve.luau
-- Nevada: 10 emisores de partículas en una rejilla de 5 x 2 sobre todo el mapa.
-- Cada emisor es una pieza invisible de 130 x 160 studs a 48 de altura.
-- Coste aproximado: Rate 60 x vida 8 s ~ 480 copos vivos por emisor.

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("PetRush"):WaitForChild("Config"))
local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("PetRush"):WaitForChild("Theme"))
local Util = require(script.Parent.Util)

local Nieve = {}

local FLAKE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

function Nieve.Build(root: Instance)
	local folder = Util.Folder(root, "Nieve")
	local size = Config.Map.FloorSize

	local columns, rows = 5, 2
	local cellX = size.X / columns
	local cellZ = size.Z / rows

	for i = 1, columns do
		for j = 1, rows do
			local x = -size.X / 2 + cellX * (i - 0.5)
			local z = -size.Z / 2 + cellZ * (j - 0.5)
			local emitterPart = Util.Part(
				folder,
				"Nevada",
				Vector3.new(cellX, 1, cellZ),
				CFrame.new(x, 48, z),
				Theme.Colors.Snow,
				nil,
				false,
				1
			)

			local emitter = Instance.new("ParticleEmitter")
			emitter.Texture = FLAKE_TEXTURE
			emitter.Color = ColorSequence.new(Theme.Colors.Snow)
			emitter.Rate = 60
			emitter.Lifetime = NumberRange.new(7, 9)
			emitter.Speed = NumberRange.new(5, 7)
			emitter.EmissionDirection = Enum.NormalId.Bottom
			emitter.SpreadAngle = Vector2.new(25, 25)
			emitter.Acceleration = Vector3.new(1.5, 0, 0.5)
			emitter.RotSpeed = NumberRange.new(-60, 60)
			emitter.Rotation = NumberRange.new(0, 360)
			emitter.Size = NumberSequence.new(0.35, 0.7)
			emitter.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.1, 0.1),
				NumberSequenceKeypoint.new(0.9, 0.1),
				NumberSequenceKeypoint.new(1, 1),
			})
			emitter.LightEmission = 0.4
			emitter.Parent = emitterPart
		end
	end
end

return Nieve
