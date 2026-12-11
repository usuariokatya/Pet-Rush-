# Música de Pet Rush!

Estado (11-12-2026): **código escrito y probado con tests lógicos; no probado todavía en Studio Play.**

## Qué hay

Siete canciones **originales** de géneros y ambientes distintos (todas generadas por código, sin muestras ni melodías de terceros):

| Estilo (menú) | Canción | Género | Tempo / tonalidad | Instrumentos | Duración |
|---|---|---|---|---|---|
| Animada | Navidad alegre | campanitas | 120 · Do M | campanitas FM, bajo, cascabeles | 1:04 (ya subida) |
| Animada | Trineo veloz | pop festivo | 124 · Sol M | bombo a negras, palmas, acordes de sierra, bajo sintético, campana | 2:04 |
| Animada | Aurora de neón | synthwave | 108 · La m | arpegio de sierra en semicorcheas, bajo pulsante, caja con eco, pads | 2:22 |
| Jazz | Fiesta de duendes | swing | 132 · Fa M | contrabajo caminando, piano eléctrico, vibráfono, platillo y escobillas | 2:11 |
| Relajada | Noche de nieve | lo-fi | 72 · Do M | Rhodes con vaivén, batería suelta, crujido de vinilo, glockenspiel | 2:40 |
| Relajada | Villancico suave | acústico 3/4 | 96 · Sol M | guitarra en arpegio, shaker, contrabajo suave, glockenspiel | 2:15 |
| Épica | Gran noche | orquestal | 84 · Re m → Re M | cuerdas, metales, timbales, coro, crescendo | 3:03 |
| (6 huecos) `extra_1`…`extra_6` | tuyas (Creator Store con licencia clara o propias) | – | – | – | **TODO**, vacíos (`Id = 0`) |

### Cuánto se diferencian (medido, no solo prometido)
Medí sobre el audio real: brillo medio (centroide espectral), ataques por segundo, graves/agudos, rango dinámico y tonalidad estimada.
Resultado: **sí son claramente distintas en timbre, energía y dinámica** (aurora_neon es la más brillante, ~3.5 kHz; navidad_alegre la más oscura, ~1.3 kHz;
gran_noche tiene 16 dB de rango dinámico y las animadas solo 3-9 dB; lo-fi y synthwave tienen 1.4 ataques/s frente a 3.2 del villancico).
**Límites honestos:** las melodías son generadas con reglas (motivos de 2 compases que se repiten), así que suenan "correctas" pero menos memorables
que una canción compuesta por una persona. Las pistas son sintetizadas (no suenan a grabación real; la orquestal y el coro son las que más lo notan). El volumen
está igualado, pero el gusto es tuyo: **escúchalas antes de publicar**. La tonalidad estimada por ordenador es aproximada. Navidad alegre y Fiesta de duendes son las dos más parecidas entre sí (ambas suaves y con campanitas).

No hay ninguna melodía, letra ni armonía de una canción con derechos: las melodías son aleatorias con semilla fija, y las progresiones (I-vi-IV-V, ii-V-I…) son patrones comunes sin autor.

## Cómo funciona el reproductor (`src/client/Music.luau`)

Por qué la música se podía parar antes: el `Sound` no tenía vigilancia; si `Ended` no llegaba (red, audio
descartado, `Sound` recreado) nadie arrancaba la siguiente. Ahora:

- **Una cola aleatoria**: suenan todas las canciones antes de repetir y nunca la misma dos veces seguidas
  (lógica en `shared/MusicPlaylist.luau`, con tests).
- **Siguiente automática** al terminar (`Ended`) **y** un **vigilante** que cada 2 s comprueba que suena; si
  no suena, está congelado (la posición no avanza 8 s) o el `Sound` fue destruido, lo recrea y sigue.
- **Fallo de carga**: si una canción no carga en 15 s, `warn()` con el nombre y el ID, la salta y prueba otra;
  si fallan todas, reintenta cada 30 s.
- **Menú Música** (botón "Música" del HUD): canción actual, Anterior / Silenciar / Siguiente, volumen ±, lista
  para elegir canción. El botón de abajo a la derecha también silencia y Ajustes usa la misma música.
- **Preferencias guardadas** en el perfil del jugador (silencio, volumen, última canción) por el servidor
  (acción `SetMusic` de `Engage`, validada). Si el DataStore no está disponible (Studio sin acceso a la API) se
  usan valores temporales, como el resto del juego.

## Añadir canciones (lista en `src/shared/MusicTracks.luau`)

Cada línea es `{ Key, Name, Audio | Id, Volume }`. Los huecos libres ya están preparados con `-- TODO(Katya)`:

```lua
{ Key = "extra_1", Name = "Mi canción", Id = 123456789, Volume = 0.8 },
```

- `Key`: no la cambies después de publicar (se guarda en los datos del jugador).
- `Volume` (0 a 1) iguala canciones que suenan más fuertes.
- Registra cada canción en `ASSETS_LICENSES.md` (nombre, creador, ID, licencia, fecha, URL).

## Subir las canciones nuevas (tú, en tu Terminal)

**Importante:** si ya subiste la versión anterior de `trineo_veloz`, `noche_de_nieve`, `villancico_suave` y `fiesta_de_duendes`,
esas claves ya tienen ID en `privado/assets-ids.json` y el script las **saltaría** (sonaría la música vieja). Por eso se usa
`--repetir`: sube de nuevo y guarda el ID nuevo (los viejos quedan en tu cuenta sin usarse). La carpeta `musica-ronda3/` tiene
solo los 6 archivos nuevos (`navidad_alegre` no cambia).

```bash
cd "$HOME/Roblox Juegos PetRush/Pet-Rush-clon/PetRush2"
python3 tools/subir_assets.py --musica "$HOME/Roblox Juegos PetRush/hito2-entrega/musica-ronda3" --usuario 954752113 \
   --salida "$HOME/Roblox Juegos PetRush/hito2-entrega/privado/assets-ids.json" --luau src/shared/AssetIds.luau --repetir
# El simulacro debe decir 6 archivos. Si dice 6, repite añadiendo  --si-subir 6
```

(Usa la clave de la variable de entorno `ROBLOX_API_KEY`; nunca la escribas en un archivo.) Las canciones no suenan hasta que
Roblox las apruebe y `AssetIds.luau` tenga sus IDs. Puedes regenerar los .ogg con `python3 tools/generar_musica.py --salida <carpeta>`.

## Canciones extra: Creator Store (huecos TODO)

**No puedo buscar ni verificar IDs por ti** (no tengo acceso a la Creator Store desde aquí, y no invento IDs).
Pasos (elige el estilo: Animada, Jazz, Relajada o Épica, y pon esa `Category` en el hueco):

1. Creator Store (create.roblox.com/store) → pestaña **Audio**, o Studio → *Toolbox → Audio*.
2. Busca, p. ej.: `christmas instrumental`, `winter calm`, `music box`, `sleigh bells`, `holiday jazz piano`.
   Filtra por **duración larga (2–3 min o más)**, **sin letra** y preferentemente de **creadores verificados u oficiales de Roblox**.
3. Comprueba en la ficha del audio que se puede usar en cualquier experiencia (audio público/gratuito) y guarda
   nombre, creador y URL. Descarta todo lo que suene a canción comercial conocida (aunque esté subida: puede tener copyright).
4. El ID es el número al final de la URL.
5. Verifica con `PetRush2/tools/verify_audio_ids.lua` (Barra de comandos de Studio): cada línea debe decir
   `audio=SI (AssetTypeId=3)`.
6. En Play, el audio debe sonar. Si no suena, ese ID no sirve en tu experiencia (salta `warn` en Output).

Música propia: la subes tú con `subir_assets.py` (pasa moderación de Roblox, normalmente minutos) o desde Creator Hub → Assets.

**No se implementa Spotify, Apple Music ni ninguna música con licencia comercial.**

## Efectos de sonido

`Config.Sounds` está vacío a propósito: se rellena igual con IDs verificados. Hasta entonces el juego da
feedback con partículas y números flotantes, sin sonido.

## Pruebas en Studio (Test → Play)

- [ ] Suena una canción a los pocos segundos; el menú "Música" muestra su nombre.
- [ ] Siguiente / Anterior / elegir una canción de la lista funcionan.
- [ ] Silenciar y volver a activar; volumen + y −.
- [ ] Deja jugando 10 minutos: la música no se detiene sola (y pasa a otra canción).
- [ ] Sal y entra de nuevo: se conserva silencio, volumen y última canción (solo con DataStore activo).
- [ ] Output sin errores rojos de `[PetRush] Música`.
