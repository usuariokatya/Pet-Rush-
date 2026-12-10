# 🎄 Pet Rush! (Navidad)

Juego de Roblox navideño de coleccionar y mascotas (estilo pet simulator). Objetivo: publicarlo antes del 31 de diciembre de 2026.

> README actualizado durante la iteración de diseño (rama `diseno-navidad`, 2026-12-10). No se ha probado en Play en esta sesión.

## Estado (honesto)

| Qué | Estado |
|---|---|
| Archivo del trabajo anterior | **Hecho.** Etiqueta `archivo-halloween-v5` y copia en `archivo/` |
| Hito 1 (código base PetRush2) | **Hecho / en git.** Commit `465e37a` en `main` y subido a `origin/main` |
| Diseño navideño del escenario (mapa) | **Código escrito** en `PetRush2/src/server/MapBuilder.luau` (rama `diseno-navidad`). **No probado en Play.** |
| Lógica de juego (monedas, mascotas, cajas, tienda, guardado) | **Sin cambios** en esta iteración de diseño |
| Build con Rojo (h2) | **Generado** localmente: `build/PetRush-Navidad-2.0.0-h2.rbxl` (no se sube a git). h1 no se pisa |
| Modelos 3D (FBX/preview, rama `modelos-musica`) | **Generados (código/assets locales).** 10 FBX + 10 PNG preview desde KayKit Holiday Bits (CC0). **No importados en Roblox Studio** (falta Bulk Import y IDs). |
| Música | **Código listo, sin IDs.** `Music.luau` + botón silencio + script de verificación. No se han añadido IDs (pendiente elegir/verificar). |
| Build con Rojo (h3) | **Generado** localmente: `build/PetRush-Navidad-2.0.0-h3.rbxl` (no se sube a git). h1/h2 no se pisan |
| Pruebas de lógica fuera de Roblox | **Pasadas.** 71/71 correctas, 0 fallos (`PetRush2/tests/logic_test.luau`) |
| `stylua --check` | **No ejecutado** (stylua no está instalado en este Mac) |
| Probado en Play (Studio) | **No.** Falta abrir el `.rbxl` h3 en Roblox Studio y validar visualmente + Output |

## Estructura

```
archivo/        Trabajo anterior (prototipos Halloween/Navidad v3-v5). No se borra.
PetRush2/       Juego nuevo
  default.project.json
  src/shared    Config, datos de mascotas, remotes
  src/server    Lógica autoritativa (el cliente nunca decide monedas ni recompensas)
  src/client    Interfaz y efectos
  tests/        Pruebas de lógica
  assets/       Scripts de Blender
docs/           Notas/cambios (CHANGELOG.md)
build/          Salida de Rojo (ignorada por git)
```

## Modelos 3D y música (rama `modelos-musica`, no probado en Play)

- FBX/preview generados (CC0, KayKit Holiday Bits): `PetRush2/assets/blender/exports/` y `PetRush2/assets/blender/exports/previews/`.
- Script Blender: `PetRush2/assets/blender/process_holiday_assets.py`.
- Script de verificación de audio (Studio Command Bar): `PetRush2/tools/verify_audio_ids.lua`.
- Módulo de música: `PetRush2/src/client/Music.luau` (volumen 0.25 por defecto, aleatorio, botón silencio en HUD). **Sin IDs configurados**.
- Pendiente: que Katya importe FBX en Studio y pase IDs; que Katya elija IDs de música y se verifiquen antes de usarlos.

## Diseño navideño (rama `diseno-navidad`, no probado en Play)

Implementado en `PetRush2/src/server/MapBuilder.luau` (solo visual, sin tocar lógica):
- Plaza central con árbol de Navidad grande, estrella, luces/guirnalda y regalos.
- Caminos con farolas tipo bastón de caramelo y guirnaldas con luz cálida.
- Casitas con nieve y tejado a dos aguas (función común de casa) + taller de Santa con regalos.
- Pinos, muñecos de nieve, regalos, bancos y lago helado.
- Nieve (`ParticleEmitter`), niebla suave, atardecer invernal, paleta rojo/verde/dorado/blanco.
- Rendimiento: pocas piezas, `Anchored`, `CanCollide` solo donde hace falta, sin scripts por decoración.

## Generar el build

```bash
cd "/Users/katya/Roblox Juegos PetRush/PetRush-hito1-extracted/Pet-Rush-"
rojo build PetRush2/default.project.json -o build/PetRush-Navidad-2.0.0-h3.rbxl
```

Después, en Roblox Studio: **File → Open from File…** y elige ese `.rbxl`. Cada versión nueva lleva un nombre distinto.

## Pruebas de lógica (fuera de Roblox)

```bash
cd PetRush2/tests/harness
cargo run --release -- ../../src ../logic_test.luau
```

Resultado en esta sesión: **71 comprobaciones correctas, 0 fallos**.

## Recuperar el trabajo anterior

```bash
git checkout archivo-halloween-v5
```

## Créditos

- Juego creado por **Katya**.
- Con asistencia de herramientas de IA (**OpenCode** y **Claude**) para apoyo en código y modelos.
