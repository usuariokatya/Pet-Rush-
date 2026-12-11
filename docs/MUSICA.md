# Música de Pet Rush!

Estado (11-12-2026): **código escrito y probado con tests lógicos; no probado todavía en Studio Play.**

## Qué hay

| Canción | Origen | Duración | Estado |
|---|---|---|---|
| Navidad alegre (`navidad_alegre`) | original del proyecto | 1:04 | **subida y aprobada** (ID en `AssetIds.luau`) |
| Noche de nieve (`noche_de_nieve`) | original del proyecto | 2:31 | generada, **pendiente de subir** |
| Trineo veloz (`trineo_veloz`) | original del proyecto | 2:10 | generada, **pendiente de subir** |
| Villancico suave (`villancico_suave`) | original del proyecto | 2:30 | generada, **pendiente de subir** |
| Fiesta de duendes (`fiesta_de_duendes`) | original del proyecto | 2:11 | generada, **pendiente de subir** |
| 5 huecos `extra_1` … `extra_5` | tuyos (Creator Store con licencia clara o propios) | – | **TODO**: vacíos (`Id = 0`) |

Las 5 canciones del proyecto las crea `PetRush2/tools/generar_musica.py` (síntesis con numpy; las melodías son
originales, no copian ningún villancico). **No las he podido escuchar**: comprobé solo que tienen volumen
parecido (media −17 a −20 dB), sin recortes y que acaban y empiezan sin corte. Escúchalas antes de publicar; si alguna no te
gusta, bórrala de `MusicTracks.luau` o cámbiala.

Una canción que aún no está subida simplemente se ignora (no hay errores): suena lo que esté disponible.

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

## Subir las 4 canciones nuevas (tú, en tu Terminal)

```bash
cd "$HOME/Roblox Juegos PetRush/Pet-Rush-clon/PetRush2"
python3 tools/generar_musica.py --salida "$HOME/Roblox Juegos PetRush/hito2-entrega/musica"
python3 tools/subir_assets.py --musica "$HOME/Roblox Juegos PetRush/hito2-entrega/musica" --usuario 954752113 \
   --salida "$HOME/Roblox Juegos PetRush/hito2-entrega/privado/assets-ids.json" --luau src/shared/AssetIds.luau
# El simulacro te dice cuántos archivos subirá; repite con --si-subir N (N = ese número) para subir de verdad.
```

(Usa la clave de la variable de entorno `ROBLOX_API_KEY`; nunca la escribas en un archivo.)
El script salta lo que ya tiene ID en `privado/assets-ids.json` (como `navidad_alegre`), así que el simulacro
debe decir **4 archivos**; solo entonces repite el comando con `--si-subir 4`. Las canciones nuevas no suenan
hasta que Roblox las apruebe y `AssetIds.luau` tenga sus IDs (el propio script lo escribe).

## Canciones extra: Creator Store (huecos TODO)

**No puedo buscar ni verificar IDs por ti** (no tengo acceso a la Creator Store desde aquí, y no invento IDs).
Pasos:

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
