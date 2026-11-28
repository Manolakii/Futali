# PLAN_MVP — fases y qué tiene que andar en cada una (versión 0)

Nov 28, 2026.

## Qué es el MVP

**Cuatro amigos juegan un Partido rápido 2 vs 2 por Remote Play, contra Champaka y Pipo, en el patio del Salón Beláustegui, y al terminar quieren la revancha.**

Si pasa eso, el MVP está terminado. Torneo, Modo loco, Penales, progresión y canchas extra van después.

## Reglas del plan

- **Una fase por vez.** No se arranca la siguiente hasta que la anterior cumple su lista de "Tiene que andar".
- **Feel primero.** Si algo no se siente bien, se arregla antes de sumar cosas nuevas, aunque eso atrase el plan.
- **Algunas fases terminan con una pregunta.** Si la respuesta es "no", se itera en esa fase hasta que sea "sí".
- **Cápsulas hasta la fase 6.** El arte llega cuando el juego ya es divertido.
- **Pasos chicos y commits chicos.** Cada cambio que funciona es un commit.
- **Todos los números en `data/`** desde el primer día.

---

## Fase 0 — Preparar el proyecto (medio día)

**Tiene que andar:**

- [x] Proyecto de Godot 4.7 nuevo, con renderer Forward+, en su propia carpeta y su propio repositorio git.
- [x] Carpetas `scenes/`, `scripts/`, `data/`, `assets/`, `docs/` y `tests/`.
- [x] Los docs copiados en `docs/` y el `CLAUDE.md` en la raíz.
- [x] Autoloads vacíos registrados: `Events`, `MatchState`, `PlayerManager`, `Balance` y `GameSettings`.
- [x] GUT instalado, con un test de prueba que pasa.
- [x] `CREDITS.md` creado, aunque esté vacío.

**Cómo se prueba:** `godot --headless --quit` corre sin errores y GUT da verde.

---

## Fase 1 — Prototipo de la pelota (1 o 2 días)

Una cancha gris, una pelota y una cápsula. Lo más importante de todo el proyecto.

**Tiene que andar:**

- [x] Cancha cerrada de 30 × 18 m, con paredes y esquinas redondeadas, techo invisible y dos arcos.
- [x] Pelota arcade con código propio: altura aparte, fricción, rebote en paredes y piso, tope de velocidad.
- [x] Una cápsula que se maneja con joystick o teclado: correr, sprint con stamina, frenar firme.
- [x] Conducción: la pelota va un poquito adelante con un imán suave.
- [x] Pase, tiro, tiro cargado (con el "se pasa de carga y sale torcido") y globo.
- [x] Ayuda suave al apuntar.
- [x] Feel básico: hitstop corto y sacudida de cámara en el tiro cargado, estela en la pelota rápida y partículas al rebotar en la pared.
- [x] Cámara 3/4 fija, viendo toda la cancha.
- [x] Un panel de debug para cambiar los números en vivo (velocidad, fricción, rebote, potencia).
- [x] Un gol se detecta y la pelota vuelve al medio, aunque todavía no haya marcador.

**No entra:** arqueros, varios jugadores, menús.

**Pregunta para pasar de fase:** **¿es divertido patear, aunque sea una cápsula sola contra una pared?**

---

## Fase 2 — Pelearla (1 día)

Varias cápsulas en la misma cancha, peleando la pelota.

**Tiene que andar:**

- [x] De 2 a 4 cápsulas, cada una con su joystick (o una con teclado). Los dispositivos se pueden asignar a mano; la pantalla para unirse llega en la fase 4.
- [x] Aro de color bajo los pies (P1 azul, P2 rojo, P3 verde lima, P4 amarillo).
- [x] Las reglas de robo de `PERSONAJES.md`:
  - [x] tocar la pelota antes que el rival te la da;
  - [x] la pelota que pega en un cuerpo rebota o queda;
  - [x] la barrida roba limpio si toca la pelota y voltea si toca al jugador, con 0,6 s en el piso y la penalización si erra;
  - [x] chocar al que la lleva solo lo hace tambalear;
  - [x] la pelota dividida la gana el que la toca primero, con el desempate 70/30.
- [x] Empujón sin pelota.
- [x] Hitstop y sacudida también en las barridas que voltean.

**Pregunta para pasar de fase:** **¿es divertido pelear la pelota 2 vs 2, aunque no haya arqueros?**

---

## Fase 3 — Partido básico (1 o 2 días)

**Tiene que andar:**

- [x] `MatchState`: marcador, reloj de 3 minutos corridos y gol de oro si hay empate.
- [x] Festejo de gol de 2-3 s, salteable con cualquier botón, y saque del medio para el que recibió el gol.
- [x] Saque inicial sorteado.
- [x] HUD simple: marcador, reloj y cartel de "¡GOL DE ORO!".
- [x] Pantalla de resultado con botón de revancha.
- [x] Un **arquero simple en cada arco**, todavía igual para los dos: se ubica, reacciona y ataja (atrapa, desvía o rebota según la velocidad). Ver `ARQUERO_IA.md`.
- [x] Tests de GUT para el marcador, el reloj, el gol de oro y el cálculo del punto donde ataja el arquero.

**Pregunta para pasar de fase:** **¿un partido de 3 minutos se pasa volando y da ganas de otro?**

---

## Fase 4 — Co-op local (1 día)

*La Fase 3 quedó aprobada el 2026-11-28.*

**Tiene que andar:**

- [x] Pantalla de "apretá un botón para unirte", copiada y adaptada de `PlayerManager` de TalinortIA.
- [x] Como máximo un jugador con teclado; el resto, joystick. Eventos leídos por dispositivo.
- [x] Elegir equipo (izquierda o derecha) y personaje. Por ahora, cápsulas con el nombre arriba. Se pueden repetir.
- [x] Opciones del partido: duración (2, 3 o 5 minutos, o el primero a 3, 5 o 7 goles).
- [x] Partido entre 2 y 4 humanos. Con menos de 4, el equipo incompleto juega con uno menos (la IA de campo va después del MVP).
- [x] Desconectar un joystick a mitad del partido no rompe nada: el juego pausa y avisa.

**Cómo se prueba:** una partida real entre amigos, con 4 joysticks.

---

## Fase 4½ — El vicio (decidida el 2026-11-28)

Las ideas de la sección 16 del GDD, **de a una y probando cada una** antes de sumar la siguiente.

**Tiene que andar:**

- [x] Pase de primera: tocar de primera potencia el tiro y le complica la reacción al arquero.
- [x] Juego aéreo (idea 1½): pase por arriba con R1 + A, y cabezazo, volea y chilena con X por contexto. Pase un poco teledirigido al compañero.
- [x] Jugador de campo IA para rellenar lugares vacíos (adelantado).
- [x] ~~Súper tiro con minijuego de timing~~ → reemplazado por **jugadas épicas en cámara lenta** (chilena o bombazo al arco o al palo) (y el del arquero para tapar). Puede valer 2 goles.
- [x] Pegar a cualquiera; el equipo que recibe un golpe gana un objeto de TalinortIA. Primeros 3 objetos: esporas, chatarra y lata.
- [x] Modo práctica (contra el arquero, un rival quieto o uno que presiona).
- [ ] Amague para esquivar barridas.
- [ ] Paredes que aturden al rival empujado contra ellas.
- [ ] Todo exagerado: cámara lenta en el gol, gritos y textos del relator.

**Pregunta para pasar de fase:** **¿es un vicio? ¿Piden "una más" sin que nadie lo proponga?**

---

## Fase 5 — Arqueros con personalidad (1 o 2 días)

**Tiene que andar:**

- [ ] Champaka y Pipo con sus números distintos de `ARQUERO_IA.md` (todavía con cápsulas grandes).
- [ ] Champaka: Abrazo de Oso, Panzazo, flojo en globos y cruzados, casi no sale.
- [ ] Pipo: punto ciego del lado del parche y salidas a cortar.
- [ ] Cansancio y errores cómicos, con el límite de uno cada 60 s.
- [ ] Festejos y enojos de menos de 1 s (alcanza con una animación o un cartelito cada uno).
- [ ] Tests de GUT para la reacción, el cansancio y el límite de errores.
- [ ] Medición: un contador de debug con el porcentaje de atajadas. Meta: entre 55 % y 65 %.

**Pregunta para pasar de fase:** **¿se nota la diferencia entre jugarle a Champaka y a Pipo, y se aprende a ganarles?**

---

## Fase 6 — Personajes y habilidades (2 o 3 días)

**Tiene que andar:**

- [ ] `CharacterStats` y `AbilityData` cargados desde `data/characters/`.
- [ ] Las cuatro habilidades con cooldown: Furia de Tali, Tiro de mercenario de Croco, Paso de sombra de Agucci y La pared de Stewie.
- [ ] HUD del cooldown de la habilidad cerca de cada jugador.
- [ ] Modelos `.glb` de Tali (Normal y Furia), Champaka y Pipo, copiados de TalinortIA, con el código de `PlayerModel` adaptado.
- [ ] Animaciones de fútbol mínimas: **patear y atajar**. Pasar usa la de patear; barrer, festejar y el resto van después. Mientras falten, se usa Idle, Walk o Run y se anota.
- [ ] Croco, Agucci y Uwey/Stewie siguen con cápsulas del color del jugador.

**Pregunta para pasar de fase:** **¿cada personaje se siente distinto, y ninguna habilidad está rota?**

---

## Fase 7 — Pulido y MVP terminado (2 días)

**Tiene que andar:**

- [ ] La cancha del patio del Salón Beláustegui, con el estilo semirrealista y el contorno fino.
- [ ] Sonido básico: patada, rebote en la pared, choque, silbato y gol (assets CC0). La hinchada va después.
- [ ] Menús simples pero completos: título, unirse, equipos y personajes, opciones, partido, resultado y revancha. Lindos después.
- [ ] Todos los textos en español rioplatense y con humor.
- [ ] Presets de calidad, probados por Remote Play.
- [ ] 60 fps a 1080p en una PC media.
- [ ] `CREDITS.md` completo.

**Cómo se prueba:** la definición del MVP de arriba. Cuatro amigos, Remote Play, y que pidan la revancha.

---

## Después del MVP (sin orden fijo)

- Modos: Torneo entre amigos, Penales contra el arquero y Modo loco.
- Progresión: skins, festejos desbloqueables y estadísticas por jugador.
- Canchas: Talinorthland y el claro del Bosque Tuerto.
- Jugador de campo IA, para cuando falta gente.
- La suerte de Tali (pasiva).
- La torretita de chatarra de Pipo.
- La opción de dificultad de los arqueros (Manco, Normal, Muralla).
- Animaciones de pasar, barrer y festejar, y la hinchada.
- Modelos de Croco, Agucci y Uwey/Stewie.
- Repetición de goles y relator.
- **El nombre del juego.**

## Tiempo total estimado

Entre **9 y 14 días de trabajo** para el MVP. Para llegar ahí, la torretita de Pipo, la dificultad, varias animaciones y la hinchada quedaron para después del MVP.

Es una estimación gruesa: la fase 1 y la fase 2 pueden durar más si el feel no sale, y está bien que así sea. Si hay que recortar más, lo próximo que sale es el panel de debug lindo (alcanza con uno feo) y el cansancio de los arqueros.
