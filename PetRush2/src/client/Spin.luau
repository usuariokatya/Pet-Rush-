-- Spin.luau
-- Animación local de los coleccionables: las monedas giran y los caramelos flotan y giran.
-- Es solo visual (el servidor no se entera y su posición real no cambia).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Spin = {}

local TAG = "PetRushCollectible"

local tracked: { [BasePart]: Vector3 } = {}

local function add(instance: Instance)
	if instance:IsA("BasePart") then
		tracked[instance] = instance.Position
	end
end

function Spin.Start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(instance)
		tracked[instance :: BasePart] = nil
	end)
	for _, instance in ipairs(CollectionService:GetTagged(TAG)) do
		add(instance)
	end

	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for part, origin in pairs(tracked) do
			if part.Parent then
				if part:GetAttribute("Kind") == "Coin" then
					part.CFrame = CFrame.new(origin) * CFrame.Angles(0, t * 2.5, 0)
				else
					part.CFrame = CFrame.new(origin + Vector3.new(0, math.sin(t * 2 + origin.X) * 0.4, 0))
						* CFrame.Angles(0, t * 1.8 + origin.X, 0)
				end
			end
		end
	end)
end

return Spin
