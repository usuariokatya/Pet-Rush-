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

-- Ventajas temporales de "cantidad" (kind = "Speed" o "Magnet"): se suman a la velocidad o al radio del iman.
-- Dan los premios de la Torre. La velocidad se aplica con Characters.Refresh (lo llama quien da la ventaja).
local perks: { [Player]: { [string]: any } } = {}
local PERK_KINDS = { Speed = true, Magnet = true }

function Boosts.GivePerk(player: Player, kind: string, amount: number, seconds: number)
	if not PERK_KINDS[kind] then
		return nil
	end
	local byKind = perks[player]
	if not byKind then
		byKind = {}
		perks[player] = byKind
	end
	local state = Pure.Give(byKind[kind], amount, seconds, now(), MapFeatures.Boost.MaxSeconds)
	byKind[kind] = state
	if state then
		player:SetAttribute("Perk" .. kind, state.Mult)
		player:SetAttribute("Perk" .. kind .. "Until", state.Until)
	end
	return state
end

-- Cantidad extra activa (0 si no hay).
function Boosts.PerkAmount(player: Player, kind: string): number
	local byKind = perks[player]
	return Pure.PerkAmount(byKind and byKind[kind], now())
end

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
	perks[player] = nil
end)

return Boosts
