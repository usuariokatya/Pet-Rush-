-- Theme.luau
-- Paleta navideña de Pet Rush!. Un solo sitio para los colores: si quieres
-- cambiar el aspecto del mapa, cambia estos valores.
-- (Los materiales de Roblox están en MapBuilder/Util.luau.)

local Theme = {}

local function rgb(r: number, g: number, b: number)
	return Color3.fromRGB(r, g, b)
end

Theme.Colors = {
	-- Nieve y hielo
	Snow = rgb(244, 248, 255), -- #F4F8FF
	SnowShade = rgb(214, 228, 248), -- #D6E4F8
	Ice = rgb(168, 222, 248), -- #A8DEF8
	IceDeep = rgb(120, 184, 226), -- #78B8E2
	-- Verdes
	Pine = rgb(22, 88, 58), -- #16583A
	PineLight = rgb(38, 128, 80), -- #268050
	Mint = rgb(122, 214, 172), -- #7AD6AC
	-- Rojos y dorados
	Red = rgb(200, 34, 46), -- #C8222E
	RedDark = rgb(142, 24, 38), -- #8E1826
	Gold = rgb(255, 200, 72), -- #FFC848
	WarmLight = rgb(255, 214, 132), -- #FFD684
	-- Madera, piedra y ladrillo
	Wood = rgb(122, 80, 50), -- #7A5032
	WoodDark = rgb(92, 58, 38), -- #5C3A26
	WoodLight = rgb(176, 128, 84), -- #B08054
	Brick = rgb(168, 76, 62), -- #A84C3E
	Stone = rgb(136, 140, 162), -- #888CA2
	Cream = rgb(242, 226, 194), -- #F2E2C2
	-- Acentos
	Pink = rgb(255, 150, 184), -- #FF96B8
	Blue = rgb(90, 160, 255), -- #5AA0FF
	Carrot = rgb(255, 140, 40), -- #FF8C28
	Charcoal = rgb(40, 42, 56), -- #282A38
	-- Cielo
	Night = rgb(26, 34, 78), -- #1A224E
	Dusk = rgb(120, 90, 170), -- #785AAA
}

-- Colores que se alternan en guirnaldas y adornos.
Theme.Bulbs = {
	Theme.Colors.Red,
	Theme.Colors.Gold,
	Theme.Colors.Mint,
	Theme.Colors.Blue,
	Theme.Colors.Pink,
}

return Theme
