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

## Las 11 mascotas dulces (antiguas)

Ahora también tienen modelo, generado con `PetRush2/assets/blender/mascotas/pets_dulces.py` (menos de 1000
caras cada una; una vista previa por mascota en `PetRush2/assets/blender/mascotas/previews/`, no hay hoja resumen de las dulces). Cada una tiene su
entrada en `PetModels.ByPet` con `MeshId = ""`:

| FBX | Mascota | Campo |
|---|---|---|
| gominola.fbx | Gominola | `ByPet.Gominola.MeshId` |
| piruleta.fbx | Piruleta | `ByPet.Piruleta.MeshId` |
| galletita.fbx | Galletita | `ByPet.Galletita.MeshId` |
| nubecita.fbx | Nubecita | `ByPet.Nubecita.MeshId` |
| conejo_menta.fbx | Conejo Menta | `ByPet.ConejoMenta.MeshId` |
| gatito_fresa.fbx | Gatito Fresa | `ByPet.GatitoFresa.MeshId` |
| osito_choco.fbx | Osito Choco | `ByPet.OsitoChoco.MeshId` |
| unicornio_dulce.fbx | Unicornio Dulce | `ByPet.UnicornioDulce.MeshId` |
| pinguino_hielo.fbx | Pingüino Hielo | `ByPet.PinguinoHielo.MeshId` |
| dragon_caramelo.fbx | Dragón Caramelo | `ByPet.DragonCaramelo.MeshId` |
| fenix_miel.fbx | Fénix Miel | `ByPet.FenixMiel.MeshId` |

Para regenerarlas (desde `PetRush2/assets/blender/mascotas/`): `blender -b --python pets_dulces.py -- --out fbx --preview previews`.
Las alas del Dragón Caramelo y del Fénix Miel son simples (planos y conos); si no te gustan en
Play se pueden mejorar.

## Qué no está probado

Nada de esto se ha probado en Studio: ni la carga con `CreateMeshPartAsync`, ni el tamaño, ni hacia
dónde mira cada modelo.

## Diagnóstico: mascotas que salen como bola (rama `mejoras-graficos`)

Cuándo sale la bola: el servidor (`server/ModelLoader.luau`) carga cada modelo con `InsertService:LoadAsset(id)` y lo deja en `ReplicatedStorage.PetRushModels.<Mascota>`. El cliente (`client/PetFollow.luau` y `client/PetView.luau`) busca ahí el modelo; si no está, dibuja la bola de color. Es decir: **la bola sale siempre que `LoadAsset` falla o el modelo todavía no ha llegado**.

Avisos que salen en la ventana Output de Studio (solo avisos, el respaldo no cambia):
- Servidor, uno por mascota que falla: `Modelo 3D de <Mascota> NO cargado (asset <id>, FBX <archivo>, ruta ReplicatedStorage.PetRushModels.<Mascota>): <error>`.
- Servidor, al terminar: `modelos 3D: X de N cargados` (y los atributos `Listo`, `Cargados` y `Total` en la carpeta `PetRushModels`).
- Servidor, si el lugar no está publicado: `Este lugar no esta publicado (PlaceId 0...)`. `LoadAsset` solo carga modelos del creador del lugar.
- Cliente, una vez por mascota: `Mascota <Mascota> sin modelo 3D en el cliente (...)`.

Probado en automático (`tests/modelos_server_test.luau`, 14 comprobaciones, con una API simulada). **Pendiente de Studio:** ver qué error real da `LoadAsset`.

## Dónde están los archivos (estructura de la rama `mejoras-graficos`)

- FBX de las 29 mascotas: `PetRush2/assets/blender/mascotas/fbx/` (mismos nombres de archivo que antes).
- Scripts: `PetRush2/assets/blender/mascotas/pets_navidad.py` y `pets_dulces.py`; vistas previas en `mascotas/previews/`.
- Archivo de Blender con las 29 importadas juntas: `PetRush2/assets/blender/fuentes/Mascotas.blend` (solo para verlas; la fuente real son los scripts).
- Para subirlas con `tools/subir_assets.py`: `--carpeta PetRush2/assets/blender/mascotas/fbx`.
