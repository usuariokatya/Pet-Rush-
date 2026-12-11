-- Leaderboards.luau (servidor)
-- Rankings con OrderedDataStore: Puntos recogidos, Tiempo jugado y Torre.
--
-- Cuidado con los límites de DataStore:
--   * Cada jugador se escribe como mucho cada WriteInterval segundos y solo si su valor SUBIÓ.
--   * TODAS las peticiones pasan por una cola con QueueSpacing segundos entre una y otra y se comprueba
--     el presupuesto de peticiones (GetRequestBudgetForRequestType) antes de cada una.
--   * Si falla, se reintenta con espera creciente hasta MaxRetries; después se descarta (no se bloquea nada).
--   * Se escribe con UpdateAsync tomando el MÁXIMO, así un servidor con datos viejos nunca baja una marca.
-- El top se lee cada RefreshSeconds y se publica a los clientes como JSON en
-- ReplicatedStorage.PetRushBoards (un StringValue por ranking). Los clientes no escriben nada.
-- En Studio sin "Enable Studio Access to API Services" el ranking funciona solo con los jugadores
-- conectados (sin guardar) y avisa una sola vez en la consola.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local MapFeatures = require(Shared:WaitForChild("MapFeatures"))
local Boards = require(Shared:WaitForChild("Boards"))
local TowerRules = require(Shared:WaitForChild("TowerRules"))
local PlayerData = require(script.Parent.PlayerData)

local Leaderboards = {}

local CFG = MapFeatures.Boards

local stores: { [string]: OrderedDataStore } = {}
local unavailable = false
local warned = false

-- Estado por jugador: valores actuales y última escritura enviada, por ranking.
local tracked: { [Player]: any } = {}
local queue: { any } = {}
local nameCache: { [number]: string } = {}
local published: { [string]: any } = {}
local folder: Folder

local function warnOnce(text: string)
	if not warned then
		warned = true
		warn("[PetRush] Rankings: " .. text .. " (los rankings usan solo a los jugadores conectados)")
	end
end

local function getStore(board: string): OrderedDataStore?
	if stores[board] then
		return stores[board]
	end
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(CFG.Names[board])
	end)
	if ok then
		stores[board] = result
		return result
	end
	unavailable = true
	warnOnce(tostring(result))
	return nil
end

-- Valores actuales de un jugador (a partir de su perfil).
local function valuesOf(data): { [string]: number }
	return {
		Points = Boards.SafeValue(MapFeatures.PointsOf(data.Totals)),
		Time = Boards.SafeValue(data.World.Played),
		Tower = Boards.TowerScore(data.World.Tower.Level, TowerRules.TotalSeconds(data.World.Tower)),
	}
end

-- Cola ------------------------------------------------------------------------------------------------------------------

local function push(task)
	-- Evita duplicados de lectura y limita el tamaño por seguridad.
	if #queue >= 200 then
		return
	end
	table.insert(queue, task)
end

local function budgetOk(kind: Enum.DataStoreRequestType): boolean
	local ok, budget = pcall(function()
		return DataStoreService:GetRequestBudgetForRequestType(kind)
	end)
	return not ok or budget > 2 -- si no se puede consultar, se intenta igual
end

local function runWrite(task): boolean
	local store = getStore(task.Board)
	if not store then
		return true -- descartar: no hay DataStore
	end
	if not budgetOk(Enum.DataStoreRequestType.UpdateAsync) then
		return false
	end
	local ok, err = pcall(function()
		store:UpdateAsync(tostring(task.UserId), function(old)
			local current = tonumber(old) or 0
			if task.Value > current then
				return task.Value
			end
			return nil -- cancelar la escritura: no hay mejora
		end)
	end)
	if not ok then
		if tostring(err):find("API") or tostring(err):find("403") then
			unavailable = true
			warnOnce(tostring(err))
			return true
		end
		return false
	end
	return true
end

local function resolveName(userId: number): string
	local cached = nameCache[userId]
	if cached then
		return cached
	end
	local player = Players:GetPlayerByUserId(userId)
	if player then
		nameCache[userId] = player.Name
		return player.Name
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	nameCache[userId] = if ok and type(name) == "string" then name else "Jugador"
	return nameCache[userId]
end

local function publish(board: string, list)
	local entries = Boards.Normalize(list, CFG.Top)
	local ok, json = pcall(function()
		return HttpService:JSONEncode(entries)
	end)
	if not ok then
		return
	end
	if published[board] == json then
		return
	end
	published[board] = json
	local value = folder:FindFirstChild(board)
	if value and value:IsA("StringValue") then
		value.Value = json
	end
end

-- Top local con los jugadores conectados (se usa si no hay DataStore).
local function localTop(board: string)
	local list = {}
	for player, info in pairs(tracked) do
		table.insert(list, { UserId = player.UserId, Name = player.Name, Value = info.Values[board] or 0 })
	end
	return list
end

local function runRead(task): boolean
	local store = getStore(task.Board)
	if not store then
		publish(task.Board, localTop(task.Board))
		return true
	end
	if not budgetOk(Enum.DataStoreRequestType.GetSortedAsync) then
		return false
	end
	local ok, result = pcall(function()
		local pages = store:GetSortedAsync(false, CFG.Top)
		return pages:GetCurrentPage()
	end)
	if not ok then
		if tostring(result):find("API") or tostring(result):find("403") then
			unavailable = true
			warnOnce(tostring(result))
			publish(task.Board, localTop(task.Board))
			return true
		end
		return false
	end
	local list = {}
	for _, item in ipairs(result) do
		local userId = tonumber(item.key)
		if userId and type(item.value) == "number" then
			table.insert(list, { UserId = userId, Name = resolveName(userId), Value = item.value })
		end
	end
	publish(task.Board, list)
	return true
end

local function worker()
	while true do
		task.wait(CFG.QueueSpacing)
		local item = table.remove(queue, 1)
		if item then
			local ok = if item.Kind == "Write" then runWrite(item) else runRead(item)
			if not ok then
				item.Tries = (item.Tries or 0) + 1
				if item.Tries <= CFG.MaxRetries then
					task.wait(2 ^ item.Tries) -- espera creciente: 2 s, 4 s, 8 s
					table.insert(queue, item)
				end
			end
		end
	end
end

-- Escrituras de jugadores -------------------------------------------------------------------------------------

local function enqueueWrites(player: Player, force: boolean)
	local info = tracked[player]
	if not info then
		return
	end
	local now = os.clock()
	for _, board in ipairs(CFG.Order) do
		local value = info.Values[board] or 0
		if Boards.ShouldWrite(info.WroteAt[board], info.Wrote[board], value, now, CFG.WriteInterval, force) then
			info.WroteAt[board] = now
			info.Wrote[board] = value
			push({ Kind = "Write", Board = board, UserId = player.UserId, Value = value })
		end
	end
end

local function refreshValues(player: Player)
	local info = tracked[player]
	local data = PlayerData.Get(player)
	if not info or not data or not PlayerData.IsReady(player) or not data.World then
		return
	end
	info.Values = valuesOf(data)
end

function Leaderboards.Start()
	folder = ReplicatedStorage:FindFirstChild("PetRushBoards")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "PetRushBoards"
		folder.Parent = ReplicatedStorage
	end
	for _, board in ipairs(CFG.Order) do
		if not folder:FindFirstChild(board) then
			local value = Instance.new("StringValue")
			value.Name = board
			value.Value = "[]"
			value.Parent = folder
		end
	end

	local function track(player: Player)
		tracked[player] = { Values = { Points = 0, Time = 0, Tower = 0 }, WroteAt = {}, Wrote = {} }
	end
	Players.PlayerAdded:Connect(track)
	for _, player in ipairs(Players:GetPlayers()) do
		track(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		refreshValues(player) -- ultima lectura (el perfil aun existe en este punto en la mayoria de casos)
		enqueueWrites(player, true)
		tracked[player] = nil
	end)

	task.spawn(worker)

	-- Tiempo jugado + escrituras periódicas.
	task.spawn(function()
		while true do
			task.wait(MapFeatures.PlayedTickSeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				local data = PlayerData.Get(player)
				if data and PlayerData.IsReady(player) and data.World then
					data.World.Played += MapFeatures.PlayedTickSeconds
					PlayerData.MarkDirty(player)
					refreshValues(player)
					enqueueWrites(player, false)
				end
			end
		end
	end)

	-- Lectura periódica del top.
	task.spawn(function()
		while true do
			for _, board in ipairs(CFG.Order) do
				push({ Kind = "Read", Board = board })
			end
			task.wait(CFG.RefreshSeconds)
		end
	end)

	-- Al cerrar el servidor: vaciar escrituras pendientes (máx. ~20 s).
	game:BindToClose(function()
		for player in pairs(tracked) do
			refreshValues(player)
			enqueueWrites(player, true)
		end
		local deadline = os.clock() + 20
		while #queue > 0 and os.clock() < deadline do
			local item = table.remove(queue, 1)
			if item and item.Kind == "Write" then
				runWrite(item)
			end
		end
	end)
end

return Leaderboards
