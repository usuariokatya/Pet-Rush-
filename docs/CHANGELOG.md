# Changelog

## [Unreleased] - rama `diseno-navidad` (2026-12-10)

### Cambiado (solo diseño/escenario)
- `PetRush2/src/server/MapBuilder.luau`: rediseño visual navideño del mapa, construido por código con primitivas de Roblox (sin tocar lógica de juego).
  - Plaza central con árbol de Navidad grande, estrella neón, luces/guirnalda y regalos.
  - Caminos de piedra con farolas tipo bastón de caramelo y guirnaldas con bombillas/luz cálida.
  - Casitas con nieve y tejado a dos aguas (función común `makeGableHouse`) + taller de Santa con cartel y regalos.
  - Pinos, muñecos de nieve, regalos decorativos y bancos alrededor de la plaza.
  - Lago helado decorativo (hielo + borde de nieve + detalles sutiles).
  - Nieve con `ParticleEmitter` (1 emisor sobre la zona jugable) y ambiente invernal: atardecer (`ClockTime` 17.8), niebla suave, `Atmosphere`, `Bloom`, `ColorCorrection`.
  - Paleta rojo/verde/dorado/blanco.
- Rendimiento/seguridad de escena: piezas `Anchored`, sin scripts por decoración, `CanCollide` solo donde hace falta (suelo/spawn/base de elementos puntuales); luces `PointLight` en subconjunto de bombillas/faroles/ventanas para limitar coste.

### Añadido
- `ASSETS_LICENSES.md`: registro de assets usados (sin música añadida; textura de nieve por ID de Roblox anotada como pendiente de verificación externa).

### No cambiado (confirmado)
- Sin cambios en lógica de monedas, mascotas, cajas/huevos, tienda, guardado, zonas/coleccionables: no se modificaron `Config`, `Economy`, `PlayerData`, `Pets`, `Shop`, `Collectibles`, `Zones`, etc.

### Verificación
- Build Rojo: **generado** `build/PetRush-Navidad-2.0.0-h2.rbxl` (nombre nuevo, no pisa h1).
- Pruebas de lógica existentes (`PetRush2/tests/logic_test.luau` vía harness Rust): **71/71 correctas, 0 fallos**.
- `stylua`: **no instalado** en este Mac (no se pudo ejecutar `stylua --check`).
- Prueba en Play (Roblox Studio/MCP): **NO ejecutada** en esta sesión (MCP de Studio no usado aquí). Falta validación visual/manual en Studio.

### Pendiente
- Probar en Roblox Studio (Play) y confirmar: mapa carga, nieve visible, árbol/farolas/casas/luces presentes, sin errores en Output, y que recolección/tienda/mascotas siguen funcionando igual.
- Revisar rendimiento visual en Play (cantidad de luces/partículas) y ajustar si hace falta.
- Decidir si se añade música: solo con ID verificado y anotado en `ASSETS_LICENSES.md`.
- Merge a `main` solo cuando el usuario confirme que el diseño le gusta.
