-- PlayerData.luau
-- Carga, guarda y replica los datos de cada jugador.
--
-- * Si el DataStore falla (p. ej. en Studio sin "Enable Studio Access to API
--   Services"), el jugador juega con datos TEMPORALES y NO se guarda nada, para
--   no sobrescribir una partida real con datos vacíos.
-- * El cliente recibe una instantánea (Snapshot) a través de StateUpdated.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local PetData = require(Shared:WaitForChild("PetData"))
local Stats = require(Shared:WaitForChild("Stats"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local MusicTracks = require(Shared:WaitForChild("MusicTracks"))
local MusicPlaylist = require(Shared:WaitForChild("MusicPlaylist"))
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))
local TowerRules = require(Shared:WaitForChild("TowerRules"))
local HudGroups = require(Shared:WaitForChild("HudGroups"))
local FunData = require(Shared:WaitForChild("Fun"))

local PlayerData = {}

type Profile = {
	Data: any,
	Persistent: boolean, -- true si se cargó bien del DataStore y se puede guardar
	Unsaved: boolean, -- hay cambios sin guardar
	SyncPending: boolean, -- hay cambios sin enviar al cliente
	Saving: boolean,
}

local profiles: { [Player]: Profile } = {}
local loadedCallbacks: { (Player) -> () } = {}

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[PetRush] No se pudo obtener el DataStore: " .. tostring(result))
	end
end

-- Datos --------------------------------------------------------------------

local function newData()
	return {
		Version = Config.SchemaVersion,
		Coins = 0,
		Candies = 0,
		XP = 0,
		Level = 1,
		Pets = { [PetData.StarterPet] = 1 },
		Equipped = { PetData.StarterPet },
		ExtraSlots = 0,
		Upgrades = { Speed = 0, Magnet = 0 },
		Zones = { [Config.StartingZone] = true },
		Passes = {}, -- Game Passes poseídos { DoubleCoins = true, ... }
		Receipts = {}, -- ids de compras de productos ya procesadas (para no duplicar)
		Cosmetics = {}, -- { Trail = true/false, Aura = true/false }
		Daily = { Streak = 0, LastDay = 0 }, -- recompensa diaria
		Missions = { Day = 0, List = {} }, -- misiones del día { {Id, Progress, Claimed} }
		Totals = {}, -- contadores para logros { Coin, Candy, Egg, Combo, Wheel }
		Achievements = {}, -- { [id] = true }
		Wheel = { LastDay = 0 }, -- ruleta diaria gratuita
		PetXP = {}, -- XP de cada mascota { [petId] = xp }
		Discovered = { [PetData.StarterPet] = true }, -- colección: mascotas que alguna vez tuviste
		Music = table.clone(MusicTracks.Defaults), -- preferencias de música { Muted, Volume, Track }
		Ui = HudGroups.DefaultUi(), -- preferencias de interfaz { HudHidden } (campo aditivo)
		-- Mundo (campo aditivo, SchemaVersion no cambia): tiempo jugado, cooldowns de objetos,
		-- huevos escondidos encontrados y mejor etapa del parkour.
		World = {
			Played = 0,
			Interact = {},
			Eggs = {},
			Parkour = { Best = 0 },
			Train = { Day = 0, Trips = 0, LastReward = 0 },
			Tower = TowerRules.Default(), -- { Level, Times, Last, Day, TempToday }
			Fun = FunData.Default(), -- interactivos nuevos: { Day, Coins, Candies, Fish, Angels, Advent }
		},
	}
end

local function toNumber(value, default: number, min: number, max: number): number
	if type(value) ~= "number" or value ~= value then -- NaN no es igual a sí mismo
		return default
	end
	return math.clamp(value, min, max)
end

-- Completa campos que falten y sanea tipos (por si cambia el esquema o hay datos corruptos).
local function reconcile(saved)
	local data = newData()
	if type(saved) ~= "table" then
		return data
	end

	data.Coins = math.floor(toNumber(saved.Coins, 0, 0, 1e12))
	data.Candies = math.floor(toNumber(saved.Candies, 0, 0, 1e12))
	data.Level = math.floor(toNumber(saved.Level, 1, 1, Config.Level.Max))
	data.XP = math.floor(toNumber(saved.XP, 0, 0, 1e9))
	data.ExtraSlots = math.floor(toNumber(saved.ExtraSlots, 0, 0, Config.Slots.MaxExtra))

	if type(saved.Upgrades) == "table" then
		for upgradeId, def in pairs(Config.Upgrades) do
			data.Upgrades[upgradeId] = math.floor(toNumber(saved.Upgrades[upgradeId], 0, 0, def.MaxLevel))
		end
	end

	if type(saved.Zones) == "table" then
		for zoneId in pairs(Config.ZoneById) do
			if saved.Zones[zoneId] == true then
				data.Zones[zoneId] = true
			end
		end
	end

	-- Game Passes: solo los que existen en la config.
	if type(saved.Passes) == "table" then
		for passKey in pairs(Monetization.Passes) do
			if saved.Passes[passKey] == true then
				data.Passes[passKey] = true
			end
		end
	end

	-- Ids de compra ya procesadas: lista de textos, con tope.
	if type(saved.Receipts) == "table" then
		for _, id in ipairs(saved.Receipts) do
			if type(id) == "string" and #id <= 64 then
				table.insert(data.Receipts, id)
			end
		end
		while #data.Receipts > Monetization.MaxReceipts do
			table.remove(data.Receipts, 1)
		end
	end

	if type(saved.Cosmetics) == "table" then
		for _, key in ipairs({ "Trail", "Aura" }) do
			if type(saved.Cosmetics[key]) == "boolean" then
				data.Cosmetics[key] = saved.Cosmetics[key]
			end
		end
	end

	-- Engagement: todo se sanea (ids que existan, números dentro de rango).
	if type(saved.Daily) == "table" then
		data.Daily.Streak = math.floor(toNumber(saved.Daily.Streak, 0, 0, 100000))
		data.Daily.LastDay = math.floor(toNumber(saved.Daily.LastDay, 0, 0, 1e6))
	end
	if type(saved.Wheel) == "table" then
		data.Wheel.LastDay = math.floor(toNumber(saved.Wheel.LastDay, 0, 0, 1e6))
	end
	if type(saved.Totals) == "table" then
		for _, key in ipairs({ "Coin", "Candy", "Egg", "Combo", "Wheel" }) do
			data.Totals[key] = math.floor(toNumber(saved.Totals[key], 0, 0, 1e12))
		end
	end
	if type(saved.Achievements) == "table" then
		for _, def in ipairs(Rewards.Achievements) do
			if saved.Achievements[def.Id] == true then
				data.Achievements[def.Id] = true
			end
		end
	end
	if type(saved.Missions) == "table" and type(saved.Missions.List) == "table" then
		data.Missions.Day = math.floor(toNumber(saved.Missions.Day, 0, 0, 1e6))
		for _, mission in ipairs(saved.Missions.List) do
			if type(mission) == "table" and type(mission.Id) == "string" and Rewards.MissionDef(mission.Id) then
				if #data.Missions.List < 3 then
					table.insert(data.Missions.List, {
						Id = mission.Id,
						Progress = math.floor(toNumber(mission.Progress, 0, 0, 1e6)),
						Claimed = mission.Claimed == true,
					})
				end
			end
		end
	end
	if type(saved.PetXP) == "table" then
		for petId, xp in pairs(saved.PetXP) do
			if PetData.Pets[petId] then
				data.PetXP[petId] = math.floor(toNumber(xp, 0, 0, 1e9))
			end
		end
	end

	-- Mascotas: solo ids que existan y cantidades válidas.
	if type(saved.Pets) == "table" then
		data.Pets = {}
		for petId, count in pairs(saved.Pets) do
			if PetData.Pets[petId] and type(count) == "number" and count >= 1 then
				data.Pets[petId] = math.floor(count)
			end
		end
	end

	-- Mundo: solo ids que existan en MapFeatures y números dentro de rango.
	if type(saved.World) == "table" then
		local world = saved.World
		data.World.Played = math.floor(toNumber(world.Played, 0, 0, 1e9))
		if type(world.Interact) == "table" then
			for _, def in ipairs(MapFeatures.Interactables) do
				local stamp = world.Interact[def.Id]
				if type(stamp) == "number" then
					data.World.Interact[def.Id] = math.floor(toNumber(stamp, 0, 0, 4e9))
				end
			end
			for _, id in ipairs(FunData.CooldownIds) do
				local stamp = world.Interact[id]
				if type(stamp) == "number" then
					data.World.Interact[id] = math.floor(toNumber(stamp, 0, 0, 4e9))
				end
			end
		end
		if type(world.Eggs) == "table" then
			for _, def in ipairs(MapFeatures.Eggs) do
				local stamp = world.Eggs[def.Id]
				if type(stamp) == "number" then
					data.World.Eggs[def.Id] = math.floor(toNumber(stamp, 0, 0, 4e9))
				end
			end
		end
		if type(world.Train) == "table" then
			data.World.Train.Day = math.floor(toNumber(world.Train.Day, 0, 0, 1e6))
			data.World.Train.Trips = math.floor(toNumber(world.Train.Trips, 0, 0, 1000))
			data.World.Train.LastReward = math.floor(toNumber(world.Train.LastReward, 0, 0, 4e9))
		end
		data.World.Tower = TowerRules.Sanitize(world.Tower)
		data.World.Fun = FunData.Sanitize(world.Fun)
		if type(world.Parkour) == "table" then
			data.World.Parkour.Best = math.floor(toNumber(world.Parkour.Best, 0, 0, MapFeatures.Parkour.MaxStages))
		end
	end

	-- Colección: lo guardado + todo lo que se posee ahora.
	data.Music = MusicPlaylist.SanitizePrefs(saved.Music, MusicTracks.Defaults)
	data.Ui = HudGroups.SanitizeUi(saved.Ui)

	if type(saved.Discovered) == "table" then
		for petId in pairs(saved.Discovered) do
			if PetData.Pets[petId] and saved.Discovered[petId] == true then
				data.Discovered[petId] = true
			end
		end
	end
	for petId in pairs(data.Pets) do
		data.Discovered[petId] = true
	end

	-- Equipadas: no más de los slots, y no más copias de las que se poseen.
	data.Equipped = {}
	if type(saved.Equipped) == "table" then
		local used = {}
		local maxSlots = Stats.MaxSlots(data)
		for _, petId in ipairs(saved.Equipped) do
			if #data.Equipped >= maxSlots then
				break
			end
			if type(petId) == "string" and (data.Pets[petId] or 0) > (used[petId] or 0) then
				used[petId] = (used[petId] or 0) + 1
				table.insert(data.Equipped, petId)
			end
		end
	end

	return data
end

-- Acceso -----------------------------------------------------------------

function PlayerData.Get(player: Player)
	local profile = profiles[player]
	return profile and profile.Data or nil
end

function PlayerData.IsReady(player: Player): boolean
	return profiles[player] ~= nil
end

function PlayerData.IsPersistent(player: Player): boolean
	local profile = profiles[player]
	return profile ~= nil and profile.Persistent
end

-- Llamar tras modificar datos: programa guardado y sincronización con el cliente.
function PlayerData.MarkDirty(player: Player)
	local profile = profiles[player]
	if profile then
		profile.Unsaved = true
		profile.SyncPending = true
	end
end

function PlayerData.OnLoaded(callback: (Player) -> ())
	table.insert(loadedCallbacks, callback)
	for player in pairs(profiles) do
		task.spawn(callback, player)
	end
end

-- Instantánea que ve el cliente.
function PlayerData.Snapshot(player: Player)
	local profile = profiles[player]
	if not profile then
		return nil
	end
	local data = profile.Data
	local today = Rewards.DayNumber(os.time())
	Rewards.EnsureMissions(data, today) -- misiones del día (se regeneran al cambiar de día)
	local pets = {}
	for petId, count in pairs(data.Pets) do
		pets[petId] = count
	end
	return {
		Coins = data.Coins,
		Candies = data.Candies,
		XP = data.XP,
		Level = data.Level,
		XPNeeded = Config.XPForLevel(data.Level),
		Pets = pets,
		Equipped = table.clone(data.Equipped),
		ExtraSlots = data.ExtraSlots,
		MaxSlots = Stats.MaxSlots(data),
		Multiplier = Stats.PetMultiplier(data),
		Upgrades = table.clone(data.Upgrades),
		Zones = table.clone(data.Zones),
		Passes = table.clone(data.Passes),
		Today = today,
		Daily = Rewards.DailyStatus(data, today),
		DailyStreak = data.Daily.Streak,
		Missions = table.clone(data.Missions.List),
		CanSpin = Rewards.CanSpin(data, today),
		Achievements = table.clone(data.Achievements),
		Totals = table.clone(data.Totals),
		PetXP = table.clone(data.PetXP),
		Discovered = table.clone(data.Discovered),
		Music = table.clone(data.Music),
		Ui = table.clone(data.Ui),
		World = {
			Played = data.World.Played,
			EggsFound = (function()
				local n = 0
				for _ in pairs(data.World.Eggs) do
					n += 1
				end
				return n
			end)(),
			ParkourBest = data.World.Parkour.Best,
			TowerLevel = data.World.Tower.Level,
			TowerTimes = table.clone(data.World.Tower.Times),
			TowerLast = table.clone(data.World.Tower.Last),
			FunAdvent = table.clone(data.World.Fun.Advent),
		},
		Cosmetics = table.clone(data.Cosmetics),
		PaidRandomRestricted = player:GetAttribute("PaidRandomRestricted") == true,
		Luck = Monetization.LuckFor(data, player:GetAttribute("PaidRandomRestricted") == true),
		Persistent = profile.Persistent,
	}
end

local function syncLeaderstats(player: Player, data)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return
	end
	local function set(name: string, value: number)
		local v = leaderstats:FindFirstChild(name)
		if v and v.Value ~= value then
			v.Value = value
		end
	end
	set("Level", data.Level)
	set("Coins", data.Coins)
	set("Candies", data.Candies)
end

local function createLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, name in ipairs({ "Level", "Coins", "Candies" }) do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = leaderstats
	end
	leaderstats.Parent = player
end

local function flush(player: Player)
	local profile = profiles[player]
	if not profile or not profile.SyncPending then
		return
	end
	profile.SyncPending = false
	syncLeaderstats(player, profile.Data)
	Remotes.Event("StateUpdated"):FireClient(player, PlayerData.Snapshot(player))
end

-- Guardado -------------------------------------------------------------------

function PlayerData.Save(player: Player, force: boolean?): boolean
	local profile = profiles[player]
	if not profile or not store then
		return false
	end
	if not profile.Persistent then
		return false -- datos temporales: nunca se guardan
	end
	if not profile.Unsaved and not force then
		return true
	end
	if profile.Saving then
		return false
	end

	profile.Saving = true
	local key = "Player_" .. player.UserId
	local snapshot = profile.Data
	profile.Unsaved = false

	local success = false
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:UpdateAsync(key, function()
				return snapshot
			end)
		end)
		if ok then
			success = true
			break
		end
		warn(("[PetRush] Error guardando a %s (intento %d): %s"):format(player.Name, attempt, tostring(err)))
		task.wait(attempt)
	end

	profile.Saving = false
	if not success then
		profile.Unsaved = true -- se reintentará en el siguiente autoguardado
	end
	return success
end

-- Carga ----------------------------------------------------------------------

local function loadProfile(player: Player)
	local saved = nil
	local persistent = false

	if store then
		local key = "Player_" .. player.UserId
		for attempt = 1, Config.LoadRetries do
			local ok, result = pcall(function()
				return store:GetAsync(key)
			end)
			if ok then
				saved = result
				persistent = true
				break
			end
			warn(("[PetRush] Error cargando a %s (intento %d): %s"):format(player.Name, attempt, tostring(result)))
			task.wait(attempt)
		end
	end

	if not player.Parent then
		return -- se fue mientras cargaba
	end

	local profile: Profile = {
		Data = reconcile(saved),
		Persistent = persistent,
		Unsaved = persistent and saved == nil, -- jugador nuevo: guardar al salir
		SyncPending = true,
		Saving = false,
	}
	profiles[player] = profile

	createLeaderstats(player)

	if not persistent then
		warn("[PetRush] " .. player.Name .. " juega con datos TEMPORALES (no se guardarán).")
	end

	for _, callback in ipairs(loadedCallbacks) do
		task.spawn(callback, player)
	end
	flush(player)
end

local function release(player: Player)
	if profiles[player] then
		PlayerData.Save(player, true)
		profiles[player] = nil
	end
end

function PlayerData.Start()
	Remotes.Function("GetState").OnServerInvoke = function(player)
		-- Esperar (con límite) a que terminen de cargar los datos.
		local waited = 0
		while not profiles[player] and waited < 30 and player.Parent do
			task.wait(0.1)
			waited += 0.1
		end
		return PlayerData.Snapshot(player)
	end

	Players.PlayerAdded:Connect(function(player)
		loadProfile(player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(loadProfile, player)
	end

	Players.PlayerRemoving:Connect(release)

	-- Sincronización con el cliente (agrupa cambios para no saturar la red).
	task.spawn(function()
		while true do
			task.wait(0.15)
			for player in pairs(profiles) do
				flush(player)
			end
		end
	end)

	-- Autoguardado.
	task.spawn(function()
		while true do
			task.wait(Config.AutosaveSeconds)
			for player in pairs(profiles) do
				task.spawn(PlayerData.Save, player)
			end
		end
	end)

	-- Al cerrar el servidor, guardar a todos en paralelo.
	game:BindToClose(function()
		local pending = 0
		for player in pairs(profiles) do
			pending += 1
			task.spawn(function()
				PlayerData.Save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return PlayerData
