# Música de Pet Rush!

**Estado: pendiente.** El juego no incluye ninguna canción todavía. Nadie ha elegido ni verificado
IDs de audio, y no se inventan. El código ya está preparado (`PetRush2/src/client/Music.luau`):
cuando la lista `Music.Tracks` esté vacía no suena nada y los menús muestran
"Música: pendiente".

Qué ya funciona (escrito, probado solo con tests lógicos, **no** probado en Studio Play):
silenciar/activar, volumen, fundido de entrada y salida (1,5 s), orden aleatorio sin repetir la
misma pista seguida y volumen relativo por pista.

## Cómo elegir música (lo haces tú, Katya)

1. Abre la **Creator Store** (create.roblox.com/store → pestaña **Audio**) o la pestaña
   *Toolbox → Audio* dentro de Studio.
2. Busca música suave y navideña apta para niños: "Christmas", "jingle bells instrumental",
   "calm winter", "music box". Evita letras, palabras fuertes o ritmos muy intensos.
3. Escucha la pista entera. Descarta cualquier cosa que suene a canción comercial conocida
   (puede tener copyright aunque esté subida).
4. Prefiere audios de creadores oficiales de Roblox o con licencia clara. Anota el nombre del
   creador y la URL.
5. Copia el **ID numérico** (está al final de la URL del asset).

## Verificar los IDs

1. Abre Studio con el proyecto, pega `PetRush2/tools/verify_audio_ids.lua` en la **Barra de
   comandos**, rellena `AUDIO_IDS` y ejecútalo.
2. Cada línea debe decir `audio=SI (AssetTypeId=3)`. Si dice NO, descarta ese ID.
3. Recuerda: desde 2022 Roblox limita el uso de audios; los audios privados de otros creadores no
   suenan en tu experiencia. Si en Play no suena una pista, ese ID no sirve.

## Ponerlas en el juego

En `PetRush2/src/client/Music.luau`, rellena la lista (un ejemplo con ID falso, **no lo uses**):

```lua
Music.Tracks = {
	{ Name = "Nombre visible", Id = 123456789, Volume = 0.8 },
	{ Name = "Otra pista", Id = 987654321, Volume = 1 },
}
```

- `Volume` (0 a 1) iguala pistas que suenan más fuertes que otras.
- Pistas con `Id = 0` se ignoran.
- Registra cada pista en `ASSETS_LICENSES.md` con la plantilla que hay en la sección Audio
  (nombre, creador, ID, licencia, fecha de verificación).

## Efectos de sonido

`Config.Sounds` (en `PetRush2/src/shared/Config.luau`) también está vacío a propósito. Se rellena
igual, con IDs verificados. Hasta entonces el juego da feedback con partículas y números
flotantes, sin sonido.

## Comprobación final

- [ ] IDs verificados con el script (todos Audio).
- [ ] Anotados en `ASSETS_LICENSES.md`.
- [ ] Probado en Studio Play: suena, el botón de música silencia, el volumen cambia.
- [ ] Revisado que el contenido es apto para niños.
