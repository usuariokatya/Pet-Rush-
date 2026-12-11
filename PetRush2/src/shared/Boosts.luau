-- Boosts.luau
-- Lógica pura de las ventajas temporales ("Puntos x3", "Puntos x2"). Un jugador tiene como mucho UNA activa:
-- un boost mayor reemplaza al menor, uno igual alarga el tiempo (con tope) y uno menor no hace nada mientras
-- haya otro mejor activo. Nunca se compran con Robux.

local Boosts = {}

-- state = { Mult = number, Until = number } o nil. now y Until en segundos (mismo reloj).
function Boosts.Active(state, now: number): boolean
	return type(state) == "table" and type(state.Until) == "number" and state.Until > now and (state.Mult or 1) > 1
end

function Boosts.Multiplier(state, now: number): number
	if Boosts.Active(state, now) then
		return state.Mult
	end
	return 1
end

function Boosts.Remaining(state, now: number): number
	if Boosts.Active(state, now) then
		return state.Until - now
	end
	return 0
end

-- Devuelve el nuevo estado al dar un boost de `mult` durante `seconds`. `cap` = máximo de segundos restantes.
function Boosts.Give(state, mult: number, seconds: number, now: number, cap: number)
	if type(mult) ~= "number" or type(seconds) ~= "number" or mult <= 1 or seconds <= 0 then
		return state
	end
	seconds = math.min(seconds, cap)
	if not Boosts.Active(state, now) then
		return { Mult = mult, Until = now + seconds }
	end
	if mult > state.Mult then
		return { Mult = mult, Until = now + seconds }
	elseif mult == state.Mult then
		return { Mult = mult, Until = math.min(state.Until + seconds, now + cap) }
	end
	return state -- ya hay uno mejor
end

-- Ventajas temporales de tipo "cantidad" (iman o velocidad extra): usan el mismo estado { Mult = cantidad, Until }.
-- Devuelve la cantidad activa o 0.
function Boosts.PerkAmount(state, now: number): number
	if Boosts.Active(state, now) then
		return state.Mult
	end
	return 0
end

return Boosts
