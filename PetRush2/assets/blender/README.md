# Modelos de Blender de Pet Rush!

Todo lo que sale de Blender vive aqui. El juego NO lee estas carpetas: los modelos se suben a Roblox y el codigo
usa sus ids (`src/shared/AssetIds.luau`). Licencias: `ASSETS_LICENSES.md` (mascotas) y `docs/LICENCIAS_MODELOS.md`
(modelos nuevos).

```
assets/blender/
  mascotas/   pets_navidad.py, pets_dulces.py   scripts que generan las mascotas
              fbx/        los 29 FBX (16 mascotas del juego + 13 extras sin uso)
              previews/   29 PNG + hoja-mascotas-navidad-v2.png
  props/      props_pino.py, pino_nevado.fbx, pino_decorado.fbx, previews/   (todavia sin usar en el juego)
  paletas/    pino_paleta.png   (128 x 128, colores de Theme.Colors; tambien va dentro de los FBX del pino)
  fuentes/    Mascotas.blend, pinos.blend   (archivos de Blender, sin rutas personales)
```

## Regenerar y exportar

Blender 5.x sin interfaz. Las rutas de `--out` y `--preview` de los scripts de mascotas son relativas a la carpeta
del script. Ajusta la ruta de Blender a la de tu ordenador.

**Mascotas** (desde `PetRush2/assets/blender/mascotas/`):

```bash
blender -b --python pets_navidad.py -- --out fbx --preview previews
blender -b --python pets_dulces.py -- --out fbx --preview previews
```

Opciones: `--only reno:comun,regalo`, `--fbx-scale 0.01`, `--samples 24`. Detalles en `docs/BLENDER_MASCOTAS.md`.

**Pinos** (desde la raiz del repo):

```bash
blender -b --python PetRush2/assets/blender/props/props_pino.py -- --out PetRush2/assets/blender/props --paleta PetRush2/assets/blender/paletas
```

Genera `pino_nevado.fbx`, `pino_decorado.fbx`, la paleta y `pinos.blend` (muevelo a `fuentes/` si lo quieres
guardar). El script quita de los FBX las rutas de carpetas del ordenador.

## Ajustes de exportacion (los mismos para todo)

1 unidad de Blender = 1 stud; FBX con `-Z` adelante y `Y` arriba, escala 1, sombreado plano, pivote en la base.

## Reglas para los archivos de este directorio

- Antes de anadir un `.blend` a `fuentes/`: imagenes empaquetadas o con ruta relativa y ninguna ruta personal
  dentro del archivo. Si pesa mas de 20 MB, no va al repo (git LFS o fuera, documentado).
- Copias de seguridad, `.blend1`/`.blend2`, bundles y `.rbxl` no entran (estan en `.gitignore`).
- No se borran ni se renombran los FBX de mascotas: sus nombres son los que usan `PetModels.luau` y `AssetIds.luau`.
