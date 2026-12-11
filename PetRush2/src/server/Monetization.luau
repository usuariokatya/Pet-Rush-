-- Monetization.luau (servidor)
-- Compras con Robux: Game Passes y Developer Products.
--
--  * ProcessReceipt es IDEMPOTENTE: cada PurchaseId se aplica una sola vez (se guarda en
--    data.Receipts) y solo se devuelve PurchaseGranted cuando la partida se ha guardado.
--  * Si los datos del jugador son temporales (DataStore caído) NO se concede nada y se
--    devuelve NotProcessedYet: Roblox reintentará más tarde. Así nunca se cobra sin guardar.
--  * La lógica de datos vive en shared/Monetization.luau (probada fuera de Roblox).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Shop = Shared:WaitForChild("Monetization")
local Pure = require(Shop)
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerData = require(script.Parent.PlayerData)
local Pets = require(script.Parent.Pets)

local Monetization = {}

-- Publica los cosméticos activos como atributos: todos los clientes dibujan las estelas y auras.
function Monetization.SyncCosmetics(player: Player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	for _, key in ipairs(Pure.PassOrder) do
		local def = Pure.Passes[key]
		if def.Cosmetic then
			local active = Pure.OwnsPass(data, key) and data.Cosmetics[def.Cosmetic] ~= false
			player:SetAttribute("Cosmetic" .. def.Cosmetic, active)
		end
	end
end

local function notify(player: Player, text: string, kind: string)
	Remotes.Event("Notify"):FireClient(player, text, kind)
end

-- Consulta la política regional de objetos aleatorios de pago (Bélgica, Países Bajos…).
local function loadPolicy(player: Player)
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	-- Si no se puede consultar, lo más prudente es tratarlo como restringido.
	local restricted = true
	if ok and type(info) == "table" then
		restricted = info.ArePaidRandomItemsRestricted == true
	end
	player:SetAttribute("PaidRandomRestricted", restricted)
	PlayerData.MarkDirty(player) -- refresca la instantánea del cliente (Luck)
end

-- Concede un pase y guarda. Devuelve true si es nuevo.
local function grantPass(player: Player, def): boolean
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	local isNew = Pure.GrantPass(data, def.Id)
	if isNew then
		PlayerData.MarkDirty(player)
		if def.PetId then
			Pets.Sync(player)
		end
		Monetization.SyncCosmetics(player)
		task.spawn(PlayerData.Save, player, true)
		notify(player, ("¡Gracias! Tienes %s %s"):format(def.Icon, def.Name), "good")
	end
	return isNew
end

-- Comprueba qué pases tiene ya el jugador en Roblox (por si los compró en otra partida o web).
local function verifyOwnedPasses(player: Player)
	for _, key in ipairs(Pure.PassOrder) do
		local def = Pure.Passes[key]
		if Pure.IsConfigured(def.PassId) then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.PassId)
			end)
			if ok and owns then
				grantPass(player, def)
			end
		end
	end
end

-- Guarda con reintentos: Save devuelve false si ya hay otro guardado en curso (autoguardado, pase recién comprado...).
-- Solo se da la compra por entregada cuando el guardado ha terminado bien.
local function saveReliably(player: Player): boolean
	for attempt = 1, 4 do
		if not player.Parent then
			return false
		end
		if PlayerData.Save(player, true) then
			return true
		end
		task.wait(attempt * 0.5)
	end
	return false
end

local function processReceiptUnsafe(info): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = PlayerData.Get(player)
	if not data or not PlayerData.IsReady(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- Datos temporales: no se puede guardar, así que no se concede (Roblox reintentará).
	if not PlayerData.IsPersistent(player) then
		warn("[PetRush] Compra pendiente: los datos de " .. player.Name .. " son temporales (DataStore no disponible).")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local def = Pure.ProductByProductId(info.ProductId)
	local result = Pure.ApplyReceipt(data, info.PurchaseId, def)
	if result == "unknown" then
		warn("[PetRush] Compra de un producto sin configurar: " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if result == "granted" then
		PlayerData.MarkDirty(player)
		notify(player, ("¡Gracias! +%d caramelos 🍬"):format(def.Candies), "good")
	end

	-- Solo se confirma a Roblox cuando la partida está guardada (también si era un duplicado:
	-- si el guardado anterior falló, ahora se reintenta y solo entonces se confirma).
	if saveReliably(player) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	warn("[PetRush] No se pudo guardar la compra de " .. player.Name .. ": Roblox la reintentará.")
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Cualquier error inesperado se convierte en "aún no procesada": Roblox reintenta y nunca se pierde un cobro.
local function processReceipt(info): Enum.ProductPurchaseDecision
	local ok, decision = pcall(processReceiptUnsafe, info)
	if not ok then
		warn("[PetRush] Error procesando una compra: " .. tostring(decision))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return decision
end

function Monetization.Start()
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if not wasPurchased then
			return
		end
		local def = Pure.PassByGameId(passId)
		if def then
			grantPass(player, def)
		end
	end)

	PlayerData.OnLoaded(function(player)
		loadPolicy(player)
		Monetization.SyncCosmetics(player)
		verifyOwnedPasses(player)
	end)
end

return Monetization
