# 🎄 Pet Rush!

> **Juego de prueba, nunca publicado.** Pet Rush! fue un proyecto experimental para aprender a hacer juegos en Roblox.
> No se llegó a publicar y ya no se va a publicar. El repositorio se conserva como archivo y aprendizaje.

Juego navideño de Roblox para todos los públicos: recoge monedas y caramelos por un pueblo nevado, abre huevos,
colecciona mascotas, sube en los rankings y supera una torre de 15 niveles. Creado por **Katya**, con ayuda de
herramientas de IA.

![Mascotas de Pet Rush!](PetRush2/assets/blender/mascotas/previews/hoja-mascotas-navidad-v2.png)

## La idea

Pet Rush! es un juego de coleccionar y progresar, pensado para jugar en Navidad sin presión: no hay castigos por faltar un día
ni avisos agresivos. Recoges recursos, abres huevos para conseguir mascotas que te siguen y mejoran tus ganancias, y exploras un
pueblo con secretos, un ranking y un parkour. El proyecto empezó como un juego de Halloween (23 de octubre de 2026). No llegó a
publicarse a tiempo y se rehízo desde cero con temática navideña (versión actual, desde el 10 de diciembre de 2026).

## Cómo se juega

- Muévete por las tres zonas y recoge **monedas** y **caramelos** (cuatro formas, con confeti al recogerlos).
- Con las monedas compras mejoras (velocidad, imán) y desbloqueas zonas; con los caramelos abres **huevos**.
- Las mascotas te siguen y suben tus ganancias. Cada una sube de nivel (hasta el 10) cuanto más recoges.
- Cada día: **regalo diario** con racha de 7 días, **ruleta gratis**, **3 misiones** y **logros**.
- Del 1 al 25 de diciembre hay un **evento navideño** con un 25 % extra de recompensas y cuenta atrás.
- **Mapa vivo:** cofres, buzón y pozo con premios, 5 huevos escondidos (puntos x3 un rato), **rankings** (puntos, tiempo
  jugado y torre) y ventajas temporales. Ver [`docs/MAPA_FUNCIONES.md`](docs/MAPA_FUNCIONES.md).
- **Torre de 15 niveles (en su propia isla, se llega por un portal junto a la Estación Torre):** sustituye al parkour en espiral. Cada nivel tiene una mecánica distinta (trampolines, hielo, cintas, plataformas que se hunden, péndulos, viento...) y da una ventaja gratuita (permanente o temporal). Ranking propio. Ver [`docs/MAPA_FUNCIONES.md`](docs/MAPA_FUNCIONES.md) (5c).
- **13 interactivos gratis:** calendario de adviento (puertas por día), trampolines, árbol de adornos, arco de luces, farolas mágicas, pesca, patinaje, dianas, tobogán, muñeco decorable, ángeles de nieve, calcetines y máquina de juguetes, con esperas y tope diario en el servidor.
- **Menú escondible:** un botón pequeño a la derecha esconde los botones y contadores (queda el contador de monedas) y se recuerda entre sesiones; también hay un interruptor en Ajustes. Lo contextual (bajar del tren, salir de la torre) y los avisos nunca se esconden.
- **Tren navideño:** el Expreso Estrella recorre el mapa con 4 estaciones; sube, viaja y gana un premio por viaje completo (con espera y tope diario).
- **Música:** 7 canciones originales de varios estilos con menú para elegir categoría, canción y volumen.

## Zonas

| Zona | Qué hay |
|---|---|
| Plaza Navideña | Árbol grande, regalos, farolas de caramelo. Zona inicial |
| Lago Helado | Lago helado, pinos y muñecos de nieve (se desbloquea con monedas) |
| Taller de Santa | Casa del taller y chimeneas con humo (se desbloquea con monedas) |

Detalle del mapa: [`docs/MAPA.md`](docs/MAPA.md).

## Mascotas

29 modelos 3D: cuatro familias navideñas (reno, muñeco de nieve, gato elfo y bola de Navidad) en cuatro rarezas (**Común,
Rara, Épica y Legendaria**) y una colección de mascotas dulces (gominola, galletita, unicornio dulce, fénix de miel, dragón
de caramelo, etc.). Hay además una mascota exclusiva (Reno Dorado) que solo da un Game Pass y nunca sale de un huevo. Las
probabilidades reales de cada huevo se muestran en el juego (botón *Info*). En los menús *Mascotas* y *Colección* cada mascota
se ve en 3D (silueta si aún no la tienes), con adornos según la rareza. Más información:
[`docs/MODELOS_MASCOTAS.md`](docs/MODELOS_MASCOTAS.md) y [`docs/BLENDER_MASCOTAS.md`](docs/BLENDER_MASCOTAS.md).

## Economía, tienda y Robux

- Todo se calcula en el **servidor**; el cliente nunca decide monedas ni premios.
- Tienda con monedas y caramelos (mejoras, huevos, huecos de mascota).
- Pestaña **Robux** (opcional, cosmética o de comodidad): 5 Game Passes y 2 paquetes de caramelos. **Los ids siguen vacíos**,
  así que los botones aparecen como "Próximamente" hasta que Katya los cree. Nada de pago bloquea el juego gratis. Detalles y
  política de objetos aleatorios de pago: [`docs/MONETIZACION.md`](docs/MONETIZACION.md).

## Cómo está hecho

- **Roblox + Luau**, proyecto gestionado con **Rojo** (`PetRush2/default.project.json`).
- **StyLua** para el formato; pruebas propias con un intérprete Luau embebido en Rust.
- **Blender (bpy)** para las mascotas, con scripts reproducibles (`PetRush2/assets/blender/mascotas/pets_navidad.py` y `pets_dulces.py`). Estructura y comandos en [`PetRush2/assets/blender/README.md`](PetRush2/assets/blender/README.md).
- **Música generada por código** (síntesis con numpy/scipy) con `PetRush2/tools/generar_musica.py` y `musica_generos.py`.
- **Subida de assets a Roblox** con `PetRush2/tools/subir_assets.py` (Open Cloud) que guarda los IDs en `AssetIds.luau`.
- El mapa se construye por código (`PetRush2/src/server/MapBuilder/`), sin modelos externos.
- Herramientas de IA: **OpenCode** y **Claude** ayudaron a escribir código, scripts y documentación.

## Compilar y probar

Comandos desde la raíz del repositorio (instrucciones completas en [`docs/BUILD.md`](docs/BUILD.md)):

```bash
rojo build PetRush2/default.project.json -o build/PetRush-Navidad.rbxl
stylua --check --syntax Luau PetRush2/src PetRush2/tests
cd PetRush2/tests/harness
cargo run --release -- ../../src ../logic_test.luau     # 120 comprobaciones
cargo run --release -- ../../src ../content_test.luau   # 231 comprobaciones
cargo run --release -- ../../src ../map_test.luau       # 156 comprobaciones
cargo run --release -- ../../src ../features_test.luau  # 127 comprobaciones
cargo run --release -- ../../src ../train_test.luau     # 66 comprobaciones
cargo run --release -- ../../src ../train_server_test.luau  # 21 comprobaciones
cargo run --release -- ../../src ../tower_test.luau      # 214 comprobaciones
cargo run --release -- ../../src ../tower_server_test.luau  # 68 comprobaciones
cargo run --release -- ../../src ../hud_test.luau  # 133 comprobaciones
cargo run --release -- ../../src ../fun_test.luau  # 282 comprobaciones
cargo run --release -- ../../src ../fun_server_test.luau  # 68 comprobaciones
cargo run --release -- ../../src ../isla_test.luau  # 156 comprobaciones
cargo run --release -- ../../src ../modelos_server_test.luau  # 14 comprobaciones
```

Después, en Roblox Studio: *File → Open from File…* y elige el `.rbxl`.

## Estructura

```
PetRush2/
  default.project.json
  src/shared    Config, Theme, PetData, Stats, Remotes, Monetization, Rewards, MusicTracks, MusicPlaylist,
                AssetIds, PetStyle, MapFeatures, Boosts, ParkourGen, Boards,
                TrainPath, TrainRules, TowerData, TowerRules
  src/server    Lógica autoritativa (PlayerData, Economy, Shop, Pets, Engagement, Monetization, Interactables,
                Leaderboards, Tower, Train, Boosts...) y MapBuilder/ (mapa por módulos)
  src/client    Interfaz: HUD, tienda, mascotas, colección, diario, ajustes, música, ranking, efectos
  tests/        Pruebas fuera de Roblox y su harness
  assets/       Scripts de Blender, FBX de mascotas y previews
  tools/        Subida de assets, generación de música y revisión de símbolos
docs/           MAPA, MAPA_FUNCIONES, BUILD, MONETIZACION, MUSICA, PUBLICAR, CUMPLIMIENTO, BLENDER_MASCOTAS, CHANGELOG...
build/          Salida de Rojo (ignorada por git)
```

## Qué está probado y qué no

**Probado en Roblox Studio (Play) por Katya:** el menú funciona, los caramelos se ven bien y la música suena.

**Probado en automático (fuera de Roblox):** lógica de economía y guardado, contenido (probabilidades, compras idempotentes,
rachas, misiones, logros, ruleta, evento), construcción del mapa con una API de Roblox simulada, lógica de funciones del mapa
y formato con StyLua. El `.rbxl` se genera sin errores con Rojo.

**Pendiente de probar en Studio:** la Torre (hielo, cintas, plataformas en vaivén, trampolines, bastones, viento, panel y botones en móvil), el tren (fluidez, pasajeros que otros jugadores ven viajar, premio), galería 3D de mascotas, adornos por rareza, objetos del mapa, huevos escondidos, rankings,
compras con Robux reales, guardado en el DataStore real y rendimiento en móvil.

## Hoja de ruta (cancelada)

Estos pasos quedaron sin hacer al cerrarse el proyecto:

1. Probar en Studio Play las funciones pendientes (lista en [`docs/PUBLICAR.md`](docs/PUBLICAR.md)).
2. Crear Game Passes y productos y pegar sus ids.
3. Rellenar el cuestionario de madurez y revisar [`docs/CUMPLIMIENTO.md`](docs/CUMPLIMIENTO.md).
4. Publicar el juego.

## Ramas

- `main`: rama principal.
- `mascotas-3d`, `hito3-contenido`, `hito2-mapa-v2` y `modelos-musica`: etapas del desarrollo, útiles como historia del proyecto.

## Créditos y licencias

- Juego creado por **Katya**, con asistencia de herramientas de IA (OpenCode y Claude).
- Mascotas, mapa, música y código: obra propia del proyecto.
- Registro de assets y licencias: [`ASSETS_LICENSES.md`](ASSETS_LICENSES.md).
- Contenido apto para niños: sin chat externo, sin enlaces, sin violencia.

## Recuperar el trabajo anterior

El prototipo de Halloween y las versiones previas siguen en el historial de git. Antes de la limpieza de diciembre se dejó una
etiqueta de respaldo:

```bash
git checkout respaldo-pre-limpieza
```
