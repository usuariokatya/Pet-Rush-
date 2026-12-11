-- init.client.luau
-- Punto de entrada del cliente. Los demás archivos de esta carpeta son módulos.

local State = require(script.State)
local HUD = require(script.HUD)
local ShopPanel = require(script.ShopPanel)
local PetsPanel = require(script.PetsPanel)
local Feedback = require(script.Feedback)
local Hatch = require(script.Hatch)
local PetFollow = require(script.PetFollow)
local Spin = require(script.Spin)
local Music = require(script.Music)
local Cosmetics = require(script.Cosmetics)

State.Start()
HUD.Start()
Music.Start()
ShopPanel.Start()
PetsPanel.Start()
Feedback.Start()
Hatch.Start()
PetFollow.Start()
Spin.Start()
Cosmetics.Start()
