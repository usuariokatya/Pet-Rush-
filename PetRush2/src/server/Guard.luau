-- Guard.luau
-- Limita la frecuencia de peticiones de cada jugador a los remotes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("Config"))

local Guard = {}

local lastRequest: { [Player]: number } = {}

Players.PlayerRemoving:Connect(function(player)
	lastRequest[player] = nil
end)

-- true si el jugador puede hacer una petición ahora.
function Guard.Allow(player: Player): boolean
	local now = os.clock()
	if now - (lastRequest[player] or 0) < Config.RemoteCooldown then
		return false
	end
	lastRequest[player] = now
	return true
end

return Guard
