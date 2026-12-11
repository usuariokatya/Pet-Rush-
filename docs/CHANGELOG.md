# Changelog

## [Sin publicar] - rama `mejoras-tren-parkour` (2026-12-11, tren)

Estado: **código escrito y probado fuera de Roblox (logic 117, content 231, map 35, features 127, train 66, train_server 21, tower 123, tower_server 47, hud 127) + StyLua + build con Rojo; NO probado en Studio Play.** Esta rama se entrega por partes: tren (commit 1), torre de 15 niveles (commit 2) y, después, los interactivos.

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
