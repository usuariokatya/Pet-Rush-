# Pruebas de lógica

`logic_test.luau` ejecuta la lógica del servidor (economía, niveles, guardado, datos corruptos, DataStore caído, tienda, mascotas y probabilidades de huevos) **fuera de Roblox**, con stubs mínimos de la API. Son 120 comprobaciones. `map_test` (156) también comprueba el despejado de carteles y la isla de la Torre. `fun_test.luau` (282) y `fun_server_test.luau` (68) cubren los 13 interactivos. `isla_test.luau` (156) cubre la decoracion de la isla. `content_test.luau` (231) cubre probabilidades, compras, misiones, logros, ruleta y evento; `map_test.luau` (35) construye el mapa entero contra una API de Roblox simulada; `features_test.luau` (127) las funciones del mapa; `train_test` (66) y `train_server_test` (21) el tren; `tower_test` (214) y `tower_server_test` (47) la Torre (reglas puras y servidor con API simulada); `hud_test` (127) el menú escondible; `modelos_server_test` (14) la carga de modelos 3D de las mascotas (avisos de diagnóstico) (lista de piezas, grupos, saneado de `Ui`).

No sustituye la prueba en Studio (interfaz, mapa, mascotas siguiéndote): para eso usa la lista de [`docs/PUBLICAR.md`](../../docs/PUBLICAR.md).

## Ejecutar

Hace falta [Rust](https://rustup.rs) (compila un intérprete de Luau embebido, la primera vez tarda unos minutos):

```bash
cd PetRush2/tests/harness
cargo run --release -- ../../src ../logic_test.luau
```

Debe terminar con `104 comprobaciones correctas, 0 fallos` (el resto de archivos con los números de arriba).

## Comprobación de sintaxis y compilación

```bash
cargo install rojo stylua --features luau   # una sola vez
stylua --check --syntax Luau PetRush2/src             # sintaxis y formato
rojo build PetRush2/default.project.json -o build/PetRush-Navidad.rbxl
```
