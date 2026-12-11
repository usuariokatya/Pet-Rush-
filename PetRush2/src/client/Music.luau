-- Music.luau
-- Lista de reproducción de música de fondo (cliente). Pensada para que NUNCA se pare sola:
--   * Una sola cola aleatoria: suenan todas las canciones antes de repetir y nunca la misma dos veces seguidas.
--   * Pasa a la siguiente al terminar (Ended) y, además, un vigilante revisa cada 2 s que siga sonando.
--   * Si el Sound se destruye o se queda congelado, se recrea y se continúa.
--   * Si una canción no carga (ID mal, moderada, sin red), avisa con warn(), la salta y reintenta más tarde.
--   * Guarda en el perfil del jugador: silencio, volumen y última canción (vía servidor, acción "SetMusic").
-- Las canciones se configuran en shared/MusicTracks.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("PetRush")
local AssetIds = require(Shared:WaitForChild("AssetIds"))
local MusicTracks = require(Shared:WaitForChild("MusicTracks"))
local MusicPlaylist = require(Shared:WaitForChild("MusicPlaylist"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local State = require(script.Parent.State)

local Music = {}

Music.FadeSeconds = 1.5
Music.LoadTimeoutSeconds = 15 -- si una canción no carga en este tiempo, se salta
Music.RetrySeconds = 30 -- si fallaron todas, se reintenta pasado este tiempo
Music.WatchdogSeconds = 2
Music.SaveDelaySeconds = 1.5
Music.DefaultVolume = MusicTracks.Defaults.Volume -- volumen general elegido por el jugador (0..1)
Music.Enabled = not MusicTracks.Defaults.Muted

-- Estado: "idle" (aún no empezó), "loading", "playing", "error" (ninguna canción carga).
local status = "idle"
local sound: Sound? = nil
local soundConnections: { RBXScriptConnection } = {}
local currentTween: Tween? = nil
local rng = Random.new()

local playlist = MusicPlaylist.Resolve(MusicTracks.Tracks, AssetIds.Audio)
local queue: { number } = {}
local currentKey: string? = nil
local category = "" -- "" = todas las categorias
local preferredStart: string? = nil -- última canción guardada del jugador
local history: { string } = {} -- claves ya sonadas, para el botón "Anterior"
local badUntil: { [string]: number } = {} -- canciones que fallaron: no se reintentan hasta esa hora
local playToken = 0 -- cambia cada vez que se pide una canción (para ignorar cargas antiguas)
local lastAdvance = 0
local lastErrorAt = 0
local lastPosition = -1
local stalledChecks = 0
local started = false
local saveToken = 0
local listeners: { () -> () } = {}

local function notify()
	for _, listener in ipairs(listeners) do
		task.spawn(listener)
	end
end

-- Para que menús y botones se refresquen cuando cambia algo (canción, silencio, volumen, estado).
function Music.OnChange(listener: () -> ())
	table.insert(listeners, listener)
end

-- Canciones que entran en la cola automatica (la categoria elegida, o todas).
local function activeList()
	return MusicPlaylist.Filter(playlist, category)
end

-- Consultas -----------------------------------------------------------------------------------------

function Music.PlayableTracks()
	return playlist
end

-- Canciones del estilo elegido (para el menú).
function Music.CategoryTracks()
	return activeList()
end

function Music.HasTracks(): boolean
	return #playlist > 0
end

-- true mientras no haya ninguna canción subida o configurada.
function Music.IsPending(): boolean
	return #playlist == 0
end

local function trackByKey(key: string?)
	if not key then
		return nil, nil
	end
	for i, track in ipairs(playlist) do
		if track.Key == key then
			return track, i
		end
	end
	return nil, nil
end

function Music.CurrentKey(): string?
	return currentKey
end

function Music.CurrentName(): string?
	local track = trackByKey(currentKey)
	return if track then track.Name else nil
end

function Music.Status(): string
	return status
end

function Music.IsEnabled(): boolean
	return Music.Enabled
end

function Music.GetVolume(): number
	return Music.DefaultVolume
end

-- Texto corto para menús: dice qué pasa sin mentir.
function Music.StatusText(): string
	if Music.IsPending() then
		return "Música pendiente de configurar"
	end
	if not Music.Enabled then
		return "Música silenciada"
	end
	if status == "loading" then
		return "Cargando canción..."
	elseif status == "error" then
		return "No se pudo cargar la música (reintentando)"
	end
	return "Música activada"
end

-- Sound -----------------------------------------------------------------------------------------------

local function targetVolume(track): number
	if not Music.Enabled then
		return 0
	end
	return Music.DefaultVolume * (track and track.Volume or 1)
end

local requestAdvance: (string) -> ()

-- Devuelve el Sound; si no existe o fue destruido lo vuelve a crear y a conectar.
local function ensureSound(): Sound
	if sound and sound.Parent then
		return sound
	end
	for _, connection in ipairs(soundConnections) do
		connection:Disconnect()
	end
	soundConnections = {}
	local s = Instance.new("Sound")
	s.Name = "PetRushMusic"
	s.Looped = false
	s.Volume = 0
	s.RollOffMaxDistance = 0
	s.RollOffMinDistance = 0
	s.Archivable = false
	s.Parent = SoundService
	table.insert(
		soundConnections,
		s.Ended:Connect(function()
			if Music.Enabled then
				requestAdvance("terminó la canción")
			end
		end)
	)
	table.insert(
		soundConnections,
		s.Destroying:Connect(function()
			sound = nil
		end)
	)
	sound = s
	return s
end

local function fadeTo(s: Sound, volume: number, seconds: number, onDone: (() -> ())?)
	if currentTween then
		currentTween:Cancel()
		currentTween = nil
	end
	if seconds <= 0 then
		s.Volume = volume
		if onDone then
			onDone()
		end
		return
	end
	local tween = TweenService:Create(s, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { Volume = volume })
	currentTween = tween
	tween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and onDone then
			onDone()
		end
	end)
	tween:Play()
end

-- Guardado de preferencias (con retraso, para no mandar un aviso por cada pulsación) ----------------------

local function scheduleSave()
	if not started then
		return
	end
	saveToken += 1
	local token = saveToken
	task.delay(Music.SaveDelaySeconds, function()
		if token ~= saveToken then
			return
		end
		local prefs =
			{ Muted = not Music.Enabled, Volume = Music.DefaultVolume, Track = currentKey or "", Category = category }
		local ok, err = pcall(function()
			return Remotes.Function("Engage"):InvokeServer("SetMusic", prefs)
		end)
		if not ok then
			warn("[PetRush] Música: no se pudieron guardar las preferencias: " .. tostring(err))
		end
	end)
end

-- Reproducción ----------------------------------------------------------------------------------------

-- Espera a que el audio cargue. Devuelve "ok", "stale" (se pidió otra canción) o "fail".
local function waitLoaded(s: Sound, token: number): string
	local t0 = os.clock()
	while os.clock() - t0 < Music.LoadTimeoutSeconds do
		if token ~= playToken or s.Parent == nil then
			return "stale"
		end
		if s.IsLoaded and s.TimeLength > 0 then
			return "ok"
		end
		task.wait(0.25)
	end
	return if token ~= playToken then "stale" else "fail"
end

local playByKey: (string, boolean?) -> ()

-- Elige la siguiente canción (cola aleatoria) saltando las que fallaron hace poco.
local function pickNextKey(): string?
	local now = os.clock()
	local list = activeList()
	local firstUsable: string? = nil
	for _, track in ipairs(list) do
		if (badUntil[track.Key] or 0) <= now then
			firstUsable = track.Key
			break
		end
	end
	if not firstUsable then
		return nil
	end
	local currentIndex = nil
	for i, track in ipairs(list) do
		if track.Key == currentKey then
			currentIndex = i
		end
	end
	-- Hasta 2 * n intentos para sortear canciones "castigadas" sin salirse de la cola.
	for _ = 1, #list * 2 do
		local index
		index, queue = MusicPlaylist.NextIndex(#list, currentIndex, queue, rng)
		if not index then
			return nil
		end
		local track = list[index]
		if (badUntil[track.Key] or 0) <= now then
			return track.Key
		end
	end
	return firstUsable
end

-- Reproduce la canción con esa clave. fromHistory = true cuando viene del botón "Anterior".
playByKey = function(key: string, fromHistory: boolean?)
	local track = trackByKey(key)
	if not track then
		return
	end
	playToken += 1
	local token = playToken
	lastAdvance = os.clock()
	stalledChecks = 0
	lastPosition = -1

	if currentKey and currentKey ~= key and not fromHistory then
		table.insert(history, currentKey)
		while #history > 20 do
			table.remove(history, 1)
		end
	end
	currentKey = key
	status = "loading"
	notify()

	task.spawn(function()
		local s = ensureSound()
		if currentTween then
			currentTween:Cancel()
			currentTween = nil
		end
		s:Stop()
		s.Volume = 0
		s.TimePosition = 0
		s.SoundId = "rbxassetid://" .. tostring(track.Id)
		s:Play() -- Play carga el audio y empieza en cuanto está listo (con volumen 0 hasta el fundido)
		local result = waitLoaded(s, token)
		if result == "stale" then
			return
		end
		if result == "fail" then
			warn(
				string.format(
					"[PetRush] Música: la canción '%s' (rbxassetid://%d) no cargó en %d s: se salta. "
						.. "Revisa que el audio esté aprobado y que tenga permiso de uso en este juego.",
					track.Name,
					track.Id,
					Music.LoadTimeoutSeconds
				)
			)
			badUntil[track.Key] = os.clock() + Music.RetrySeconds
			queue = {}
			local nextKey = pickNextKey()
			if nextKey and nextKey ~= key then
				playByKey(nextKey)
			else
				status = "error"
				lastErrorAt = os.clock()
				notify()
			end
			return
		end
		status = "playing"
		if Music.Enabled then
			if not s.IsPlaying then
				s:Play()
			end
			fadeTo(s, targetVolume(track), Music.FadeSeconds, nil)
		else
			s:Pause()
		end
		scheduleSave()
		notify()
	end)
end

requestAdvance = function(_reason: string)
	-- Evita saltos dobles (Ended + vigilante a la vez).
	if os.clock() - lastAdvance < 1.5 then
		return
	end
	lastAdvance = os.clock()
	local key = pickNextKey()
	if key then
		playByKey(key)
	else
		status = "error"
		lastErrorAt = os.clock()
		notify()
	end
end

function Music.Next()
	if #playlist == 0 then
		return
	end
	lastAdvance = 0
	requestAdvance("botón siguiente")
end

function Music.Previous()
	if #playlist == 0 then
		return
	end
	local key = table.remove(history)
	if key and trackByKey(key) then
		playByKey(key, true)
	else
		-- Sin historial: vuelve a empezar la canción actual.
		ensureSound().TimePosition = 0
	end
end

function Music.GetCategory(): string
	return category
end

-- Cambia el estilo ("" = todas). Si la canción actual no es de ese estilo, pasa a una que sí lo sea.
function Music.SetCategory(id: string)
	if id == category then
		return
	end
	category = id
	queue = {}
	local list = activeList()
	local currentFits = false
	for _, track in ipairs(list) do
		if track.Key == currentKey then
			currentFits = true
		end
	end
	if #list > 0 and not currentFits and Music.Enabled then
		lastAdvance = 0
		requestAdvance("cambio de categoría")
	end
	scheduleSave()
	notify()
end

-- Elige una canción concreta de la lista del menú.
function Music.Select(key: string)
	if not trackByKey(key) then
		return
	end
	badUntil[key] = nil
	Music.Enabled = true
	playByKey(key)
end

function Music.SetEnabled(enabled: boolean)
	Music.Enabled = enabled
	if #playlist == 0 then
		notify()
		return
	end
	local s = ensureSound()
	local track = trackByKey(currentKey)
	if enabled then
		if status == "playing" and s.SoundId ~= "" then
			if not s.IsPlaying then
				s:Resume()
				if not s.IsPlaying then
					s:Play()
				end
			end
			fadeTo(s, targetVolume(track), Music.FadeSeconds * 0.5, nil)
		else
			lastAdvance = 0
			if currentKey and trackByKey(currentKey) then
				playByKey(currentKey, true)
			else
				requestAdvance("activar música")
			end
		end
	else
		fadeTo(s, 0, Music.FadeSeconds * 0.5, function()
			if not Music.Enabled then
				s:Pause()
			end
		end)
	end
	scheduleSave()
	notify()
end

function Music.Toggle(): boolean
	Music.SetEnabled(not Music.Enabled)
	return Music.Enabled
end

function Music.SetVolume(volume: number)
	Music.DefaultVolume = math.clamp(volume, 0, 1)
	if #playlist > 0 and Music.Enabled then
		local s = ensureSound()
		if currentTween then
			currentTween:Cancel()
			currentTween = nil
		end
		s.Volume = targetVolume(trackByKey(currentKey))
	end
	scheduleSave()
	notify()
end

-- Vigilante: red de seguridad para que la música no se pare nunca ----------------------------------------

local function watchdogStep()
	if #playlist == 0 or not started then
		return
	end
	local s = ensureSound() -- si lo destruyeron, vuelve a crearlo
	if not Music.Enabled then
		return
	end
	if status == "idle" then
		requestAdvance("arranque")
	elseif status == "error" then
		if os.clock() - lastErrorAt >= Music.RetrySeconds then
			badUntil = {}
			queue = {}
			lastAdvance = 0
			requestAdvance("reintento tras error")
		end
	elseif status == "playing" then
		if s.SoundId == "" or not s.IsPlaying then
			-- Debería estar sonando y no suena (se terminó sin aviso, lo pausó el sistema, lo recrearon...).
			if s.IsPaused and s.SoundId ~= "" then
				s:Resume()
				if not s.IsPlaying then
					requestAdvance("sonido pausado")
				end
			else
				requestAdvance("dejó de sonar")
			end
			return
		end
		-- Congelado: suena pero la posición no avanza.
		if math.abs(s.TimePosition - lastPosition) < 0.001 then
			stalledChecks += 1
			if stalledChecks >= 4 then
				stalledChecks = 0
				requestAdvance("audio congelado")
			end
		else
			stalledChecks = 0
		end
		lastPosition = s.TimePosition
	end
end

-- Arranque ----------------------------------------------------------------------------------------------

function Music.Start()
	if started then
		return
	end
	if #playlist == 0 then
		warn(
			"[PetRush] Música: no hay canciones con ID. Sube el audio (herramientas/subir_assets.py) o rellena shared/MusicTracks.luau."
		)
	end

	task.spawn(function()
		-- Espera (máx. 6 s) a los datos del jugador para respetar su silencio, volumen y última canción.
		local applied = false
		State.Subscribe(function(data)
			local prefs = data and data.Music
			if applied or type(prefs) ~= "table" then
				return
			end
			applied = true
			if type(prefs.Muted) == "boolean" then
				Music.Enabled = not prefs.Muted
			end
			if type(prefs.Volume) == "number" then
				Music.DefaultVolume = math.clamp(prefs.Volume, 0, 1)
			end
			if type(prefs.Category) == "string" then
				category = prefs.Category
			end
			if type(prefs.Track) == "string" and prefs.Track ~= "" then
				preferredStart = prefs.Track
			end
		end)
		local t0 = os.clock()
		while not applied and os.clock() - t0 < 6 do
			task.wait(0.2)
		end
		started = true
		ensureSound()
		if #playlist > 0 and Music.Enabled then
			local first = preferredStart
			if not (first and trackByKey(first)) then
				first = pickNextKey()
			end
			if first then
				playByKey(first)
			end
		else
			currentKey = preferredStart
		end
		notify()
		while true do
			task.wait(Music.WatchdogSeconds)
			local ok, err = pcall(watchdogStep)
			if not ok then
				warn("[PetRush] Música: error en el vigilante: " .. tostring(err))
			end
		end
	end)
end

return Music
