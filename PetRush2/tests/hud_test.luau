-- hud_test.luau
-- Pruebas de la logica PURA del menu escondible (shared/HudGroups). No prueban el aspecto: eso es de Studio.

local passes, failures = 0, 0
local function check(name, cond, detail)
	if cond then
		passes += 1
	else
		failures += 1
		print("  FALLO: " .. name .. (detail and (" -> " .. tostring(detail)) or ""))
	end
end

require = function(m)
	return m
end
script = { Parent = {} }
local H = loadmod("shared/HudGroups.luau")()

print("== Lista de piezas ==")
local seen, byGroup = {}, {}
local validGroup = {}
for _, g in pairs(H.Group) do
	validGroup[g] = true
end
for _, entry in ipairs(H.Manifest) do
	check("nombre unico " .. entry.Name, not seen[entry.Name])
	seen[entry.Name] = true
	check("grupo valido " .. entry.Name, validGroup[entry.Group] == true)
	byGroup[entry.Group] = byGroup[entry.Group] or {}
	byGroup[entry.Group][entry.Name] = true
end
check("el contador de monedas es esencial", H.GroupOf("Coins") == "Essential")
check("hay al menos una pieza esencial", next(byGroup.Essential) ~= nil)
check("Bajar del tren es contextual", H.GroupOf("TrainLeave") == "Contextual")
check("la barra de la torre es contextual", H.GroupOf("TowerRunBar") == "Contextual")
check("los avisos nunca se esconden", H.GroupOf("Toasts") == "Always" and H.GroupOf("Banner") == "Always")
check("el aviso de progreso temporal nunca se esconde", H.GroupOf("TempBanner") == "Always")
check("una pieza desconocida no tiene grupo", H.GroupOf("Inventada") == nil)
for _, name in ipairs({ "MenuButtons", "MusicButton", "Level", "Candies" }) do
	check("se puede esconder " .. name, H.GroupOf(name) == "Hideable")
end

print("== Visibilidad ==")
for _, entry in ipairs(H.Manifest) do
	local forced = H.ForcedHidden(entry.Group, true)
	check("con el menu escondido solo se fuerza lo Hideable: " .. entry.Name, forced == (entry.Group == "Hideable"))
	check("con el menu visible nada se fuerza: " .. entry.Name, H.ForcedHidden(entry.Group, false) == false)
	check("lo que su dueno no quiere no se ve: " .. entry.Name, H.Visible(entry.Group, false, false) == false)
	check(
		"lo contextual/esencial/siempre se ve si su dueno lo quiere, escondido o no: " .. entry.Name,
		entry.Group == "Hideable" or H.Visible(entry.Group, true, true) == true
	)
end
check("Hideable escondido no se ve", H.Visible("Hideable", true, true) == false)
check("Hideable con menu visible y querido se ve", H.Visible("Hideable", false, true) == true)
check("grupo desconocido (nil) nunca se fuerza", H.ForcedHidden(nil, true) == false)
check("wanted que no es booleano true no se ve", H.Visible("Always", false, nil :: any) == false)

print("== Contador de monedas y boton ==")
check("monedas normal", H.CoinSize(false).Width == 190 and H.CoinSize(false).TextSize == 20)
check("monedas compacto es mas pequeno", H.CoinSize(true).Width < H.CoinSize(false).Width)
check("compacto cabe en pantalla pequena (<= 140 de ancho)", H.CoinSize(true).Width <= 140)
check("texto del boton con menu visible", H.ButtonText(false) == "Ocultar")
check("texto del boton con menu escondido", H.ButtonText(true) == "Menú")
check("texto del boton sin simbolos raros", not H.ButtonText(true):find("[\240-\247]"))

print("== Preferencias guardadas ==")
check("por defecto el menu se ve", H.DefaultUi().HudHidden == false)
check("saneado: true se conserva", H.SanitizeUi({ HudHidden = true }).HudHidden == true)
for _, junk in ipairs({ "true", 1, {}, false }) do
	check("saneado: " .. tostring(junk) .. " -> visible", H.SanitizeUi({ HudHidden = junk }).HudHidden == false)
end
check("saneado: nil/texto/numero -> por defecto", H.SanitizeUi(nil).HudHidden == false)
check("saneado: texto", H.SanitizeUi("x").HudHidden == false)
check("saneado: no copia campos extra", H.SanitizeUi({ HudHidden = true, Otro = 1 }).Otro == nil)
local ok, value = H.ParseSetUi(true)
check("SetUi acepta true", ok and value == true)
ok, value = H.ParseSetUi(false)
check("SetUi acepta false", ok and value == false)
for _, junk in ipairs({ "true", 1, 0, {} }) do
	ok = H.ParseSetUi(junk)
	check("SetUi rechaza " .. type(junk), ok == false)
end
ok = H.ParseSetUi(nil)
check("SetUi rechaza nil", ok == false)

print(string.format("\n%d comprobaciones correctas, %d fallos", passes, failures))
if failures > 0 then
	error("hay fallos")
end
