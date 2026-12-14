# Assets y licencias (Pet Rush!)

Resumen: todo el contenido propio (código, modelos de mascotas y música) lo ha creado Katya con ayuda de IA.
No se incluyen canciones, modelos ni imágenes de terceros dentro del repositorio.

## Audio
- **Música propia (original de este proyecto):** 7 canciones generadas por código con `PetRush2/tools/generar_musica.py`
  y `PetRush2/tools/musica_generos.py` (síntesis con numpy/scipy; sin muestras ni melodías de terceros; semilla fija).
  Titular: Katya (con ayuda de IA para el código). Licencia: propia, uso libre en este juego.
- Revisadas a nivel técnico (volumen, bucle). Aviso: no se han comparado con ningún detector de coincidencias. Si una canción
  recuerda a una conocida, se quita de `PetRush2/src/shared/MusicTracks.luau`.

| Clave | Nombre | Género | Tempo / tonalidad | Duración | Estado en Roblox |
|---|---|---|---|---|---|
| `navidad_alegre` | Navidad alegre | campanitas animadas | 120 BPM, Do mayor | 1:04 | subida y aprobada |
| `trineo_veloz` | Trineo veloz | pop festivo | 124 BPM, Sol mayor | 2:04 | subida y aprobada |
| `fiesta_de_duendes` | Fiesta de duendes | jazz / swing | 132 BPM, Fa mayor | 2:11 | subida y aprobada |
| `noche_de_nieve` | Noche de nieve | lo-fi nevado | 72 BPM, Do mayor | 2:40 | subida y aprobada |
| `aurora_neon` | Aurora de neón | synthwave navideño | 108 BPM, La menor | 2:22 | subida y aprobada |
| `gran_noche` | Gran noche | orquestal épico | 84 BPM, Re menor / mayor | 3:03 | subida y aprobada |
| `villancico_suave` | Villancico suave | acústico (3/4) | 96 BPM, Sol mayor | 2:15 | subida y aprobada |

Los IDs de Roblox están en `PetRush2/src/shared/AssetIds.luau`.

- **Audios de la Creator Store:** ninguno todavía (huecos `extra_1` a `extra_6` en `MusicTracks.luau`, con `Id = 0`).
- **Regla:** no usar canciones comerciales con copyright. Solo audio propio o con licencia confirmada, apto para público infantil.
- Para añadir audio de la Creator Store: verificar el ID con `PetRush2/tools/verify_audio_ids.lua` (Command Bar de Studio),
  anotarlo en la plantilla de abajo y ver `docs/MUSICA.md`.

### Plantilla de registro de audio externo (rellenar por cada ID)
- **Nombre (Marketplace):**
- **Creador:**
- **Asset ID:** `rbxassetid://`
- **Tipo (debe ser Audio):**
- **URL:** https://create.roblox.com/store/asset/
- **Licencia / estado:**
- **Fecha de verificación:** AAAA-MM-DD
- **Uso en el juego:**

## Modelos 3D
- **Mascotas (29 modelos):** modelos propios creados con scripts de Blender (`PetRush2/assets/blender/mascotas/pets_navidad.py`
  y `PetRush2/assets/blender/mascotas/pets_dulces.py`). Los FBX están en `PetRush2/assets/blender/mascotas/fbx/` y se subieron a
  Roblox con `PetRush2/tools/subir_assets.py`; sus IDs están en `AssetIds.luau`.
- **Resto del mundo** (cofres, buzón, pozo, huevos, parkour, caramelos, adornos de mascotas): construido por código con piezas
  (`Part`) y efectos de Roblox, sin archivos externos.
- Se retiró el pack *KayKit : Holiday Bits* (CC0, Kay Lousberg), porque el juego ya no usa ninguno de sus modelos.

## Texturas y assets de Roblox usados por ID
- `rbxassetid://8158344433`: textura de nieve en un `ParticleEmitter` (`PetRush2/src/server/MapBuilder/`).
  Es un asset público de la plataforma Roblox, sujeto a sus términos, y no se ha verificado fuera de la plataforma.
  Si hace falta trazabilidad estricta, sustituirlo por una textura propia.
- Las partículas de destellos usan `rbxasset://textures/particles/sparkles_main.dds`, incluida en el propio Roblox.
