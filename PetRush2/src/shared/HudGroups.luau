-- HudGroups.luau
-- Reglas PURAS del menú escondible (sin Roblox; probadas en tests/hud_test.luau).
--
-- Cada pieza del HUD pertenece a un grupo:
--   Essential  : siempre visible, en versión compacta cuando el menú está escondido (contador de monedas).
--   Hideable   : se esconde con el botón "Ocultar".
--   Contextual : lo decide su propio módulo según el estado (Bajar del tren, barra de la torre). Nunca se
--                esconde a la fuerza, para que nadie se quede atrapado.
--   Always     : avisos y pantallas que dispara una acción del jugador. Nunca se esconden.
-- El botón de esconder/mostrar NO está en la lista: es lo único que nunca desaparece.

local HudGroups = {}

HudGroups.Group = {
	Essential = "Essential",
	Hideable = "Hideable",
	Contextual = "Contextual",
	Always = "Always",
}

-- Lista cerrada de piezas del HUD. El cliente las registra por nombre (HUD.Register); un nombre que no
-- esté aquí se trata como "Always" (nunca se esconde) y avisa por consola.
HudGroups.Manifest = {
	{ Name = "Coins", Group = "Essential" },
	{ Name = "Candies", Group = "Hideable" },
	{ Name = "Multiplier", Group = "Hideable" },
	{ Name = "Event", Group = "Hideable" },
	{ Name = "Level", Group = "Hideable" },
	{ Name = "Combo", Group = "Hideable" },
	{ Name = "MenuButtons", Group = "Hideable" },
	{ Name = "MusicButton", Group = "Hideable" },
	{ Name = "BoostLabel", Group = "Hideable" },
	{ Name = "ParkourLabel", Group = "Hideable" },
	{ Name = "TempBanner", Group = "Always" },
	{ Name = "Toasts", Group = "Always" },
	{ Name = "Banner", Group = "Always" },
	{ Name = "TrainLeave", Group = "Contextual" },
	{ Name = "TowerRunBar", Group = "Contextual" },
	{ Name = "DartsButton", Group = "Contextual" },
}

-- Tamaños del contador de monedas (esencial): normal y compacto.
HudGroups.CoinChip = {
	Full = { Width = 190, Height = 38, TextSize = 20 },
	Compact = { Width = 120, Height = 30, TextSize = 16 },
}

local byName = {}
for _, entry in ipairs(HudGroups.Manifest) do
	byName[entry.Name] = entry.Group
end

-- Grupo de una pieza (nil si no existe en la lista).
function HudGroups.GroupOf(name: string): string?
	return byName[name]
end

-- ¿Hay que esconder esta pieza a la fuerza? Solo las "Hideable", y solo con el menú escondido.
function HudGroups.ForcedHidden(group: string?, hidden: boolean): boolean
	return hidden == true and group == "Hideable"
end

-- ¿Se ve la pieza, dado lo que su dueño quiere (wanted) y el estado del menú?
function HudGroups.Visible(group: string?, hidden: boolean, wanted: boolean): boolean
	if wanted ~= true then
		return false
	end
	return not HudGroups.ForcedHidden(group, hidden)
end

-- Tamaño del contador de monedas según el estado.
function HudGroups.CoinSize(hidden: boolean)
	if hidden == true then
		return HudGroups.CoinChip.Compact
	end
	return HudGroups.CoinChip.Full
end

-- Texto del botón (sin símbolos raros): dice lo que HARÁ al pulsarlo.
function HudGroups.ButtonText(hidden: boolean): string
	if hidden == true then
		return "Menú"
	end
	return "Ocultar"
end

-- Preferencias de interfaz del jugador. Lo que llega del cliente o del DataStore se limpia aquí:
-- solo un booleano de verdad (nada de "true", 1 ni tablas).
function HudGroups.DefaultUi()
	return { HudHidden = false }
end

function HudGroups.SanitizeUi(raw: any)
	local ui = HudGroups.DefaultUi()
	if type(raw) == "table" and raw.HudHidden == true then
		ui.HudHidden = true
	end
	return ui
end

-- Valor de la acción SetUi: solo un booleano. Devuelve (ok, valor).
function HudGroups.ParseSetUi(arg: any): (boolean, boolean)
	if type(arg) == "boolean" then
		return true, arg
	end
	return false, false
end

return HudGroups
