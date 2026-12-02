# El Laberinto Perdido

**Cacería de fantasmas 3D** en un laberinto de ruinas, desarrollada en **Godot 4.7** con **GDScript**. Alex queda atrapado en el Laberinto Perdido: debe recoger **40 de los 150 orbes** para que aparezca la llave antigua, abrir la puerta y escapar antes de que se agote el tiempo. Cuatro fantasmas recorren los pasillos: no quitan vidas, pero **drenan la energía**, empujan al jugador y le aplican efectos distintos: escalofrío, destierro, eco o vértigo. Los **cristales de poder** conceden 8 segundos para perseguirlos y dispersarlos. Mientras tanto, las ruinas desatan **apagones, lunas de sangre, niebla, terremotos, tormentas y escarcha**: el terremoto frena el avance, los rayos de la tormenta pueden quitar una vida y la luna de sangre invoca fantasmas extra más rápidos.

Hay un **único modo de juego**. Se puede alternar entre **tercera y primera persona** con `V`, usar la **linterna** con `F` y orientarte por el laberinto sin minimapa: el HUD solo muestra la energía, los objetivos, los efectos y el indicador de fantasmas.

> El proyecto está construido con escenas y nodos reales, visibles y editables en Godot.
> No es una demostración de código ni depende de un ejecutable externo.

---

## 1. Cómo ejecutar

1. Abre Godot 4.7 (o una versión estable compatible de Godot 4).
2. Importa la carpeta del proyecto (`el-laberinto-perdido`) o abre `project.godot`.
3. Pulsa **F5** para ejecutar el juego. La escena principal es `scenes/main_menu.tscn`.

Para inspeccionar todos los nodos:

- Abre `scenes/game.tscn` para ver el nivel completo: jugador, cámara, campo de orbes, fantasmas, cristales, trampas, puerta, atmósfera, HUD y menús.
- Abre `scenes/maze.tscn` para ver todas las paredes, suelo, antorchas, braseros, rocas, columnas, obeliscos y luces del laberinto.
- Abre `scenes/player.tscn` para ver el modelo completo de Alex construido con geometría 3D.
- Abre `scenes/ghost.tscn` para ver el fantasma base con su malla, shader, luz y partículas.

No se requiere descargar recursos, crear cuentas ni comprar paquetes. Todos los modelos, materiales, shaders, música y sonidos son procedurales o están incluidos en el proyecto.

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
| Primera / tercera persona | V |
| Linterna | F |
| Interactuar / abrir puerta | E |
| Pausar / reanudar | Esc |

Las acciones están configuradas en el **Input Map** de `project.godot` con códigos de tecla físicos. La preferencia de cámara y el estado de la linterna se guardan entre partidas.

---

## 3. Objetivo y reglas

- **Objetivo:** recoger orbes hasta desbloquear la llave, encontrarla, abrir la puerta de salida con `E` y cruzarla.
- **Orbes:** 150 repartidos por las celdas del laberinto; +10 puntos cada uno.
- **Llave:** aparece al recoger **40 orbes**; +100 puntos y desbloquea la puerta.
- **Cristales de poder:** +50 puntos; activan **8 segundos de poder** y reaparecen a los 22 segundos. Con el poder activo, los fantasmas huyen y pueden ser dispersados por +75 puntos.
- **Cruzar la puerta:** +250 puntos y bonus de 2 puntos por cada segundo restante.
- **Energía:** barra siempre visible en la parte inferior central. Correr consume energía; caminar o quedarse quieto la recupera. Los fantasmas drenan energía al tocarte y aplican su propio efecto (escalofrío, destierro, eco o vértigo). Al agotarse hay que recuperar 25 unidades antes de volver a correr; el sprint no se reactiva solo, hay que soltar y volver a pulsar la tecla.
- **Vidas:** Alex comienza con 3. **Solo las trampas y los rayos de la tormenta** quitan una vida y otorgan 1,6 s de invulnerabilidad. Los fantasmas nunca quitan vidas.
- **Tiempo:** 420 segundos (7 minutos). Si llega a cero, se muestra la pantalla de derrota.
- **Victoria:** abrir la puerta y cruzarla.
- **Derrota:** quedarse sin vidas o sin tiempo.
- **Trampas:** 4 pinchos fijos, 3 pinchos pulsantes con aviso ámbar, 3 cuchillos oscilantes que empujan y 3 rayos centinela con telegrafía. La mayoría cubre la ruta principal entre el inicio, la llave y la salida.
- **Eventos sobrenaturales:** cada 30–45 segundos se anuncia un evento durante **3 segundos** y después se aplica durante **18–22 segundos**. Nunca se solapan dos eventos distintos. Si ya hay dos efectos activos, el nuevo sustituye al más antiguo. Al terminar, la iluminación, los fantasmas y la velocidad vuelven a la normalidad.
- **Fantasmas:** cuatro personalidades (vigilante, emboscador, errante y veloz) usan `NavigationAgent3D` para patrullar, perseguir y huir. No colisionan con el jugador. Cada fantasma aplica un efecto distinto al tocarte (escalofrío, destierro, eco o vértigo), desaparece tras el golpe y reaparece lejos para que puedas escapar. Con poder activo huyen y, si los alcanzas, se dispersan y reaparecen a los 7 segundos. Durante la **luna de sangre** se añaden 2 fantasmas y todos se mueven más rápido.

---

## 4. Eventos de la cacería

El `HauntManager` es el director de eventos. Anuncia cada evento con un presagio y lo aplica después a través de `EffectManager` y `AtmosphereController`:

| Evento | Duración | Efecto |
|---|---|---|
| **Apagón** | 18 s | Las antorchas se apagan y la oscuridad cubre los pasillos. |
| **Luna de sangre** | 22 s | El cielo se tiñe de rojo; aparecen 2 fantasmas extra y todos se mueven un 35 % más rápido. Al acabar, los extra desaparecen y las velocidades se restauran. |
| **Niebla** | 20 s | Una niebla espesa reduce la visibilidad. |
| **Terremoto** | 20 s | La cámara tiembla y el jugador avanza mucho más lento (40 % de su velocidad). |
| **Tormenta** | 22 s | Relámpagos y truenos. Cada rayo marca su zona con un aro de luz antes de caer y quita una vida a quien siga dentro del aro. |
| **Escarcha** | 18 s | El aire se congela y el vaho cubre la vista. |

La opción **Reducir destellos** suaviza luces y flashes; **Reducir temblores** limita la sacudida de cámara. La niebla se mantiene incluso en calidad Baja porque forma parte de los eventos.

---

## 5. Estructura del proyecto

```text
el-laberinto-perdido/
├── project.godot
├── export_presets.cfg
├── default_bus_layout.tres   (buses Master, Music y SFX)
├── icon.svg
├── README.md
├── scenes/
│   ├── main_menu.tscn
│   ├── game.tscn
│   ├── maze.tscn
│   ├── player.tscn
│   ├── ghost.tscn
│   ├── crystal.tscn
│   ├── key.tscn
│   ├── hazard.tscn
│   ├── traps/
│   │   ├── timed_spikes.tscn
│   │   ├── swinging_blade.tscn
│   │   └── pulse_beam.tscn
│   ├── haunt/
│   │   └── haunt_manager.tscn
│   ├── exit_door.tscn
│   ├── hud.tscn
│   ├── pause_menu.tscn
│   ├── game_over.tscn
│   └── victory.tscn
├── scripts/
│   ├── game_state.gd         (autoload: estado global y preferencias)
│   ├── effect_manager.gd     (autoload: efectos temporales del HUD/música)
│   ├── music.gd              (autoload: temas procedurales y fundidos)
│   ├── sfx.gd                (autoload: sonidos sintetizados)
│   ├── game.gd               (orquestador del nivel)
│   ├── player.gd
│   ├── camera_rig.gd
│   ├── ghost.gd
│   ├── ghost_director.gd
│   ├── orb_field.gd
│   ├── atmosphere_controller.gd
│   ├── haunt_manager.gd
│   ├── collectible.gd
│   ├── crystal.gd
│   ├── key.gd
│   ├── hazard.gd
│   ├── trap.gd               (base de trampas dinámicas)
│   ├── timed_spikes.gd
│   ├── swinging_blade.gd
│   ├── pulse_beam.gd
│   ├── exit_door.gd
│   ├── hud.gd
│   ├── maze_map.gd           (geometría de celdas/muros compartida)
│   ├── lives_display.gd
│   ├── main_menu.gd
│   ├── menu_art.gd
│   ├── pause_menu.gd
│   ├── game_over.gd
│   ├── victory.gd
│   └── torch.gd
├── navigation/
│   └── maze_nav.tres         (malla de navegación horneada del laberinto)
├── shaders/
│   ├── stone_wall.gdshader
│   ├── stone_floor.gdshader
│   ├── ghost.gdshader
│   └── screen_effect.gdshader
├── themes/
│   └── ui_theme.tres
├── assets/
│   └── music/                (opcional: temas .ogg para sustituir los procedurales)
└── tools/
	├── selftest.tscn / selftest.gd
	└── capture.tscn / capture.gd
```

---

## 6. Escenas y responsabilidades

- **main_menu.tscn:** menú principal con Jugar, Instrucciones, Opciones y Salir. Incluye fondo animado, paneles modales, volumen, sensibilidad de cámara, calidad gráfica y accesibilidad (reducir destellos/temblores).
- **game.tscn:** nivel jugable completo. Contiene el laberinto instanciado, Alex, la cámara, el campo de orbes, los 4 fantasmas, los cristales, las trampas, la puerta, la atmósfera, el HUD y las pantallas de pausa/derrota/victoria.
- **maze.tscn:** escenario 3D con 107 cuerpos de pared, suelo, entrada con arco, cámara de salida, decoración y luces. Todos los nodos están escritos en la escena.
- **player.tscn:** Alex, un humanoide visible con cabeza, torso, brazos, piernas, sombrero, bufanda y mochila. Usa `CharacterBody3D`, cápsula de colisión y animación procedural.
- **ghost.tscn:** fantasma con `CharacterBody3D`, `NavigationAgent3D`, malla procedural, shader de fantasmas, luz propia y `GPUParticles3D` de estela. Cuatro instancias con nombre, color, personalidad, velocidad y radio de persecución propios.
- **crystal.tscn / key.tscn:** cristal de poder y llave antigua con `Area3D`, giro, flotación, emisión y sonido; la llave permanece oculta hasta reunir 40 orbes y, al revelarse, aparece en una celda lejana a la puerta de salida.
- **hazard.tscn:** trampa fija de pinchos con runa roja, luz pulsante y daño periódico seguro.
- **traps/timed_spikes.tscn:** pinchos que se retraen, avisan con una runa ámbar y suben durante un intervalo letal.
- **traps/swinging_blade.tscn:** cuchillo pendular con cadena, guiño de luz y colisión que sigue la hoja.
- **traps/pulse_beam.tscn:** rayo centinela con línea de aviso, descarga roja y emisor/receptor; la rotación Y define la dirección.
- **haunt/haunt_manager.tscn:** director de los 6 eventos, con aviso de 3 segundos, duraciones de 18–22 segundos, pausa entre eventos y sin solapamientos.
- **exit_door.tscn:** puerta cerrada con marco, paneles, runas, antorchas, detección de interacción y zona de salida.
- **hud.tscn:** energía, puntuación, orbes, cristales, llave, tiempo, objetivo, efectos activos, indicador de fantasmas, controles, mensajes, aviso de interacción y overlay del shader de pantalla. No incluye minimapa: el laberinto debe recorrerse y memorizarse.
- **pause_menu.tscn / game_over.tscn / victory.tscn:** pantallas de pausa, derrota y victoria, funcionales y con botones de reinicio/menú.
- **navigation/maze_nav.tres:** malla de navegación horneada una sola vez sobre las paredes y el suelo del laberinto fijo.

---

## 7. Mecánicas implementadas

- **Dos cámaras:** tercera persona orbital con colisión y primera persona con transición suave. `V` alterna y la preferencia se guarda. FOV de primera persona: 80. Pitch limitado a ±80°.
- **Cámara orbital:** mouse para girar, zoom con rueda, sensibilidad ajustable y seguimiento suave. `SpringArm3D` con corrección contra paredes.
- **Movimiento relativo a la cámara:** WASD calcula la dirección con la orientación de la cámara; Alex gira suavemente hacia el movimiento.
- **Caminar, correr, saltar, gravedad y colisiones.**
- **Animación procedural:** balanceo de brazos y piernas, respiración en reposo, pose de salto y rebote al caminar.
- **Linterna:** foco `SpotLight3D` sobre la cámara, con `F` y sonido propio. Funciona en ambas cámaras.
- **Laberinto conectado:** geometría horneada en `maze.tscn`, con entrada, salida, pasillos, bifurcaciones y callejones sin salida. La navegación usa `navigation/maze_nav.tres`.
- **150 orbes:** dibujados con un solo `MultiMeshInstance3D`; la recogida se resuelve por distancia al jugador para no crear 150 áreas. Burst de partículas y sonido al recoger.
- **Llave a los 40 orbes:** permanece oculta hasta reunir 40 y se revela con una animación en una celda a **≥26 m de la puerta** y **≥10 m del jugador**, para que nunca aparezca junto a la salida.
- **Cristales de poder:** activan el efecto `power` durante 8 segundos, hacen huir a los fantasmas y reaparecen a los 22 segundos.
- **Cuatro fantasmas:** personalidades vigilante, emboscador, errante y veloz; patrullan celdas alcanzables, persiguen dentro de su radio, huyen con el poder y se dispersan al ser alcanzados. Cada uno aplica un efecto distinto al golpear (escalofrío, destierro, eco o vértigo), desaparece tras el impacto y reaparece lejos del jugador a los 7 segundos.
- **Energía:** barra grande y siempre visible, con estados verde/amarillo/rojo, parpadeo al agotarse y texto `AGOTADO`. Los fantasmas drenan energía y empujan; las trampas y los rayos quitan vidas. El sprint exige soltar y volver a pulsar tras agotar la energía.
- **HUD de efectos:** muestra hasta dos efectos activos con su nombre, color y tiempo restante.
- **Sin minimapa:** el HUD no revela la planta del laberinto; hay que explorar y recordar el recorrido.
- **Indicador de fantasmas:** aviso de proximidad y latidos cuando un fantasma se acerca.
- **Efectos de los fantasmas:** cada fantasma aplica un efecto distinto además de drenar energía: Celeste causa **escalofrío** (lentitud temporal), Brasa causa **destierro** (teletransporta al jugador a una celda lejana), Eco causa **eco** (invierte los controles) y Velo causa **vértigo** (lentitud y sacudida). Tras golpear, el fantasma se desvanece y reaparece en una celda lejana del jugador.
- **Shader de pantalla:** viñeta, pulso de poder, escarcha, marea de sangre, destellos y distorsión, compartido por ambas cámaras.
- **Trampas dinámicas:** pinchos pulsantes, cuchillos oscilantes y rayos centinela con telegrafía, daño, empuje e invulnerabilidad.
- **6 eventos ambientales:** apagón, luna de sangre, niebla, terremoto, tormenta y escarcha, con aviso previo, duraciones de 18–22 s y sin solapamientos. El terremoto ralentiza al jugador, la tormenta lanza rayos con aviso en forma de aro y la luna de sangre añade fantasmas extra más rápidos.
- **Audio:** buses `Music` y `SFX`; 7 temas musicales procedurales (menú, exploración, persecución, poder, evento, victoria y derrota) con prioridades y fundidos. Los efectos de trampas y golpes de fantasmas se reproducen con **volumen reducido** (−12 a −15 dB) para no saturar la partida. Se pueden sustituir por archivos `.ogg` en `assets/music/`.
- **Calidad gráfica:** Bajo, Medio y Alto. Ajusta glow, SSAO, sombras, MSAA, partículas y densidad de la malla de orbes. Objetivo: 60 FPS en Medio.
- **Accesibilidad:** reducir destellos y reducir temblores, aplicados a cámara, shaders y atmósfera.
- **Victoria y derrota:** pantallas con estadísticas finales (orbes, cristales, fantasmas, llave), bonus por tiempo y botones para reintentar o volver al menú.
- **Pausa real:** Esc detiene el árbol de escena; el menú de pausa funciona con `process_mode = ALWAYS`.

---

## 8. Arquitectura

- `GameState` (autoload) centraliza puntuación, vidas, orbes, cristales, fantasmas comidos, llave, tiempo, energía, cámara y preferencias. Emite señales (`orbs_changed`, `stamina_changed`, `ghost_alert_changed`, `camera_changed`, etc.) para desacoplar la UI del gameplay.
- `EffectManager` (autoload) mantiene como máximo dos efectos temporales, con etiquetas, colores y señales. Los eventos del laberinto y los cristales de poder pasan por él.
- `Music` (autoload) genera temas procedurales en bucle y respeta prioridades (derrota/victoria > evento > poder > persecución > exploración > menú). Los cambios se funden suavemente.
- `Sfx` (autoload) genera y reproduce efectos de sonido con `AudioStreamWAV`, con reproductores 2D/3D y apagado limpio.
- `Game` orquesta el nivel: conecta jugador, HUD, cámara, fantasmas, orbes, trampas, puerta, atmósfera y eventos; administra el temporizador y las pantallas finales.
- `GhostDirector` calcula la amenaza, actualiza el HUD, decide el tema musical y aplica la calidad a los fantasmas.
- `AtmosphereController` centraliza sol, niebla, antorchas y transiciones de ambiente para los eventos; durante la tormenta genera rayos con aro de aviso, daño e iluminación.
- `Trap` centraliza detección, enfriamiento, empujón y helpers visuales; `TimedSpikes`, `SwingingBlade` y `PulseBeam` solo definen su ciclo y su telegrafía.
- `MazeMap` comparte la geometría de celdas y muros entre el campo de orbes y los fantasmas.
- Los coleccionables comparten la clase base `Collectible`, evitando duplicación.
- Los menús y pantallas se comunican mediante señales propias.
- Se usan grupos (`player`, `ghosts`, `collectibles`, `exit_door`, `hud`, `torches`), capas de física (Mundo = 1, Jugador = 2, Coleccionables = 3, Fantasmas = 4), escenas instanciadas y recursos de tema compartidos.

---

## 9. Cómo probar el proyecto

### Prueba automática incluida

Abre `tools/selftest.tscn` en Godot y pulsa **F6**, o ejecuta desde una terminal:

```bash
godot --headless --path . res://tools/selftest.tscn
```

El autotest comprueba **152 puntos**: estado global, señales, efectos temporales, audio y prioridades musicales, volúmenes reducidos de trampas y fantasmas, acciones del Input Map y teclas, menú y opciones, carga y estructura de la escena, HUD (energía verde/amarilla/roja/`AGOTADO`, parpadeo y no solapamiento a 1280×720), campo de 150 orbes, fantasmas (personalidades, navegación, cuatro efectos distintos, desaparición tras golpe, reaparición lejana y devoración), llave oculta hasta los 40 orbes y revelada lejos de la puerta, cámara en tercera/primera persona, linterna, ausencia de minimapa, trampas, efectos de destierro, terremoto y sprint, rayos de tormenta con daño, luna de sangre con fantasmas extra y velocidades restauradas, eventos sin solape y con duración ampliada, calidad gráfica y atmósfera. Resultado esperado:

```text
SELFTEST: 152 comprobaciones, 0 fallos
```

### Capturas visuales

`tools/capture.tscn` ejecuta el nivel y guarda capturas de spawn, centro del laberinto, primera persona, linterna, poder, niebla, luna de sangre y estados de energía. Es una herramienta de verificación, no forma parte del juego:

```bash
godot --path . res://tools/capture.tscn -- --size=1280x720 --out=user://capturas
```

### Prueba manual sugerida

1. Abre el proyecto y ejecuta con F5.
2. Comprueba que el menú principal muestra Jugar, Instrucciones, Opciones y Salir.
3. Abre Instrucciones y Opciones; modifica volumen, sensibilidad, calidad y accesibilidad.
4. Pulsa Jugar.
5. Verifica que Alex se ve completo en tercera persona y que la cámara sigue con suavidad.
6. Camina, corre y salta; gira la cámara con el mouse y prueba la rueda.
7. Pulsa `V` para entrar en primera persona y `F` para encender la linterna.
8. Recoge orbes y observa la barra de energía al correr; comprueba los estados amarillo, rojo y `AGOTADO`.
9. Deja que un fantasma te toque: debe drenar energía y aplicarte su efecto, sin quitarte vidas (los rayos de la tormenta sí pueden).
10. Recoge un cristal de poder y persigue a los fantasmas; comprueba la huida, la dispersión y los puntos.
11. Sigue recogiendo hasta 40 orbes y localiza la llave revelada: debe aparecer lejos de la puerta de salida.
12. Espera un evento: verás el presagio de 3 segundos y luego el efecto, que dura bastante más. Comprueba que no se solapan; en la tormenta, aléjate del aro de luz antes de que caiga el rayo.
13. Corre hasta agotar la energía: el sprint no debe reactivarse solo al recuperarte; suelta y vuelve a pulsar Shift.
14. Entra en una trampa: pierde una vida, aparece el flash rojo y el personaje parpadea.
15. Intenta abrir la puerta sin llave y después con llave; ábrela con `E` y cruza para ver la victoria.
16. Prueba Esc durante la partida y los botones Continuar, Reiniciar y Menú principal.
17. Deja que el tiempo llegue a cero o pierde las 3 vidas para ver Game Over y reiniciar.
18. En Opciones, cambia la calidad entre Bajo, Medio y Alto y activa las opciones de accesibilidad.

---

## 10. Recursos y licencias

- **Modelos, decoración y efectos:** creados con mallas primitivas de Godot y composición manual en las escenas.
- **Texturas:** no se usan imágenes externas. Las superficies de piedra y suelo usan shaders procedurales incluidos en `shaders/`.
- **Sonido:** efectos sintetizados en tiempo de ejecución por `scripts/sfx.gd`; la música es procedural por defecto y se puede sustituir por `.ogg` propios en `assets/music/`.
- **Interfaz:** construida con controles de Godot, `StyleBoxFlat` y un tema compartido.
- **Icono:** `icon.svg` es el icono base incluido con Godot.
- **Licencias de terceros:** no hay recursos pagos ni descargas manuales obligatorias.

---

## 11. Funcionalidades terminadas

- Proyecto Godot 4 abrible y ejecutable directamente.
- Menú principal, instrucciones, opciones, accesibilidad y salida.
- Modo único de cacería de fantasmas, sin selectores de modo antiguos.
- Cámara en tercera persona con seguimiento, rotación, zoom, sensibilidad y colisión.
- Primera persona con transición suave, FOV 80, pitch ±80° y preferencia guardada.
- Linterna con `F` en ambas cámaras.
- Alex visible con movimiento, carrera, salto, gravedad, colisiones y animación procedural.
- Laberinto 3D amplio con entrada, salida, decoración, iluminación, sombras, niebla y antorchas.
- 150 orbes con `MultiMeshInstance3D`, llave a los 40 orbes que aparece lejos de la salida, cristales de poder y puntuación.
- Cuatro fantasmas con navegación, personalidades, estados de patrulla/persecución/huida/dispersión, shader y partículas; efectos de escalofrío, destierro, eco y vértigo.
- Energía siempre visible con estados de color, parpadeo y `AGOTADO`; drenaje por fantasmas, empuje y sprint que exige soltar la tecla tras agotarse.
- Trampas fijas y dinámicas (pinchos pulsantes, cuchillos oscilantes y rayos centinela) con aviso, daño, invulnerabilidad, vidas y Game Over.
- Seis eventos ambientales con aviso, duración ampliada y sin solapamientos: terremoto que ralentiza, tormenta con rayos avisados por aros y luna de sangre con fantasmas extra más rápidos.
- `EffectManager` con máximo dos efectos, HUD de efectos y prioridades musicales.
- Sin minimapa; solo el indicador de fantasmas para mantener la orientación por exploración.
- Shader de pantalla compartido por ambas cámaras y shader de fantasmas.
- Audio con buses `Music` y `SFX`, 7 temas procedurales, fundidos y soporte `.ogg`.
- Calidad Bajo/Medio/Alto y opciones de reducción de destellos y temblores.
- Temporizador de 7 minutos con derrota por tiempo.
- Puerta bloqueada por llave, apertura animada y condición de victoria.
- Puntuación en tiempo real, bonus de salida y bonus por tiempo.
- HUD completo y legible, validado a 1280×720 y 1920×1080.
- Pausa real con reinicio y regreso al menú.
- Pantallas de victoria y derrota con estadísticas y botones funcionales.
- Señales, grupos, capas físicas, escenas modulares y autoloads.
- Pruebas automáticas (152 comprobaciones) y herramienta de capturas.

---

## 12. Limitaciones

- Las animaciones son procedurales (rotación de brazos/piernas y rebote), no se usan animaciones esqueléticas importadas.
- Hay un único nivel y un único modo, tal como se solicitó.
- La música es procedural por defecto; para usar pistas propias hay que añadir archivos `.ogg` en `assets/music/`.
- No hay sistema de guardado de partida; solo se guardan las preferencias de audio, control, cámara, linterna, gráficos y accesibilidad.
- No hay combate: los fantasmas solo se dispersan temporalmente con el poder de los cristales.
- La malla de navegación (`navigation/maze_nav.tres`) está horneada para este laberinto fijo; si se rediseña el mapa hay que volver a hornearla.
