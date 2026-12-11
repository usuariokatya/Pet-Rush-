# Subir modelos y música a Roblox (Open Cloud)

Un solo comando (`PetRush2/tools/subir_assets.py`) sube las FBX de las mascotas (como Model) y la música
(como Audio), guarda los IDs en un JSON local y los escribe en `PetRush2/src/shared/AssetIds.luau`, que es
lo que lee el juego (`PetModels` para las mascotas y `Music` para la música).

- La clave de API **no** se guarda en ningún archivo: solo en la variable de entorno `ROBLOX_API_KEY`.
- `assets-ids.json`, `.env` y `*.env` están en el `.gitignore`.
- Sin IDs el juego sigue funcionando: mascotas como bola de color y sin música.
- La música original se genera con `PetRush2/tools/generar_musica.py` (numpy, sin copyright).

Pasos:
1. `python3 PetRush2/tools/generar_musica.py --salida RUTA/musica`
2. `export ROBLOX_API_KEY="..."` y el comando de `subir_assets.py` (primero en simulacro, luego con `--si-subir N`).
3. Hacer commit de `AssetIds.luau` (solo contiene IDs de assets) y regenerar el `.rbxl` con Rojo.
4. Comprobar en Studio (Test > Play) que las mascotas se ven en 3D y que suena la música.

Moderación: los assets pueden tardar o ser rechazados; `--consultar` relee el estado. Un audio rechazado o
pendiente no suena en el juego.
