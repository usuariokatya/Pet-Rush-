# Mascotas en Blender (bpy)

Script: `PetRush2/assets/blender/mascotas/pets_navidad.py`. Genera **4 especies × 4 rarezas + regalo + bastón = 18 modelos** low-poly. Probado con **bpy 5.2.5** (Blender 5.2) en modo sin interfaz.

| Especie | Geometría propia |
|---|---|
| Reno | cuadrúpedo alargado de cajas: cuello, cabeza con hocico y nariz roja, astas ramificadas, 4 patas con pezuñas, rabito |
| Muñeco de nieve | torre vertical de 3 esferas, sombrero de copa, bufanda, brazos de ramita |
| Gato Elfo | gato sentado: cabeza ancha, orejas largas de elfo, gorro con pompón, bigotes, cola larga en tramos |
| Bola de Navidad | esfera facetada con tapón y asa dorados, bandas; sin patas |

Rarezas: **Común** (color base) · **Rara** (lazo/bufanda verde) · **Épica** (estrellas doradas) · **Legendaria** (corona dorada con brillo). Hoja resumen: `PetRush2/assets/blender/mascotas/previews/hoja-mascotas-navidad-v2.png`.

## Ejecutar (Mac)
Sin rutas absolutas: todo es relativo a la carpeta del script.
```bash
# desde la raíz del repo; ajusta la ruta de Blender si es distinta
/Applications/Blender.app/Contents/MacOS/Blender -b --python PetRush2/assets/blender/mascotas/pets_navidad.py -- --out fbx --preview previews
```
Opciones: `--only reno:comun,regalo` · `--fbx-scale 0.01` · `--samples 24`. Los FBX salen en `PetRush2/assets/blender/mascotas/fbx/` (rutas relativas a la carpeta del script; estan en git). Estructura completa en `PetRush2/assets/blender/README.md`.

## Tamaño al importar en Studio
Los modelos miden ~4.5 unidades de alto (≈ 1 stud por unidad con `--fbx-scale 1`). Si en Studio salen gigantes o minúsculos, repite con `--fbx-scale 0.01` o `100`. Esto no está probado en Studio.

## Qué se ha comprobado
- ✅ El script se ejecuta con bpy 5.2.5, exporta 18 FBX y renderiza 18 previsualizaciones (Cycles CPU).
- ❌ No probado: importar los FBX en Studio, que los colores de material se conserven (Roblox a veces ignora materiales FBX: si salen grises, pinta con `Color` en las MeshPart), tamaño real, y rigging/animación (no hay).
- Limitaciones vistas en la previsualización: las estrellas de la rareza Épica flotan alrededor de la cabeza (es un halo, no están pegadas) y el lazo del reno es pequeño.
