-- Music.luau
-- Reproduce música en bucle aleatorio (solo IDs verificados). Pensado para público infantil.
-- No incluye IDs por defecto: hay que configurar Music.TrackIds con IDs verificados.

local SoundService = game:GetService("SoundService")

local Music = {}

-- Rellena esta lista con IDs verificados (rbxassetid://...). Ejemplo:
-- Music.TrackIds = { "rbxassetid://1234567890" }
Music.TrackIds = {} :: { string }

Music.DefaultVolume = 0.25
Music.Enabled = true

local sound: Sound? = nil
local currentIndex = 0
local rng = Random.new()

local function getSound(): Sound
	if sound and sound.Parent then
		return sound
	end
	local s = Instance.new("Sound")
	s.Name = "PetRushMusic"
	s.Looped = false
	s.Volume = Music.DefaultVolume
	s.RollOffMaxDistance = 0
	s.RollOffMinDistance = 0
	s.Archivable = false
	s.Parent = SoundService
	sound = s
	return s
end

local function pickNextIndex(): number?
	local n = #Music.TrackIds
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
	local index = pickNextIndex()
	if not index then
		return
	end
	currentIndex = index
	local s = getSound()
	s.SoundId = Music.TrackIds[index]
	s.Volume = if Music.Enabled then Music.DefaultVolume else 0
	if Music.Enabled then
		s:Play()
	else
		s:Stop()
	end
end

function Music.SetEnabled(enabled: boolean)
	Music.Enabled = enabled
	local s = getSound()
	if enabled then
		s.Volume = Music.DefaultVolume
		if #Music.TrackIds > 0 then
			if s.SoundId == "" then
				Music.PlayNext()
			elseif not s.IsPlaying then
				s:Play()
			end
		end
	else
		s.Volume = 0
		s:Pause()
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
	local s = getSound()
	if Music.Enabled then
		s.Volume = Music.DefaultVolume
	end
end

function Music.Start()
	local s = getSound()
	s.Ended:Connect(function()
		if Music.Enabled and #Music.TrackIds > 0 then
			Music.PlayNext()
		end
	end)
	-- No reproduce nada si no hay IDs verificados configurados.
	if Music.Enabled and #Music.TrackIds > 0 then
		Music.PlayNext()
	end
end

return Music
