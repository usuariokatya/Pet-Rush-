# Modelos 3D de las mascotas: cómo se dibujan y dónde pegar los IDs

## Estado real (antes de importar nada)

El juego **dibuja todas las mascotas con Parts**: una bola de color con dos ojos negros
(`src/client/PetFollow.luau`, función `buildPet`). La tienda, el inventario y la colección solo
muestran texto, no modelos. El campo `Model = "reno"` de `PetData.luau` es solo una etiqueta y no
se usa para dibujar.

## Qué cambia con este commit

Hay un archivo nuevo, **`PetRush2/src/shared/PetModels.luau`**. Para cada mascota con FBX tiene un
campo `MeshId`. Con `MeshId = ""` (ahora) se ve la bola de siempre. Cuando pegas un id, esa mascota
se dibuja con su modelo 3D (ajustado a ~2,5 studs de alto, con el color de la mascota). Si el id
falla al cargar, sale un aviso en Output y se dibuja la bola.

## Cómo importar y pegar

1. Studio → *Asset Manager → Bulk Import* → elige las FBX de `hito2-entrega/mascotas-fbx/`.
2. Cada FBX crea un modelo con un MeshPart. Selecciona el MeshPart y copia su propiedad **MeshId**
   (`rbxassetid://123456789`).
3. Pega el id en `PetRush2/src/shared/PetModels.luau`, en `ByPet`.
4. Si no se ven bien: `Scale` (tamaño) o `Yaw` (giro en grados) en la misma línea.

Las FBX no llevan textura: el color de cada mascota sale de `PetData.Color`. El modelo se ve de un
solo color (los detalles como ojos o bufanda salen del mismo color). Si quieres detalles de colores
hay que pintar una textura aparte.

## Tabla FBX → campo

| FBX | Mascota del juego | Campo a rellenar |
|---|---|---|
| muneco_comun.fbx | Muñeco de Nieve (Común) | `ByPet.MunecoNieve.MeshId` |
| reno_rara.fbx | Reno Naricita (Rara) | `ByPet.RenoRojo.MeshId` |
| gato_elfo_epica.fbx | Gato Elfo (Épica) | `ByPet.GatoElfo.MeshId` |
| bola_legendaria.fbx | Bola de Navidad (Legendaria) | `ByPet.BolaNavidad.MeshId` |
| reno_legendaria.fbx | Reno Dorado (Game Pass) | `ByPet.RenoDorado.MeshId` |
| muneco_rara, muneco_epica, muneco_legendaria, reno_comun, reno_epica, gato_elfo_comun, gato_elfo_rara, gato_elfo_legendaria, bola_comun, bola_rara, bola_epica | ninguna todavía (11 FBX) | sin campo: se pueden importar pero ahora no se usan |
| regalo.fbx, baston.fbx | ninguna (decoración) | sin campo |

Las 11 mascotas antiguas (Gominola, Piruleta, Galletita, Nubecita, Conejo Menta, Gatito Fresa,
Osito Choco, Unicornio Dulce, Pingüino Hielo, Dragón Caramelo, Fénix Miel) no tienen FBX y
seguirán siendo bolas.

## Qué no está probado

Nada de esto se ha probado en Studio: ni la carga con `CreateMeshPartAsync`, ni el tamaño, ni hacia
dónde mira cada modelo.
