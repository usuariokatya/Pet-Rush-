-- MusicPlaylist.luau
-- Lógica pura de la lista de reproducción (sin Roblox): se puede probar con los tests.
--   Resolve      : convierte MusicTracks en la lista de canciones reproducibles.
--   NextIndex    : siguiente canción al azar, sin repetir hasta haberlas sonado todas y nunca la misma dos veces seguidas.
--   SanitizePrefs: limpia las preferencias que manda el cliente antes de guardarlas.

local MusicPlaylist = {}

MusicPlaylist.MaxKeyLength = 40

-- entries = MusicTracks.Tracks; audio = AssetIds.Audio. Devuelve { {Key, Name, Id, Volume}, ... } solo con Id válido.
function MusicPlaylist.Resolve(entries, audio)
	local list = {}
	local seen = {}
	for _, entry in ipairs(entries) do
		local id = entry.Id
		if (type(id) ~= "number" or id <= 0) and entry.Audio and type(audio) == "table" then
			id = audio[entry.Audio]
		end
		local key = entry.Key
		if
			type(id) == "number"
			and id > 0
			and id == math.floor(id)
			and type(key) == "string"
			and key ~= ""
			and not seen[key]
		then
			seen[key] = true
			table.insert(list, {
				Key = key,
				Name = if type(entry.Name) == "string" and entry.Name ~= "" then entry.Name else key,
				Id = id,
				Volume = math.clamp(if type(entry.Volume) == "number" then entry.Volume else 1, 0, 1),
				Category = if type(entry.Category) == "string" then entry.Category else "",
			})
		end
	end
	return list
end

-- queue = lista de índices pendientes (se rellena y baraja sola). rng:NextInteger(a, b).
-- Devuelve (índice elegido, queue). Con 1 sola canción devuelve siempre 1.
function MusicPlaylist.NextIndex(count: number, current: number?, queue: { number }?, rng)
	if count <= 0 then
		return nil, {}
	end
	if count == 1 then
		return 1, {}
	end
	local q = queue or {}
	-- Quita índices que ya no existan.
	for i = #q, 1, -1 do
		if q[i] > count or q[i] < 1 then
			table.remove(q, i)
		end
	end
	if #q == 0 then
		for i = 1, count do
			q[i] = i
		end
		for i = count, 2, -1 do -- Fisher-Yates
			local j = rng:NextInteger(1, i)
			q[i], q[j] = q[j], q[i]
		end
		if q[1] == current then -- nunca la misma dos veces seguidas, tampoco al cambiar de ronda
			q[1], q[count] = q[count], q[1]
		end
	end
	local index = table.remove(q, 1)
	if index == current then -- (por si la cola venía de antes) salta a la siguiente
		local other = table.remove(q, 1)
		if other then
			table.insert(q, index)
			index = other
		end
	end
	return index, q
end

-- Canciones de una categoria (category = "" o nil -> todas).
function MusicPlaylist.Filter(list, category)
	if category == nil or category == "" then
		return list
	end
	local out = {}
	for _, track in ipairs(list) do
		if track.Category == category then
			table.insert(out, track)
		end
	end
	return out
end

-- Limpia lo que manda el cliente (nunca nos fiamos). Devuelve siempre una tabla válida.
function MusicPlaylist.SanitizePrefs(value, defaults)
	local out =
		{ Muted = defaults.Muted, Volume = defaults.Volume, Track = defaults.Track, Category = defaults.Category or "" }
	if type(value) ~= "table" then
		return out
	end
	if type(value.Muted) == "boolean" then
		out.Muted = value.Muted
	end
	if type(value.Volume) == "number" and value.Volume == value.Volume then
		out.Volume = math.floor(math.clamp(value.Volume, 0, 1) * 100 + 0.5) / 100
	end
	if
		type(value.Track) == "string"
		and #value.Track <= MusicPlaylist.MaxKeyLength
		and string.match(value.Track, "^[%w_]*$") ~= nil
	then
		out.Track = value.Track
	end
	if
		type(value.Category) == "string"
		and #value.Category <= MusicPlaylist.MaxKeyLength
		and string.match(value.Category, "^[%w_]*$") ~= nil
	then
		out.Category = value.Category
	end
	return out
end

return MusicPlaylist
