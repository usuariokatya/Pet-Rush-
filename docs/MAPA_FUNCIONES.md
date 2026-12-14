# Funciones nuevas del mapa: objetos, huevos, rankings, tren y Torre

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

## 5. Parkour infinito (RETIRADO en la rama `mejoras-tren-parkour`: sustituido por la Torre, ver 5c)

> `server/Parkour.luau` ya no se arranca (`init.server.luau`) y su ranking ya no sale en el menú. Se conserva el código, `ParkourGen` y la configuración `MapFeatures.Parkour` solo porque `features_test` los comprueba.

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
- **Estaciones (en este orden de marcha):** Torre (noreste, al pie de la Torre de 15 niveles) -> Taller -> Plaza (sur) -> Lago. Cada una tiene andén, tejadillo, farolillos y carteles por los dos lados con "Próximo tren en N s".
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

## 5c. Torre de 15 niveles (rama `mejoras-tren-parkour`)

> Estado: **lógica probada en automático (tower 147, tower_server 68, map 142, logic 120) y build con Rojo. Pendiente de probar en Studio** (ver la lista al final de esta sección y en `docs/PUBLICAR.md`).

**Dónde:** en su **propia isla**, lejos del suelo principal (que llega hasta x = 300): centro en (1500, 0), suelo de 88 de radio con la cara de arriba en y = 0, un muro nevado de 10 studs de alto alrededor (no se puede caer) y pinos y cristales de hielo dentro. Cada nivel es una sala flotante, **40 studs más alta que la anterior** (el nivel 1 a 30 studs, el 15 a 590); el diseño de los 15 niveles no cambió (hay una huella en `tower_test` que lo comprueba).
- **Ida:** portal azul "ISLA DE LA TORRE" en (150, -130), junto a la Estación Torre. Aviso "Viajar a la isla" (mantener 0,5 s): te deja en la llegada (1500, 42).
- **En la isla:** la entrada de la Torre (pad dorado con haz de luz, aviso "Subir a la Torre") está en (1500, 6); el cartel mira hacia la llegada.
- **Vuelta:** portal naranja "VOLVER A LA PLAZA" en (1474, 36); te deja en la Plaza, junto al arco de entrada.
- El servidor comprueba la distancia al portal (18 studs), que estés vivo y que no estés en una carrera; subir a un nivel solo funciona desde la entrada de la isla. Si alguien cayera al vacío de la isla sin estar en una carrera, el servidor lo devuelve a la llegada. El progreso (`World.Tower`) no cambia.
- **Decoracion** (`shared/IslaData.luau`, construida en `MapBuilder/Torre.luau`): 2 farolas calidas junto al camino de la llegada, 1 lampara que cambia de color (`client/IslaLuces.luau`, hora compartida), 2 casitas, bancos, munecos y 6 regalos solo decorativos. Presupuesto: 3 luces reales. Para anadir algo, apuntarlo en `IslaData` y pasar `isla_test` y `map_test` (no debe tapar caminos, carteles ni avisos).
- Coordenadas reservadas para lo que viene (`MapFeatures.Reserved`): arena de batalla Y 1200 / Z -2400 e isla tycoon Y 1800 / Z 2400; la isla de la Torre está a más de 2.800 studs de las dos y su cima (y ≈ 620) queda mucho más abajo.

- **Camino de Dulces (mundo 1, niveles 1 a 3):** espiral de 92 plataformas alrededor de la montana dulce (centro (1500, -22), generada por `shared/TowerPath.luau`, construida por `MapBuilder/Torre.luau`). Dificultad media (huecos 3,5 a 6, plataformas 6,5 a 5,4); la curva de los 15 niveles esta en `TowerPath.Curve`. Descansos con banco cada 6 o 7 saltos; la caida se mide 9 studs bajo el ultimo descanso. Los niveles 4 a 15 siguen siendo salas con red hasta que se rehagan (mundos 2 a 5).
- Decoracion actualizada: 2 casitas del Lago, bancos, munecos, 6 regalos y 3 luces (ver `IslaData`).

**Cómo se juega**
1. En la entrada aparece el aviso "Subir a la Torre" (o el botón **Torre** del menú). Se abre un panel con los 15 niveles: nombre, mecánica, ventaja, mejor tiempo y botón **Ir** (los niveles no desbloqueados salen apagados).
2. Cada nivel son **16 plataformas en serpiente (4 x 4)**: salida, checkpoint a la mitad y meta con aro de portal. Al llegar a la meta pasas solo al siguiente nivel.
3. Barra de la carrera (arriba, centro): nombre del nivel, cronómetro y tres botones: **Ultimo punto**, **Inicio del nivel** y **Salir**.
4. Debajo de cada sala hay una **red de seguridad** translucida. Si caes, aterrizas en ella y el servidor te devuelve al último punto de control.

| # | Nivel | Mecánica | Dif. | Ventaja al completarlo |
|---|---|---|---|---|
| 1 | Colina de Caramelo | plataformas fijas anchas | 1 | Puntos x2, 2 min |
| 2 | Pasos de Piruleta | plataformas redondas pequeñas | 1 | +2% monedas (para siempre) |
| 3 | Patio de Nieve | 2 trampolines de nieve | 2 | Puntos x2, 3 min |
| 4 | Pista de Hielo | suelo resbaladizo | 2 | Imán +1,5 studs (para siempre) |
| 5 | Cintas del Taller | 4 cintas transportadoras | 3 | Velocidad +4, 3 min |
| 6 | Bosque de Turrón | 6 plataformas que se hunden y vuelven | 3 | Velocidad +1 (para siempre) |
| 7 | Luces Parpadeantes | 6 plataformas que aparecen y desaparecen | 4 | Imán +6 studs, 3 min |
| 8 | Péndulos de Bastón | 4 bastones que oscilan y empujan | 5 | +3% monedas (para siempre) |
| 9 | Giros de Galleta | 4 barras que giran | 5 | Puntos x2, 4 min |
| 10 | Viento Polar | 2 franjas de viento lateral | 6 | +1 hueco de mascota (para siempre) |
| 11 | Nubes de Algodón | 4 plataformas en vaivén | 6 | Puntos x3, 2 min |
| 12 | Aurora Boreal | hielo y 2 trampolines | 7 | Imán +1,5 studs (para siempre) |
| 13 | Fábrica de Juguetes | cintas, péndulos y plataformas que se hunden | 8 | Puntos x2, 5 min |
| 14 | Tormenta de Nieve | viento, luces que parpadean y giros | 9 | Velocidad +1 (para siempre) |
| 15 | Cima de la Estrella | mezcla de todo | 10 | +5% monedas (para siempre) |

(Los nombres y números salen de `shared/TowerData.luau`; los tests comprueban esta tabla.)

**Ventajas (todas gratis; nada se vende por Robux)**
- **Permanentes** (8 niveles): se calculan a partir del nivel máximo completado, sin guardar nada más. Total con la torre completa: **+10% de monedas, +3 studs de imán, +2 de velocidad y +1 hueco de mascota** (máximo 6 huecos en total: 3 base + 2 de la tienda + 1 de la torre). Con el pase "Monedas dobles" las monedas quedan en x2,2 (nunca más de x2,5; lo comprueba `tower_test`).
- **Temporales** (7 niveles): boost de puntos (x2 o x3, hasta 5 min), velocidad +4 durante 3 min e imán +6 durante 3 min. El tope de boost sube de 180 a **300 s**. Solo hay una activa de cada tipo: la mayor sustituye a la menor y la igual alarga el tiempo con tope.
- **Repetir un nivel:** la ventaja temporal se puede volver a ganar con **10 min de espera por nivel y como máximo 6 al día** (la primera vez de cada nivel no cuenta para el tope). Las permanentes solo se dan una vez.

**Qué decide el servidor (`server/Tower.luau` + `shared/TowerRules.luau`, nada lo manda el cliente)**
- Subir: solo desde la entrada (a menos de 45 studs) y solo a un nivel desbloqueado (el siguiente al último completado o uno ya completado). Todo pasa por `Engage` (acciones `TowerGo`, `TowerCP`, `TowerRestart`, `TowerExit`), con `Guard` y comprobación de datos cargados.
- Cada 0,25 s lee la posición real del personaje: velocidad horizontal mayor de 90 studs/s = teletransporte (vuelves al punto de control); por debajo de la sala = caída (idem); el checkpoint solo cuenta **en orden**; la meta solo vale con el checkpoint hecho y pasado el **tiempo mínimo** del nivel (6 s).
- Al completar guarda progreso y mejor tiempo en `World.Tower` y entrega la ventaja. Reaparecer (morir o reiniciar el personaje) termina la carrera.
- **Ranking "Torre"** (nuevo `OrderedDataStore`, `PetRush_Tower_v1`): manda el nivel máximo y, a igual nivel, gana quien suma menos segundos. Sustituye en el menú al ranking del parkour antiguo.

**Qué hace el cliente (`client/Tower.luau`)** solo animación y botones: plataformas que aparecen/se hunden/van y vienen, bastones, viento y trampolines del nivel en el que estás, todo con la hora compartida (`GetServerTimeNow`). Los bastones **solo empujan** (no hacen daño); el viento y los trampolines se aplican al personaje local. Los demás jugadores ven estas partes móviles solo cuando están en ese mismo nivel.

**Medidas (comprobadas en `tower_test` para los 15 niveles):** pasos de 12 studs entre centros; huecos entre bordes de 2 a 6,1 studs (el salto normal de Roblox llega a unos 8); sube 0,3 studs por plataforma y +6 tras un trampolín; altura máxima de un nivel 18 studs; la red del nivel siguiente queda a más de 12 studs por encima de todo lo del nivel. Unas 20 piezas por nivel (330 en total); sin luces.

**Sin sonido:** `Config.Sounds.TowerCheckpoint` y `Config.Sounds.TowerComplete` están vacíos; pega tus propios `rbxassetid://` cuando los subas.

**Guardado:** `World.Tower = { Level, Times = {["3"] = segundos}, Last = {["3"] = hora}, Day, TempToday }`. Las claves son **texto** (el DataStore no admite tablas con huecos en las claves numéricas). Se sanea al cargar (nivel 0 a 15, tiempos y horas en rango, sin claves numéricas).

**Lo que NO se ha podido comprobar (solo en Studio Play):**
- Que el hielo (`CustomPhysicalProperties` con rozamiento 0) resbale de verdad con el Humanoid y que las cintas (`AssemblyLinearVelocity` en piezas ancladas) arrastren al personaje.
- Que el personaje **siga a las plataformas en vaivén** (se mueven por CFrame desde el cliente con la velocidad de superficie igualada) y no resbale o tiemble.
- Que los trampolines (velocidad vertical al aterrizar), el empujón de los bastones y el viento se sientan bien y no den tirones.
- Que las plataformas que se hunden y parpadean se vean y se sientan bien (aviso de 0,6 s antes de apagarse).
- Legibilidad y tamaño de carteles y botones en móvil; FPS con la torre en pantalla; `StreamingEnabled` (el cliente espera a que llegue el nivel).
- Que el DataStore real guarde y cargue `World.Tower` y el ranking.

## 5d. Menú escondible (rama `mejoras-tren-parkour`)
- Código: `shared/HudGroups.luau` (lista de piezas y grupos, saneado), `client/HUD.luau` (`Register`, `Show`, `SetHidden`, `IsHidden`, botón `HudToggle`), `server/Engagement.luau` (acción `SetUi`), `client/SettingsPanel.luau` (interruptor).
- Grupos: **Essential** (contador de monedas, compacto al esconder), **Hideable** (caramelos, multiplicador, evento, nivel/XP, combo, botones de menú, música, etiquetas de boost), **Contextual** (Bajar del tren, barra de la torre: los decide su módulo) y **Always** (avisos, cartel de nivel, aviso de progreso temporal).
- Añadir una pieza nueva al HUD: apuntarla en `HudGroups.Manifest`, llamar a `HUD.Register("Nombre", elemento)` y, si cambia su propia visibilidad, usar `HUD.Show("Nombre", bool)` en vez de `.Visible`. `python3 tools/revisar_hud.py` lo comprueba.
- Guardado: `PlayerData.Ui = { HudHidden }`. El servidor solo acepta un booleano.
- Probado en automático: lista, grupos, saneado, `SetUi` y recarga. **Pendiente de Studio**: aspecto en móvil y solapes.

## 5e. Los 13 interactivos (rama `mejoras-tren-parkour`)
- Código: `shared/Fun.luau` (reglas puras y lugares), `server/MapBuilder/Juegos.luau` (piezas bajo `PetRushMap/Juegos`), `server/Juegos.luau` (avisos, validación, premios), `client/Juegos.luau` (trampolines, tobogán, botón de dianas, panel del muñeco).
- Tabla (lugar, premio, espera): adviento (Plaza NO, 50-300, una vez por puerta y día); trampolines (Plaza, sin premio, solo salto); árbol de adornos (Plaza SE, 15 monedas, 3 min); arco de luces (extremo norte de la Plaza, cosmético, 2 s); farolas mágicas (Camino, Puntos x2 60 s, 15 min); pesca (Lago, 20/45/80, 45 s, 30 al día); patinaje (Lago, 60, 10 min); dianas (Lago, hasta 150, 5 min); tobogán (Taller, 15, 2 min); muñeco (Taller, 20, 10 min); ángeles (Taller, 10, 60 s, 20 al día); calcetines (Taller, 25 monedas / 8 caramelos / 60 monedas, 30 min cada uno); juguetes (Taller, 20 caramelos, 15 min).
- Tope diario: 2.500 monedas y 300 caramelos (`Fun.Caps`); con el tope lleno no empieza la espera.
- Acciones del cliente (`Engage`): `SnowThrow` (solo la dirección; el servidor traza el rayo), `SledEnd`, `SnowmanSet`.
- Guardado: `World.Fun = { Day, Coins, Candies, Fish, Angels, Advent = { ["n"] = true } }` y esperas en `World.Interact`.
- Añadir un interactivo: lugar en `Fun.Sites`, espera y premio en `Fun.Cooldowns/Rewards/CooldownIds`, pieza en `MapBuilder/Juegos`, aviso en `setupPrompts`, y pruebas.
- Probado en automático: reglas, topes, calendario, secuencias, rondas, esperas y datos corruptos. **Pendiente de Studio**: ver `docs/PUBLICAR.md`.

## 6. Guardado (`PlayerData.World`, campo aditivo; `SchemaVersion` sigue en 2)

`World = { Played, Interact = {id = tiempo}, Eggs = {id = tiempo}, Parkour = {Best}, Train = {...}, Tower = {...} }`. Se limpia al cargar: solo ids que existen en
`MapFeatures`, números dentro de rango, mejor piso ≤ 400. Datos viejos sin `World` cargan con valores por defecto.

## 7. Cómo probarlo en Studio (checklist)

- [ ] Output sin `ERROR al iniciar` de Interactables, Leaderboards, Parkour ni MapUI.
- [ ] Plaza: pulsa E en el cofre → aviso con premio; otra vez → "vuelve en N minutos". Sal y entra: la espera sigue.
- [ ] Buzón (Taller) y pozo (Lago) igual.
- [ ] Un huevo: premio + "Puntos x3 · Ns" arriba, y recoger monedas da más. El huevo secreto, segunda vez: "solo se encuentra una vez".
- [ ] Menú **Ranking**: abre, 3 pestañas (Puntos, Tiempo, Torre). En Studio sin API verás solo tu fila.
- [ ] Torre: ver la lista de la sección 5c y de `docs/PUBLICAR.md` (el parkour en espiral ya no existe).
- [ ] Con DataStore real (Studio con API activada): sal y vuelve, tu marca y los huevos siguen.

## Modelos de Blender (rama `mejoras-graficos`)

No son parte del juego en marcha: el juego carga los modelos por id (`src/shared/AssetIds.luau`), no por ruta.
Los archivos estan en `PetRush2/assets/blender/` (estructura y comandos en su `README.md`): `mascotas/` (scripts,
`fbx/` con los 29 FBX, `previews/`), `props/` (pinos, todavia sin usar), `paletas/` y `fuentes/` (`.blend`).
La carga de las mascotas 3D y sus avisos de diagnostico: `server/ModelLoader.luau` y `docs/MODELOS_MASCOTAS.md`.
