-- Music.luau
-- Música de fondo en bucle aleatorio, con silencio y fundidos suaves. Pensada para público infantil.
-- Pista original del juego (herramientas/generar_musica.py). Más pistas: añádelas a Music.Tracks (docs/MUSICA.md).
-- Mientras no haya ningún ID válido, el juego no suena y los menús muestran "pendiente".

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local AssetIds = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("AssetIds"))

local Music = {}

-- Cada pista: { Name = "Nombre visible", Id = 123456789, Volume = 0.8 }
--   Id     = número del asset de audio (0 o ausente = pista ignorada).
--   Volume = multiplicador relativo (0..1) para igualar pistas que suenan más fuertes que otras.
-- Ejemplo (NO es un ID real, no lo uses):
--   { Name = "Villancico suave", Id = 0, Volume = 0.8 },
-- ID de la música de fondo: lo rellena solo herramientas/subir_assets.py en AssetIds.luau (Audio.navidad_alegre).
-- Si vale 0 (aún no subida o no aprobada) no suena nada y el menú dice "pendiente".
Music.SOUND_ID = AssetIds.Audio.navidad_alegre or 0
Music.Tracks = {
	{ Name = "Navidad alegre", Id = Music.SOUND_ID, Volume = 1 },
} :: { { Name: string, Id: number, Volume: number? } }

Music.FadeSeconds = 1.5
Music.DefaultVolume = 0.25 -- volumen general elegido por el jugador (0..1)
Music.Enabled = true

local sound: Sound? = nil
local currentIndex = 0
local currentTween: Tween? = nil
local rng = Random.new()

-- Pistas válidas (con Id numérico > 0).
function Music.PlayableTracks()
	local list = {}
	for _, track in Music.Tracks do
		if type(track.Id) == "number" and track.Id > 0 then
			table.insert(list, track)
		end
	end
	return list
end

function Music.HasTracks(): boolean
	return #Music.PlayableTracks() > 0
end

-- true mientras Katya no haya añadido ninguna pista verificada.
function Music.IsPending(): boolean
	return not Music.HasTracks()
end

function Music.CurrentName(): string?
	local list = Music.PlayableTracks()
	local track = list[currentIndex]
	return if track then track.Name else nil
end

local function getSound(): Sound
	if sound and sound.Parent then
		return sound
	end
	local s = Instance.new("Sound")
	s.Name = "PetRushMusic"
	s.Looped = false
	s.Volume = 0
	s.RollOffMaxDistance = 0
	s.RollOffMinDistance = 0
	s.Archivable = false
	s.Parent = SoundService
	sound = s
	return s
end

local function targetVolume(track): number
	if not Music.Enabled then
		return 0
	end
	return Music.DefaultVolume * (track and track.Volume or 1)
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

local function pickNextIndex(n: number): number?
	if n == 0 then
		return nil
	end
	if n == 1 then
		return 1
	end
	local nextIndex = currentIndex
	local guard = 0
	while nextIndex == currentIndex and guard < 10 do
		nextIndex = rng:NextInteger(1, n)
		guard += 1
	end
	if nextIndex == currentIndex then
		nextIndex = (currentIndex % n) + 1
	end
	return nextIndex
end

function Music.PlayNext()
	local list = Music.PlayableTracks()
	local index = pickNextIndex(#list)
	if not index then
		return
	end
	currentIndex = index
	local track = list[index]
	local s = getSound()
	s.SoundId = "rbxassetid://" .. tostring(track.Id)
	s.Volume = 0
	s:Play()
	fadeTo(s, targetVolume(track), Music.FadeSeconds, nil)
end

function Music.SetEnabled(enabled: boolean)
	Music.Enabled = enabled
	if not Music.HasTracks() then
		return
	end
	local s = getSound()
	local track = Music.PlayableTracks()[currentIndex]
	if enabled then
		if s.SoundId == "" then
			Music.PlayNext()
			return
		end
		if not s.IsPlaying then
			s:Resume()
			if not s.IsPlaying then
				s:Play()
			end
		end
		fadeTo(s, targetVolume(track), Music.FadeSeconds * 0.5, nil)
	else
		fadeTo(s, 0, Music.FadeSeconds * 0.5, function()
			s:Pause()
		end)
	end
end

function Music.Toggle(): boolean
	Music.SetEnabled(not Music.Enabled)
	return Music.Enabled
end

function Music.IsEnabled(): boolean
	return Music.Enabled
end

function Music.GetVolume(): number
	return Music.DefaultVolume
end

function Music.SetVolume(volume: number)
	Music.DefaultVolume = math.clamp(volume, 0, 1)
	if not Music.HasTracks() then
		return
	end
	local s = getSound()
	if Music.Enabled then
		s.Volume = targetVolume(Music.PlayableTracks()[currentIndex])
	end
end

-- Texto corto para menús: dice qué pasa con la música sin mentir.
function Music.StatusText(): string
	if Music.IsPending() then
		return "Música pendiente de configurar"
	end
	return if Music.Enabled then "Música activada" else "Música silenciada"
end

function Music.Start()
	local s = getSound()
	s.Ended:Connect(function()
		if Music.Enabled and Music.HasTracks() then
			Music.PlayNext()
		end
	end)
	-- Sin pistas verificadas no suena nada.
	if Music.Enabled and Music.HasTracks() then
		Music.PlayNext()
	end
end

return Music
