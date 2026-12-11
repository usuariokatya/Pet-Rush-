# Prompts `/generate_mesh` para el Assistant de Studio

> No he podido probar esto (no tengo Studio). La sintaxis exacta de `/generate_mesh` y sus límites pueden cambiar: si no la reconoce, pega el texto sin la barra en el Assistant. Tras generar cada malla, ajusta `Size` a las medidas indicadas (1 stud ≈ 0.28 m; el avatar mide ~5 studs).
> Estilo común para todos: *low-poly, estilo cartoon, colores planos, sin texturas realistas, tema Navidad, base plana*.

| # | Objeto | Tamaño final (studs, X × Y × Z) | Prompt |
|---|---|---|---|
| 1 | Pino nevado pequeño | 9 × 12 × 9 | `/generate_mesh low-poly snowy pine tree, 3 stacked cone tiers with snow on each tier, brown trunk, cartoon style, flat colors, flat base` |
| 2 | Pino nevado grande | 16 × 26 × 16 | `/generate_mesh large low-poly snowy fir tree, 5 stacked tiers, thick snow caps, small red ornaments, cartoon style, flat colors` |
| 3 | Árbol de Navidad adornado | 14 × 22 × 14 | `/generate_mesh low-poly Christmas tree with golden star on top, colorful ball ornaments and string of lights, cartoon style, flat colors` |
| 4 | Casita nevada | 14 × 11 × 11 | `/generate_mesh cozy low-poly cottage with snow-covered gabled roof, red door with wreath, two glowing windows, brick chimney, cartoon style, flat colors` |
| 5 | Casa grande con porche | 20 × 14 × 16 | `/generate_mesh low-poly two-story winter house with snowy roof, wooden porch, string lights along the eaves, cartoon style, flat colors` |
| 6 | Taller de Santa | 34 × 17 × 22 | `/generate_mesh large low-poly Santa workshop, wooden planks walls, red snowy roof, double red door, glowing windows, tall chimney, cartoon style, flat colors` |
| 7 | Muñeco de nieve | 4 × 9 × 4 | `/generate_mesh low-poly snowman, three stacked spheres, black top hat, red scarf, carrot nose, stick arms, cartoon style, flat colors` |
| 8 | Muñeco de nieve pequeño | 2.5 × 5 × 2.5 | `/generate_mesh small cute low-poly snowman with green scarf and coal eyes, cartoon style, flat colors, chibi proportions` |
| 9 | Regalo | 3 × 3 × 3 | `/generate_mesh low-poly gift box, red wrapping, golden ribbon and bow on top, cartoon style, flat colors` |
| 10 | Montón de regalos | 10 × 8 × 8 | `/generate_mesh pile of low-poly gift boxes of different sizes and colors, ribbons and bows, cartoon style, flat colors` |
| 11 | Farola navideña | 2 × 12 × 2 | `/generate_mesh low-poly street lamp shaped like a candy cane with red and white stripes, warm glowing lantern on top with snow cap, cartoon style` |
| 12 | Bastón de caramelo | 2 × 6 × 1 | `/generate_mesh giant low-poly candy cane, red and white spiral stripes, cartoon style, flat colors` |
| 13 | Trineo | 11 × 6 × 5 | `/generate_mesh low-poly Santa sleigh, red body, golden runners curling at the front, sack of gifts, cartoon style, flat colors` |
| 14 | Banco nevado | 6 × 3.5 × 2 | `/generate_mesh low-poly park bench with a layer of snow on the seat and backrest, wooden slats, black metal legs, cartoon style` |
| 15 | Arco de bienvenida | 18 × 12 × 2 | `/generate_mesh low-poly welcome arch made of two candy-cane poles and a wooden sign on top, string lights, snow, cartoon style` |

**Cómo usarlas con el mapa:** el mapa funciona ya con piezas; estas mallas son un extra opcional para sustituir props. Si las generas, colócalas en `ServerStorage/Props` y dímelo para engancharlas a `Props.luau`. Antes de usar cualquier malla generada, confirma en el panel que no incluye contenido con derechos y anótalo en `ASSETS_LICENSES.md`.
