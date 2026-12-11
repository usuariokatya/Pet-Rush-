-- MapClear.luau
-- Reglas PURAS (sin Roblox) de "despejado": ningun arbol puede tapar un cartel, un panel, una puerta del calendario ni
-- un aviso de proximidad visto desde donde se interactua. Las usan MapBuilder/Arboles (para colocar o mover arboles) y
-- tests/map_test.luau (para comprobar el mapa construido), asi que lo que se coloca y lo que se comprueba es lo mismo.
--
-- Un arbol es { X, Z, R } con R = radio del follaje (MapClear.TreeRadius).
-- Un cartel es { X, Z, NX, NZ, Half }: posicion, direccion hacia la que mira (unitaria, horizontal) y media anchura.
-- Un punto es { X, Z }: un lugar donde el jugador pulsa un aviso de proximidad.

local MapClear = {}

MapClear.SignDepth = 14 -- studs por delante del cartel que deben quedar libres (desde donde se lee)
MapClear.SignMargin = 1 -- margen lateral extra a cada lado del cartel
MapClear.PointMargin = 2.5 -- el follaje debe quedar a mas de esto del punto de un aviso
MapClear.MaxSignHeight = 20 -- carteles por encima de esta altura (torre flotante) no los tapa ningun arbol

-- El pino de Props.Pine con escala s tiene un follaje de radio 4.6 * s.
function MapClear.TreeRadius(s: number): number
	return 4.6 * s
end

-- Escala del pino a partir del tronco que construye Props.Pine (cilindro de largo 2.8 * s).
function MapClear.ScaleFromTrunk(length: number): number
	return length / 2.8
end

-- Un arbol tapa el cartel si su follaje entra en el pasillo que hay delante (rectangulo SignDepth x anchura).
function MapClear.BlocksSign(tree, sign): boolean
	local dx, dz = tree.X - sign.X, tree.Z - sign.Z
	local t = dx * sign.NX + dz * sign.NZ -- distancia hacia delante del cartel
	local l = -dx * sign.NZ + dz * sign.NX -- distancia lateral
	local half = sign.Half + MapClear.SignMargin
	local ct = math.clamp(t, -0.3, MapClear.SignDepth)
	local cl = math.clamp(l, -half, half)
	local ex, ez = t - ct, l - cl
	return ex * ex + ez * ez < tree.R * tree.R
end

-- Un arbol tapa un aviso si su follaje (mas el margen) cubre el punto.
function MapClear.BlocksPoint(tree, point): boolean
	local dx, dz = tree.X - point.X, tree.Z - point.Z
	local r = tree.R + MapClear.PointMargin
	return dx * dx + dz * dz < r * r
end

-- true si el arbol tapa algo de las listas.
function MapClear.Blocked(tree, signs, points): (boolean, any?)
	for _, sign in ipairs(signs) do
		if MapClear.BlocksSign(tree, sign) then
			return true, sign
		end
	end
	for _, point in ipairs(points) do
		if MapClear.BlocksPoint(tree, point) then
			return true, point
		end
	end
	return false, nil
end

return MapClear
