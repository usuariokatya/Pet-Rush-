-- Boosts.luau (servidor)
-- Ventajas temporales GRATIS ("Puntos x3", "Puntos x2"). El servidor decide y cuenta el tiempo;
-- el cliente solo lee los atributos BoostMult y BoostUntil del jugador para mostrar la cuenta atrás.
-- Nunca se venden por Robux (ver docs/CUMPLIMIENTO.md). La lógica pura está en shared/Boosts.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Pure = require(Shared:WaitForChild("Boosts"))
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))

local Boosts = {}

local states: { [Player]: any } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- Da un boost (multiplicador y segundos). Devuelve el estado resultante.
function Boosts.Give(player: Player, mult: number, seconds: number)
	local state = Pure.Give(states[player], mult, seconds, now(), MapFeatures.Boost.MaxSeconds)
	states[player] = state
	if state then
		player:SetAttribute("BoostMult", state.Mult)
		player:SetAttribute("BoostUntil", state.Until)
	end
	return state
end

-- Multiplicador actual de un jugador (1 si no tiene ninguno activo).
function Boosts.Multiplier(player: Player): number
	return Pure.Multiplier(states[player], now())
end

function Boosts.Remaining(player: Player): number
	return Pure.Remaining(states[player], now())
end

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

return Boosts
