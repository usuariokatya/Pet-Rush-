# Assets / Licencias (PetRush2)

## Audio
- **Música / SFX:** no se han añadido IDs de audio en esta iteración.
- `Config.Sounds` mantiene valores vacíos (`""`) a propósito para no usar IDs no verificados.
- Si se añade música en el futuro: usar solo IDs de audio propios o con licencia/verificación confirmada y anotar aquí el ID, origen, licencia y fecha de verificación.

## Texturas / assets de Roblox usados por ID
- `rbxassetid://8158344433` — textura usada en `ParticleEmitter` de nieve (`PetRush2/src/server/MapBuilder.luau`).
  - Origen: asset público de la plataforma Roblox (referenciado por ID).
  - Licencia/propiedad: sujeto a los términos de Roblox; **no verificado fuera de la plataforma** en esta sesión.
  - Uso: efecto visual de nieve (decorativo).
  - Nota: si se requiere trazabilidad estricta, sustituir por una textura propia o un asset con licencia confirmada.

## Modelos 3D
- No se importaron modelos externos (`.fbx`/`.glb`) en esta iteración.
- La decoración navideña del mapa se construye por código con primitivas de Roblox en `PetRush2/src/server/MapBuilder.luau`.
- Existe `PetRush2/assets/blender/build_models.py` en el repo (generación de modelos con Blender/bpy, origen propio del proyecto); no se usó para el mapa de esta iteración.

## Verificación
- Fecha de esta anotación: 2026-12-10.
- No se añadieron audios nuevos: no hay IDs de música que verificar.
