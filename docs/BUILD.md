# Compilar y probar (comandos relativos al repo)

```bash
# 1. Herramientas (una vez): Rust desde https://rustup.rs
cargo install rojo stylua --features luau

# 2. Desde la raíz del repo
stylua --check --syntax Luau PetRush2/src PetRush2/tests           # sintaxis (avisos de formato = normales)
rojo build PetRush2/default.project.json -o build/PetRush-Navidad-2.0.0-h3-contenido.rbxl

# 3. Pruebas fuera de Roblox (compila un intérprete Luau la primera vez)
cd PetRush2/tests/harness
cargo run --release -- ../../src ../logic_test.luau    # esperado: 83 comprobaciones correctas, 0 fallos
cargo run --release -- ../../src ../content_test.luau  # esperado: 97 comprobaciones correctas, 0 fallos
cargo run --release -- ../../src ../map_test.luau      # esperado: 23 comprobaciones correctas, 0 fallos
```

Abre el `.rbxl` en Roblox Studio y pulsa **Play** (F5). Checklist del mapa en `docs/MAPA.md`.
Los builds nuevos llevan nombre distinto; no se sobrescriben.
