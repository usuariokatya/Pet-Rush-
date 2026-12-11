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

## 5b. Tren navideño "Expreso Estrella" (rama `mejoras-tren-parkour`)

> Estado: **lógica probada en automático (train 66, train_server 21, map 28) y build con Rojo. Pendiente de probar en Studio.**

- **Vía:** óvalo de 275 x 125 studs centrado en (0,0), con traviesas y raíles sin colisión (se puede cruzar andando). Código: `MapBuilder/Tren.luau`.
- **Estaciones (en este orden de marcha):** Torre (noreste, al pie de la futura torre de parkour) -> Taller -> Plaza (sur) -> Lago. Cada una tiene andén, tejadillo, farolillos y carteles por los dos lados con "Próximo tren en N s".
- **Horario:** una vuelta dura unos 106 s (24 studs/s de crucero, 3 s de aceleración y de frenado, 10 s de parada). Todo sale de `workspace:GetServerTimeNow()` con `shared/TrainPath.luau`: servidor y clientes calculan lo mismo y el servidor no manda posiciones.
- **Tren:** locomotora roja y dorada con faro, chimenea con humo y 3 vagones abiertos (verde, azul y rosa) con luces y 4 asientos cada uno (12 plazas). Lo construye y mueve cada cliente (`client/Train.luau`) con `PivotTo`, sin físicas. Al arrancar suelta un chorro de humo; el hueco de sonido es `Config.Sounds.TrainWhistle` (vacío hasta que subas tu silbato).
- **Subir:** ProximityPrompt "Subir al tren" en el andén (`server/Train.luau`). El servidor exige: tren parado en esa estación con al menos 2 s de parada, estar a 22 studs del andén, plaza libre y un mínimo de 0,8 s entre intentos.
- **Pasajero (modo `Client`, el de por defecto):** el servidor pone el atributo `TrainSeat` al jugador y su cliente coloca el personaje cada frame en el CFrame del asiento (sentado), así los demás jugadores lo ven viajar. No se ancla al personaje. Salto desactivado mientras viaja.
- **Bajar:** botón "Bajar del tren" (abajo al centro; mientras el tren va en marcha muestra la próxima estación y los segundos). El servidor solo deja bajar con el tren parado (o hasta 1,5 s después de arrancar, por la red) y coloca al jugador en el andén.
- **Premio:** viaje completo = pasar por 2 o más paradas y haber estado a menos de 14 studs de tu asiento en al menos el 85 % de las muestras (1 por segundo). Da 40 monedas y 5 caramelos, con 120 s de espera entre premios y 8 premios al día como máximo (guardado en `World.Train`, así que no se salta saliendo y entrando). Máximo diario: 320 monedas y 40 caramelos. A los 5 minutos, el jugador se baja solo en la siguiente parada.
- **Plan B (`PassengerMode = "Seat"` en `MapFeatures.Train`):** el servidor crea 12 `Seat` reales y los mueve a 20 Hz; el pasajero se sienta de verdad. Se ve menos fluido (20 Hz frente a cada frame) pero no depende de mover el personaje desde el cliente. Si en Studio el modo `Client` falla, cambia esa línea y reconstruye.
- **Postura:** si el modo `Client` se ve raro (el personaje no queda sentado), prueba `LockPose = "PlatformStand"`.

### Cómo probar el tren en Studio con 2 jugadores
1. *Test* -> *Clients and Servers* -> 2 jugadores -> *Start*. Cada ventana de cliente es un jugador.
2. En ambos aparece el tren. Comprueba que lo ven **en el mismo sitio a la vez** (ve a una estación y compara el cartel: debe dar los mismos segundos +-1).
3. Jugador A: ve a un andén, espera a "Tren en la estación" y pulsa el prompt. Debe quedar sentado en un vagón y viajar.
4. **En la ventana del jugador B**: mira a A. Debe verlo sentado dentro del vagón moviéndose con él, sin saltos ni temblores. (Si B lo ve parado en la estación o lag raro, es el fallo a apuntar; pasa a `PassengerMode = "Seat"`.)
5. B también sube. Comprueba que se asignan asientos distintos y que no se atraviesan.
6. Con el tren en marcha, pulsa "Bajar": debe rechazarlo. En la estación debe bajar y quedar en el andén.
7. Viaje completo (2 paradas o más): sale el aviso con +40 monedas y +5 caramelos. Repítelo enseguida: el aviso dice cuántos segundos faltan para el siguiente premio.
8. Sal del juego sentado: el asiento se libera. Reaparece (muere) mientras viaja: no queda atrapado.
9. Mira el rendimiento (FPS) en el emulador de móvil con el tren a la vista.

**Lo que no se ha podido comprobar:** que el personaje se vea sentado y fluido para los demás, que el humo y las luces queden bien, el tamaño de los vagones respecto al avatar, y que ni vía ni andenes molesten a nadie. En automático solo se probó la matemática (posición, horario, continuidad, límites) y el flujo del servidor contra una API simulada.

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
