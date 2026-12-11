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
