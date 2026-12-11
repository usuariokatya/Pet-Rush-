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

local map = MapBuilder.Build()

PlayerData.Start()
Pets.Start()
Characters.Start()
Zones.Start()
Collectibles.Start(map)
Shop.Start()
Monetization.Start()
Engagement.Start()

print("[PetRush] Servidor listo.")
