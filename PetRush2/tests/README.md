# Pruebas de lógica

`logic_test.luau` ejecuta la lógica del servidor (economía, niveles, guardado, datos corruptos, DataStore caído, tienda, mascotas y probabilidades de huevos) **fuera de Roblox**, con stubs mínimos de la API. Son 83 comprobaciones. `content_test.luau` (97) cubre probabilidades, compras, misiones, logros, ruleta y evento; `map_test.luau` (23) construye el mapa entero contra una API de Roblox simulada.

No sustituye la prueba en Studio (interfaz, mapa, mascotas siguiéndote): para eso usa la lista de [`docs/PUBLICAR.md`](../../docs/PUBLICAR.md).

## Ejecutar

Hace falta [Rust](https://rustup.rs) (compila un intérprete de Luau embebido, la primera vez tarda unos minutos):

```bash
cd PetRush2/tests/harness
cargo run --release -- ../../src ../logic_test.luau
```

Debe terminar con `83 comprobaciones correctas, 0 fallos` (y 97 y 23 en las otras dos).

## Comprobación de sintaxis y compilación

```bash
cargo install rojo stylua --features luau   # una sola vez
stylua --check --syntax Luau PetRush2/src             # sintaxis y formato
rojo build PetRush2/default.project.json -o build/PetRush-Navidad.rbxl
```
