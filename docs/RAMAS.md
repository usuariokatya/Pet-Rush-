# Estado de las ramas y cómo actualizarlas (revisión 11-12-2026)

Regla: **solo avance rápido (fast-forward), sin `--force`, sin borrar ramas ni etiquetas, sin tocar `main` directamente.**
Si un comando no es un avance rápido, Git lo rechaza: entonces **para** y no insistas.

## Ramas que existen en GitHub (según tu Mac) y qué les falta respecto a `mascotas-3d`

| Rama (remota) | Commit | Le faltan de `mascotas-3d` | Tiene commits propios que `mascotas-3d` no tenga |
|---|---|---|---|
| `origin/main` | `465e37a` | todo lo posterior (56) | no |
| `origin/modelos-musica` | `cc27097` | 52 | no |
| `origin/hito2-mapa-v2` | `6be21a8` | 39 | no |
| `origin/hito3-contenido` | `7c0c6ae` | 17 | no |
| `mascotas-3d` | (no está en GitHub) | no existe en el remoto | |

Las cuatro son **antepasadas** de `mascotas-3d`, así que se pueden actualizar con avance rápido sin conflictos.
(Los números son de cuando se escribió esto; tras importar los commits nuevos serán algo mayores.)

## Ramas locales de mi copia de trabajo que NO están en tu Mac ni en GitHub

| Rama | Estado | Recomendación |
|---|---|---|
| `h2-mac` (`6be21a8`) | es lo mismo que `origin/hito2-mapa-v2` | ignorar |
| `hito2-mapa-v2` (`4eb4666`) | antepasada de `mascotas-3d` | ignorar |
| `hito2-mapa` | 2 commits propios (uno ya está dentro en otra forma; el otro es un "WIP, no subir"). Fusionar daría **conflictos** en `MapBuilder/*` y `logic_test.luau` | **no fusionar**; déjala como archivo |
| `respaldo-reconstruccion` | 1 commit propio de una reconstrucción anterior; fusionar da conflictos de renombrado/borrado | **no fusionar**; déjala como archivo |

Tu Mac tiene además la rama local `ronda-final` (apunta a un commit antiguo de `mascotas-3d`) y la etiqueta `archivo-halloween-v5` (no se toca).

## Comandos (en tu Terminal, rama por rama)

Todos desde la carpeta del repositorio. No necesitas claves en ningún comando: Git usa tu inicio de sesión de GitHub.

```bash
cd "$HOME/Roblox Juegos PetRush/Pet-Rush-clon"

# 0) Comprobaciones previas
git status -sb                      # debes estar en mascotas-3d. Puede salir " M PetRush2/src/shared/AssetIds.luau": es normal, NO lo subas
git log --oneline -5                # el primero debe ser "Docs: ramas, ..." o el último commit de esta ronda
git ls-files | grep -E 'privado/|assets-ids|\.env|\.key' || echo "OK: nada privado en git"
git fetch origin                    # solo descarga; no cambia tus archivos
```

### Rama 1: `mascotas-3d` (nueva en GitHub)
```bash
git push origin mascotas-3d
```

### Rama 2: `hito3-contenido` (local y remota)
```bash
git merge-base --is-ancestor origin/hito3-contenido mascotas-3d && echo "OK: es avance rapido" || echo "STOP"
git fetch . mascotas-3d:hito3-contenido      # mueve tu rama local hito3-contenido (rechaza si no es avance rapido)
git push origin hito3-contenido
```

### Rama 3: `hito2-mapa-v2` (solo remota)
```bash
git merge-base --is-ancestor origin/hito2-mapa-v2 mascotas-3d && echo "OK: es avance rapido" || echo "STOP"
git push origin mascotas-3d:hito2-mapa-v2    # GitHub rechaza si no es avance rapido
```

### Rama 4: `modelos-musica` (solo remota)
```bash
git merge-base --is-ancestor origin/modelos-musica mascotas-3d && echo "OK: es avance rapido" || echo "STOP"
git push origin mascotas-3d:modelos-musica
```

### Rama local `ronda-final` (opcional)
```bash
git fetch . mascotas-3d:ronda-final
```

### `main`: no se toca con comandos
`main` solo se actualiza por **Pull Request** en GitHub (base `main`, comparar `mascotas-3d`), cuando tú decidas que la versión es la buena.
Antes de aceptarlo revisa en GitHub la pestaña *Files changed* (que no haya `privado/`, claves ni `assets-ids.json`).
No hagas `git push origin main` ni `--force`.

## Notas
- Estos comandos no usan `git add`, no hacen commits y no modifican tu `AssetIds.luau` local (los IDs que subiste).
- Las ramas antiguas quedarán idénticas a `mascotas-3d`. Si prefieres conservarlas como estaban (historial de hitos), **salta** los pasos 3 y 4 y solo sube `mascotas-3d`.
- Los 45 commits antiguos de `main` tienen un correo personal de Gmail como autor (historia ya publicada). Los commits nuevos usan el correo `noreply` de GitHub. Reescribir la historia para cambiarlo exigiría `--force` y **no se hace**.
- Si `git push` pide usuario/contraseña: usa `gh auth login` o un token personal **en tu Terminal**, nunca en un archivo del repositorio.
