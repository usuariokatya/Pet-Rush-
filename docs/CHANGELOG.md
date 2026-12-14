# Changelog

## [Sin publicar] - rama `mejoras-graficos` (2026-12-14, modelos nuevos)

### Cambiado (carpetas de Blender, commit 3 de la rama)
- `PetRush2/assets/blender/` ordenado con `git mv` (se conserva el historial): `mascotas/` (scripts, `fbx/` con los
  29 FBX y `previews/`), `props/` (pinos), `paletas/` (paleta del pino) y `fuentes/` (`Mascotas.blend` 0,5 MB y
  `pinos.blend` 0,3 MB, comprobados sin rutas personales; la imagen del pino va empaquetada y con ruta relativa).
- README nuevo en `PetRush2/assets/blender/` con los comandos para regenerar y exportar. Solo cambian las lineas de
  ejemplo de uso de los scripts de mascotas y el comentario de la linea 82 de `PetData.luau`.
- `.gitignore`: entran los FBX de `mascotas/fbx/` y `props/` y los `.blend` de `fuentes/`; quedan fuera `*.blend1`,
  `*.blend2`, `*.blend@`, `copias/` y `*.bundle` (los `.rbxl` ya estaban fuera).
- Sin cambios en el comportamiento del juego, los ids, `AssetIds.luau`, `PetModels.luau` ni el guardado.

### Anadido (diagnostico de mascotas 3D, commit 2 de la rama)
- `server/ModelLoader.luau`: un aviso por mascota que no carga (mascota, asset, FBX, ruta y error), resumen
  "modelos 3D: X de N cargados", atributos `Listo`/`Cargados`/`Total` en `PetRushModels` y aviso si el lugar no
  esta publicado. `client/PetFollow.luau`: un aviso por mascota que se queda como bola. El respaldo (bola) no cambia
  y los ids no se tocan. Nueva prueba `tests/modelos_server_test.luau` (14). Pendiente de Studio.

### Anadido (pino nuevo, solo archivos; el juego todavia NO lo usa)
- `PetRush2/assets/blender/nuevos/`: pino nevado (672 triangulos) y pino decorado (972), con una paleta de 128 x 128
  de `Theme.Colors`, creados en Blender con `props_pino.py`. Licencia propia, registrada en `docs/LICENCIAS_MODELOS.md`.
- Sin cambios en el codigo, las mascotas, `AssetIds.luau` ni `PetModels.luau`. Pendiente de probar en Studio.

## [Sin publicar] - rama `mejoras-tren-parkour` (2026-12-12, interactivos, arboles e isla)

Estado: **código escrito y probado fuera de Roblox (logic 120, content 231, map 156, features 127, train 66, train_server 21, tower 214, tower_server 68, hud 133, fun 282, fun_server 68, isla 156) + StyLua + build con Rojo; NO probado en Studio Play.** Esta rama se entrega por partes: tren (commit 1), torre de 15 niveles (commit 2) menú escondible (commit 3) y los 13 interactivos (commit 4).

### Cambiado (Camino de Dulces, mundo 1: prototipo, commit 7)
Estado: **escrito y probado fuera de Roblox; NO probado en Studio.** Es solo el mundo 1 (niveles 1 a 3); los niveles 4 a 15 siguen con las salas antiguas hasta rehacer cada mundo.
- **Parkour nuevo (niveles 1 a 3):** en vez de salas aisladas, un **camino en espiral** de 92 plataformas (28 + 30 + 34) que sube alrededor de una **montana dulce** nevada con franjas rojas y una estrella en la cima, visible desde toda la isla. Cada nivel empieza justo despues de la meta del anterior. La meta del nivel 3 enlaza con la sala del nivel 4. Modulo puro `shared/TowerPath.luau` (generador + curva + fisica del salto); `TowerData.Layout(1..3)` lo usa y el resto del codigo (servidor, cliente, tests) no cambia de estructura.
- **Dificultad (curva de los 15 niveles en `TowerPath.Curve`, con test de que solo sube):** mundos 1 y 2 medios; mundos 3 a 5 muy exigentes (huecos hasta el 85 % del alcance real del salto, plataformas de 3 a 4,6 studs, ventanas de 0,6 a 1,2 s, descansos cada 4 o 5 saltos). Nivel 1: plataformas de 6,5 y huecos 3,5 a 5 (antes 9,1 y 2 a 2,9). Nivel 2: 6,0 y 4,3 a 5,5 (antes 7,9 y 2,6 a 4,1). Nivel 3 (jefe): 5,4 y 4,5 a 6 (antes 8,7 y 2,1 a 3,3), con hundibles de 1,8 s, plataformas que parpadean, un trampolin y un baston giratorio.
- **Puntos de descanso:** cada 7 saltos (niveles 1 y 2) o 6 (nivel 3): plataforma ancha con aro de luz y banco como los de la Plaza. Caerse devuelve al ultimo descanso (nueva regla `TowerData.FallBelowY`: 9 studs por debajo del ultimo descanso; las salas antiguas siguen con su red).
- **Test que recorre el camino:** cada salto (incluido el peor caso de las plataformas que se mueven y los trampolines) cabe en el 85 % del alcance con velocidad 16 y la subida de cada salto es <= 2,6; las plataformas no se pisan entre vueltas, no tocan la montana y no tapan la entrada.
- **Decoracion como la ciudad:** la isla usa los mismos constructores y materiales que la Plaza y el Lago: 2 casitas (`Casitas.House`), bancos, munecos de nieve, 6 regalos del tamano de los del Taller y plataformas de adoquin crema con borde rojo (como el anden).
- **Menos luces:** de 10 a **3** luces reales en toda la isla (2 farolas calidas y 1 lampara de color); el mapa pasa de 58 a 51 luces. Los regalos pasan de 12 a 6. Las casitas de la isla no llevan luz en la ventana.
- Tests: tower 214, tower_server 68, isla 156, map 156 (el resto igual). Sin cambios en mascotas, `AssetIds.luau` ni `PetModels.luau`.

### Anadido (decoracion de la isla de la Torre, commit 6)
- **6 farolas calidas** (poste de baston con farol) a los lados del camino de la llegada a la entrada, y **4 lamparas que cambian de color** despacio (ciclo de 24 s, colores suaves, desfasadas entre si). El color sale de la hora compartida (`client/IslaLuces.luau`, solo trabaja cerca de la isla), asi que todos ven lo mismo y no viaja nada por la red.
- **12 regalos grandes y de colores** (cajas de 4 a 7 studs con lazo) en 5 grupos por la isla. Son **solo decoracion**: no se abren ni dan nada (los regalos que se abren llegan despues, con el parkour nuevo).
- **Presupuesto de luces**: 10 luces reales nuevas (el mapa pasa de 48 a 58 de las 60 permitidas); el resto brilla con neon. `map_test` lo comprueba.
- `shared/IslaData.luau` (posiciones relativas, colores y reglas), `isla_test.luau` (195 comprobaciones: no pisan el camino de la llegada a la entrada ni al portal, no tapan el cartel de la entrada ni el del portal ni los puntos de aviso, no se pisan entre si, colores sin saltos) y 8 comprobaciones nuevas en `map_test` (150).
- Los pinos de la isla pasan a anillos de radio 70 y 62 y se apartan de la decoracion (`Arboles`).
- **Pendiente de Studio**: como se ve el brillo y el cambio de color, si los regalos se ven demasiado grandes o pequenos, que las luces no den tirones en movil, y que el camino siga despejado.

### Corregido y cambiado (despejado de carteles e isla de la Torre, commit 5)
- **Árboles que tapaban carteles y avisos**: `Arboles` se construye ahora el último, recoge los carteles ya construidos (cualquier pieza con una `SurfaceGui`: estaciones, calendario de adviento, interactivos, entrada de la Torre...) y los puntos de aviso (cofre, buzón, pozo, huevos, interactivos, entradas, andenes) y **mueve** al hueco libre más cercano cualquier árbol cuyo follaje entre en los 14 studs de delante de un cartel o a menos de 2,5 studs de un aviso. Las reglas son puras (`shared/MapClear.luau`) y las comprueba `map_test` sobre el mapa construido (ningún árbol tapa nada; ningún sólido alto delante del calendario). 19 árboles movidos de 160 (menos de 17 studs cada uno), ninguno quitado.
- **Puesto de bolas de nieve**: estaba encima de una casita del Lago (las dos piezas se solapaban); ahora está junto al Camino, en (130, 30), con las dianas en z = 52. Nuevo test: ninguna pieza sólida de `Juegos` se solapa con otra zona.
- **Torre en una isla aparte** (centro (1500, 0)) con muro, pinos y cristales; portal de ida junto a la Estación Torre y portal de vuelta a la Plaza (`Tower.Travel`, validado en servidor) y rescate si alguien cayera al vacío de la isla. El diseño de los 15 niveles no cambia (huella en `tower_test`), el progreso `World.Tower` se conserva y el cartel de la entrada ahora mira hacia donde llegas (antes quedaba de espaldas).
- `MapFeatures.Reserved`: arena de batalla (Y 1200, Z -2400) e isla tycoon (Y 1800, Z 2400); `map_test` comprueba que la isla de la Torre no se acerca.
- Pruebas: `map_test` 142, `tower_test` 147, `tower_server_test` 68.
- **Pendiente de Studio**: que ninguna vista concreta siga quedando tapada (props y casitas no se movieron), que los portales y su aviso se vean y respondan bien en móvil, la carga de la isla al teletransportarte y el aspecto del muro y los cristales.

### Añadido (13 interactivos, commit 4)
- **Calendario de adviento** (24 puertas en la Plaza): cada puerta solo se abre en su día de diciembre de 2026 (50 monedas; 120 en las puertas 6, 12 y 18; 300 en la 24). **Decisión:** quien se pierda días puede abrir las puertas atrasadas hasta el 6 de enero de 2027; después se cierra. El día lo decide el servidor (UTC).
- **Trampolines** (Plaza, 3), **árbol de adornos** (30 adornos, 15 monedas / 3 min), **arco de luces** (4 patrones, solo cosmético), **farolas mágicas** del Camino (6 en orden en 60 s: Puntos x2 durante 60 s, cada 15 min), **pesca en el hielo** (20/45/80 monedas con 60/30/10 %, 45 s de espera, 30 al día; es una probabilidad gratuita, sin pagos ni apuestas), **pista de patinaje** (4 conos en 40 s: 60 monedas / 10 min), **dianas de bolas de nieve** (10 bolas, rayo trazado por el servidor, hasta 150 monedas / 5 min), **tobogán de caramelo** (15 monedas / 2 min), **muñeco de nieve decorable** (3 sombreros, 3 bufandas, 3 narices), **ángeles de nieve** (10 monedas / 60 s, 20 al día), **3 calcetines de la chimenea** (25 monedas, 8 caramelos, 60 monedas / 30 min) y **máquina de juguetes de Santa** (20 caramelos / 15 min).
- **Tope diario de los juegos**: 2.500 monedas y 300 caramelos por jugador y día (`shared/Fun.luau`); si el tope se alcanza, el servidor avisa y NO gasta la espera. El adviento no cuenta para este tope.
- Todo es gratis: ningún interactivo vende nada ni depende de Robux. El servidor valida cercanía (`Interactables.Validate`), esperas (`World.Interact`) y secuencias.
- `PlayerData.World.Fun` (campo aditivo con claves de texto; `SchemaVersion` sigue en 2) y `FunAdvent` en la instantánea. `World.Interact` conserva las esperas de los ids nuevos.
- `MapBuilder/Juegos.luau`, `server/Juegos.luau`, `client/Juegos.luau` (trampolines, tobogán, botón "Lanzar bola", panel del muñeco) y `HudGroups` + `DartsButton` (contextual).
- Pruebas nuevas: `fun_test.luau` (282) y `fun_server_test.luau` (68); `map_test` (69), `logic_test` (120), `hud_test` (133).

### Corregido (interactivos)
- **Altura de cofre, buzón, pozo y huevos**: estaban 0,5 studs por encima del suelo (`MapFeatures.GroundY` 0,5 → 0; el suelo tiene su cara superior en y = 0). La plaza adoquinada sigue en 0,5.
- **Pendiente de Studio**: sensación de los trampolines, fluidez del tobogán, botón de lanzar en móvil, colores de las puertas, solapes de avisos con otras piezas y que el hielo "resbaladizo" es solo visual (no se ha implementado física).

### Añadido (Menú escondible, commit 3)
- **Botón "Ocultar" / "Menú"** (60 x 44, borde derecho a media altura): esconde o muestra los contadores y botones del HUD. Con el menú escondido queda un contador de monedas compacto. Lo contextual (Bajar del tren, barra de la torre) y los avisos nunca se esconden. Al esconder se cierran los paneles abiertos.
- **Se recuerda entre sesiones** (`PlayerData.Ui = { HudHidden }`, campo aditivo; `SchemaVersion` sigue en 2) con la acción `Engage "SetUi"` (solo acepta un booleano de verdad). Interruptor "Menú en pantalla" en Ajustes.
- `shared/HudGroups.luau` (lista cerrada de piezas y grupos, saneado) + `HUD.Register / Show / SetHidden / IsHidden`. `tools/revisar_hud.py` comprueba que cada pieza de la lista se registre en el cliente.
- Pruebas nuevas: `hud_test.luau` (127) y 13 comprobaciones de `SetUi` y recarga en `logic_test` (117).
- **Pendiente de Studio**: aspecto y tamaño del botón en móvil (que no tape el salto ni el joystick), que ninguna pieza quede fuera de la lista, comportamiento con el menú escondido durante tren, torre, eclosión y ruleta.

### Añadido (Torre de 15 niveles, commit 2)
- **Torre**: entrada a nivel del suelo junto a la estación Torre y 15 salas flotantes de 16 plataformas cada una (salida, checkpoint, meta, red de seguridad), con una mecánica distinta por nivel (fijas, redondas, trampolines, hielo, cintas, se hunden, parpadean, péndulos, giros, viento, vaivén, mezclas). Panel "Torre" con los niveles bloqueados/desbloqueados y mejores tiempos, barra de carrera con "Ultimo punto", "Inicio del nivel" y "Salir". Ver `docs/MAPA_FUNCIONES.md` (sección 5c).
- **Ventajas por nivel** (gratis): permanentes (+10% monedas, +3 studs de imán, +2 de velocidad, +1 hueco de mascota, derivadas del nivel máximo en `Stats`) y temporales (boost de puntos, velocidad e imán; repetibles con 10 min de espera y 6 al día). El tope de boost sube de 180 a 300 s.
- **Validación en servidor** (`server/Tower.luau`, `shared/TowerRules.luau`): acceso solo al nivel desbloqueado y desde la entrada, checkpoint en orden, tiempo mínimo, anti-teletransporte (90 studs/s), caídas.
- **Ranking "Torre"** (`PetRush_Tower_v1`): nivel máximo y, a igual nivel, menor tiempo total.
- `PlayerData.World.Tower` (campo aditivo con claves de texto; `SchemaVersion` sigue en 2). Ranking y snapshot actualizados.
- Pruebas nuevas: `tower_test.luau` (123) y `tower_server_test.luau` (47); `map_test` (35), `logic_test` (104).
- `Config.Sounds.TowerCheckpoint` y `TowerComplete`: huecos vacíos (sin IDs inventados).

### Cambiado (Torre)
- **La espiral de parkour de 400 pisos se retira**: `server/Parkour.luau` ya no se arranca y su ranking sale del menú. Se conservan `ParkourGen` y `MapFeatures.Parkour` porque `features_test` los usa.

### Añadido
- **Tren "Expreso Estrella"**: vía ovalada con 4 estaciones (Torre, Taller, Plaza, Lago), locomotora y 3 vagones con luces y humo, movido en cada cliente con la hora compartida (`TrainPath`), cartel de "próximo tren" en cada estación, subir con ProximityPrompt, bajar con botón, premio por viaje completo con espera y tope diario validado en el servidor, y plan B con `Seat`s reales (`PassengerMode = "Seat"`). Ver `docs/MAPA_FUNCIONES.md` (sección 5b).
- `PlayerData.World.Train` (campo aditivo; datos antiguos cargan con valores por defecto).
- `Engagement.RegisterAction` para que otros módulos del servidor registren acciones de `Engage` sin duplicar la comprobación de `Guard`.
- Pruebas nuevas: `train_test.luau` (66), `train_server_test.luau` (21) y comprobaciones del tren en `map_test` (28) y `logic_test` (99).

### Pendiente (lo tienes que hacer tú)
- Probar la Torre en Studio (lista en `docs/PUBLICAR.md`): hielo, cintas, plataformas en vaivén, trampolines, bastones y viento solo se pueden comprobar allí.
- Probar el tren en Studio con 2 jugadores (checklist en `docs/MAPA_FUNCIONES.md` y `docs/PUBLICAR.md`).
- Subir tu propio silbato si lo quieres y pegarlo en `Config.Sounds.TrainWhistle`; igual con los sonidos de la torre (`TowerCheckpoint`, `TowerComplete`).


## [2.1.0] - rama `mascotas-3d` (2026-12-11, segunda ronda)

Estado: **código escrito y probado fuera de Roblox (logic 96, content 231, map 23, features 127) + StyLua + build con Rojo; NO probado en Studio Play.**

### Añadido
- **Música**: 6 canciones originales nuevas de estilos distintos (pop festivo, swing con campanas, lo-fi nevado, synthwave navideño, orquestal épico, villancico acústico en 3/4), 2 a 3 min cada una, generadas con `tools/musica_generos.py`; categorías (Animada, Jazz, Relajada, Épica) con filtro en el menú; 6 huecos `extra_N` para música libre de la Creator Store. Detalles y diferencias medidas en `docs/MUSICA.md`.
- **Galería de mascotas**: foto 3D (ViewportFrame, `PetView`) en *Mascotas* y *Colección*; las no descubiertas salen como silueta bloqueada; fichas reutilizadas para rendimiento.
- **Diseño por rareza** (`PetStyle` + `PetAccessories`): brillo, gema, cinturón y aureola neón, luz y chispas según rareza.
- **Mapa** (`docs/MAPA_FUNCIONES.md`): cofre, buzón y pozo con `ProximityPrompt`; 5 huevos escondidos; boosts gratuitos; rankings (puntos, tiempo, parkour) con `OrderedDataStore`; parkour en espiral que crece (hasta 400 pisos) con anti-trampas; menú **Ranking** y marcadores en pantalla.
- `PlayerData.World` (campo aditivo, esquema sin cambios).
- `tests/features_test.luau` (127 comprobaciones); `docs/RAMAS.md` (estado de ramas y comandos).

### Cambiado
- `Collectibles` multiplica por el boost activo (gratuito).
- `docs/CUMPLIMIENTO.md`, `ASSETS_LICENSES.md`, `docs/MEJORAS_MASCOTAS.md`, README actualizados.

### Pendiente (lo tienes que hacer tú)
- Subir las 6 canciones nuevas (`subir_assets.py --musica`), esperar la aprobación y reconstruir.
- Probar todo en Studio Play (checklists en `docs/MAPA_FUNCIONES.md` y `docs/MUSICA.md`).
- Crear Game Passes/Products, cuestionario de madurez y publicar.


## [2.0.0-final] - rama `mascotas-3d` (2026-12-11)

Estado: **código escrito y probado con los tests fuera de Roblox (logic 88, content 187, map 23) + StyLua; build generado; NO probado en Studio Play.**

### Añadido
- **Música**: lista de reproducción (`src/shared/MusicTracks.luau`, 5 canciones originales + 5 huecos `TODO`), lógica pura probada
  (`MusicPlaylist.luau`), reproductor robusto (vigilante, reintento si una canción falla, nunca la misma dos veces seguidas),
  menú **Música** (`MusicPanel.luau`: anterior/siguiente/silenciar/volumen/elegir canción) y **preferencias guardadas** en el
  perfil (`Engage("SetMusic")`, validado en el servidor). 4 canciones nuevas generadas por `tools/generar_musica.py`.
- **Caramelos** de 4 formas (envuelto, gominola, piruleta en espiral, bastón) con colores navideños brillantes; confeti y destellos al recogerlos.
- **PetView**: la ventana al abrir un huevo muestra el modelo 3D (o círculo de color con "Cargando..."), con `warn()` una vez por mascota sin modelo.
- `tools/revisar_glifos.py`: detecta símbolos que Roblox dibuja como recuadro blanco.
- `docs/CUMPLIMIENTO.md`, `docs/MEJORAS_MASCOTAS.md`; `docs/MUSICA.md` reescrito.
- Mascotas 3D reales (ModelLoader + AssetIds), `tools/subir_assets.py` (subida con Open Cloud), `AssetIds.luau` con los 29 modelos y la música ya subidos.

### Cambiado
- Quitados símbolos no soportados por la fuente de Roblox (⚙ ⚡ ✨ ❄ ❓ ⭐ 🪙 🥚 🗺 …) en menús y tienda: era la causa de los **recuadros blancos**.
- `ProcessReceipt`: reintenta el guardado y captura errores (solo confirma la compra si está guardada).
- Los caramelos ya no usan soldaduras: las piezas guardan su posición (`Offset`) y el cliente las mueve con el giro.

### Pendiente (lo tienes que hacer tú)
- Subir las 4 canciones nuevas con `subir_assets.py --musica` y esperar a que Roblox las apruebe.
- Crear Game Passes y Developer Products y pegar los IDs (`src/shared/Monetization.luau`).
- Probar todo en Studio Play; rellenar el cuestionario de madurez; publicar.


## [Unreleased] - rama `modelos-musica` (2026-12-10)

### Añadido (assets/música, sin tocar lógica)
- `PetRush2/assets/blender/incoming/` y `PetRush2/assets/blender/exports/` preparados para flujo de importación.
- Pack descargado (CC0): **KayKit Holiday Bits 1.0** (Kay Lousberg, CC0) para uso como fuente de modelos navideños.
- Script Blender: `PetRush2/assets/blender/process_holiday_assets.py` (importa FBX, limpia, aplica transforms, normaliza escala/origen, decima a <=1500 tris cuando aplica, exporta FBX + preview PNG 512x512).
- 10 FBX exportados + previews PNG 512x512 en `PetRush2/assets/blender/exports/` (ver tabla/rutas en `ASSETS_LICENSES.md`).
- Música (código, sin IDs inventados): `PetRush2/src/client/Music.luau` (lista vacía por defecto, volumen 0.25, reproducción aleatoria, sin IDs). Botón de silencio en HUD (`PetRush2/src/client/HUD.luau`) e inicio en `init.client.luau`.
- Herramienta de verificación: `PetRush2/tools/verify_audio_ids.lua` (Command Bar de Studio; usa `MarketplaceService:GetProductInfo` y muestra nombre/creador/AssetTypeId/disponibilidad). Plantilla de audio en `ASSETS_LICENSES.md`.

### Pendiente
- Importar los FBX exportados en Roblox Studio (Asset Manager / Bulk Import) y devolver IDs; aún no importados en esta sesión.
- Elegir IDs de música en Creator Store (infantil, sin copyright comercial) y verificarlos con el script antes de cablear.
- Probar h3 en Roblox Studio Play (no probado aquí).

## [Unreleased] - rama `diseno-navidad` (2026-12-10)

### Cambiado (solo diseño/escenario)
- `PetRush2/src/server/MapBuilder.luau`: rediseño visual navideño del mapa, construido por código con primitivas de Roblox (sin tocar lógica de juego).
  - Plaza central con árbol de Navidad grande, estrella neón, luces/guirnalda y regalos.
  - Caminos de piedra con farolas tipo bastón de caramelo y guirnaldas con bombillas/luz cálida.
  - Casitas con nieve y tejado a dos aguas (función común `makeGableHouse`) + taller de Santa con cartel y regalos.
  - Pinos, muñecos de nieve, regalos decorativos y bancos alrededor de la plaza.
  - Lago helado decorativo (hielo + borde de nieve + detalles sutiles).
  - Nieve con `ParticleEmitter` (1 emisor sobre la zona jugable) y ambiente invernal: atardecer (`ClockTime` 17.8), niebla suave, `Atmosphere`, `Bloom`, `ColorCorrection`.
  - Paleta rojo/verde/dorado/blanco.
- Rendimiento/seguridad de escena: piezas `Anchored`, sin scripts por decoración, `CanCollide` solo donde hace falta (suelo/spawn/base de elementos puntuales); luces `PointLight` en subconjunto de bombillas/faroles/ventanas para limitar coste.

### Añadido
- `ASSETS_LICENSES.md`: registro de assets usados (sin música añadida; textura de nieve por ID de Roblox anotada como pendiente de verificación externa).

### No cambiado (confirmado)
- Sin cambios en lógica de monedas, mascotas, cajas/huevos, tienda, guardado, zonas/coleccionables: no se modificaron `Config`, `Economy`, `PlayerData`, `Pets`, `Shop`, `Collectibles`, `Zones`, etc.

### Verificación
- Build Rojo: **generado** `build/PetRush-Navidad-2.0.0-h2.rbxl` (nombre nuevo, no pisa h1).
- Pruebas de lógica existentes (`PetRush2/tests/logic_test.luau` vía harness Rust): **71/71 correctas, 0 fallos**.
- `stylua`: **no instalado** en este Mac (no se pudo ejecutar `stylua --check`).
- Prueba en Play (Roblox Studio/MCP): **NO ejecutada** en esta sesión (MCP de Studio no usado aquí). Falta validación visual/manual en Studio.

### Pendiente
- Probar en Roblox Studio (Play) y confirmar: mapa carga, nieve visible, árbol/farolas/casas/luces presentes, sin errores en Output, y que recolección/tienda/mascotas siguen funcionando igual.
- Revisar rendimiento visual en Play (cantidad de luces/partículas) y ajustar si hace falta.
- Decidir si se añade música: solo con ID verificado y anotado en `ASSETS_LICENSES.md`.
- Merge a `main` solo cuando el usuario confirme que el diseño le gusta.

## Limpieza de diciembre 2026
- Se eliminó la carpeta `archivo/` (prototipo anterior, de Halloween) y `opencode.json`. Siguen en el historial de git.
- Se retiraron los modelos sueltos de *KayKit : Holiday Bits*, sus previews y los scripts de Blender que los generaban,
  porque el juego ya no los usa. `ASSETS_LICENSES.md` está actualizado.
- Se reescribió el README y se borró `docs/RAMAS.md`.
