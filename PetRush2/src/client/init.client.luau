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
local DailyPanel = require(script.DailyPanel)
local CollectionPanel = require(script.CollectionPanel)
local SettingsPanel = require(script.SettingsPanel)
local Quality = require(script.Quality)
local MusicPanel = require(script.MusicPanel)
local MapUI = require(script.MapUI)
local Train = require(script.Train)
local Tower = require(script.Tower)
local Juegos = require(script.Juegos)
local IslaLuces = require(script.IslaLuces)

-- Cada módulo arranca por separado: si uno falla, el error sale en Output con su nombre
-- y los demás siguen funcionando (antes un fallo paraba todo lo que venía después).
local function start(name: string, module: any)
	local ok, err = pcall(module.Start)
	if ok then
		print(string.format("[PetRush] cliente: %s listo", name))
	else
		warn(string.format("[PetRush] cliente: ERROR al iniciar %s: %s", name, tostring(err)))
	end
end

start("State", State)
start("HUD", HUD)
start("Music", Music)
start("MusicPanel", MusicPanel)
start("ShopPanel", ShopPanel)
start("PetsPanel", PetsPanel)
start("DailyPanel", DailyPanel)
start("CollectionPanel", CollectionPanel)
start("SettingsPanel", SettingsPanel)
start("Quality", Quality)
start("Feedback", Feedback)
start("Hatch", Hatch)
start("PetFollow", PetFollow)
start("Spin", Spin)
start("Cosmetics", Cosmetics)
start("MapUI", MapUI)
start("Train", Train)
start("Tower", Tower)
start("Juegos", Juegos)
start("IslaLuces", IslaLuces)
print("[PetRush] Cliente listo (version hito3-contenido)")
