-- Spin.luau
-- Animación local de los coleccionables: las monedas giran y los caramelos flotan y giran.
-- Es solo visual (el servidor no se entera y su posición real no cambia).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Spin = {}

local TAG = "PetRushCollectible"

local tracked: { [BasePart]: Vector3 } = {}
-- Piezas decorativas de cada caramelo y su posición relativa (atributo "Offset" puesto por el servidor).
local decor: { [BasePart]: { { Part: BasePart, Offset: CFrame } } } = {}

local function addDecor(main: BasePart, child: Instance)
	local offset = child:GetAttribute("Offset")
	if child:IsA("BasePart") and typeof(offset) == "CFrame" then
		local list = decor[main]
		if not list then
			list = {}
			decor[main] = list
		end
		table.insert(list, { Part = child, Offset = offset })
	end
end

local watching: { [BasePart]: boolean } = {} -- piezas a las que ya se les escucha ChildAdded (no duplicar al reaparecer)

local function add(instance: Instance)
	if instance:IsA("BasePart") then
		tracked[instance] = instance.Position
		for _, child in ipairs(instance:GetChildren()) do
			addDecor(instance, child)
		end
		-- Las piezas pueden llegar un instante después de la principal.
		if not watching[instance] then
			watching[instance] = true
			instance.ChildAdded:Connect(function(child)
				task.defer(addDecor, instance, child)
			end)
		end
	end
end

function Spin.Start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(instance)
		tracked[instance :: BasePart] = nil
		decor[instance :: BasePart] = nil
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
					local list = decor[part]
					if list then
						local base = part.CFrame
						for _, entry in ipairs(list) do
							if entry.Part.Parent then
								entry.Part.CFrame = base * entry.Offset
							end
						end
					end
				end
			end
		end
	end)
end

return Spin
