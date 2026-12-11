-- Engagement.luau (servidor)
-- Bucles de "dopamina sana": recompensa diaria con racha, misiones, logros, ruleta gratuita,
-- nivel de mascotas y evento navideño. La lógica de datos está en shared/Rewards.luau
-- (probada fuera de Roblox); aquí solo se conecta con Economy, los remotes y el reloj.
--
-- Sin presión: nada de esto se compra con Robux y no hay avisos para empujar a comprar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local Config = require(Shared:WaitForChild("Config"))
local PetData = require(Shared:WaitForChild("PetData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local Guard = require(script.Parent.Guard)
local MusicTracks = require(Shared:WaitForChild("MusicTracks"))
local MusicPlaylist = require(Shared:WaitForChild("MusicPlaylist"))
local HudGroups = require(Shared:WaitForChild("HudGroups"))

local Engagement = {}

local rng = Random.new()

-- Acciones extra registradas por otros módulos del servidor (p. ej. el tren): nombre -> function(player, data, arg).
-- Siguen pasando por Guard y por la comprobación de datos cargados de Engage.
local extraActions: { [string]: (Player, any, any) -> any } = {}

function Engagement.RegisterAction(name: string, handler: (Player, any, any) -> any)
	extraActions[name] = handler
end

local function today(): number
	return Rewards.DayNumber(os.time())
end

local function notify(player: Player, text: string, kind: string)
	Remotes.Event("Notify"):FireClient(player, text, kind)
end

-- Entrega una recompensa { Coins, Candies, XP }.
local function give(player: Player, reward)
	if reward.Coins then
		Economy.Add(player, "Coins", reward.Coins)
	end
	if reward.Candies then
		Economy.Add(player, "Candies", reward.Candies)
	end
	if reward.XP then
		Economy.AddXP(player, reward.XP)
	end
end

local function describe(reward): string
	local parts = {}
	if reward.Coins then
		table.insert(parts, ("%d monedas"):format(reward.Coins))
	end
	if reward.Candies then
		table.insert(parts, ("%d 🍬"):format(reward.Candies))
	end
	if reward.XP then
		table.insert(parts, ("%d XP"):format(reward.XP))
	end
	return table.concat(parts, " + ")
end

-- Comprueba logros tras cualquier cambio y entrega sus premios.
local function checkAchievements(player: Player, data)
	for _, def in ipairs(Rewards.CheckAchievements(data)) do
		give(player, def.Reward)
		notify(player, ("🏆 Logro: %s (+%s)"):format(def.Name, describe(def.Reward)), "good")
	end
end

-- Hechos del juego --------------------------------------------------------------------------

-- Una recogida: misiones, totales, logros y XP de las mascotas equipadas.
function Engagement.OnCollect(player: Player, kind: string, combo: number)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local day = today()
	Rewards.Record(data, if kind == "Coin" then "Coin" else "Candy", 1, day)
	Rewards.Record(data, "Combo", combo, day)

	-- Cada mascota equipada gana 1 XP por recogida.
	for _, petId in ipairs(data.Equipped) do
		local before = Rewards.PetLevel(data.PetXP[petId])
		data.PetXP[petId] = math.min((data.PetXP[petId] or 0) + 1, 1e9)
		local after = Rewards.PetLevel(data.PetXP[petId])
		if after > before then
			local pet = PetData.Pets[petId]
			notify(player, ("🐾 ¡%s sube al nivel %d!"):format(pet and pet.Name or petId, after), "good")
		end
	end

	checkAchievements(player, data)
	PlayerData.MarkDirty(player)
end

function Engagement.OnEgg(player: Player, petId: string)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	data.Discovered[petId] = true
	Rewards.Record(data, "Egg", 1, today())
	checkAchievements(player, data)
	PlayerData.MarkDirty(player)
end

-- Acciones del cliente ---------------------------------------------------------------------------

local function claimDaily(player: Player, data): (boolean, string)
	local ok, reward, streak = Rewards.ClaimDaily(data, today())
	if not ok then
		return false, "Ya reclamaste el regalo de hoy. ¡Vuelve mañana!"
	end
	give(player, reward)
	Rewards.Record(data, "Daily", 1, today())
	checkAchievements(player, data)
	PlayerData.MarkDirty(player)
	return true, ("🎁 Regalo diario (día %d): %s"):format(streak, describe(reward))
end

local function claimMission(player: Player, data, index): (boolean, string)
	if type(index) ~= "number" or index ~= math.floor(index) then
		return false, "Misión no válida."
	end
	Rewards.EnsureMissions(data, today())
	local ok, result = Rewards.ClaimMission(data, index)
	if not ok then
		return false, result
	end
	give(player, result)
	PlayerData.MarkDirty(player)
	return true, ("Misión completada: %s"):format(describe(result))
end

local function spinWheel(player: Player, data): (boolean, string, number?)
	local ok, index, reward = Rewards.SpinWheel(data, today(), rng)
	if not ok then
		return false, "Ya giraste hoy. ¡Mañana hay otra tirada gratis!", nil
	end
	give(player, reward)
	Rewards.Record(data, "Wheel", 1, today())
	checkAchievements(player, data)
	PlayerData.MarkDirty(player)
	return true, ("🎡 Ruleta: %s"):format(Rewards.Wheel[index].Label), index
end

local function toggleCosmetic(player: Player, data, which): (boolean, string)
	if which ~= "Trail" and which ~= "Aura" then
		return false, "Cosmético no válido."
	end
	local owns = (which == "Trail" and data.Passes.GoldenTrail) or (which == "Aura" and data.Passes.SnowAura)
	if not owns then
		return false, "Aún no tienes este cosmético."
	end
	data.Cosmetics[which] = not (data.Cosmetics[which] ~= false)
	PlayerData.MarkDirty(player)
	-- Se importa aquí para evitar un require circular al arrancar.
	require(script.Parent.Monetization).SyncCosmetics(player)
	return true, if data.Cosmetics[which] then "Cosmético activado." else "Cosmético desactivado."
end

-- Guarda las preferencias de música del jugador (silencio, volumen y última canción).
-- Todo lo que manda el cliente se limpia: solo se guardan valores válidos.
local function setMusic(player: Player, data, prefs): (boolean, string)
	data.Music = MusicPlaylist.SanitizePrefs(prefs, data.Music or MusicTracks.Defaults)
	PlayerData.MarkDirty(player)
	return true, "Música guardada."
end

-- Guarda si el jugador quiere el menú escondido. Solo se acepta un booleano de verdad.
local function setUi(player: Player, data, hidden): (boolean, string)
	local valid, value = HudGroups.ParseSetUi(hidden)
	if not valid then
		return false, "Ajuste no válido."
	end
	data.Ui = HudGroups.SanitizeUi({ HudHidden = value })
	PlayerData.MarkDirty(player)
	return true, "Ajuste guardado."
end

function Engagement.Start()
	Remotes.Function("Engage").OnServerInvoke = function(player, action, arg)
		if not Guard.Allow(player) then
			return { ok = false, message = "Más despacio." }
		end
		local data = PlayerData.Get(player)
		if not data or not PlayerData.IsReady(player) then
			return { ok = false, message = "Tus datos aún se están cargando." }
		end
		if type(action) ~= "string" then
			return { ok = false, message = "Petición no válida." }
		end

		if action == "ClaimDaily" then
			local ok, message = claimDaily(player, data)
			return { ok = ok, message = message }
		elseif action == "ClaimMission" then
			local ok, message = claimMission(player, data, arg)
			return { ok = ok, message = message }
		elseif action == "SpinWheel" then
			local ok, message, index = spinWheel(player, data)
			return { ok = ok, message = message, index = index }
		elseif action == "SetMusic" then
			local ok, message = setMusic(player, data, arg)
			return { ok = ok, message = message }
		elseif action == "SetUi" then
			local ok, message = setUi(player, data, arg)
			return { ok = ok, message = message }
		elseif action == "ToggleCosmetic" then
			local ok, message = toggleCosmetic(player, data, arg)
			return { ok = ok, message = message }
		end
		local extra = extraActions[action]
		if extra then
			local ok, result = pcall(extra, player, data, arg)
			if ok and type(result) == "table" then
				return result
			end
			if not ok then
				warn("[PetRush] Engage " .. action .. ": " .. tostring(result))
			end
			return { ok = false, message = "No se pudo completar la acción." }
		end
		return { ok = false, message = "Acción no válida." }
	end

	-- Cuando cambia el día (medianoche UTC), refresca el cliente: regalo, ruleta y misiones.
	local lastDay = today()
	task.spawn(function()
		while true do
			task.wait(30)
			local day = today()
			if day ~= lastDay then
				lastDay = day
				for _, player in ipairs(Players:GetPlayers()) do
					PlayerData.MarkDirty(player)
				end
			end
		end
	end)
end

return Engagement
