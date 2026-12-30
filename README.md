# 🎄 Pet Rush! (Navidad)

> **Juego de prueba, nunca publicado.** Pet Rush! fue un proyecto experimental para aprender a hacer juegos en Roblox.
> No se llegó a publicar y ya no se va a publicar. El repositorio se conserva como archivo y aprendizaje.

Juego de Roblox navideño de coleccionar y mascotas (estilo pet simulator).

> Esta rama se quedó en el hito 1. La versión más avanzada está en la rama `mejoras-graficos`.

## Estado (honesto)

| Qué | Estado |
|---|---|
| Archivo del trabajo anterior | **Hecho.** Etiqueta `archivo-halloween-v5` y copia en `archivo/` |
| Código nuevo en `PetRush2/` | **Escrito.** Base reutilizada de hoy, aún sin tema navideño |
| Build con Rojo | **Generado** en el entorno de desarrollo (`build/`, no se sube a git) |
| Pruebas de lógica fuera de Roblox | **71/71 correctas** |
| Probado en Play (Studio) | **No.** Nada de `PetRush2/` se ha probado todavía en Roblox Studio |
| Música, modelos 3D, habilidades, tema navideño | **Pendiente** |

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
docs/           Guías (PUBLICAR.md al final)
build/          Salida de Rojo (ignorada por git)
```

## Generar el build

```bash
rojo build PetRush2/default.project.json -o build/PetRush-Navidad-2.0.0-h1.rbxl
```

Después, en Roblox Studio: **File → Open from File…** y elige ese `.rbxl`. Cada versión nueva lleva un nombre distinto.

## Recuperar el trabajo anterior

```bash
git checkout archivo-halloween-v5
```
