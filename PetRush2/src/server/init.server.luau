-- init.server.luau
-- Punto de entrada del servidor. Los demás archivos de esta carpeta son módulos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("Remotes"))
Remotes.Init() -- debe ir antes que cualquier módulo que use remotes

local MapBuilder = require(script.MapBuilder)
local PlayerData = require(script.PlayerData)
local Pets = require(script.Pets)
local Characters = require(script.Characters)
local Zones = require(script.Zones)
local Collectibles = require(script.Collectibles)
local Shop = require(script.Shop)
local Monetization = require(script.Monetization)
local Engagement = require(script.Engagement)
local ModelLoader = require(script.ModelLoader)
local Interactables = require(script.Interactables)
local Leaderboards = require(script.Leaderboards)
local Tower = require(script.Tower)
local Train = require(script.Train)
local Juegos = require(script.Juegos)

local map = MapBuilder.Build()

local function start(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		print(string.format("[PetRush] servidor: %s listo", name))
	else
		warn(string.format("[PetRush] servidor: ERROR al iniciar %s: %s", name, tostring(err)))
	end
end

start("PlayerData", PlayerData.Start)
start("Pets", Pets.Start)
start("Characters", Characters.Start)
start("Zones", Zones.Start)
start("Collectibles", function()
	Collectibles.Start(map)
end)
start("Shop", Shop.Start)
start("Monetization", Monetization.Start)
start("Engagement", Engagement.Start)
start("ModelLoader", ModelLoader.Start)
start("Interactables", Interactables.Start)
start("Leaderboards", Leaderboards.Start)
start("Tower", Tower.Start) -- sustituye a la espiral antigua (server/Parkour.luau ya no se arranca)
start("Train", Train.Start)
start("Juegos", Juegos.Start) -- los 13 interactivos nuevos (Plaza, Camino, Lago, Taller)

print("[PetRush] Servidor listo (version hito3-contenido).")
