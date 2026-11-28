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
