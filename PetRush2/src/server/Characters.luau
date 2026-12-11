-- Characters.luau
-- Aplica la velocidad (mejora "Velocidad") al personaje del jugador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Stats = require(Shared:WaitForChild("Stats"))
local PlayerData = require(script.Parent.PlayerData)
local Boosts = require(script.Parent.Boosts)

local Characters = {}

function Characters.Refresh(player: Player)
	local data = PlayerData.Get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if data and humanoid then
		humanoid.WalkSpeed = Stats.WalkSpeed(data) + Boosts.PerkAmount(player, "Speed") -- + ventaja temporal de la Torre
	end
end

local function track(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid")
		Characters.Refresh(player)
	end)
	if player.Character then
		Characters.Refresh(player)
	end
end

function Characters.Start()
	Players.PlayerAdded:Connect(track)
	for _, player in ipairs(Players:GetPlayers()) do
		track(player)
	end
	-- Los datos pueden terminar de cargar después de que aparezca el personaje.
	PlayerData.OnLoaded(Characters.Refresh)
end

return Characters
