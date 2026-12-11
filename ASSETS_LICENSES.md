# Assets / Licencias (PetRush2)

## Audio
- **Música propia (original de este proyecto):** 7 canciones generadas por código con `PetRush2/tools/generar_musica.py`
  y `PetRush2/tools/musica_generos.py` (síntesis con numpy/scipy; sin muestras, sin melodías de terceros; semilla fija).
  Autora/titular: Katya (con ayuda de IA para el código). Licencia: propia, uso libre en este juego. Revisadas a nivel técnico
  (volumen, bucle); **no verificado por oído ni por detector de coincidencias**: escúchalas y, si algo te recuerda a una canción
  conocida, quítala de `MusicTracks.luau`.

| Clave | Nombre | Género | Tempo / tonalidad | Duración | Estado en Roblox |
|---|---|---|---|---|---|
| `navidad_alegre` | Navidad alegre | campanitas animadas | 120 BPM · Do mayor | 1:04 | subida, Approved (ID en `AssetIds.luau`) |
| `trineo_veloz` | Trineo veloz | pop festivo | 124 BPM · Sol mayor | 2:04 | pendiente de subir |
| `fiesta_de_duendes` | Fiesta de duendes | jazz / swing | 132 BPM · Fa mayor | 2:11 | pendiente de subir |
| `noche_de_nieve` | Noche de nieve | lo-fi nevado | 72 BPM · Do mayor | 2:40 | pendiente de subir |
| `aurora_neon` | Aurora de neón | synthwave navideño | 108 BPM · La menor | 2:22 | pendiente de subir |
| `gran_noche` | Gran noche | orquestal épico | 84 BPM · Re menor / mayor | 3:03 | pendiente de subir |
| `villancico_suave` | Villancico suave | acústico (3/4) | 96 BPM · Sol mayor | 2:15 | pendiente de subir |

- **Audios de la Creator Store:** ninguno todavía (huecos `extra_1`…`extra_6` en `MusicTracks.luau`, con `Id = 0`).
- **SFX:** no se han añadido IDs de audio todavía.
- `Config.Sounds` mantiene valores vacíos (`""`) a propósito para no usar IDs no verificados.
- Regla: no usar canciones comerciales con copyright. Usar solo audio con licencia/verificación confirmada para público infantil.
- Cuando Katya proporcione IDs de la Creator Store, verificarlos con `PetRush2/tools/verify_audio_ids.lua` (Command Bar de Studio) y anotarlos aquí antes de cablearlos.

### Plantilla de registro de audio (rellenar por cada ID)
- **Nombre (Marketplace):** 
- **Creador:** 
- **Asset ID:** `rbxassetid://`
- **Tipo/AssetTypeId (debe ser 3 = Audio):** 
- **URL:** https://create.roblox.com/store/asset/
- **Licencia/estado:** (verificado en Creator Store / permitido para uso en experiencia)
- **Distribuible / público:** (sí/no, según GetProductInfo/Marketplace)
- **Fecha de verificación:** YYYY-MM-DD
- **Uso en juego:** (música lobby / SFX / etc.)
- **Notas:** 

## Texturas / assets de Roblox usados por ID
- `rbxassetid://8158344433` — textura usada en `ParticleEmitter` de nieve (`PetRush2/src/server/MapBuilder.luau`).
  - Origen: asset público de la plataforma Roblox (referenciado por ID).
  - Licencia/propiedad: sujeto a los términos de Roblox; **no verificado fuera de la plataforma** en esta sesión.
  - Uso: efecto visual de nieve (decorativo).
  - Nota: si se requiere trazabilidad estricta, sustituir por una textura propia o un asset con licencia confirmada.

## Modelos 3D (packs descargados / procesados)

### 1) KayKit : Holiday Bits
- **Pack:** KayKit : Holiday Bits (Holiday Bits 1.0)
- **Autor:** Kay Lousberg (KayKit) — https://kaylousberg.com/
- **Origen oficial:** https://kaylousberg.itch.io/holiday-bits
- **Fuente de descarga usada en esta sesión (espejo):** https://github.com/GeorgeQLe/assets-kaykit-3d-props (paquete `holiday-bits-1.0`, clon local en `PetRush2/assets/blender/incoming/`, ignorado por git)
- **Licencia:** Creative Commons Zero (CC0) / CC0 1.0 Universal (dominio público). "Free for personal and commercial use, no attribution required."
- **Prueba/licencia incluida:** `LICENSES/KayKit-CC0-License.txt` en el espejo descargado; página oficial itch.io indica "Asset license: Creative Commons Zero v1.0 Universal".
- **Fecha de descarga/registro:** 2026-12-10
- **Archivos fuente usados (FBX originales):** desde `KayKit Holiday Bits 1.0/Assets/fbx(unity)/` (espejo GeorgeQLe/assets-kaykit-3d-props).
- **Uso:** base para generar FBX limpios para importar en Roblox Studio (Asset Manager / Bulk Import).
- **Notas:** no se redistribuyen como pack de assets; se usan como modelos dentro del juego. Se dejó constancia explícita de que la descarga fue desde el espejo y que el origen oficial es itch.io de Kay Lousberg.

## Modelos 3D exportados para Roblox (generados en esta rama)
Generados con Blender 5.2.3 LTS por script (`PetRush2/assets/blender/process_holiday_assets.py`) a partir de KayKit Holiday Bits (CC0). Limpieza: solo mallas, transformaciones aplicadas, normales consistentes, origen abajo-centro, escala uniforme (studs aprox), decimación a <=1500 triángulos cuando aplica. Sin cámaras/luces.

| FBX exportado | Fuente (KayKit) | Dimensión max (studs aprox) | Tris antes | Tris después | Preview PNG |
|---|---|---:|---:|---:|---|
| `PetRush2/assets/blender/exports/christmas_tree_decorated.fbx` | `christmas_tree_decorated.fbx` | 10.0 | 13236 | 1500 | `PetRush2/assets/blender/exports/previews/christmas_tree_decorated.png` |
| `PetRush2/assets/blender/exports/present_red.fbx` | `present_A_red.fbx` | 2.5 | 678 | 678 | `PetRush2/assets/blender/exports/previews/present_red.png` |
| `PetRush2/assets/blender/exports/present_green.fbx` | `present_B_green.fbx` | 2.0 | 678 | 678 | `PetRush2/assets/blender/exports/previews/present_green.png` |
| `PetRush2/assets/blender/exports/snowman.fbx` | `snowman_B.fbx` | 5.0 | 2650 | 1199 | `PetRush2/assets/blender/exports/previews/snowman.png` |
| `PetRush2/assets/blender/exports/candycane_large.fbx` | `candycane_large.fbx` | 4.0 | 576 | 576 | `PetRush2/assets/blender/exports/previews/candycane_large.png` |
| `PetRush2/assets/blender/exports/lantern.fbx` | `lantern_decorated.fbx` | 3.5 | 1451 | 1199 | `PetRush2/assets/blender/exports/previews/lantern.png` |
| `PetRush2/assets/blender/exports/gingerbread_house.fbx` | `gingerbread_house_decorated.fbx` | 10.0 | 3484 | 1500 | `PetRush2/assets/blender/exports/previews/gingerbread_house.png` |
| `PetRush2/assets/blender/exports/train_locomotive.fbx` | `train_locomotive.fbx` | 4.5 | 1912 | 1499 | `PetRush2/assets/blender/exports/previews/train_locomotive.png` |
| `PetRush2/assets/blender/exports/gingerbread_man.fbx` | `gingerbread_man.fbx` | 2.5 | 968 | 800 | `PetRush2/assets/blender/exports/previews/gingerbread_man.png` |
| `PetRush2/assets/blender/exports/snowball_pile.fbx` | `snowball_pile.fbx` | 3.0 | 1600 | 800 | `PetRush2/assets/blender/exports/previews/snowball_pile.png` |

**Pendiente:** importar estos FBX en Roblox Studio (Asset Manager / Bulk Import) y devolverme los IDs para colocarlos en el juego. No se han importado aún a Roblox en esta sesión.

**No incluido (falta fuente CC0 adecuada):** mascotas navideñas tipo reno/pingüino/gato elfo no se encontraron en KayKit Holiday Bits. No se descargaron modelos con licencia dudosa. Queda pendiente buscar un pack CC0 específico (p. ej. Quaternius/otros) si lo confirmas.

## Verificación
- Fecha de esta anotación: 2026-12-10.
- No se añadieron audios nuevos: no hay IDs de música que verificar.
- Pack 3D usado: KayKit Holiday Bits (CC0) — verificado por página oficial y licencia incluida.

## Estado de la música (Hito 3)
- `Music.Tracks` está vacío: el juego no incluye música ni efectos de sonido todavía.
- Pasos para añadir audio verificado: `docs/MUSICA.md`.


## Ronda 2: objetos del mapa, huevos, parkour y adornos de mascotas

Estas funciones **no añaden ningún archivo externo**: todo se construye con piezas (`Part`) y efectos creados por código
(cofres, buzón, pozo, huevos, plataformas del parkour, gemas/aureolas/cinturones de las mascotas). La textura de destellos es
`rbxasset://textures/particles/sparkles_main.dds`, incluida en el propio Roblox. Las 6 canciones nuevas están en la tabla de música
de arriba (originales, generadas con `tools/musica_generos.py`; ID pendiente de subir).
