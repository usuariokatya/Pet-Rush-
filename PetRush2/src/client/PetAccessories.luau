-- PetAccessories.luau
-- Acabado y adornos de las mascotas segun su rareza (ver shared/PetStyle.luau).
--   Finish(part, def)  : brillo del material y un toque dorado en las legendarias.
--   Add(model, def)    : gema, anillo y aureola (Parts anchoradas dentro del modelo, se mueven con PivotTo).
-- Todo es opcional: si algo falla, la mascota se ve igual que antes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local PetData = require(Shared:WaitForChild("PetData"))
local PetStyle = require(Shared:WaitForChild("PetStyle"))

local PetAccessories = {}

local GOLD = Color3.fromRGB(255, 205, 60)

function PetAccessories.Finish(part: BasePart, def: any)
	local style = PetStyle.For(def.Rarity)
	part.Reflectance = style.Reflectance
	if style.GoldTint > 0 then
		part.Color = part.Color:Lerp(GOLD, style.GoldTint)
	end
end

local function piece(model: Model, name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = model
	return p
end

function PetAccessories.Add(model: Model, def: any)
	local style = PetStyle.For(def.Rarity)
	if not (style.Gem or style.Belt or style.Halo) then
		return
	end
	local rarity = PetData.Rarities[def.Rarity]
	local ok, err = pcall(function()
		local cf, size = model:GetBoundingBox()
		local unit = math.max(size.Y, 0.5)
		local width = math.max(size.X, size.Z)
		local top = cf.Position + Vector3.new(0, size.Y / 2, 0)
		if style.Gem then
			local g = unit * 0.16
			piece(
				model,
				"Gem",
				Enum.PartType.Block,
				Vector3.new(g, g, g),
				CFrame.new(top + Vector3.new(0, unit * 0.2, 0)) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
				rarity.Color
			)
		end
		if style.Halo then
			local ring = piece(
				model,
				"Halo",
				Enum.PartType.Cylinder,
				Vector3.new(unit * 0.05, width * 0.8, width * 0.8),
				CFrame.new(top + Vector3.new(0, unit * 0.18, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				GOLD
			)
			ring.Transparency = 0.15
		end
		if style.Belt then
			local belt = piece(
				model,
				"Belt",
				Enum.PartType.Cylinder,
				Vector3.new(unit * 0.04, width * 1.08, width * 1.08),
				CFrame.new(cf.Position) * CFrame.Angles(0, 0, math.rad(90)),
				rarity.Color
			)
			belt.Transparency = 0.4
		end
	end)
	if not ok then
		warn("[PetRush] No se pudieron poner los adornos de " .. tostring(model.Name) .. ": " .. tostring(err))
	end
end

return PetAccessories
