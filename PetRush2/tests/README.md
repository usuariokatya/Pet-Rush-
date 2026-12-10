# Pruebas de lógica

`logic_test.luau` ejecuta la lógica del servidor (economía, niveles, guardado, datos corruptos, DataStore caído, tienda, mascotas y probabilidades de huevos) **fuera de Roblox**, con stubs mínimos de la API. Son 71 comprobaciones.

No sustituye la prueba en Studio (interfaz, mapa, mascotas siguiéndote): para eso usa [`docs/TESTING.md`](../docs/TESTING.md).

## Ejecutar

Hace falta [Rust](https://rustup.rs) (compila un intérprete de Luau embebido, la primera vez tarda unos minutos):

```bash
cd PetRush2/tests/harness
cargo run --release -- ../src ../logic_test.luau
```

Debe terminar con `71 comprobaciones correctas, 0 fallos`.

## Comprobación de sintaxis y compilación

```bash
cargo install rojo stylua --features luau   # una sola vez
stylua --check --syntax Luau PetRush2/src             # sintaxis y formato
rojo build PetRush2/default.project.json -o build/PetRush-Navidad.rbxl
```
