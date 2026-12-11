# Mejorar las mascotas 3D (especificación y procedimiento)

Estado (11-12-2026): **no he rehecho los 29 modelos en esta ronda.** No puedo ver cómo se ven dentro de Studio Play, y
rehacerlos a ciegas arriesga empeorarlos. Lo que sí está hecho: el juego ya carga los modelos subidos (ModelLoader),
los agranda, los anima y les pone brillo según la rareza (ver `docs/ASSETS_ROBLOX.md`). Aquí queda la especificación
para mejorarlos **después de que veas cómo salen en Play**, y el procedimiento exacto para volver a subirlos.

> Nota: `docs/MODELOS_MASCOTAS.md` describe el sistema antiguo (MeshId). El vigente es AssetId + ModelLoader.

## Qué mejorar (decide tras mirar Play)

| Aspecto | Ahora | Meta |
|---|---|---|
| Detalle | < 1000 caras, un solo color por pieza (las FBX no llevan textura; el color sale de `PetData.Color`) | ojos, nariz, bufanda y accesorios en **colores propios** (colores por vértice/material en la FBX, no solo tinte) |
| Proporciones | cuerpo redondo pequeño | cabeza grande (~55 % del alto), cuerpo corto, ojos grandes separados, patas cortas: estilo "chibi" que se lee a distancia |
| Acabados | plástico mate | mate + un detalle brillante (ojos, lazo) |
| Rareza | los 4 niveles de una especie casi iguales | cada nivel añade algo visible: **Común** limpio · **Rara** + accesorio (bufanda, gorro) · **Épica** + alas/cola/adorno grande · **Legendaria** + corona/aura de color y detalles dorados |
| Silueta | todas redondas | siluetas distintas (orejas, cuernos, alas, cola) |

## Reglas que no hay que romper

- Cada FBX < 1000 caras, un solo objeto, escala en metros, origen en la base, mirando a +Z.
- Sin textos, logotipos ni personajes con derechos de autor. Diseños originales.
- Nombres de archivo en minúsculas sin espacios (`reno_rara.fbx`): el nombre es la clave en `AssetIds.ByFbx`.
- Sin rutas del ordenador dentro del FBX (`grep -c "/Users/" archivo.fbx` debe dar 0).

## Prompt-guía por especie (para tu herramienta de modelado o para Blender)

Plantilla: *"low-poly cartoon {ESPECIE}, chibi proportions (head 55% of height), big glossy eyes, short legs, {ACCESORIO_RAREZA}, flat vivid colors, Christmas theme, original design, under 1000 triangles, facing +Z, origin at the feet"*.

| Especie | Común | Rara | Épica | Legendaria |
|---|---|---|---|---|
| Muñeco de nieve | tres bolas, nariz zanahoria | + bufanda roja | + sombrero y bastón | + corona dorada y aura de copos |
| Reno | cuernos cortos | + nariz roja brillante | + arnés de cascabeles | + cuernos dorados |
| Gato elfo | orejas de elfo | + gorro verde | + capa y botas | + gorro dorado con estrella |
| Bola de Navidad | bola lisa | + franja de color | + purpurina y lazo | + estrella dorada encima |

Los archivos ya existen para las 4 rarezas (`*_comun`, `*_rara`, `*_epica`, `*_legendaria`) pero hoy el juego solo usa
una por especie (ver `PetModels.Extras`). Mejorar cada una y asignarlas por rareza a nuevas mascotas es la opción más
rentable.

## Cómo volver a subir un modelo mejorado

```bash
cd "$HOME/Roblox Juegos PetRush/Pet-Rush-clon/PetRush2"
export ROBLOX_API_KEY=...   # en tu Terminal, nunca en un archivo
# 1. Copia las FBX nuevas a la carpeta mascotas-fbx (mismo nombre = reemplaza al viejo modelo)
# 2. Simulacro (no sube nada; dice cuántos archivos subiría):
python3 tools/subir_assets.py --carpeta "$HOME/Roblox Juegos PetRush/hito2-entrega/mascotas-fbx" --usuario 954752113 \
  --salida "$HOME/Roblox Juegos PetRush/hito2-entrega/privado/assets-ids.json" --luau src/shared/AssetIds.luau \
  --solo reno_rara,gato_elfo_epica --repetir
# 3. Si el número es el esperado, repite añadiendo  --si-subir N  (N = ese número)
# 4. Cuando Roblox los apruebe, el script reescribe AssetIds.luau; reconstruye con Rojo y prueba en Play.
```

`--repetir` sube de nuevo aunque ya tenga ID; cada subida crea un asset **nuevo con ID nuevo** (los viejos quedan en tu cuenta).


## Lo que ya se mejora desde código (sin rehacer modelos)

`src/shared/PetStyle.luau` define el aspecto por rareza y `src/client/PetAccessories.luau` lo aplica a cada mascota
(tanto en el mundo como en el visor de los menús):

| Rareza | Acabado | Adornos | Luz y chispas |
|---|---|---|---|
| Común | tal cual | ninguno | luz suave |
| Rara | brillo leve (Reflectance 0,08) | gema neón sobre la cabeza | chispas lentas |
| Épica | brillo 0,16 | gema + cinturón neón | más luz, chispas medias |
| Legendaria | brillo 0,26 y toque dorado | gema + cinturón + aureola | luz fuerte, más chispas |

Los adornos son `Part` neón pequeñas con `pcall` y `warn()` si algo falla; si el modelo no carga, la bola de reserva también recibe el acabado.
**Qué NO se puede arreglar desde código:** la forma, las proporciones y el detalle de la malla. Eso requiere rehacer las FBX (sección anterior)
y volver a subirlas con `tools/subir_assets.py`. Nada de esto se ha visto en Play: es la primera cosa que debes mirar.
