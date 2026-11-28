# DECISIONES

Registro con fecha de cada cosa decidida o asumida. Lo que está acá manda sobre cualquier otra cosa de los docs.

Cómo se anota:

- **Decidido:** lo eligió el grupo.
- **Asumido:** nadie lo eligió, se asumió para poder seguir. Se puede cambiar sin drama.
- Si alguien (persona o Claude Code) cambia o asume algo, agrega una línea nueva con la fecha. No se borran las viejas: se marcan como reemplazadas.

---

## 2026-11-28 — Diseño inicial (chat de diseño con Claude)

### Decidido

- **Jugadores:** 2 vs 2 humanos, cada equipo con un arquero IA. Máximo 4 humanos: hasta 4 joysticks, o 3 joysticks + 1 teclado.
- **Habilidades:** fútbol con habilidades, 1 por personaje, con cooldown, sacada de su kit de TalinortIA.
- **Cancha:** cerrada, con paredes que rebotan. La pelota nunca sale.
- **Cámara:** desde arriba en 3/4, mostrando toda la cancha, como en TalinortIA.
- **Arqueros:** uno distinto por equipo: Capitán Champaka y General Pipo. Son fijos de arqueros, no juegan de campo.
- **Jugadores de campo:** Tali, Mercenario Croco, Agucci y Maestro Uwey y Stewie.
- **Personajes repetidos:** dos jugadores pueden elegir el mismo personaje; se distinguen por el color del jugador.
- **Stats:** distintos por personaje, pero sutiles. Lo que más los diferencia son las habilidades.
- **Duración:** se elige antes del partido. Por defecto: tiempo fijo + gol de oro si hay empate.
- **Acciones:** pase, tiro, tiro cargado, globo, sprint, y barrida o empujón sin pelota.
- **Apuntar:** con el stick, con ayuda automática suave hacia el arco o el compañero.
- **Pelota:** física arcade con código propio, no un RigidBody.
- **Choques:** el peso influye poco, para que los grandotes no queden chetados. Para robar la pelota hay que tocarla antes, tapar el pase o el tiro, o barrer. Chocar con el cuerpo al que la lleva no se la saca. El choque importa sobre todo en la pelota dividida. *(Reemplaza la primera versión de `PERSONAJES.md`, donde el peso decidía quién caía.)*
- **Ritmo:** frenético. Partidos cortos y sin pausas.
- **Cancha principal:** el patio del Salón Beláustegui, en el asteroide Birig Bamba.
- **Modos:** Partido rápido, Torneo entre amigos, Modo loco y Penales contra el arquero. El MVP arranca solo con Partido rápido.
- **Progresión:** skins y festejos desbloqueables jugando. Nada que cambie cómo se juega.
- **Nombre del juego:** queda para después.
- **MVP:** cuanto más corto, mejor. La torretita de Pipo, la dificultad de los arqueros, varias animaciones y la hinchada quedan para después del MVP.
- **Herramientas:** Claude Code desde Visual Studio Code, con la carpeta del proyecto abierta también como bóveda de Obsidian.

### Asumido (nadie lo contestó)

- **Contacto:** todo vale, sin faltas, tarjetas ni penales. El que cae queda tirado menos de 1 segundo.
- **Después del gol:** festejo corto (2-3 s), salteable, y saque del medio para el equipo que recibió el gol.

### Pendiente de confirmar

- ~~**De qué ojo es tuerto Pipo.** Define el lado de su punto ciego. Se confirma mirando el modelo `.glb`.~~ *(Reemplazado el 2026-11-28, ver abajo.)*
- **Todas las propuestas de números** de `PERSONAJES.md` y `ARQUERO_IA.md`: se confirman jugando el prototipo.

## 2026-11-28 — Respuestas antes de la Fase 0

### Decidido

- **Pipo es tuerto del ojo izquierdo.** Su punto ciego es su izquierda.
- **La bóveda de Obsidian es la raíz del proyecto** (`futbol-talinortia/`). La subcarpeta vieja `FutbolTalinortIA/` sobra.

## 2026-11-28 — Fase 0 (Claude Code)

### Asumido

- **GUT 9.7.1** (la primera serie que dice ser compatible con Godot 4.7) en `addons/gut/`. La carpeta `addons/` es obligatoria en Godot para los plugins, aunque no esté en la lista de carpetas del `CLAUDE.md`.
- **Tests en `tests/unit/`**, con la configuración en `.gutconfig.json`. Se corren con `godot --headless -s res://addons/gut/gut_cmdln.gd`.
- **Escena de arranque provisoria** `scenes/boot.tscn` con un cartel, porque Godot no arranca sin escena principal. Se reemplaza en la Fase 1 por la cancha de prueba.
- **Nombre interno del proyecto:** "Futbol TalinortIA", hasta que se decida el nombre del juego.
- **Resolución base 1920×1080.**
- **`CREDITS.md`** tiene una sección aparte para herramientas de desarrollo (GUT, licencia MIT), que no van dentro del juego, así no se confunden con los assets CC0.

## 2026-11-28 — Fase 1, prototipo de la pelota (Claude Code)

### Asumido (todo se cambia en vivo con el panel de debug, F1)

- **Pelota:** radio 0,22 m (el doble de una real, para que se lea desde la cámara alta), gravedad 15 m/s² (más "pesada" que la real, para que los globos no floten), tope de velocidad 36 m/s (el cañonazo de Croco). Rueda frenando 3 m/s² + 15 %/s; rebota en las paredes con 75 % de la energía y en la red con 15 %.
- **Paredes:** se ven de 1 m de alto, pero la pelota rebota hasta el techo invisible de 6 m, como si hubiera un vidrio arriba.
- **Los jugadores no pueden entrar al arco.**
- **Tiro:** si se suelta antes de 0,1 s es un tiro normal (22 m/s); de 0,1 s a 0,7 s carga hasta 32 m/s. Pasado 1,0 s sale alto (5 m/s hacia arriba) y torcido entre 7° y 14° hacia un lado al azar. No se suelta solo.
- **Patear:** se puede patear con la pelota a menos de 1,1 m (centro a centro) y a menos de 1 m de altura. Si apretás un poco antes de llegar, la acción se guarda 0,15 s.
- **Ayuda al apuntar:** corrige hasta 8° (joystick) o 14° (teclado), solo si apuntás a menos del triple de ese ángulo del objetivo. El tiro y el globo apuntan a la boca de los arcos, un poco adentro de los palos. El pase apunta a compañeros (en la Fase 2; ahora va derecho).
- **Conducción:** la pelota queda 0,25 m adelante del cuerpo, con un imán suave. Si viene a más de 13 m/s, rebota en el cuerpo en vez de quedar. Después de patear, el imán no la agarra por 0,25 s.
- **Hitstop:** solo en tiros cargados a más del 60 %; dura 60 ms y frena el tiempo al 5 % (no a cero). Sacudida de cámara en tiros cargados, golpes fuertes contra la pared (más de 18 m/s) y goles.
- **Gol (Fase 1):** cartel de gol y la pelota vuelve al medio a los 1,5 s. El jugador queda donde está.
- **Controles en la Fase 1:** el único jugador se maneja con el teclado y con el primer joystick a la vez. R vuelve la pelota al medio (solo en la escena de prueba).
- **Cámara:** inclinación 55°, FOV 40°. La distancia se calcula sola para que entre toda la cancha.
- **El efecto en los tiros** (GDD, sección 7) todavía no está: no figura en la lista de la Fase 1.
- **La escena principal** pasa a ser `scenes/test_pitch.tscn`; se borró la de arranque de la Fase 0.
- **El panel de debug** guarda en `data/` solo cuando se juega desde el editor.

## 2026-11-28 — Ajustes después de probar la Fase 1

### Decidido

- **Tiro colocado:** más suave y levantado, para ponerla en un rincón. Se hace con **R1 (RB) + X**.
- **El tiro solo se carga con la pelota cerca.** Sin pelota no carga nada. Si llegás a la pelota con el botón apretado, empieza a cargar desde cero.
- **El tiro cargado se tiene que sentir más.**

### Asumido

- **La Habilidad pasa de RB a LB (L1)**, porque RB ahora es para el colocado. *(Reemplaza el mapeo de `GDD.md`, que era una propuesta.)*
- **Tiro colocado en teclado:** I + Espacio.
- **Números del colocado:** 17 m/s hacia adelante y 6,5 m/s hacia arriba. Sube hasta unos 1,4 m, así que entra por debajo del travesaño. Tiene 1,5 veces más ayuda al apuntar y no se carga.
- **"Pelota cerca" para cargar:** a menos de 1,4 m (el radio de conducción) y a menos de 1 m de altura.
- **Tiro cargado con más golpe:** hitstop de hasta 85 ms (proporcional a la carga, desde el 50 %), más sacudida, chispas doradas al salir, un destello de la pelota y una estela más ancha cuanto más rápido va. Los tiros sin cargar tienen una sacudida chiquita.

## 2026-11-28 — Cierre de la Fase 1

### Decidido

- **"¿Es divertido patear?": sí.** Lo contestó el grupo después de probar el tiro cargado, el colocado y la carga solo con pelota. La Fase 1 está cerrada.
