# Monetización con Robux (Fase 1)

> Estado: **código escrito + probado fuera de Roblox** (`PetRush2/tests/content_test.luau`). **No probado en Studio/Play ni con compras reales.** Todos los ids están a `0` (sin configurar): los botones salen como "Próximamente" hasta que los rellenes.

## Qué se vende (todo opcional; el juego gratis no se bloquea)
| Clave | Tipo | Qué da | Dónde poner el id |
|---|---|---|---|
| `DoubleCoins` | Game Pass | x2 monedas al recoger | `PassId` |
| `LuckyEggs` | Game Pass | Suerte Navideña (x1.5 al peso de las rarezas por encima de la más baja del huevo) | `PassId` |
| `ReindeerGold` | Game Pass | Mascota exclusiva Reno Dorado (no sale de huevos) | `PassId` |
| `GoldenTrail` | Game Pass | Estela dorada (cosmético) | `PassId` |
| `SnowAura` | Game Pass | Aura de nieve (cosmético) | `PassId` |
| `CandyPackSmall` | Developer Product | 200 caramelos | `ProductId` |
| `CandyPackBig` | Developer Product | 1.200 caramelos | `ProductId` |

Se editan en `PetRush2/src/shared/Monetization.luau` (campos `PassId` y `ProductId`). `PriceHint` es solo orientativo: el precio real se pone en el Creator Dashboard.

## Cómo es la compra (seguridad)
- `ProcessReceipt` (en `src/server/Monetization.luau`) **concede una sola vez por `PurchaseId`**: los ids procesados se guardan en la partida del jugador (`Receipts`, últimos 100).
- Solo devuelve `PurchaseGranted` **cuando la partida se ha guardado**. Si el DataStore falla o los datos son temporales devuelve `NotProcessedYet` y Roblox reintenta más tarde (nunca se cobra sin entregar).
- Los Game Passes se comprueban al entrar (`UserOwnsGamePassAsync`) y al terminar la compra (`PromptGamePassPurchaseFinished`). Son idempotentes: la mascota exclusiva no se duplica.
- El cliente solo abre el diálogo de compra; **nunca decide qué se concede**.

## Política de Roblox sobre objetos aleatorios de pago
Resumen de la guía oficial ([Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items)), leída el 11-12-2026:
- Es "objeto aleatorio de pago" lo aleatorio que se compra con Robux **directa o indirectamente (incluida moneda del juego comprada con Robux)**. Los modificadores de probabilidad (suerte) también cuentan.
- Hay que mostrar **todos los resultados con su probabilidad numérica** antes de comprar, sumando exactamente 100%, y actualizarla si hay un modificador activo.
- Si `PolicyService:GetPolicyInfoForPlayerAsync(player).ArePaidRandomItemsRestricted` es `true`, ese jugador no puede interactuar con generadores aleatorios de pago.

Cómo lo cumple Pet Rush!:
1. **Los huevos solo se compran con monedas y ningún producto vende monedas** (los paquetes dan caramelos, que solo sirven para mejoras de Velocidad e Imán, que no son aleatorias).
2. La tienda muestra, en cada huevo, las probabilidades reales y un botón **ℹ Info** con todas las mascotas y su porcentaje (suman 100,00 exactos, también con suerte; `PetData.OddsTable`).
3. **Suerte Navideña** se oculta, y su efecto no se aplica, a jugadores con `ArePaidRandomItemsRestricted = true` (si la consulta falla, se trata como restringido).
4. La mascota exclusiva se compra de forma directa (no aleatoria) y no entra en ningún huevo (probado).

**Riesgo a vigilar:** `DoubleCoins` acelera las monedas con las que se compran huevos. No vende moneda, pero conviene que lo revises con la política vigente antes de publicar; si prefieres cero riesgo, deja su `PassId` en `0`.

## Pendiente de ti
- Crear los Game Passes y Developer Products en el Creator Dashboard y pegar los ids (ver `docs/PUBLICAR.md`).
- Probar en Studio con una cuenta de prueba que comprar muestra el diálogo y se concede.
