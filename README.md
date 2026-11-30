# El Laberinto Perdido

Videojuego 3D de aventura y exploración en **tercera persona**, desarrollado en **Godot 4.7** con **GDScript**. Alex, un explorador, queda atrapado en un antiguo laberinto de ruinas: debe reunir monedas y cristales, encontrar la llave, evitar las trampas y cruzar la puerta de salida antes de que se agoten los 5 minutos. Incluye un modo opcional **Ruinas Vivas** con un Guardián que patrulla y persigue al jugador, aguante al correr, ruido y braseros-refugio.

> El proyecto está construido con escenas y nodos reales, visibles y editables en Godot.
> No es una demostración de código ni depende de un ejecutable externo.

---

## 1. Cómo ejecutar

1. Abre Godot 4.7 (o una versión estable compatible de Godot 4).
2. Importa la carpeta del proyecto (`el-laberinto-perdido`) o abre `project.godot`.
3. Pulsa **F5** para ejecutar el juego. La escena principal es `scenes/main_menu.tscn`.

Para inspeccionar todos los nodos:

- Abre `scenes/game.tscn` para ver el nivel completo, jugador, cámara, coleccionables, peligros, puerta, HUD y menús.
- Abre `scenes/maze.tscn` para ver todas las paredes, suelo, antorchas, braseros, rocas, columnas, obeliscos y luces del laberinto.
- Abre `scenes/player.tscn` para ver el modelo completo de Alex construido con geometría 3D.

No se requiere descargar recursos, crear cuentas ni comprar paquetes. Todos los modelos, materiales, shaders y sonidos son procedurales o están incluidos en el proyecto.

### Ejecutable para Windows

También se generó una exportación lista para Windows (64 bits), con el PCK embebido en un único ejecutable:

- `Export/laberinto/ElLaberintoPerdido.exe`
- `Export/laberinto/ElLaberintoPerdido-Windows.zip` (incluye un archivo de controles)

Para jugarlo en Windows: descomprime el ZIP y ejecuta `ElLaberintoPerdido.exe`. El preset de exportación está en `export_presets.cfg`.

---

## 2. Controles

| Acción | Control |
|---|---|
| Avanzar | W |
| Retroceder | S |
| Moverse a la izquierda | A |
| Moverse a la derecha | D |
| Correr | Shift |
| Saltar | Espacio |
| Girar cámara | Mouse |
| Acercar / alejar cámara | Rueda del mouse |
| Interactuar | E |
| Pausar / reanudar | Esc |

Las acciones están configuradas en el **Input Map** de `project.godot` con códigos de tecla físicos.

En el modo **Ruinas Vivas**, correr consume aguante y genera ruido que atrae al Guardián; saltar y recibir daño también hacen ruido. El aguante se recupera caminando o parado.

---

## 3. Objetivo y reglas

- **Objetivo:** encontrar la llave antigua y abrir la puerta de salida del laberinto.
- **Monedas:** +10 puntos.
- **Cristales:** +50 puntos.
- **Llave:** +100 puntos y desbloquea la puerta.
- **Cruzar la puerta:** +250 puntos y bonus de 2 puntos por cada segundo restante.
- **Vidas:** Alex comienza con 3. Las trampas de pinchos quitan una vida y otorgan 1,6 s de invulnerabilidad.
- **Tiempo:** 5 minutos. Si llega a cero, se muestra la pantalla de derrota.
- **Victoria:** abrir la puerta con E y cruzarla.
- **Derrota:** quedarse sin vidas o sin tiempo.
- **Modos:** `Clásico` (el juego original) y `Ruinas Vivas` (supervivencia con Guardián, aguante y refugios). Se elige en Opciones.
- **Guardián:** patrulla los pasillos, oye el ruido, persigue al jugador si lo ve y quita una vida al alcance. Empieza en la esquina opuesta al jugador y respeta 2,5 s de gracia y una zona segura de 6 m junto al inicio.
- **Aguante:** 100 unidades; correr gasta 20/s, recuperar 12/s y, al agotarse, hay que recuperar 25 antes de volver a correr.
- **Refugios:** 3 braseros azules devuelven una vida cada uno (una vez por partida) y hacen que el Guardián pierda el rastro.

---

## 4. Estructura del proyecto

```text
el-laberinto-perdido/
├── project.godot
├── export_presets.cfg
├── icon.svg
├── README.md
├── scenes/
│   ├── main_menu.tscn
│   ├── game.tscn
│   ├── maze.tscn
│   ├── player.tscn
│   ├── coin.tscn
│   ├── crystal.tscn
│   ├── key.tscn
│   ├── hazard.tscn
│   ├── exit_door.tscn
│   ├── guardian.tscn
│   ├── sanctuary.tscn
│   ├── hud.tscn
│   ├── pause_menu.tscn
│   ├── game_over.tscn
│   └── victory.tscn
├── scripts/
│   ├── game_state.gd        (autoload: estado global y preferencias)
│   ├── sfx.gd               (autoload: sonidos sintetizados)
│   ├── game.gd              (orquestador del nivel)
│   ├── player.gd
│   ├── camera_rig.gd
│   ├── collectible.gd
│   ├── coin.gd
│   ├── crystal.gd
│   ├── key.gd
│   ├── hazard.gd
│   ├── exit_door.gd
│   ├── guardian.gd
│   ├── sanctuary.gd
│   ├── hud.gd
│   ├── lives_display.gd
│   ├── main_menu.gd
│   ├── menu_art.gd
│   ├── pause_menu.gd
│   ├── game_over.gd
│   ├── victory.gd
│   └── torch.gd
├── navigation/
│   └── maze_nav.tres        (malla de navegación horneada del laberinto)
├── shaders/
│   ├── stone_wall.gdshader
│   └── stone_floor.gdshader
├── themes/
│   └── ui_theme.tres
└── tools/
	└── selftest.tscn / selftest.gd
```

---

## 5. Escenas y responsabilidades

- **main_menu.tscn:** menú principal con Jugar, Instrucciones, Opciones y Salir. Incluye fondo animado, paneles modales, volumen, sensibilidad de cámara y calidad gráfica.
- **game.tscn:** nivel jugable completo. Contiene el laberinto instanciado, Alex, la cámara en tercera persona, coleccionables, peligros, puerta, HUD y pantallas de pausa/derrota/victoria.
- **maze.tscn:** escenario 3D con 107 cuerpos de pared, suelo, entrada con arco, cámara de salida, decoración y luces. Todos los nodos están escritos en la escena.
- **player.tscn:** Alex, un humanoide visible con cabeza, torso, brazos, piernas, sombrero, bufanda y mochila. Usa `CharacterBody3D`, cápsula de colisión y animación procedural.
- **coin.tscn / crystal.tscn / key.tscn:** objetos coleccionables con `Area3D`, giro, flotación, luz/emisión, sonido y efecto de recogida.
- **hazard.tscn:** trampa de pinchos con runa roja, luz pulsante y daño periódico seguro.
- **exit_door.tscn:** puerta cerrada con marco, paneles, runas, antorchas, detección de interacción y zona de salida.
- **guardian.tscn / guardian.gd:** enemigo con mallas primitivas, `NavigationAgent3D`, estados patrulla/investigación/persecución/búsqueda, detección por cono y línea de visión, oído, ataque con enfriamiento y luz que se enciende al perseguir.
- **sanctuary.tscn / sanctuary.gd:** braseros-refugio que devuelven una vida una vez y reinician al Guardián.
- **navigation/maze_nav.tres:** malla de navegación horneada una sola vez (566 vértices) sobre las 107 paredes y el suelo.
- **hud.tscn:** puntuación, vidas dibujadas por código, tiempo, monedas, cristales, llave, objetivo, controles, mensajes, aviso de interacción y flash de daño.
- **pause_menu.tscn / game_over.tscn / victory.tscn:** pantallas de pausa, derrota y victoria, funcionales y con botones de reinicio/menú.

---

## 6. Mecánicas implementadas

- **Tercera persona real:** Alex es visible y la cámara se coloca detrás y por encima.
- **Cámara orbital:** mouse para girar, límites de pitch, zoom con rueda, sensibilidad ajustable y seguimiento suave.
- **Colisión de cámara:** `SpringArm3D` con forma esférica, más un sistema que desplaza suavemente la cámara hacia la dirección libre más cercana cuando queda atrapada contra una pared.
- **Movimiento relativo a la cámara:** WASD calcula la dirección usando la orientación de la cámara; Alex gira suavemente hacia el movimiento.
- **Caminar, correr, saltar, gravedad y colisiones.**
- **Animación procedural:** balanceo de brazos y piernas, respiración en reposo, pose de salto y rebote al caminar.
- **Laberinto conectado:** generado con backtracking, con bucles adicionales, entrada, salida, pasillos, bifurcaciones y callejones sin salida. La geometría está horneada en `maze.tscn` para poder verla y editarla.
- **Recolección:** monedas, cristales y llave con `Area3D`, incremento de puntuación y mensajes.
- **Sistema de vidas:** 3 vidas, invulnerabilidad temporal, parpadeo del personaje, flash rojo en pantalla y Game Over.
- **Temporizador:** 5 minutos, aviso visual en rojo al quedar 60 segundos, derrota por tiempo.
- **Puerta con llave:** E para intentar abrir. Sin llave muestra un mensaje; con llave se abren los paneles con una animación y se activa la luz verde.
- **Victoria y derrota:** pantallas con estadísticas finales, bonus por tiempo y botones para reintentar o volver al menú.
- **Pausa real:** Esc detiene el árbol de escena; el menú de pausa funciona con `process_mode = ALWAYS`.
- **HUD completo** y temas visuales coherentes con la ambientación.
- **Modo Ruinas Vivas:** Guardián con navegación real por los pasillos, cono de visión de 100° y 11 m, oído, pérdida de rastro, ataque con enfriamiento y zonas seguras para evitar muertes injustas al empezar.
- **Aguante y ruido:** correr consume aguante y hace ruido; caminar es silencioso pero más lento que el Guardián (4,3 vs 5,2 m/s), y correr es más rápido (7,2 m/s) pero limitado por el aguante.
- **Refugios:** los braseros azules curan una vida una vez y reinician la IA del Guardián.
- **Feedback de tensión:** barra de aguante, aviso "¡EL GUARDIÁN TE PERSIGUE!", viñeta roja proporcional a la cercanía y latidos cada vez más rápidos.
- **Audio sintetizado:** moneda, cristal, llave, salto, daño, puerta, victoria, derrota, clics de menú, pasos, agotamiento, latidos y sonidos 3D del Guardián. Sin archivos de audio externos.

---

## 7. Arquitectura

- `GameState` (autoload) centraliza puntuación, vidas, monedas, cristales, llave, tiempo, aguante, modo de juego y preferencias, y emite señales (`stamina_changed`, `guardian_alert_changed`, etc.) para desacoplar la UI del gameplay.
- `Game` hornea la navegación desde el recurso `maze_nav.tres`, conecta el ruido del jugador con el Guardián y desactiva todos los sistemas de supervivencia en el modo Clásico.
- `Sfx` (autoload) genera y reproduce varios efectos de sonido con `AudioStreamWAV`.
- `Game` conecta las señales de jugador, puerta, menús y `GameState`; administra el temporizador y las pantallas finales.
- Los coleccionables comparten la clase base `Collectible`, evitando duplicación.
- Los menús y pantallas se comunican mediante señales propias.
- Se usan grupos (`player`, `collectibles`, `exit_door`, `hud`), capas de física (Mundo = 1, Jugador = 2, Coleccionables = 3), escenas instanciadas y recursos de tema compartidos.

---

## 8. Cómo probar el proyecto

### Prueba automática incluida

Abre `tools/selftest.tscn` en Godot y pulsa **F6**, o ejecuta desde una terminal:

```bash
godot --headless --path . res://tools/selftest.tscn
```

El autotest comprueba 50 puntos: acciones del Input Map, teclas, cámara en tercera persona, movimiento, monedas, cristales, llave, bloqueo de puerta sin llave, apertura con llave, daño, invulnerabilidad, pausa, victoria, temporizador, derrota, opciones del menú, aguante/agotamiento/alerta y creación del Guardián en modo Ruinas Vivas. Resultado esperado:

```text
SELFTEST: 50 comprobaciones, 0 fallos
```

### Prueba manual sugerida

1. Abre el proyecto y ejecuta con F5.
2. Comprueba que el menú principal muestra Jugar, Instrucciones, Opciones y Salir.
3. Abre Instrucciones y Opciones; modifica volumen, sensibilidad y calidad.
4. Pulsa Jugar.
5. Verifica que Alex se ve completo en tercera persona y que la cámara sigue con suavidad.
6. Camina, corre y salta; gira la cámara con el mouse y prueba la rueda.
7. Acércate a una moneda y a un cristal; comprueba puntuación y mensajes.
8. Entra en una trampa: pierde una vida, aparece el flash rojo y el personaje parpadea.
9. Intenta abrir la puerta sin llave: debe mostrar el mensaje de puerta sellada.
10. Encuentra la llave, observa el mensaje y el HUD actualizado.
11. Abre la puerta con E y cruza para ver la pantalla de victoria.
12. Prueba Esc durante la partida y los botones Continuar, Reiniciar y Menú principal.
13. Deja que el tiempo llegue a cero o pierde las 3 vidas para ver Game Over y reiniciar.
14. En Opciones, alterna entre Clásico y Ruinas Vivas: comprueba que el Guardián solo aparece en Ruinas Vivas, que Shift consume aguante y genera ruido, y que un brasero azul te devuelve una vida una sola vez.

---

## 9. Recursos y licencias

- **Modelos, decoración y efectos:** creados con mallas primitivas de Godot y composición manual en las escenas.
- **Texturas:** no se usan imágenes externas. Las superficies de piedra y suelo usan shaders procedurales incluidos en `shaders/`.
- **Sonido:** efectos sintetizados en tiempo de ejecución por `scripts/sfx.gd`; no se distribuyen archivos de audio de terceros.
- **Interfaz:** construida con controles de Godot, `StyleBoxFlat` y un tema compartido.
- **Icono:** `icon.svg` es el icono base incluido con Godot.
- **Licencias de terceros:** no hay recursos pagos ni descargas manuales obligatorias.

---

## 10. Funcionalidades terminadas

- Proyecto Godot 4 abrible y ejecutable directamente.
- Menú principal, instrucciones, opciones y salida.
- Cámara en tercera persona con seguimiento, rotación, zoom, sensibilidad y colisión.
- Alex visible con movimiento, carrera, salto, gravedad, colisiones y animación procedural.
- Laberinto 3D amplio con entrada, salida, decoración, iluminación, sombras, niebla y antorchas.
- Monedas, cristales y llave recolectables con puntuación y efectos.
- Trampas con daño, invulnerabilidad, vidas y Game Over.
- Temporizador de 5 minutos con derrota por tiempo.
- Puerta bloqueada por llave, apertura animada y condición de victoria.
- Puntuación en tiempo real, bonus de salida y bonus por tiempo.
- HUD completo y legible.
- Pausa real con reinicio y regreso al menú.
- Pantallas de victoria y derrota con estadísticas y botones funcionales.
- Modo Ruinas Vivas con Guardián navegando por el laberinto, visión, oído, persecución y ataque.
- Aguante al correr, ruido, braseros-refugio y feedback visual/sonoro de peligro.
- Modo Clásico seleccionable para jugar sin Guardián ni aguante.
- Señales, grupos, capas físicas, escenas modulares y autoloads.
- Pruebas automáticas y manuales.

---

## 11. Limitaciones

- Las animaciones son procedurales (rotación de brazos/piernas y rebote), no se usan animaciones esqueléticas importadas.
- Hay un único nivel, tal como se solicitó.
- La música ambiental no está incluida; sí hay efectos de sonido sintetizados.
- No hay sistema de guardado de partida; solo se guardan las preferencias de audio, control, gráficos y modo de juego.
- No hay combate ni armas: al Guardián solo se le puede evitar, huir o perderlo, no se le puede atacar.
- La malla de navegación (`navigation/maze_nav.tres`) está horneada para este laberinto fijo; si se rediseña el mapa hay que volver a hornearla.
