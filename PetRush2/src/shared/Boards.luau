-- Boards.luau
-- Lógica pura de los rankings (sin DataStore): formato de tiempo, cuándo escribir y cómo limpiar el top.

local Boards = {}

-- Segundos -> "2 h 05 min" / "35 min" / "0 min".
function Boards.FormatTime(seconds: number): string
	seconds = math.max(0, math.floor(seconds or 0))
	local minutes = seconds // 60
	if minutes >= 60 then
		return string.format("%d h %02d min", minutes // 60, minutes % 60)
	end
	return string.format("%d min", minutes)
end

-- Numero con separador de miles ("12.345").
function Boards.FormatNumber(n: number): string
	local s = tostring(math.floor(math.max(0, n or 0)))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if out:sub(1, 1) == "." then
		out = out:sub(2)
	end
	return out
end

-- ¿Toca escribir el valor de este jugador? Solo si cambió y pasó el intervalo (o si `force`, p. ej. al salir).
function Boards.ShouldWrite(
	lastWriteAt: number?,
	lastValue: number?,
	value: number,
	now: number,
	interval: number,
	force: boolean?
): boolean
	if type(value) ~= "number" or value ~= value or value <= 0 then
		return false
	end
	if lastValue ~= nil and value <= lastValue then
		return false
	end
	if force then
		return true
	end
	return lastWriteAt == nil or now - lastWriteAt >= interval
end

-- Valor seguro para OrderedDataStore (entero >= 0, con tope).
function Boards.SafeValue(value): number
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(math.floor(value), 0, 2 ^ 52)
end

-- Limpia una lista [{UserId, Name, Value}]: ordena de mayor a menor, quita valores no válidos y recorta.
function Boards.Normalize(entries, top: number)
	local list = {}
	for _, e in ipairs(entries or {}) do
		if type(e) == "table" and type(e.Value) == "number" and e.Value > 0 and type(e.UserId) == "number" then
			table.insert(
				list,
				{ UserId = e.UserId, Name = tostring(e.Name or "?"):sub(1, 24), Value = Boards.SafeValue(e.Value) }
			)
		end
	end
	table.sort(list, function(a, b)
		if a.Value ~= b.Value then
			return a.Value > b.Value
		end
		return a.UserId < b.UserId
	end)
	while #list > top do
		table.remove(list)
	end
	for i, e in ipairs(list) do
		e.Rank = i
	end
	return list
end

-- Ranking de la Torre: el nivel manda y, a igual nivel, gana quien suma menos segundos en total.
-- value = nivel * 100000 + (99999 - segundos, con tope); con TowerScore(0, x) = 0 (no se escribe).
function Boards.TowerScore(level: number, totalSeconds: number): number
	if type(level) ~= "number" or level ~= level or level < 1 then
		return 0
	end
	local secs = if type(totalSeconds) == "number" and totalSeconds == totalSeconds then totalSeconds else 99999
	local left = 99999 - math.clamp(math.floor(secs), 0, 99999)
	return math.floor(level) * 100000 + left
end

-- "Nivel 12 (8 min)" a partir del valor guardado.
function Boards.FormatTower(value: number): string
	local v = Boards.SafeValue(value)
	local level = v // 100000
	local secs = 99999 - v % 100000
	return string.format("nivel %d (%s)", level, Boards.FormatTime(secs))
end

return Boards
