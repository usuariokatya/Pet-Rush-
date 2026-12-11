# Mapa navideño de Pet Rush! (hito 2)

> **Estado honesto:** código escrito ✅ · simulado fuera de Roblox ✅ (`PetRush2/tests/map_test.luau`) · `.rbxl` generado ✅ · **visto en Studio Play ❌ (pendiente: solo cuenta como probado cuando lo veas tú)**.

Todo está hecho con piezas de Roblox (Part, bolas, cilindros) y materiales `Snow`, `Ice`, `Neon`, `WoodPlanks`, `Cobblestone`, `Brick`… Cada zona es un módulo en `PetRush2/src/server/MapBuilder/`.

## Disposición (vista desde arriba, +X a la derecha, +Z hacia abajo)

```
 Taller (-200,0) r60  <—— camino ——  Plaza (0,0) r75  —— camino ——>  Lago (200,0) r60
                                       ▲ spawn (0,68), mira al árbol
```

Suelo de nieve 600 × 1 × 320 studs (superficie en y = 0). Muros invisibles en el borde.

| Zona | Módulo | Centro | Radio | Nivel / Coste / Mult. | Qué hay |
|---|---|---|---|---|---|
| Plaza Navideña | `Plaza.luau` | (0,0,0) | 75 | 1 / 0 / ×1 | Árbol gigante 46 de alto (7 pisos, r 16→4), estrella, 84 bombillas, plaza adoquinada r36, falda roja r19, 9 regalos, 4 bancos (r26), 8 farolas (r66), 2 muñecos, arco de bienvenida en el spawn |
| Camino | `Camino.luau` | x 34→168 y −168→−34 | ancho 12 | — | Adoquín, bancos de nieve, 6 farolas rayadas por lado cada 20 studs, guirnaldas, bastones, carteles de dirección |
| Casitas | `Casitas.luau` | alrededor del lago | r46 | — | 6 casas 14×11×7.5 (tejado a 34°), puertas, coronas, ventanas con luz, chimeneas con humo, 3 muñecos |
| Lago Helado | `Lago.luau` | (200,0,0) | 60 | 5 / 500 / ×1.5 | Hielo r24 (caminable), orilla de nieve r27, 7 grietas, 14 destellos Neon, muelle de madera 14×4 con 2 farolillos |
| Taller de Santa | `Taller.luau` | (−200,0,0) | 60 | 10 / 2000 / ×2 | Taller 34×22×11 (tejado a 30°, puerta doble roja, 4 ventanas, chimenea, cartel), montón de 9 regalos, trineo, cartel de bienvenida |
| Árboles | `Arboles.luau` | borde + anillos + isla de la Torre | — | — | Pinos nevados (solo el tronco colisiona). Se construye el último: no tapa carteles ni avisos (`shared/MapClear.luau`) |
| Nieve | `Nieve.luau` | todo el mapa | — | — | 10 emisores de partículas a 48 de altura (130×160), ~480 copos vivos cada uno |
| Ambiente | `Atmosphere.luau` | — | — | — | Atardecer: ClockTime 18.2, Atmosphere con bruma, estrellas, Bloom, ColorCorrection |

Los coleccionables (monedas y caramelos) aparecen a 2.4 studs de altura en un anillo propio de cada zona (`Config.Zones[i].Spawn`); **nada sólido se construye dentro de esos anillos** (esto es lo que comprueba `map_test`).

## Paleta (`PetRush2/src/shared/Theme.luau`)

| Nombre | Hex | Uso |
|---|---|---|
| Snow | `#F4F8FF` | suelo, nieve |
| SnowShade | `#D6E4F8` | terreno del Lago |
| Ice / IceDeep | `#A8DEF8` / `#78B8E2` | hielo |
| Pine / PineLight | `#16583A` / `#268050` | pinos |
| Mint | `#7AD6AC` | casas, bombillas |
| Red / RedDark | `#C8222E` / `#8E1826` | tejados, lazos, puertas |
| Gold / WarmLight | `#FFC848` / `#FFD684` | estrella, luces, ventanas |
| Wood / WoodDark / WoodLight | `#7A5032` / `#5C3A26` / `#B08054` | madera |
| Brick | `#A84C3E` | chimeneas |
| Stone | `#888CA2` | adoquín |
| Cream, Pink, Blue, Carrot | `#F2E2C2`, `#FF96B8`, `#5AA0FF`, `#FF8C28` | casas, bombillas, nariz de zanahoria |
| Charcoal / Night / Dusk | `#282A38` / `#1A224E` / `#785AAA` | metal, cielo |

## Reglas de construcción
- Solo lo que se pisa o se choca tiene `CanCollide = true` (suelo, hielo, muelle, paredes, troncos). Lo decorativo no colisiona.
- Frente de edificios = −Z local; se orientan con `CFrame.lookAt`.
- Cada zona se construye dentro de `pcall`: si una falla, `warn` y el resto del mapa se crea igualmente.

## Qué se ha comprobado y qué no
- ✅ `stylua --syntax Luau` (sin errores de sintaxis), `rojo build` correcto, pruebas de lógica 71/71.
- ✅ `map_test`: `MapBuilder.Build()` completo contra una API de Roblox falsa y estricta (clases, propiedades y Enums válidos): 0 avisos, ~2200 piezas, 37 luces, 0 de 5000 coleccionables por zona dentro de sólidos.
- ❌ **No ejecutado en Roblox:** aspecto real, rendimiento/FPS, que la textura de partículas `rbxasset://textures/particles/sparkles_main.dds` y `smoke_main.dds` existan, colisiones reales del jugador, carteles (SurfaceGui), proporciones a escala del avatar, iluminación y bloom.
