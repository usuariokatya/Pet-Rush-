# Modelos nuevos (prueba en Studio, todavia NO usados por el juego)

Estos modelos conviven con los actuales: el codigo del juego no los usa hasta que se prueben en Studio y se
decida cambiarlos (ese cambio ira en un commit aparte). Licencias en `docs/LICENCIAS_MODELOS.md`.

## Pino (2 variantes)

| Archivo | Triangulos | Medidas (studs) | Notas |
|---|---|---|---|
| `pino_nevado.fbx` | 672 | 9,2 x 9,2 x 11,2 de alto | 3 pisos con mucha nieve, bola de nieve en la punta |
| `pino_decorado.fbx` | 972 | 9,2 x 9,2 x 12,1 de alto | verde, nieve arriba, 9 bolas y estrella |
| `pino_paleta.png` | - | 128 x 128 | 16 cuadros de color de `Theme.Colors` (va dentro de los FBX y aparte) |

- Escala: 1 unidad de Blender = 1 stud. Mismo radio de base (4,6) que el pino de piezas de `Props.Pine` con s = 1.
- Pivote en el centro de la base. Una sola malla por variante, piezas cerradas, sin n-gons, normales hacia fuera
  (comprobado en Blender: 0 aristas abiertas, 0 caras hacia dentro).
- Exportados con los mismos ajustes que las mascotas (`-Z` adelante, `Y` arriba, escala 1, sombreado plano).
- El script quita de los FBX las rutas de carpetas del ordenador (las cambia por rutas relativas del mismo largo);
  comprobado reimportando en Blender: misma malla, 128 x 128 de textura incrustada.
- Vista previa: `previews/pinos.png`. Fuente editable: `~/Roblox Juegos PetRush/hito3-graficos/pinos.blend` (fuera del repo).
- Regenerar: `Blender -b --python PetRush2/assets/blender/nuevos/props_pino.py -- --out CARPETA`.

## Como probarlo en Studio (sin tocar el juego)

1. Abre un lugar de pruebas (o tu `.rbxl`, sin guardar encima) y usa **Importar 3D** con `pino_nevado.fbx`.
2. En el importador, comprueba que la textura aparece (la paleta va dentro del FBX). Si el pino sale gris:
   sube `pino_paleta.png` como imagen y ponla en `TextureID` de la MeshPart.
3. Comprueba el tamano junto a un avatar (unos 11 studs, mas o menos el doble de alto que el avatar). Si sale 100
   veces mas grande o mas pequeno, dimelo y lo exporto con otra escala.
4. Repite con `pino_decorado.fbx`. Anclalos (`Anchored`) y mira que los colores coincidan con la Plaza.
