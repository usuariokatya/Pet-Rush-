# Funciones nuevas del mapa (ronda 2): objetos, huevos, rankings y parkour

> Estado: **código escrito y probado fuera de Roblox (lógica pura) + build con Rojo. NO probado en Studio Play.**
> Todo se configura en `PetRush2/src/shared/MapFeatures.luau` (posiciones, premios, esperas).
> Todos los premios son **gratis**: no se venden ni dependen de ninguna compra.

## 1. Objetos interactivos (`src/server/Interactables.luau`)

| Objeto | Dónde | Premio | Espera |
|---|---|---|---|
| Cofre de la Plaza | cerca de (62, 40) | 120 monedas y 10 caramelos | 5 min |
| Buzón de Papá Noel (Taller) | (-200, 52) | 80 monedas y 30 caramelos | 7 min |
| Pozo de los Deseos (Lago) | (200, 52) | premio al azar ponderado (lo elige el servidor) | 10 min |

- Cada objeto lleva un `ProximityPrompt` (tecla E, o botón en pantalla en móvil).
- El **servidor** comprueba: perfil cargado, que el personaje esté cerca (distancia real), un mínimo de 0,8 s entre intentos y
  la espera guardada **en el perfil** (`World.Interact`), así que salir y volver a entrar no la salta.
- Si falla algo al construir un objeto, se avisa con `warn()` y el resto sigue.

## 2. Huevos escondidos (easter eggs)

Cinco huevos dorados con destellos suaves (se ven de cerca) repartidos por las esquinas y el bosque; el quinto (`HuevoSecreto`)
es el más escondido y **solo se puede encontrar una vez**. Los otros se pueden repetir cada 30 minutos con un premio menor.

- Primera vez: monedas + caramelos + **boost "Puntos x3"** (de 45 a 90 s según el huevo) + un mensaje gracioso.
- Encontrar los 5: +500 monedas.
- Cuáles has encontrado se guarda en `World.Eggs` (tiempo de la última vez).
- El contador "Huevos escondidos: N de 5" sale en un aviso al encontrar uno nuevo.

## 3. Boosts gratuitos (`src/shared/Boosts.luau`, `src/server/Boosts.luau`)

- Un solo boost activo a la vez: el mayor sustituye al menor; si es igual, se alarga hasta un tope de 180 s.
- Multiplica los puntos de cada recogida (`Collectibles.collect`). **Se acumula con los pases comprados** (p. ej. Monedas dobles).
  Eso es una decisión consciente: el boost es gratis para todos, y el pase ya existía. Si algún día quieres que no se acumulen,
  quita la línea `total *= Boosts.Multiplier(player)` de `Collectibles.luau`.
- El cliente solo lee los atributos `BoostMult` / `BoostUntil` del jugador y muestra la cuenta atrás (`MapUI.luau`).

## 4. Rankings (`src/server/Leaderboards.luau`)

Tres `OrderedDataStore`: **Puntos recogidos** (monedas + caramelos recogidos), **Tiempo jugado** y **Parkour** (piso más alto).
Se ven en el menú **Ranking** (3 pestañas, top 10, tu fila resaltada).

Cuidado con los límites de DataStore:
- Cada jugador se escribe como mucho cada 120 s, y solo si su valor **subió**.
- Una cola con 1 s entre peticiones y comprobación del presupuesto (`GetRequestBudgetForRequestType`).
- Reintentos con espera creciente (2, 4, 8 s) y luego se descarta; nunca bloquea el juego.
- `UpdateAsync` toma el **máximo**, así un servidor con datos viejos no baja una marca.
- Se escribe una última vez al salir y al cerrar el servidor (máx. 20 s).
- Top leído cada 90 s; los nombres salen de `GetNameFromUserIdAsync` (con caché y `pcall`).
- Sin acceso a DataStore (Studio sin "Enable Studio Access to API Services") el ranking funciona solo con los jugadores conectados y avisa una vez en Output.

Privacidad: el ranking muestra **solo nombres de usuario públicos de Roblox** y números. No se guarda nada más.
Los nombres de usuario ya los modera Roblox.

Nota: si más adelante quieres reiniciar los rankings (p. ej. cada temporada), cambia el sufijo `_v1` de `MapFeatures.Boards.Names`.

## 5. Parkour infinito (`src/server/Parkour.luau`, `src/shared/ParkourGen.luau`)

Espiral de plataformas en (100, -112) que **crece** según suben los jugadores: siempre hay 30 pisos construidos por delante del
jugador más alto (8 por cada 0,25 s, para no bloquear el servidor). Tope: **400 pisos** (infinito en la práctica, pero con un
límite sano para el rendimiento; ~640 studs de altura).

Pensado para móvil: plataformas de 10 studs (14 en los puntos de control), huecos de 2,5 a 5 studs y subida de 1,6 studs por piso.
El salto normal de Roblox llega a unos 7 studs de alto y 8 de largo, así que está muy por debajo del límite.
Los tests (`features_test.luau`) comprueban esos huecos y alturas para los 400 pisos y que la espiral cabe en el suelo.

- Cada 10 pisos hay un **punto de control** dorado (con número) con un aviso para **volver a la plaza**.
- Al llegar a un múltiplo de 10 que **supera tu mejor marca**: monedas (25 × n.º de decena) y boost "Puntos x2" 60 s.
- Premios solo por mejorar la marca personal: repetir el mismo piso no da nada.

Anti-trampas (todo en el servidor; el cliente no manda ningún dato):
1. El piso lo decide el servidor con un rayo hacia abajo desde el personaje.
2. Solo se sube de 1 en 1 (o 2 si saltas una plataforma). Saltarte más se ignora; tres veces seguidas = vuelves al último punto de control.
3. Velocidad horizontal mayor de 70 studs/s (teletransporte) = vuelves al último punto de control.
4. Si caes más de 40 studs por debajo de tu piso, vuelves al último punto de control; si caes al suelo, empiezas de nuevo.

Límites honestos: no es infalible (un exploit que mueva al personaje poco a poco por el aire sin teletransporte se vería como
subir normalmente). Para un juego infantil sin premios de valor es un nivel razonable; el premio máximo es pequeño y gratuito.

## 6. Guardado (`PlayerData.World`, campo aditivo; `SchemaVersion` sigue en 2)

`World = { Played, Interact = {id = tiempo}, Eggs = {id = tiempo}, Parkour = {Best} }`. Se limpia al cargar: solo ids que existen en
`MapFeatures`, números dentro de rango, mejor piso ≤ 400. Datos viejos sin `World` cargan con valores por defecto.

## 7. Cómo probarlo en Studio (checklist)

- [ ] Output sin `ERROR al iniciar` de Interactables, Leaderboards, Parkour ni MapUI.
- [ ] Plaza: pulsa E en el cofre → aviso con premio; otra vez → "vuelve en N minutos". Sal y entra: la espera sigue.
- [ ] Buzón (Taller) y pozo (Lago) igual.
- [ ] Un huevo: premio + "Puntos x3 · Ns" arriba, y recoger monedas da más. El huevo secreto, segunda vez: "solo se encuentra una vez".
- [ ] Menú **Ranking**: abre, 3 pestañas. En Studio sin API verás solo tu fila.
- [ ] Parkour: sube piso a piso; arriba a la derecha sale "Parkour: piso N"; piso 10 da premio y boost x2; piso 12 → 10 no repite premio.
- [ ] Caer desde el piso 15 → vuelves al punto 10. Probar en móvil (emulador de Studio): se puede subir sin dificultad.
- [ ] Con DataStore real (Studio con API activada): sal y vuelve, tu marca y los huevos siguen.
