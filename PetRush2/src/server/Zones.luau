-- Zones.luau
-- Desbloqueo de zonas y expulsión de zonas bloqueadas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)

local Zones = {}

function Zones.IsUnlocked(player: Player, zoneId: string): boolean
	local data = PlayerData.Get(player)
	return data ~= nil and data.Zones[zoneId] == true
end

-- Intenta desbloquear una zona. Devuelve ok, mensaje.
function Zones.Unlock(player: Player, zoneId: string): (boolean, string)
	local zone = Config.ZoneById[zoneId]
	local data = PlayerData.Get(player)
	if not zone or not data then
		return false, "Zona no válida."
	end
	if data.Zones[zoneId] then
		return false, "Ya tienes esta zona."
	end
	if data.Level < zone.RequiredLevel then
		return false, ("Necesitas nivel %d."):format(zone.RequiredLevel)
	end
	if not Economy.TrySpend(player, "Coins", zone.Cost) then
		return false, ("Te faltan monedas (cuesta %d)."):format(zone.Cost)
	end
	data.Zones[zoneId] = true
	PlayerData.MarkDirty(player)
	return true, ("¡Zona desbloqueada: %s!"):format(zone.Name)
end

-- Devuelve el punto de aparición de la partida.
local function spawnPoint(): Vector3
	local map = Workspace:FindFirstChild("PetRushMap")
	local spawn = map and map:FindFirstChild("SpawnLocation")
	if spawn and spawn:IsA("BasePart") then
		return spawn.Position + Vector3.new(0, 4, 0)
	end
	return Config.Map.SpawnPosition + Vector3.new(0, 4, 0)
end

function Zones.Start()
	local lastWarning: { [Player]: number } = {}

	Players.PlayerRemoving:Connect(function(player)
		lastWarning[player] = nil
	end)

	-- Si alguien entra a una zona que no ha desbloqueado, vuelve al inicio.
	task.spawn(function()
		while true do
			task.wait(0.25)
			for _, player in ipairs(Players:GetPlayers()) do
				local data = PlayerData.Get(player)
				local character = player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				if data and hrp then
					local pos = hrp.Position
					for _, zone in ipairs(Config.Zones) do
						if not data.Zones[zone.Id] then
							local dx = pos.X - zone.Center.X
							local dz = pos.Z - zone.Center.Z
							if dx * dx + dz * dz < zone.Radius * zone.Radius then
								character:PivotTo(CFrame.new(spawnPoint()))
								local now = os.clock()
								if now - (lastWarning[player] or 0) > 3 then
									lastWarning[player] = now
									Remotes.Event("Notify"):FireClient(
										player,
										("🔒 %s está bloqueada. Desbloquéala en la Tienda."):format(zone.Name),
										"warn"
									)
								end
								break
							end
						end
					end
				end
			end
		end
	end)
end

return Zones
