# Cumplimiento con Roblox: riesgos y soluciones (revisión 11-12-2026)

**Aviso honesto:** esto es una revisión técnica del proyecto contra las normas que conozco. **No soy abogado ni
moderador de Roblox** y no puedo ver el estado real de tu cuenta, ni el cuestionario de madurez ni la
moderación. Solo leí en directo la guía de *objetos aleatorios de pago* (11-12-2026); lo demás está
resumido de memoria: **compruébalo en la documentación oficial antes de publicar** (create.roblox.com/docs →
*Community Standards* y *Terms of Use*; Creator Hub → tu experiencia).

## Resumen de riesgos

| # | Tema | Riesgo | Estado | Qué hacer |
|---|---|---|---|---|
| 1 | Objetos aleatorios de pago (huevos) | Alto si se incumple | Cumple por diseño | Los huevos se compran **solo con monedas del juego**; ningún producto vende monedas. Probabilidades numéricas visibles (botón Info) y suman 100 %. `PolicyService` honrado (Suerte oculta si está restringido). **Revisa de nuevo la guía el día de publicar.** |
| 2 | Pase "Monedas dobles" | Medio | Revisar | Acelera ganar monedas con las que se compran huevos. No vende moneda, pero si dudas déjalo con `PassId = 0` (no sale a la venta). |
| 18 | PolicyService y caramelos comprables | Alto si se incumple | Cumple (revisado 11-12-2026 en el código) | **Qué hace el código:** `server/Monetization.luau` (`loadPolicy`) consulta `PolicyService:GetPolicyInfoForPlayerAsync(player).ArePaidRandomItemsRestricted` al entrar; si la consulta falla, trata al jugador como restringido. El resultado queda en el atributo `PaidRandomRestricted`, y con él `Monetization.LuckFor` devuelve 1 (la Suerte Navideña no actúa) y `ShopPanel` oculta el pase `AffectsOdds`. **Qué NO hace:** no bloquea abrir huevos a un jugador restringido, porque los huevos solo cuestan monedas (`Pets.Hatch` usa `Economy.TrySpend(..., "Coins")`). **Caramelos:** se pueden comprar con Robux (`CandyPackSmall/Big`), pero en el código solo se gastan en las mejoras de Velocidad e Imán (`Shop.luau`, `Config.Upgrades`, moneda `Candies`); ningún huevo, mascota ni objeto aleatorio se paga con caramelos y no hay conversión de caramelos a monedas. **Regla para lo nuevo:** los caramelos nunca compran nada aleatorio ni se convierten en monedas; en la isla solo comprarían decoración fija. Pendiente: probarlo en Studio con una cuenta restringida (ver checklist). |
| 3 | Pase "Suerte Navideña" | Medio | Cumple | Modifica probabilidades: se muestran con números y se oculta a jugadores restringidos. |
| 4 | Música | Alto si hay copyright | Cumple con las canciones propias | 7 canciones **originales generadas con código** (6 estilos distintos, ver `docs/MUSICA.md`) (sin material de terceros). Los huecos `extra_N` solo con música propia o con licencia clara de la Creator Store; **nunca** canciones comerciales. Anota cada una en `ASSETS_LICENSES.md`. |
| 5 | Moderación de audio | Medio | Pendiente | Tus audios subidos pasan moderación automática; si alguno se rechaza, la canción no suena (el juego lo avisa en Output y sigue). |
| 6 | Modelos 3D / imágenes | Bajo | Cumple | 29 FBX originales hechas con Blender (scripts en `assets/blender`), sin marcas ni personajes con derechos. Registra en `ASSETS_LICENSES.md`. |
| 7 | Textos | Bajo | Cumple | Todo en español, sin lenguaje fuerte, sin enlaces externos, sin chat propio ni mensajes de jugadores. El chat de Roblox es el estándar. |
| 8 | Contenido infantil / privacidad | Medio | Cumple | No se piden ni guardan datos personales; solo el UserId para el DataStore. Sin enlaces, sin redes sociales, sin citas con otros usuarios. |
| 9 | Compras con Robux | Medio | Cumple (sin probar) | `ProcessReceipt` idempotente y solo confirma tras guardar. Prueba con una cuenta de prueba antes de publicar. Los precios y descripciones de los pases deben ser claros y honestos. |
| 10 | Cuestionario de madurez / clasificación | Obligatorio | **Solo tú** | Ver pasos abajo. |
| 11 | Menores y compras | Medio | Informativo | Roblox gestiona controles parentales y límites de gasto en la plataforma; el juego no los salta. No hay presión de compra (sin temporizadores falsos ni avisos que culpen al jugador). |
| 13 | Recompensas del mapa (cofres, huevos, torre) | Bajo | Cumple | Todas son **gratis** y las valida el servidor (distancia, espera guardada en el perfil). Nada se vende por Robux ni depende de una compra. Sin presión ni cuentas atrás agresivas. Ver `docs/MAPA_FUNCIONES.md`. |
| 14 | Boosts de puntos | Medio | Cumple (decisión tuya) | Los boosts temporales son gratis para todos. Se **acumulan** con el pase de Monedas dobles; si quieres que no, quita una línea (ver `MAPA_FUNCIONES.md`, sección 3). No hay boost de pago nuevo. |
| 15 | Rankings | Bajo | Cumple | Solo nombres de usuario públicos y números (el nombre ya está moderado por Roblox); no se guarda otro dato. Escrituras limitadas y con reintentos para respetar los límites de DataStore. |
| 16 | Torre (parkour) y trampas | Bajo | Cumple (no infalible) | Anti-trampas en servidor (acceso solo a niveles desbloqueados, checkpoint en orden, tiempo mínimo por nivel, velocidad máxima, caídas). Ventajas pequeñas, gratuitas y limitadas (las temporales: espera de 10 min por nivel y 6 al día). Los obstáculos solo empujan: nada hace daño ni sustos. Sustituye al parkour en espiral. |
| 17 | Menú escondible | Bajo | Cumple | Solo cambia la visibilidad de la interfaz propia; no oculta avisos ni botones para salir (tren, torre). El servidor solo guarda un booleano. No recoge datos personales. |
| 19 | Interactivos gratuitos y tope diario | Bajo | Cumple | Los 13 interactivos son gratis y no venden nada. Los premios son fijos y pequeños, con espera por jugador y tope diario (2.500 monedas, 300 caramelos) decididos por el servidor. La pesca es una probabilidad gratuita (sin Robux ni objetos de valor), no se apuesta nada. Sin chat, sin enlaces, contenido apto para niños. |
| 12 | Nombre y miniaturas | Bajo | Pendiente | No uses nombres/imágenes de marcas, películas ni personajes famosos. "Pet Rush!" es genérico; comprueba que el nombre no esté ya en uso por algo con marca registrada. |

## Cuestionario de madurez (lo haces tú)

1. create.roblox.com → *Experiences* → tu experiencia → **Settings → Basic Info / Maturity** (el nombre del menú puede variar).
2. Responde con sinceridad: sin violencia, sin sangre, sin lenguaje fuerte, sin alcohol/tabaco/drogas, sin temas románticos,
   **sin juego de azar con dinero real** (los huevos usan monedas del juego, no Robux; aun así díselo claro si el cuestionario
   pregunta por "objetos aleatorios de pago": **responde con la realidad de tu versión publicada**).
3. Si publicas pases o productos, marca que la experiencia **tiene compras**; si usas aleatoriedad, indica que existe.
4. Guarda la clasificación resultante (debería ser apta para todas las edades, "All Ages") y repite el cuestionario si
   añades chat, enlaces, juego de azar o cualquier cambio de contenido.

## Antes de publicar (checklist de cumplimiento)

- [ ] Releída la guía de *objetos aleatorios de pago* ese día (create.roblox.com/docs/production/monetization/paid-random-items).
- [ ] Subidas y aprobadas las 6 canciones nuevas (`docs/MUSICA.md`) y anotado su ID en `ASSETS_LICENSES.md`.
- [ ] Probados en Play los premios del mapa y que ninguno se puede repetir saltándose la espera.
- [ ] Cada canción registrada en `ASSETS_LICENSES.md` con origen y licencia.
- [ ] Audios y modelos aprobados (Creator Hub → Assets → estado "Aprobado").
- [ ] Cuestionario de madurez rellenado y descripción de la experiencia honesta (qué se compra con Robux y qué no).
- [ ] Probado con una cuenta con DataStore real: la compra no se pierde si sales justo después.
- [ ] Si puedes, probado con una cuenta de un país con restricción de objetos aleatorios de pago (si no, confía en el aviso que muestra el juego y revisa el código `PaidRandomRestricted`).
