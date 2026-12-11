# 🎄 Pet Rush!

Juego navideño de Roblox para todos los públicos: recoge monedas y caramelos por un pueblo nevado,
abre huevos, colecciona mascotas y completa misiones diarias. Creado por **Katya**, con ayuda de
herramientas de IA. Objetivo: publicarlo antes del 31 de diciembre de 2026.

> **Importante:** el juego todavía **no se ha probado en Roblox Studio (Play)**. Todo lo que pone
> "escrito" o "build generado" abajo está sin ver funcionando. Lo que sí se ha comprobado son las
> pruebas automáticas fuera de Roblox (ver [Qué está probado](#qué-está-probado-y-qué-no)).

## Novedades de la versión 2.1.0 (rama `mascotas-3d`, segunda ronda)

- **Música con variedad**: 7 canciones originales de 6 estilos (pop, swing, lo-fi, synthwave, orquestal, acústico) con categorías en el menú. Ver [`docs/MUSICA.md`](docs/MUSICA.md).
- **Galería de mascotas**: foto 3D de cada mascota en *Mascotas* y *Colección* (silueta si no la tienes); acabados y adornos según la rareza.
- **Mapa vivo**: cofres, buzón y pozo con premios, 5 huevos escondidos, **rankings** (puntos, tiempo jugado, parkour) y un **parkour que crece**. Ver [`docs/MAPA_FUNCIONES.md`](docs/MAPA_FUNCIONES.md).
- Todo gratis y validado en el servidor; las compras con Robux no cambian. Estado de ramas y comandos: [`docs/RAMAS.md`](docs/RAMAS.md).
- Nada de esto está probado en Studio Play todavía (ver "Qué está probado y qué no").

### Versión 2.0.0 (primera ronda)

- **Música**: lista de reproducción de canciones originales, menú *Música* (siguiente, anterior, volumen, elegir canción) y preferencias guardadas. Ver [`docs/MUSICA.md`](docs/MUSICA.md).
- **Caramelos** de cuatro formas con colores navideños y confeti al recogerlos.
- **Mascotas 3D** cargadas desde Roblox (con bola de color de reserva) y visor al abrir huevos.
- Menús sin recuadros blancos; compras con Robux reforzadas. Cumplimiento: [`docs/CUMPLIMIENTO.md`](docs/CUMPLIMIENTO.md). Cambios: [`docs/CHANGELOG.md`](docs/CHANGELOG.md).

## Cómo se juega

- Muévete por las tres zonas y recoge **monedas** y **caramelos**.
- Con las monedas compras mejoras (velocidad, imán) y desbloqueas zonas; con los caramelos abres **huevos**.
- Las mascotas te siguen y suben tus ganancias. Cada una sube de nivel (hasta el 10) cuanto más recoges.
- Cada día: **regalo diario** con racha de 7 días, **ruleta gratis**, **3 misiones** y **logros**.
- Del 1 al 25 de diciembre hay un **evento navideño** con un 25 % extra de recompensas y cuenta atrás.
- Nada es obligatorio: no hay castigos por faltar un día ni avisos de presión.

## Zonas

| Zona | Qué hay |
|---|---|
| Plaza Navideña | Árbol grande, regalos, farolas de caramelo. Zona inicial |
| Lago Helado | Lago helado, pinos y muñecos de nieve (se desbloquea con monedas) |
| Taller de Santa | Casa del taller y chimeneas con humo (se desbloquea con monedas) |

Detalle del mapa: [`docs/MAPA.md`](docs/MAPA.md).

## Mascotas

Cuatro especies (reno, muñeco de nieve, gato elfo, bola de Navidad) en cuatro rarezas: **Común, Rara,
Épica y Legendaria**. Hay además una mascota exclusiva (Reno Dorado) que solo da un Game Pass y nunca
sale de un huevo. Las probabilidades reales de cada huevo se muestran en el juego (botón *Info*).
Modelos: [`docs/BLENDER_MASCOTAS.md`](docs/BLENDER_MASCOTAS.md); hoja de previews en
`PetRush2/assets/blender/previews/hoja-mascotas-navidad-v2.png`.

## Economía, tienda y Robux

- Todo se calcula en el **servidor**; el cliente nunca decide monedas ni premios.
- Tienda con monedas y caramelos (mejoras, huevos, huecos de mascota).
- Pestaña **Robux** (opcional, cosmética o de comodidad): 5 Game Passes y 2 paquetes de caramelos.
  **Los ids están vacíos**, así que los botones aparecen como "Próximamente" hasta que Katya los cree.
  Nada de pago bloquea el juego gratis. Detalles y política de objetos aleatorios de pago:
  [`docs/MONETIZACION.md`](docs/MONETIZACION.md).

## Cómo está hecho

- **Roblox + Luau**, proyecto gestionado con **Rojo** (`PetRush2/default.project.json`).
- **StyLua** para el formato; pruebas propias con un intérprete Luau embebido en Rust.
- **Blender (bpy)** para las mascotas, con un script reproducible (`PetRush2/assets/blender/pets_navidad.py`).
- Pack CC0 *KayKit Holiday Bits* para algunos modelos de decoración.
- El mapa se construye por código (`PetRush2/src/server/MapBuilder/`).
- Herramientas de IA: **OpenCode** y **Claude** ayudaron a escribir código, scripts y documentación.

### Cuánto se tardó (sacado de `git log`, no inventado)

- El repositorio empieza el **23 de octubre de 2026** con un prototipo anterior (archivado en
  `archivo/`), con trabajo los días 23, 27, 28 y 29 de octubre y el 9 de diciembre.
- El juego actual (`PetRush2/`) empieza el **10 de diciembre de 2026 a las 08:16** (primer commit que lo
  contiene) y el último commit antes de escribir esto es del **11 de diciembre de 2026 a las 18:25**:
  unas **34 horas de calendario** repartidas en **2 días**, con **78 commits** en total en el
  repositorio. Es el tiempo transcurrido entre commits, no horas de trabajo reales.

## Compilar y probar

Comandos desde la raíz del repo (instrucciones completas en [`docs/BUILD.md`](docs/BUILD.md)):

```bash
rojo build PetRush2/default.project.json -o build/PetRush-Navidad-2.0.0-h3-contenido.rbxl
stylua --check --syntax Luau PetRush2/src PetRush2/tests
cd PetRush2/tests/harness
cargo run --release -- ../../src ../logic_test.luau     # 96 comprobaciones
cargo run --release -- ../../src ../content_test.luau   # 231 comprobaciones
cargo run --release -- ../../src ../map_test.luau       # 23 comprobaciones
cargo run --release -- ../../src ../features_test.luau  # 127 comprobaciones
```

Después, en Roblox Studio: *File → Open from File…* y elige el `.rbxl`.

## Estructura

```
archivo/        Trabajo anterior (prototipos). No se borra.
PetRush2/
  default.project.json
  src/shared    Config, Theme, PetData, Stats, Remotes, Monetization, Rewards, MusicTracks, PetStyle,
                MapFeatures, Boosts, ParkourGen, Boards
  src/server    Lógica autoritativa (PlayerData, Economy, Shop, Pets, Engagement, Monetization,
                Interactables, Leaderboards, Parkour, Boosts...)
                y MapBuilder/ (mapa por módulos)
  src/client    Interfaz: HUD, tienda, mascotas, diario, colección, ajustes, música, ranking (MapUI), efectos
  tests/        Pruebas fuera de Roblox (lógica, contenido, mapa) y su harness
  assets/       Scripts de Blender, FBX y previews
  tools/        verify_audio_ids.lua
docs/           MAPA, BUILD, MONETIZACION, MUSICA, PUBLICAR, BLENDER_MASCOTAS, PROMPTS_MESH, CHANGELOG
build/          Salida de Rojo (ignorada por git)
```

## Qué está probado y qué no

**Probado (automático, fuera de Roblox):** lógica de economía, guardado y datos corruptos (83),
contenido: probabilidades, compras idempotentes, racha, misiones, logros, ruleta, evento (97) y
construcción completa del mapa contra una API de Roblox simulada, sin piezas dentro de las zonas
de aparición (23). Formato con StyLua correcto. El `.rbxl` se genera sin errores con Rojo.

**No probado:** nada de lo que requiere Roblox Studio en Play (incluidos la galería 3D, los adornos por rareza, los objetos del mapa, los rankings y el parkour): que el mapa se vea bien, las
mascotas FBX importadas, los paneles de interfaz, animaciones (huevos, ruleta), compras con Robux
reales, guardado en el DataStore real, rendimiento en móvil, música y sonidos (aún no hay IDs).

## Hoja de ruta

1. Katya prueba en Studio Play y anota los fallos (lista en [`docs/PUBLICAR.md`](docs/PUBLICAR.md)).
2. Crear Game Passes y productos y pegar sus ids.
3. Elegir y verificar música y sonidos ([`docs/MUSICA.md`](docs/MUSICA.md)).
4. Importar los FBX de mascotas a Studio y enlazarlos con cada mascota.
5. Publicar.

## Créditos y licencias

- Juego creado por **Katya**, con asistencia de herramientas de IA (OpenCode y Claude).
- *KayKit : Holiday Bits* por Kay Lousberg, licencia **CC0**.
- Mascotas, mapa y código: obra propia del proyecto.
- Registro de assets y licencias: [`ASSETS_LICENSES.md`](ASSETS_LICENSES.md). No hay música ni
  sonidos todavía; solo se añadirán con licencia verificada.
- Contenido apto para niños: sin chat externo, sin enlaces, sin violencia.

## Recuperar el trabajo anterior

```bash
git checkout archivo-halloween-v5
```
