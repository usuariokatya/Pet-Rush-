# Pet Rush! (Roblox) — Prototipo

Prototipo jugable en desarrollo para Roblox (Luau). Tema actual: **Navidad** (conmutable a Halloween por código).

## Estado (honesto)

- **Código presente:** sí (`PetRush/prototype/ServerScript.server.luau`, `Theme.luau`, `HUDController.client.luau`).
- **Build generado:** sí (`PetRush/prototype/PetRush-Navidad-v5.rbxlx`, también v3/v4).
- **Probado en Play (evidencia MCP):** solo se verificó una sesión Play sobre la place vieja abierta en Studio (no v4/v5). v4/v5 **no han sido validados en Play** todavía.
- **Assets 3D (FBX):** generados localmente en `PetRush/assets/blender/exports/` (incluye Reno, Muñeco de Nieve, Gato Elfo, Bola de Navidad, bastón, caja de regalo). **No importados a Roblox / AssetIds sin rellenar** (se usan partes provisionales con nombre/color).

## Qué incluye el prototipo

- Mapa base + spawn.
- Monedas y caramelos coleccionables (servidor) con respawn.
- HUD: monedas, caramelos, nivel/XP, mascota equipada, botones de tienda/huevos y 3 habilidades con cooldown.
- Mascotas: nombres por rareza y tema navideño (Reno, Muñeco de Nieve, Gato Elfo, Bola de Navidad), límite de slots, multiplicador.
- Huevos/cajas de regalo (Common/Rare/Epic) con rarezas.
- Tienda: 2 mejoras (multiplicador / velocidad) + slot extra.
- Tema conmutable: `PetRush/prototype/Theme.luau` (`Theme.ACTIVE = "Christmas"` o `"Halloween"`).
- Decoración navideña en código: árbol, luces, valla, nieve (`ParticleEmitter`), bastones y cajas de regalo.
- Persistencia: DataStore con `pcall` (guardado seguro en cierre/intervalo).

## Abrir / probar

1. Abrir en Roblox Studio: `PetRush/prototype/PetRush-Navidad-v5.rbxlx` (o regenerar con Rojo).
2. Pulsar Play en Studio.
3. Verificar Output, HUD y objetos del mapa (árbol/regalos/bastones/nieve/sonidos).

## Regenerar build (Rojo)

```bash
/Users/katya/.cargo/bin/rojo build PetRush/prototype/prototype.project.json -o "PetRush/prototype/PetRush-Navidad-v5.rbxlx"
```

## Modelos 3D (Blender)

Script: `PetRush/assets/blender/build_models.py`  
Genera FBX en `PetRush/assets/blender/exports/` (Blender CLI).

## Notas / pendientes

- Importar FBX a Roblox Studio y rellenar `AssetIds` reales en `ServerScript.server.luau`.
- Validar en Play con evidencia (Output + captura HUD/mapa) sobre la build v4/v5 abierta.
- El audio `183152967` fue descartado (no es audio público); se usa `1839945406` (Jingle Bells, APM Music, verificado como audio público) documentado en `PetRush/prototype/Assets_LICENSES.md`.
