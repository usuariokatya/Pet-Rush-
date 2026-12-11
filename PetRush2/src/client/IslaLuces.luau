-- IslaLuces.luau (cliente)
-- Las 4 lamparas de la isla de la Torre cambian de color despacio. El color sale de la hora compartida
-- (IslaData.LampRGB), asi que todos los jugadores ven lo mismo y no viaja nada por la red.
-- Solo trabaja cuando el personaje esta cerca de la isla (unos 4 cambios por segundo, 4 lamparas).
-- Si algo falla (no hay mapa, falta una pieza), no pasa nada: las lamparas se quedan con su color inicial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local TowerData = require(Shared:WaitForChild("TowerData"))
local IslaData = require(Shared:WaitForChild("IslaData"))

local IslaLuces = {}

local NEAR = 260 -- studs a la redonda de la isla
local STEP = 0.25 -- segundos entre cambios

local function findLamps(): { { globe: BasePart, light: PointLight? } }
	local map = Workspace:FindFirstChild("PetRushMap")
	local torre = map and map:FindFirstChild("Torre")
	local decoracion = torre and torre:FindFirstChild("Decoracion")
	local folder = decoracion and decoracion:FindFirstChild("Lamparas")
	local lamps = {}
	if not folder then
		return lamps
	end
	for i = 1, #IslaData.ColorLamps do
		local lamp = folder:FindFirstChild("Lampara_" .. i)
		local globe = lamp and lamp:FindFirstChild("Globo")
		if globe and globe:IsA("BasePart") then
			lamps[i] = { globe = globe, light = globe:FindFirstChildOfClass("PointLight") }
		end
	end
	return lamps
end

function IslaLuces.Start()
	task.spawn(function()
		local lamps = {}
		for _ = 1, 60 do
			lamps = findLamps()
			if #lamps > 0 then
				break
			end
			task.wait(1)
		end
		if #lamps == 0 then
			return
		end
		local isl = TowerData.Island
		while true do
			task.wait(STEP)
			local character = Players.LocalPlayer.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				local p = hrp.Position
				if (p.X - isl.X) ^ 2 + (p.Z - isl.Z) ^ 2 < NEAR * NEAR then
					local t = Workspace:GetServerTimeNow()
					for i, lamp in pairs(lamps) do
						local r, g, b = IslaData.LampRGB(i, t)
						local color = Color3.new(r, g, b)
						lamp.globe.Color = color
						if lamp.light then
							lamp.light.Color = color
						end
					end
				end
			end
		end
	end)
end

return IslaLuces
