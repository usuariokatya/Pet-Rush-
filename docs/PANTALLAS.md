# Dónde está cada pantalla (Studio Play)

No hay atajos de teclado: todo se abre con los **botones de la fila de abajo a la izquierda**
(en móvil pasan a una segunda fila). Cada ventana se cierra con la **X** roja de su esquina.

| Pantalla | Cómo se abre | Qué hay dentro |
|---|---|---|
| Tienda | botón **🛒 Tienda** | pestañas **🥚 Huevos**, **⚡ Mejoras**, **🗺 Zonas** y **💎 Robux**; en los huevos, botón **Info** con las probabilidades |
| Mascotas | botón **🐾 Mascotas** | tus mascotas, nivel, bonus y equipar |
| Diario | botón **🎁 Diario** | evento navideño, regalo diario (7 días), ruleta gratis, misiones de hoy y logros |
| Colección | botón **📖 Colección** | pokédex de mascotas |
| Ajustes | botón **⚙ Ajustes** | música, volumen, calidad de nieve, cosméticos |
| Música | botón de **abajo a la derecha** | silencia/activa; dice "pendiente" mientras no haya canciones |
| Evento | etiqueta de arriba del HUD | cuenta atrás de Navidad (1–25 de diciembre) |

## Si no ves nada de esto

Mira la ventana **Output** de Studio al pulsar Play. Debes ver estas líneas:

```
[PetRush] servidor: Engagement listo
[PetRush] cliente: DailyPanel listo
[PetRush] Cliente listo (version hito3-contenido)
```

- Si **no aparece** "version hito3-contenido", estás abriendo un `.rbxl` o un lugar antiguo: abre
  `PetRush-Navidad-2.0.0-h3-contenido-v3.rbxl` (File → Open from File…), no un lugar guardado antes.
- Si aparece `ERROR al iniciar X`, copia esa línea: dice qué módulo falla y por qué.
- La música **no suena todavía** a propósito: no hay IDs (ver `docs/MUSICA.md`).
