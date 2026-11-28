# Fútbol de TalinortIA (nombre provisorio) — Instrucciones para Claude Code

Juego de fútbol arcade 3D en Godot, frenético y de cancha chica, con los personajes de TalinortIA. **2 vs 2 humanos, con un arquero IA en cada arco** (Capitán Champaka y General Pipo), cancha cerrada con paredes que rebotan y una habilidad por personaje. Lo hace un grupo de amigos para jugar entre ellos.

Prioridad número uno: **que se sienta bien jugar** (respuesta inmediata y buen "feel" al patear, pasar y pelear la pelota).

## Documentos (fuente de verdad, en este orden)

1. `docs/DECISIONES.md`: lo decidido y lo asumido, con fecha. **Manda sobre todo lo demás.**
2. `docs/GDD.md`: diseño completo.
3. `docs/PERSONAJES.md`: stats, habilidades y reglas de choques y robos.
4. `docs/ARQUERO_IA.md`: comportamiento de Champaka y Pipo.
5. `docs/PLAN_MVP.md`: fases y qué tiene que andar en cada una.

Reglas:
- **No inventes diseño.** Si algo no está en los docs, preguntá. Si tenés que asumir algo para seguir, anotalo con la fecha en `docs/DECISIONES.md`, como "Asumido".
- Lo marcado como **[decidido]** no se cambia sin preguntarme. Lo marcado como **[propuesta]** se puede ajustar, explicando por qué, y se anota en `DECISIONES.md`.
- **Trabajá por fases**, en el orden de `docs/PLAN_MVP.md`. No arranques una fase sin que la anterior cumpla su lista de "Tiene que andar" y sin mi OK. Cuando una fase termina con una pregunta ("¿es divertido patear?"), la contesto yo jugando.
- Marcá como hechos los ítems de `PLAN_MVP.md` a medida que funcionan (`- [x]`).

## Tecnología

- Godot 4.7 estándar con GDScript **tipado**. Renderer Forward+, 60 fps a 1080p en una PC media, presets de calidad (se juega por Remote Play).
- Ejecutable: `C:\Users\USUARIO\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. Cuando digo `godot`, es ese.
- Git con commits chicos, uno por cambio que funciona. Mensajes de commit en español.
- La carpeta del proyecto también es una bóveda de Obsidian: `.obsidian/` va en el `.gitignore`, igual que `.godot/`. No toques nada adentro de `.obsidian/`.

## Arquitectura

- **Datos separados del código:** todos los números (velocidades, potencia de tiro, reacción del arquero, duración del partido) en `data/`, como `Resource` tipados (`.tres`). Nunca hardcodeados.
- **La pelota es arcade:** física propia en código, no un RigidBody, para controlar el feel. Posición en el piso + altura aparte.
- Autoloads: `Events` (bus de señales), `MatchState` (marcador, tiempo, gol de oro), `PlayerManager` (dispositivos y colores), `Balance` (carga datos), `GameSettings` (calidad y debug).
- Carpetas: `scenes/`, `scripts/`, `data/`, `assets/`, `docs/`, `tests/`.
- Lógica de reglas y de IA en funciones puras, separadas de los nodos, para poder testearlas.

## Co-op local y controles

- De 2 a 4 jugadores humanos, en 2 equipos. Como máximo un jugador con teclado (sin mouse); el resto, joystick. Leer los eventos por dispositivo (`InputEvent.device`).
- Colores de jugador (aro bajo los pies): P1 azul, P2 rojo, P3 verde lima, P4 amarillo. El equipo se distingue por la camiseta.
- El mapeo de botones está en `docs/GDD.md`, sección 8.
- Lo que se reusa de TalinortIA (`PlayerManager`, `PlayerModel`, modelos `.glb`) **se copia, nunca se enlaza**. Si necesitás un archivo de TalinortIA, pedímelo y te digo dónde está.

## Estilo visual

- Estilizado semirrealista, como TalinortIA. Contorno fino en los personajes y un aro del color del jugador bajo los pies.
- Modelos `.glb` copiados de TalinortIA (Tali normal y Furia, Pipo, Champaka). Mientras falte alguno, se usan cápsulas del color del jugador.
- Solo assets CC0 o hechos por nosotros, anotados en `CREDITS.md`.

## Textos

- Todo el texto del juego en español rioplatense, con humor y nada solemne.
- Código, variables y archivos en inglés. Comentarios en español.

## Cómo trabajar

- **Pasos chicos.** Después de cada cambio, correr `godot --headless --quit` y una escena de prueba.
- Lógica pura (marcador, tiempos, robos de pelota, IA del arquero) con tests en GUT.
- **Feel primero:** hitstop corto en los tiros fuertes y las barridas, sacudida de cámara, estela en la pelota. Si algo no se siente bien, se arregla antes de sumar cosas.
- Dejá un panel de debug para cambiar los números del feel en vivo, así los ajusto jugando.
- Al terminar cada tarea, explicame en pocas líneas qué hiciste y **cómo lo pruebo** (qué escena abrir y qué apretar).
- Hablame siempre en español rioplatense y explicá simple: no soy programador experto.
