# Publicar Pet Rush! en Roblox, paso a paso

Estado: **el juego no se ha probado en Studio Play.** Sigue los pasos en orden; no publiques antes
de terminar el paso 3.

## 1. Abrir el juego en Studio

1. Genera el build: `rojo build PetRush2/default.project.json -o build/PetRush-Navidad-2.0.0-h3-contenido.rbxl`
   (o usa el `.rbxl` que se te entregó).
2. Studio → *File → Open from File…*.
3. *File → Publish to Roblox As…* y crea una experiencia **privada** para empezar.

## 2. Activar los servicios

- *Game Settings → Security*: activa **Enable Studio Access to API Services** (necesario para el
  DataStore en Studio) y **Allow HTTP Requests** no hace falta.
- *Game Settings → Avatar/Permissions*: déjalo por defecto.

## 3. Probar en Play (lo único que de verdad cuenta)

Pulsa **Play** y marca cada punto. Anota cualquier error rojo de *Output*.

- [ ] El mapa carga, se ve nieve y luces, no hay piezas flotando ni atravesadas.
- [ ] Recoger monedas y caramelos suma; los números flotan.
- [ ] Comprar una mejora y abrir un huevo funcionan; sale una mascota y te sigue.
- [ ] Regalo diario, ruleta, misiones y logros se pueden reclamar una sola vez.
- [ ] Salir y volver a entrar conserva monedas y mascotas (guardado).
- [ ] El menú se ve entero en móvil (usa *Test → Device* para simular un móvil).
- [ ] Música/silencio y ajustes (calidad de nieve) funcionan.
- [ ] **Tren** (probar con 2 jugadores, *Test → Clients and Servers*; pasos detallados en `docs/MAPA_FUNCIONES.md`, sección 5b):
  - [ ] Se ve el tren en el mismo sitio en las dos ventanas y los carteles de las estaciones dan los mismos segundos.
  - [ ] Subir con el prompt solo funciona con el tren parado; el pasajero queda sentado y **el otro jugador lo ve viajar** con el tren.
  - [ ] Sin tirones ni temblores; el personaje no atraviesa el vagón ni sale despedido.
  - [ ] "Bajar del tren" se rechaza en marcha y funciona en estación; el jugador queda en el andén.
  - [ ] Viaje de 2 paradas o más: +40 monedas y +5 caramelos; repetirlo enseguida avisa de la espera; al octavo premio del día avisa del tope.
  - [ ] Morir o salir del juego en el tren libera el asiento; con 12 pasajeros el 13.º recibe "el tren va lleno".
  - [ ] Si falla el movimiento del pasajero: `PassengerMode = "Seat"` en `MapFeatures.Train`, reconstruir y repetir.
- [ ] **Menú escondible** (sección 5d de `docs/MAPA_FUNCIONES.md`):
  - [ ] El botón de la derecha (a media altura) pone "Ocultar"; al pulsarlo desaparecen caramelos, multiplicador, evento, nivel, botones de menú y música, y las monedas quedan en un contador pequeño. Pulsar "Menú" lo devuelve todo.
  - [ ] En móvil (Device Emulator) el botón no tapa el salto ni el joystick y el texto cabe.
  - [ ] Con el menú escondido: montar en el tren (sale "Bajar del tren"), entrar en la Torre (sale la barra de la carrera), abrir un huevo y girar la ruleta siguen funcionando, y los avisos se ven.
  - [ ] Salir y volver a entrar recuerda la elección; el interruptor "Menú en pantalla" de Ajustes hace lo mismo.
- [ ] **Los 13 interactivos** (sección 5e de `docs/MAPA_FUNCIONES.md`):
  - [ ] Calendario de adviento (Plaza, esquina NO): solo se abren las puertas con día <= hoy; la abierta se pone dorada; las futuras avisan.
  - [ ] Trampolines (Plaza): el salto no te lanza fuera del mapa y se siente bien en móvil.
  - [ ] Árbol de adornos y arco de luces (Plaza): aparecen los adornos y el arco cambia de color sin parpadeos.
  - [ ] Farolas del Camino: 1 a 6 en orden en 60 s da Puntos x2; en desorden avisa.
  - [ ] Pesca y patinaje (Lago): el agujero y los 4 conos son alcanzables; el hielo es solo visual.
  - [ ] Dianas (Lago): aparece "Lanzar bola (N)" solo durante la ronda; los aciertos cuentan; en móvil el botón no tapa nada.
  - [ ] Tobogán, muñeco, ángeles, calcetines y máquina de juguetes (Taller): bajada fluida y sin quedar atascado; el panel del muñeco se abre y cambia colores.
  - [ ] Con 2 jugadores: nadie ve premios ajenos; el tope diario avisa y no gasta la espera.
  - [ ] Cofre, buzón, pozo y huevos: ya no flotan 0,5 studs.
- [ ] **Torre** (sección 5c de `docs/MAPA_FUNCIONES.md`; el parkour en espiral ya no existe):
  - [ ] **Isla**: en (150, -130), junto a la Estación Torre, hay un portal azul con el aviso "Viajar a la isla". Al usarlo apareces en la isla (1500, 42), con muro alrededor, pinos y la Torre al fondo.
  - [ ] Decoracion: 6 farolas con luz calida a los lados del camino, 4 lamparas que cambian de color despacio (todas distintas a la vez), 12 regalos grandes de colores. Que no tapen el camino ni los carteles, que no den tirones en movil y que los regalos no parezcan abribles.
  - [ ] En la isla: el portal naranja "Volver a la Plaza" te devuelve a la Plaza; el cartel de la entrada se lee desde la llegada; no hay forma de caerse por el borde (prueba a saltar el muro).
  - [ ] Con el tren: la Estación Torre sigue funcionando (subir, viajar, bajar) y el portal no tapa el andén.
  - [ ] Cuánto tarda en cargar la isla al llegar (si usas StreamingEnabled) y que no se ve "vacío" un rato; si hay problema, avisa y se prepara una pantalla de carga.
  - [ ] **Camino de Dulces (mundo 1)**: junto a la entrada empieza una espiral de plataformas que sube alrededor de una montana nevada con franjas rojas. Se puede subir entera (niveles 1, 2 y 3) saltando; comprueba que cada salto es posible pero exige (el nivel 1 es de dificultad media, el 3 es el jefe), que los trampolines te dejan en la plataforma siguiente, que los descansos con banco guardan el punto (caer te devuelve al ultimo) y que al acabar el nivel 3 apareces en la sala del nivel 4.
  - [ ] La isla se parece a la ciudad (casitas, bancos, munecos, regalos) y solo hay 3 luces (2 farolas y 1 lampara de color).
  - [ ] En la entrada de la isla (1500, 6) hay un haz de luz dorado, el aviso "Subir a la Torre" y el botón **Torre** del menú abre el panel con los 15 niveles; solo el 1 está libre y los demás salen "Bloqueado".
  - [ ] Nivel 1: se llega a la salida, se ve el cartel, se puede recorrer con saltos normales; el punto de control a la mitad avisa; al caer aterrizas en la red y vuelves al punto de control.
  - [ ] Saltarte el punto de control y llegar a la meta no completa el nivel; con el punto de control, sí: pasas al nivel 2, aparece el aviso y la ventaja (Puntos x2 arriba).
  - [ ] Botones de la barra: "Ultimo punto", "Inicio del nivel" y "Salir" (te deja en la entrada). Reaparecer (reset) termina la carrera.
  - [ ] Cada mecánica se siente bien: **trampolines** (niveles 3 y 12), **hielo** (4, 12) resbala sin ser injusto, **cintas** (5, 13) arrastran despacio y se cruzan andando, plataformas que **se hunden** (6, 13) y **parpadean** (7, 14) avisan antes de apagarse, **bastones** (8, 13, 15) y **giros** (9, 14, 15) empujan sin hacer daño, **viento** (10, 14, 15) es suave, **vaivén** (11, 15): el personaje sigue a la plataforma sin temblar.
  - [ ] Móvil (emulador): se pueden pulsar el panel y los 3 botones, y los niveles 1 a 5 se superan sin dificultad.
  - [ ] FPS estables con la torre a la vista (se ve desde lejos) y dentro de un nivel con partículas de viento.
  - [ ] Las ventajas llegan: monedas/imán/velocidad permanentes tras completar los niveles 2, 4, 6...; las temporales caducan; repetir un nivel antes de 10 min no da la ventaja y avisa de la espera.
  - [ ] Ranking "Torre" en el menú Ranking; con DataStore real, salir y volver a entrar conserva el nivel y los mejores tiempos.
  - [ ] Con 2 jugadores: el otro jugador te ve subir en su pantalla (las partes móviles solo se animan para quien está en ese nivel).
- [ ] Probar con 2 jugadores (*Test → Clients and Servers*).
- [ ] El rendimiento es fluido (FPS estables) en un móvil de gama baja.

## 4. Mascotas en 3D

Los modelos están en `PetRush2/assets/blender/exports/mascotas/`. Importa con *Asset Manager →
Bulk Import* y enlázalos con cada mascota. Mientras no lo hagas, el juego usa formas básicas.

## 5. Robux (opcional)

Sigue [`docs/MONETIZACION.md`](docs/MONETIZACION.md): crea los 5 Game Passes y los 2 productos en
*Creator Hub*, pega los ids en `PetRush2/src/shared/Monetization.luau` y prueba cada compra.
Si no creas ninguno, el juego funciona igual con los botones en "Próximamente".

## 6. Música y sonidos

Sigue [`docs/MUSICA.md`](docs/MUSICA.md). Sin esto el juego funciona, pero sin sonido.

## 7. Ficha de la experiencia

- Nombre, descripción corta y miniatura/icono (capturas hechas por ti en Studio).
- Completa el **cuestionario de clasificación por edades** (*Creator Hub → Experience → Age
  Guidelines*) con respuestas honestas: sin violencia, sin chat externo, con compras opcionales.
- Género y dispositivos: marca móvil, PC y consola solo si lo has probado.
- Revisa que no hay enlaces, datos personales ni texto de otras marcas.

## 8. Publicar

1. Pasa la experiencia de privada a **pública** (*Game Settings → Basic Info → Public*).
2. Entra tú misma desde la página pública y repite los puntos básicos del paso 3.
3. Vigila *Creator Hub → Analytics* y los comentarios los primeros días.

## Antes de subir cambios a GitHub

Revisa que no hay rutas de tu ordenador, contraseñas, claves, correos personales ni credenciales en
lo que subes. Sube solo la rama de trabajo, nunca con `--force`.
