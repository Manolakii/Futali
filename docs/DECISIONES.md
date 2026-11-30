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

## 2026-11-28 — Fase 2, pelearla (Claude Code)

### Decidido

- **Todos pueden jugar con joystick, P1 incluido.** El teclado es opcional.
- **Se aprueban los supuestos propuestos para la Fase 2** (abajo, los tres primeros).

### Asumido (los números se cambian en vivo con F1)

- **Quién maneja qué (hasta la Fase 4):** los joysticks son P1, P2, P3 y P4, en orden de conexión. El teclado toma el siguiente lugar libre. Si se conecta o desconecta un joystick, se rearman los jugadores.
- **Equipos de prueba:** P1 + P3 son el Equipo Champaka (camiseta verde hongo, atacan hacia la derecha) y P2 + P4 el Equipo Pipo (camiseta naranja chatarra, atacan hacia la izquierda). La cápsula y el aro son del color del jugador; la camiseta es una franja del color del equipo.
- **Cápsulas quietas** rellenan los lugares sin humano. Se prenden y apagan con F2 o desde el panel.
- **Apuntar:** el tiro, el globo y el colocado apuntan solo al arco rival. El pase apunta adonde va a estar el compañero en 0,25 s.
- **"Tocar la pelota":** que llegue a 0,1 m del cuerpo, a menos de 0,3 m de altura y a menos de 13 m/s. El que la lleva la conserva mientras esté a menos de 1,4 m.
- **Protección después de robar:** durante 0,3 s no te la pueden sacar tocándola (sí barriendo). Así no se roban de ida y vuelta en cada cuadro.
- **Pelota dividida:** la toma el primero que la toca. Si otro la toca menos de 0,1 s después, desempata el puntaje 70/30. La parte del 70 % es mitad cercanía y mitad orientación hacia la pelota.
- **Barrida:** 3,5 m en 0,3 s, en la dirección del stick, con un "pie" de 0,35 m de radio. Termina en cuanto toca algo. Con la pelota al pie no se puede barrer. A los compañeros no se los barre ni se los empuja.
- **Choque de cuerpos:** las cápsulas no se atraviesan. Si alguien choca al que lleva la pelota a más de 3 m/s, ese se tambalea 0,15 s a la mitad de velocidad, pero no la pierde.
- **Empujón (A sin pelota cerca):** al rival más cercano a menos de 1,4 m, dentro de un cono de 70° adelante. Lo corre unos 0,7 m y no lo voltea. Se puede usar cada 0,5 s.
- **Barrida que voltea:** hitstop de 70 ms, sacudida y chispas blancas.
- **El que está en el piso** no toca la pelota: le pasa por arriba.

## 2026-11-28 — Ajustes después de probar la Fase 2

### Decidido

- **El que lleva la pelota tiene mucho control:** al que la lleva no se la sacan tocándola, solo barriendo. *(Reemplaza "tocar la pelota antes que él" de la regla de robos.)* Tocarla sí sirve con la pelota suelta, en un pase o en un tiro.
- **La barrida llega un poco menos.**
- **La barrida es sólida:** si toca primero la pelota, se la lleva puesta hasta el final del deslizamiento y la deja en disputa. El que barrió no se levanta al toque.

### Asumido

- **Barrida:** 2,8 m (antes 3,5). Al final suelta la pelota adelante a 4 m/s. El que barrió tarda 0,4 s en levantarse si tocó algo, y 0,6 s si erró (antes 0,45 s).
- **Si la barrida toca primero al jugador,** lo voltea igual que antes, y el que barrió frena ahí y también tarda 0,4 s en levantarse.
- **Mientras la barrida lleva la pelota,** la pelota no es de nadie.
- **El robo tocándola quedó apagado**, no borrado: se puede volver a prender desde el panel (F1, "Touch Steals Carried Ball") para comparar.

## 2026-11-28 — Cierre de la Fase 2

### Decidido

- **"¿Es divertido pelear la pelota 2 vs 2?": sí**, después de darle más control al que la lleva y hacer la barrida sólida. La Fase 2 está cerrada.

## 2026-11-28 — Fase 3, partido básico (Claude Code)

### Asumido (los números se cambian con F1)

- **Reloj:** 3 minutos corridos. Se frena solo en el festejo, como dice el GDD. Si terminan empatados, gol de oro: el reloj dice "¡GOL DE ORO!" y el próximo gol gana, después de festejarlo.
- **Festejo:** 2,5 s. Se saltea con cualquier botón de cualquier jugador, pero recién a partir de 0,4 s, para no saltearlo sin querer con el mismo tiro. Muestra quién hizo el gol ("¡GOOOL de P1!", o "en contra" si la tocó último uno del otro equipo).
- **Saque del medio:** todos vuelven a su lugar de arranque. Saca el primer jugador del equipo que recibió el gol, parado a 0,9 m de la pelota. Durante 1 s, el otro equipo no puede pasar a la mitad rival (propuesta del GDD). El saque inicial se sortea.
- **Resultado:** cartel con el marcador y quién ganó. Revancha con A o Start (Espacio, Enter o J en teclado) después de 1 s.
- **La pelota ya no vuelve sola al medio** después de un gol: lo maneja el partido.
- **Arquero simple (igual para los dos), números en `data/goalkeepers/basic.tres`:** la mitad de camino entre Champaka y Pipo. Se para a 1,1 m de la línea, se mueve a 5,2 m/s y reacciona en 0,19 s (+0,09 s si es cruzado, +0,15 s si es globo). Llega hasta 2,25 m de alto. Con menos de 20 m/s la atrapa, de 20 a 30 m/s la desvía y con más de 30 rebota al frente.
- **"Alcance al tirarse" (ARQUERO_IA.md) se toma como envergadura total**, de mano a mano. El arquero llega a la mitad hacia cada lado (1,15 m), más lo que se mueve. Si fuera 2,6 m hacia cada lado, Champaka taparía todo el arco (5 m) sin moverse.
- **Cuenta como tiro** una pelota hacia el arco a más de 7 m/s que va a llegar en menos de 1,6 s y entre los palos (con 0,5 m de margen). Es "globo" si va a pasar a más de 1,2 m de alto.
- **El arquero queda en el piso** solo si se tiró más de 0,6 m.
- **Con la pelota:** la retiene 1 s y saca a 18 m/s al compañero con menos rivales a menos de 4 m (si empatan, al más adelantado). Si no tiene compañeros, la tira larga a una esquina. Mientras la tiene, los rivales no se le acercan a menos de 2 m y nadie se la puede sacar.
- **A los arqueros no se los puede mover:** los jugadores chocan contra ellos.
- **Todavía no está** "los arqueros no meten goles" (ARQUERO_IA.md). Con 30 m de cancha casi no pasa; si pasa jugando, se agrega.
- **Cartelitos de atajada** ("¡Atajada!", "¡Ojo el rebote!") para que se entienda qué hizo.

## 2026-11-28 — Ajustes después de probar la Fase 3

### Decidido

- **El arquero tiene que tapar más:** reacción rápida, pero vulnerable.
- **El saque del medio es solo para atrás.** No se puede patear al arco de una.

### Asumido

- **El saque:** el que saca no puede conducir, la tiene que patear. Si apunta para adelante, la pelota sale espejada para atrás; al costado sí puede. Mientras dura el segundo de espera, el rival tampoco puede tocarla. El saque termina con la primera patada.
- **Arquero más rápido:** reacción 0,12 s (antes 0,19), alcance 1,2 m (antes 1,15) y 5,5 m/s de costado (antes 5,2).
- **En qué es vulnerable:**
  - **Tiros altos a los ángulos:** con la pelota a más de 0,7 m de alto, llega solo al 40 % de costado. El colocado al ángulo es el tiro para ganarle.
  - **Globos:** +0,35 s de reacción (cuenta como globo si va a pasar a más de 0,9 m).
  - **Cruzados:** +0,12 s.
  - **Rebotes:** después de tirarse queda 0,85 s en el piso (antes 0,65), así que los rebotes de los cañonazos son goles cantados si llegás.
- **Arreglos del arquero:**
  - No se para afuera de los palos (como mucho, 0,2 m más allá).
  - Con la pelota cerca de la línea de fondo, se pega a la línea para tapar el primer palo.
  - Ataja aunque la pelota le pase por al costado o por atrás de su línea.
- **Medición:** `tests/sim/sim_keeper.gd` patea 400 tiros variados (de 3 a 16 m, ángulos de hasta 75°, conduciendo antes de patear). Antes atajaba el 73 %, ahora el 81 %: rasantes 85 %, cargados 79 %, colocados 72 %. Ojo, es contra un tiro solo y sin rebotes: jugando, el porcentaje real va a ser más bajo. La meta del documento del arquero (55 a 65 %) se revisa en la Fase 5, con el contador de atajadas.
- **Arreglo de un error:** una pelota pateada para atrás rebotaba en el cuerpo del que la pateaba y salía para adelante. Ahora, justo después de patear, la pelota atraviesa el propio cuerpo.

## 2026-11-28 — Segundo ajuste del arquero

### Decidido

- **El arquero, más chico; el arco, más grande.** Con el arquero anterior no se podía hacer un gol. Tampoco tiene que ser muy fácil.
- **El tiro colocado tiene comba:** es un tiro colocado de verdad.

### Asumido

- **Arco:** 6 m × 2,2 m (antes 5 × 2).
- **Arquero:** cuerpo de 0,42 m de radio y 1,8 m de alto (antes 0,55 y 2,1). Alcance 1,0 m, reacción 0,14 s (sigue más rápida que la primera, de 0,19) y 5,2 m/s de costado.
- **Comba del colocado:** sale abierto 14°, hacia el lado contrario al centro del arco, y se cierra justo hacia donde apuntaste (al segundo palo). El efecto dura mientras va por el aire; rodando se pierde rápido, y se corta al pegar en una pared o al tocarla alguien. Como el arquero calcula la línea recta, la comba lo engaña un poco: por eso es un arma.
- **Simulación (400 tiros):** ataja el 62 % de los que van al arco. Rasantes 68 %, cargados 66 %, colocados 44 %, globos 76 %. Queda dentro de la meta del documento del arquero (55 a 65 %).

## 2026-11-28 — Rumbo: que sea un vicio

### Decidido

- **El objetivo es un juego MUY divertido, que sea un vicio**, en el estilo de los fútbols arcade de contacto (tipo Super Mario Strikers). Pero es un juego **nuestro**: personajes, objetos, humor y lore de TalinortIA, sin copiar personajes, objetos ni nombres de otro juego.
- **Se suman las 6 ideas del género** (detalle en `GDD.md`, sección 16):
  1. súper tiro con minijuego de timing, que puede valer 2 goles;
  2. pegar a cualquiera, y el que recibe un golpe gana un objeto;
  3. pase de primera que potencia el tiro;
  4. botón de amague;
  5. paredes que aturden;
  6. todo exagerado (cámara lenta en los goles, gritos, relator).
- **Orden:** primero la Fase 4 (co-op local). Después, una fase nueva, **"Fase 4½ — El vicio"**, antes de los arqueros con personalidad. Las ideas se suman de a una, probando cada una.
- **La Fase 3 queda aprobada** jugando (con el arquero más chico y el arco más grande).
- Lo que estas ideas cambien de reglas marcadas como [decidido] (por ejemplo, "chocar al que la lleva no se la saca") se decide en la Fase 4½, idea por idea.

## 2026-11-28 — Fase 4, co-op local (Claude Code)

### Asumido

- **El lobby se escribió de cero,** no se copió el `PlayerManager` de TalinortIA, porque no lo tenía a mano. Si el de TalinortIA tiene algo que conviene (por ejemplo, cómo se ve o cómo maneja los dispositivos), se trae y se adapta.
- **Lobby:**
  - Te unís con A o Start (en teclado, Espacio, Enter o J). Te toca el primer color libre y el equipo con menos gente.
  - Izquierda / derecha elige equipo (máximo 2 por equipo); arriba / abajo, personaje (se pueden repetir).
  - A: listo. B: deja de estar listo, y otra B te saca.
  - Cuando todos están listos, izquierda / derecha elige la duración y A arranca.
  - Teclado: uno solo, y se maneja igual que un joystick (WASD o flechas).
- **Se puede arrancar con un solo jugador** (práctica contra el arquero), para probar sin amigos. Con 2 o 3, el equipo incompleto juega con uno menos.
- **Duraciones:** 2, 3 (por defecto) o 5 minutos, o el primero a 3, 5 o 7 goles. Jugando a goles no hay reloj y el último gol se festeja antes del resultado.
- **Lugares de arranque por equipo:** cada equipo tiene dos lugares en su mitad; el otro equipo usa los mismos, espejados.
- **Pausa:** Start o Esc. A o Start sigue; B vuelve al menú. Al seguir, el botón con el que saliste no dispara nada.
- **Joystick desconectado:** el juego se pausa y avisa quién se desconectó. Si lo volvés a enchufar, o si alguien aprieta A o Start, sigue. Si sigue sin él, esa cápsula queda quieta.
- **En el resultado:** A es revancha y B vuelve al menú, con los mismos jugadores unidos (tienen que marcar "listo" de nuevo).
- **La escena del partido** ahora se llama `scenes/match.tscn`. Si se abre directo (F6 en el editor), sigue siendo la escena de prueba: los jugadores se arman solos según los joysticks y hay cápsulas quietas.
- **La pantalla de título** del GDD (sección 12) queda para la Fase 7. Por ahora el juego arranca en el lobby.
- **Personajes:** `data/characters/` tiene uno por personaje, por ahora solo con el nombre. Arriba de cada cápsula se ve "P1 · Tali".

## 2026-11-28 — Fase 4½, idea 1: pase de primera (Claude Code)

### Decidido

- **La Fase 4 queda aprobada** y arranca El vicio, de a una idea.

### Asumido (los números se cambian con F1)

- **Qué es "de primera":** patear (pase, tiro, colocado o globo) una pelota que te pateó un compañero hace menos de 2,5 s, sin controlarla o controlándola menos de 0,25 s. Si un rival la controla, la barre o la toca el arquero, se corta.
- **Se encadena:** cada toque de primera seguido suma +12 % de potencia, hasta 3 (+36 %). Un pase de primera y después un tiro de primera es "x2".
- **El arquero** tarda 0,1 s más en reaccionar a un tiro de primera. En la simulación ataja el 58 % de los tiros de primera, contra el 81 % de los rasantes comunes de la misma tanda.
- **Se nota:** cartel "¡DE PRIMERA!" (o "x2", "x3") que sale de la pelota, hitstop de 40 ms, sacudida y chispas celestes, y la estela de la pelota se pone celeste.
- **En el saque no cuenta.**

## 2026-11-28 — Jugador de campo IA (adelantado)

### Decidido

- **Se adelanta el jugador de campo IA** (GDD, sección 3; estaba para después del MVP), para poder probar sin juntar 4 joysticks.

### Asumido (los números se cambian con F1, sección "IA de campo")

- **Lobby:** la IA rellena los lugares vacíos hasta que cada equipo tenga 2. Y (o K en teclado) la prende o apaga; arranca prendida.
- **Escena de prueba (F6):** los lugares vacíos son IA. F2 rota entre IA, cápsulas quietas y nada.
- **Se ve:** cápsula gris, aro gris y "IA" en el cartel. Conserva la camiseta del equipo.
- **No hace trampa:** mueve el stick y aprieta botones virtuales, con las mismas reglas que un humano. Decide cada 0,12 s y erra hasta 6° al apuntar.
- **Con la pelota:** a menos de 11 m del arco patea al palo contrario al arquero. Un 30 % de las veces tira colocado, un 35 % carga el tiro y el resto patea un rasante. Si no, se la pasa al compañero si está más adelantado y el pase está libre (después de tenerla 0,35 s), o encara esquivando al rival más cercano.
- **Sin la pelota:** el más cercano de cada equipo va a buscarla y barre con un 45 % de probabilidad si el rival con pelota está a menos de 2,2 m. El otro se ofrece adelante y del otro costado si su compañero la tiene, o cubre entre la pelota y su arco.
- **Saque:** el más cercano se acerca y se la pasa al compañero (para atrás) después de medio segundo.
- **Arreglo de un error:** al rearmar los jugadores (F2), el HUD buscaba los carteles de los jugadores borrados y tiraba errores.

## 2026-11-28 — Pase más preciso y juego aéreo (idea 1½ de El vicio)

### Decidido

- **El pase tiene que ser un poco teledirigido al compañero:** que se note que es un pase, sin ser un misil.
- **Juego aéreo por contexto, sin botón de salto:** R1 + A es pase por arriba (centro). X con la pelota en el aire es cabezazo, volea o chilena, según la altura y hacia dónde mirás.

### Asumido (los números se cambian con F1, sección "Jugador")

- **Pase:**
  - Si apuntás a menos de 75° del compañero, se corrige hasta 35° hacia él (antes, 8 o 14°).
  - Apunta adonde el compañero va a estar cuando llegue la pelota.
  - En el aire dobla hacia él como mucho 40° por segundo, durante 0,9 s. Deja de doblar si otro la toca o si ya está a menos de 1,2 m del compañero.
  - Si apuntás lejos del compañero, va derecho adonde apuntaste.
- **Pase por arriba (R1 + A; I + J en teclado):** sale hacia arriba a 8,5 m/s, con la velocidad justa para bajar a 1 m de altura en el compañero (entre 6 y 20 m/s). También dobla hacia él.
- **Remate aéreo (X con la pelota a más de 0,35 m de alto y a menos de 4,5 m):**
  - El botón queda guardado 0,45 s hasta que la pelota esté al alcance.
  - La cápsula salta hacia la pelota (0,35 s, a 8 m/s, 0,6 m de alto) y la toca si pasa a menos de 0,95 m.
  - **Cabezazo** desde 1,2 m de alto: 18 m/s, pica hacia abajo.
  - **Chilena** más abajo y de espaldas al arco (más de 100°): 27 m/s hacia el arco, con cámara lenta (al 30 % durante 0,45 s).
  - **Volea**, si no: 26 m/s.
  - Todo remate de un pase de un compañero cuenta como **de primera**.
  - Si acierta, queda 0,3 s levantándose; si erra, 0,45 s.
  - Carteles: "¡CABEZAZO!", "¡VOLEA!", "¡¡CHILENA!!".
- **La IA** también remata de aire las pelotas que vienen de su compañero en ataque.
- **Medición:** en 90 s de partido solo de IA hubo 6 goles, 16 tiros, 9 pases y 3 atajadas (`tests/sim/sim_ai_match.gd`).

## 2026-11-28 — IA más inteligente y B para el pase aéreo

### Decidido

- **B con la pelota es el pase aéreo (centro); sin pelota sigue siendo barrida.** *(Reemplaza R1 + A para el pase aéreo.)* R1 queda solo para el colocado.
- **La IA compañera tiene que ser más inteligente:** no presionar a su propio arquero cuando tiene la pelota, y ofrecerse bien (no esconderse ni irse para atrás) cuando el compañero la lleva.

### Asumido

- **Cuando nuestro arquero tiene la pelota,** la IA se abre a un costado en nuestra mitad para recibir el saque. Si la tiene el arquero rival, vuelve a defender.
- **Cuando un compañero (o nuestro arquero) la patea hacia ella,** la IA sale a recibirla en sprint.
- **Cuando un compañero la lleva,** la IA prueba 12 lugares adelante y a los costados y elige el más libre: pasillo del pase limpio, lejos de los rivales, un poco más adelante, fuera del área del arquero rival y sin cambiar de idea a cada rato.
- **Arreglo de una regla:** con A, B o X ya no se puede patear una pelota que lleva un rival. Era una forma escondida de "robar tocándola", que contradecía la regla decidida. Si la lleva un rival, B es barrida y A es empujón. Lo encontró la simulación de partido solo de IA: aparecían "pases aéreos" que en realidad eran intentos de barrida.

## 2026-11-28 — Arquero en el mano a mano, pase directo, saque e IA que defiende

### Decidido

- **El arquero no tiene que regalarse en el mano a mano:** que salga un poquito, achique y ataje. Tiene un **área chica**.
- **A es pase directo al compañero:** casi no hay que apuntar; no es automático, pero si tocás A sale el pase.
- **En el saque, el rival no puede pasar la mitad ni entrar al círculo central** hasta que se saque. **El que saca mira a su propio arco.**
- **La IA compañera:** cuando el compañero la lleva, va a buscar el espacio para recibir (no a presionarlo); y defiende mejor (no se va para atrás dejando hacer el gol).

### Asumido (números con F1)

- **Arquero:**
  - **Error arreglado:** confundía la pelota que lleva un rival conduciendo con un tiro y se tiraba antes. Ahora solo reacciona a pelotas que nadie lleva.
  - **Sale a achicar** (a 5,5 m/s) si un rival con pelota está a menos de 8 m del arco, hasta quedar a 2,2 m de la pelota, sin salir del área chica (3 m).
  - **Área chica:** 7 m × 4 m, dibujada en la cancha. Es la misma zona de la que el arquero no sale.
  - **Brazos abiertos:** tapa sin tirarse lo que le pasa a menos de 0,55 m del cuerpo, por debajo de 1,5 m de altura.
  - **Ve venir la comba:** antes, el colocado lo engañaba del todo (en un partido de IA, 7 de 12 goles fueron colocados).
  - **Ángulos altos:** ahí llega al 55 % de costado (antes 40 %), para compensar.
- **Medición:** en partidos de 3 minutos solo de IA, ataja entre el 55 y el 85 % (antes, la mitad). Contra tiros sueltos, el 71 %: colocados 54 %, de primera 67 %, rasantes 81 %.
- **Pase con A:** sin mover el stick, va siempre al compañero. Moviéndolo, va al compañero salvo que apuntes a más de 110° de él.
- **Saque:** el candado dura hasta que se saca, sin límite de tiempo. Círculo central de 3 m de radio.
- **IA con la pelota de su equipo:**
  - Si un compañero está a menos de 2 m de la pelota suelta, cuenta como que la tienen. Antes, cuando la pelota se te alejaba un poco al conducir, la IA creía que estaba suelta y venía hacia vos.
  - Se ofrece lejos del que la lleva (más de 4 m), sin cruzarse por delante de él, y en sprint para despegarse.
  - Cerca del arco rival puede ir a los costados del área chica, para el centro.
- **IA defendiendo:**
  - Presiona al que lleva la pelota si es la más cercana, o si el rival está a menos de 13 m de nuestro arco y nadie lo presiona. Se para a 1,3 m de él, del lado de nuestro arco, y barre con 65 % de probabilidad cerca del arco.
  - Si el compañero ya presiona, marca al otro rival a 1,6 m, del lado de nuestro arco.

## 2026-11-28 — Cuelgue al volver al menú, arquero más inteligente e IA en los centros

### Decidido

- **Al arquero tiene que costar hacerle un gol**, achicando con inteligencia. El colocado no puede ser "gol casi siempre".
- **En los centros, la IA compañera va al primer o al segundo palo según la marca**, en vez de acercarse al que centra.

### Asumido (números con F1)

- **Cuelgue al volver al menú (arreglado):** el cambio de escena se hacía en el mismo instante y el código del partido seguía usando la escena borrada. Desde el editor, ese error frena el juego en el depurador. Ahora el cambio es diferido. `tests/sim/repro_back_to_menu.gd` lo reproduce.
- **Por qué el colocado entraba siempre:** el arquero lo tomaba por un globo (pasa a más de 0,9 m de alto) y le sumaba 0,35 s de reacción. Ahora es globo solo si va a pasar a más de 1,5 m.
- **Achicar más inteligente:**
  - Sale menos: hasta 1,6 m de la línea (antes 3) y se queda a 2,8 m del delantero (antes 2,2).
  - Si ve que la pelota le va a pasar por arriba, retrocede hacia la línea mientras se tira.
  - Los brazos abiertos tapan sin tirarse hasta 0,3 m del cuerpo (antes 0,55), así un rasante bien puesto es una opción real.
- **Reacción 0,18 s y alcance 0,85 m.** El arreglo de comportamiento hace el trabajo; los números lo emparejan para que ningún tiro sea imposible.
- **Medición** (`tests/sim/sim_keeper.gd`, que ahora incluye un rival conduciendo de verdad):

  | | Ataja en el mano a mano | Ataja con tiros sueltos |
  | --- | --- | --- |
  | Rasante | 82 % | 72 % |
  | Cargado | 68 % (deja rebotes) | 60 % |
  | Colocado | 81 % | 67 % |
  | De primera | — | 62 % |

  En un partido de 3 minutos solo de IA ataja el 70 %, con goles de todo tipo.
- **IA en los centros:** si el compañero está a menos de 8 m del fondo y abierto por un costado, va al primer palo (a 2,4 m de la línea), al segundo palo (a 2,8 m) o al punto penal (a 6 m), al que tenga menos marca. Para cambiar de idea, el otro lugar tiene que estar al menos 1,2 m más libre. Va en sprint.

## 2026-11-28 — Fase 4½, idea 2: súper tiro con minijuego (Claude Code)

### Asumido (números con F1, sección "Súper tiro")

- **Cómo se hace:**
  - Con la pelota al pie, a menos de 13 m del arco rival, mantené X. Al llegar a carga completa (0,7 s) arranca el minijuego, en vez de "pasarte de carga".
  - Un cursor va y viene por una barra (ida y vuelta en 0,8 s). La zona dorada aparece en un lugar al azar, entre el 45 % y el 90 % de la barra.
- **Cómo lo soltás:**
  - **En lo dorado** (±0,07): súper tiro a 34 m/s, que **vale 2 goles** si entra en el arco rival.
  - **Cerca** (±0,18): tiro cargado normal.
  - **Lejos**, o si pasan 2,5 s sin soltar: sale alto y torcido.
- **El riesgo:** mientras hacés el minijuego quedás plantado (podés girar para apuntar). Si te voltean, perdés el tiro.
- **Cada equipo tiene un súper cada 20 s.** Debajo del marcador se ve si está listo o cuánto falta.
- **Minijuego del arquero:**
  - Al salir un súper tiro, el juego va en cámara lenta (al 30 % durante 0,8 s).
  - Los humanos del equipo que defiende ven una barra ("¡TAPALA!") y tienen **un solo intento**: A (o Espacio / J) con el cursor en lo verde (±0,12).
  - Si aciertan, el arquero se estira y lo tapa, con un rebote a 12 m/s. Si no, le rompe las manos.
  - Si en ese equipo no hay humanos, el arquero lo tapa el 35 % de las veces.
- **La IA** lo intenta si tiene el súper listo, está en la zona y no tiene un rival a menos de 3 m. Lo clava en lo dorado el 45 % de las veces.
- **Se nota:**
  - Hitstop, sacudida fuerte y chispas del color del equipo.
  - La pelota brilla con el color del equipo, con una estela ancha.
  - Carteles "¡¡SÚPER TIRO!!", "¡¡GOL DOBLE!!", "¡LA TAPÓ!" o "¡Le rompió las manos!".
- **Arquero:** con la pelota alta llega al 80 % de costado (antes 55 %), porque en los partidos de IA el colocado al ángulo volvía a hacer casi todos los goles. Ahora, en partidos de 3 minutos solo de IA, los goles son variados y el arquero ataja alrededor del 70 %.

## 2026-11-28 — Afuera el súper tiro con minijuego; adentro las jugadas épicas

### Decidido

- **Se saca el súper tiro con minijuego** (la barra, el gol doble, el duelo del arquero y el enfriamiento). Al probarlo era imposible, y no gustó la mecánica. *(Reemplaza las entradas del súper tiro de más arriba.)*
- **Jugadas épicas:** cuando hacés una chilena o metés una buena bomba que puede ir al arco o al palo, todo pasa a súper cámara lenta desde que patea hasta que llega al arquero, para ver si es gol o no.
- **Errores que viste:** la cámara lenta no andaba cuando pateaba la IA, y "¡TAPALA!" seguía en pantalla después del gol. Los dos venían del súper tiro (la pelota quedaba marcada como súper tiro adentro del arco, y la cámara lenta duraba un tiempo fijo). Desaparecen con él.

### Asumido (números con F1, sección "Feel y cámara")

- **Qué es épica:** una chilena o una volea que va al arco, o un tiro cargado a más del 75 % que va al arco o al palo (0,6 m de margen), desde menos de 18 m. El juego calcula hacia dónde va, comba incluida. Vale para humanos y para la IA.
- **Cuánto dura:** desde la patada hasta que se define: la toca el arquero u otro, se frena, o 0,45 s después del gol (para verla entrar). Como mucho, 2,2 s reales.
- **Cómo se ve:** el juego al 22 % de velocidad y la cámara acercándose a la pelota (al 62 % de la distancia, corrida hacia la jugada). Primero va el hitstop del bombazo y después la cámara lenta.
- **Entre una y otra,** como mínimo 6 s, para que no se vuelva pesada.
- Ahora un solo lugar (`FeelFx`) decide la velocidad del juego: hitstop, jugada épica o normal. Así no se pisan.
- **Arquero:** se queda el ajuste de la pelota alta (llega al 80 % de costado), que venía en el mismo commit del súper tiro.

## 2026-11-28 — Cámara épica que sigue la pelota y arquero que achica de verdad

### Decidido

- **En la jugada épica, la cámara sigue la pelota hacia adonde va,** para ver si la ataja el arquero, si pega en el palo o si es gol.
- **En el mano a mano, el arquero tiene que achicar mejor:** no quedarse parado en la línea.

### Asumido (números con F1)

- **Error arreglado:** la cámara seguía al nodo de la pelota, que queda fijo en el medio de la cancha (lo que se mueve es la pelota dibujada). Ahora mira un punto entre la pelota y el lugar del arco al que va (al 40 % del camino), suavizado, y se acerca y se corre hacia la jugada.
- **Arquero en el mano a mano:**
  - Sale si un rival con pelota está a menos de 10 m, a 6,5 m/s.
  - Se para sobre la línea pelota → arco, a un 40 % de la distancia, entre su lugar de siempre y 3,4 m afuera, casi el borde del área chica. Así cierra el ángulo a medida que el delantero se acerca.
  - Si el delantero está a menos de 2,2 m, se tira a los pies a sacarle la pelota.
  - Saliendo, tapa con los brazos hasta 0,6 m del cuerpo (parado, 0,3 m). Si le tiran una vaselina, sigue retrocediendo hacia la línea.
- **Medición** (`tests/sim/sim_keeper.gd`):
  - Rival que conduce y patea de 5 a 11 m: ataja el 88 % de los rasantes, el 73 % de los cargados y el 76 % de los colocados.
  - Si el delantero se le mete a 3 a 5 m: ataja el 90 %, casi siempre tirándose a los pies.
  - Para hacerle un gol en el mano a mano hay que definir antes, o picarla.
  - La simulación contaba mal de cerca (seguía "conduciendo" aunque el arquero ya le hubiera sacado la pelota); ya está corregida.

## 2026-11-28 — Modo práctica

### Decidido

- **Modo práctica:** yo contra el arquero, o contra una IA, eligiendo si la IA me presiona, se queda quieta o no hay nadie.

### Asumido

- **Dónde se elige:** en el lobby, en la misma lista que la duración: "Práctica: vos contra el arquero", "con un rival quieto" o "con un rival que presiona".
- **Cómo es:** sin reloj ni final. Los humanos atacan juntos el arco de la derecha, sin compañero IA. Arrancás en tres cuartos de cancha con la pelota al pie, y después de cada gol (festejo incluido) la pelota vuelve a tus pies. R también la devuelve.
- **Cambiar el rival en vivo:** cruz arriba o abajo del joystick, o F2.
- **El rival que presiona** solo defiende: presiona y barre como la IA, y si se queda con la pelota te la devuelve con un pase al medio segundo.

## 2026-11-28 — Fase 4½, idea 3: golpes y objetos (Claude Code)

### Asumido (números con F1, sección "Objetos")

- **Pegar a cualquiera** ya andaba: la barrida voltea a cualquier rival, tenga o no la pelota. No cambia la regla de que al que lleva la pelota no se la sacás chocándolo.
- **Cuándo se gana un objeto:** al que voltean con una barrida le toca uno al azar si su equipo va perdiendo o empatado (lo de empatado se puede apagar). Tenés lugar para uno solo. Tropezar por un objeto no da otro objeto, para que no se encadenen.
- **Cómo se usa:** LT (gatillo izquierdo) o Q en teclado, hacia donde apuntás o hacia donde mirás. El cartel arriba del jugador muestra el objeto que tiene.
- **Los 3 objetos:**
  - **Esporas de Champaka:** una nube de 2,5 m de radio que cae 5 m adelante tuyo y dura 3,5 s. El rival que pasa por ahí queda mareado 1,4 s: va al 55 % de velocidad, no puede hacer sprint y el stick se le tuerce hasta 70°.
  - **Chatarra de Pipo:** una trampa atrás tuyo que dura 10 s. El primer rival que la pisa queda 0,9 s en el piso y pierde la pelota.
  - **Lata:** sale para adelante a 18 m/s y rebota hasta 3 veces en las paredes (como mucho 2,5 s). Al rival que le pega lo voltea 0,9 s.
- **La IA los usa:** la lata, si tiene un rival a menos de 14 m; la chatarra, si la vienen corriendo de atrás; las esporas, si el rival que lleva la pelota está cerca.
- **Se borran** en el saque del medio y al reiniciar la práctica.
- **Medición:** en 3 minutos solo de IA se ganaron 28 objetos (12 latas, 8 chatarras, 8 esporas) y hubo 15 goles. Es bastante caos: a confirmar jugando.

## 2026-11-28 — Arreglo: el reloj en el saque del medio

### Asumido

- **El reloj se frena mientras se espera el saque del medio** y vuelve a correr cuando alguien toca la pelota. Antes seguía corriendo: con pocos segundos, el partido terminaba mientras el que sacaba esperaba.
- **Como mucho 5 s frenado** (`kickoff_clock_hold_max` en `match.tres`). Después corre igual, así el que va perdiendo no puede hacer tiempo sin sacar. *(Corregido el 2026-11-29: ver abajo.)*
- **Reloj frenado = celestito.** Mientras está frenado (saque o festejo), el reloj se ve celeste en vez de blanco.

## 2026-11-28 — Fase 4½, ideas 4 y 5: amague y paredes que aturden (Claude Code)

### Asumido (números con F1: "Amague", "Contra la pared" y "Amague y pared")

- **Botón de amague:** stick derecho de golpe para un lado (joystick) o U (teclado). Estaba libre: la cámara es fija.
- **Qué hace:** un enganche de 1,8 m en 0,18 s hacia donde movés el stick derecho. En teclado va para donde te movés con WASD; si estás quieto, de costado, una vez para cada lado. La pelota va pegada al pie y la seguís teniendo.
- **Esquivar:** durante 0,3 s desde que amagás, las barridas, los empujones y la lata te pasan de largo. Si la barrida pasa cerca, sale "¡AMAGUE!" con un hitstop chiquito, y el que barrió queda clavado como si hubiera errado. Hay que hacerlo justo: si amagás antes, te voltean igual. Se puede repetir cada 0,9 s.
- **La IA amaga** el 45 % de las barridas que le vienen de frente a menos de 2,2 m, para el lado que la saca de la línea.
- **Paredes que aturden:** si un empujón te estrella contra la pared a más de 1,5 m/s, quedás 1,1 s en el piso "aturdido" y perdés la pelota. Te tienen que empujar estando a medio metro, más o menos, de la pared. Si vas perdiendo o empatado, ganás un objeto, como cuando te voltean.
- **La barrida ahora empuja** al que voltea (8 m/s para donde venía la barrida), así barrer a alguien contra la pared también lo aturde.
- **Medición:** en 3 minutos solo de IA hubo 21 amagues, 5 aturdidos contra la pared y 59 volteados (barridas y objetos).

## 2026-11-29 — Fase 4½, idea 6: todo exagerado (Claude Code)

### Asumido (números con F1: "Gol exagerado" y "Relator")

- **Gol en cámara lenta:** apenas entra la pelota, el juego va al 20 % durante 1,3 s reales y la cámara se acerca al arco. Si venía una jugada épica, se estira hasta ahí. Además hay una lluvia de chispas doradas.
- **El grito de gol crece según el gol:** "¡GOL!", "¡GOOOL!", "¡GOOOOOOOL!" o "¡¡GOLAAAAAZO!!". Sale gigante, del color del equipo, y rebota; si es golazo, además tiembla. Cómo se mide el gol (de 0 a 3):
  - **Por el remate:** chilena = 3; volea o cabezazo = 2; colocado = 1.
  - **Suma 1** si fue desde más de 14 m, si hubo 2 o más toques de primera, o si fue jugada épica.
  - **El gol de oro** grita por lo menos como 2.
- **Relator bobo:** frases de texto abajo de la pantalla ("Relator: «…»"). Las frases están en `data/commentary.tres`, así se pueden cambiar sin tocar código. Habla en estos momentos:
  - el saque inicial, los goles (comunes, golazos y en contra), las atajadas y las jugadas épicas;
  - el gol de oro, los últimos 10 segundos y el final;
  - y a veces (60 %) en las barridas, los amagues, los golpes contra la pared y los objetos.
- **Cuándo habla:** lo importante (gol, final) pisa cualquier frase, y lo común espera 3 s entre frase y frase. Nunca repite la misma frase dos veces seguidas.
- **Últimos 10 segundos:** el reloj late en rojo y el relator avisa.
- **Los gritos con sonido y la hinchada quedan para la fase de sonido** (`PLAN_MVP.md`, Fase 6: "assets CC0. La hinchada va después"). Por ahora los gritos son en pantalla.

## 2026-11-29 — Arreglo: hacer tiempo en el saque

### Decidido

- **Si el que saca no saca, a los 5 s se libera el saque:** el reloj empieza a correr y los rivales ya pueden pasar la mitad de la cancha y entrar al círculo central a buscar la pelota. Antes el reloj corría pero los rivales seguían sin poder entrar, y el que iba ganando podía quedarse quieto hasta el final.
- Sale el cartel "¡Dale que se va! Ya pueden entrar a buscarla".

## 2026-11-30 — Fase 5: arqueros con personalidad (Claude Code)

### Asumido (números en `data/goalkeepers/champaka.tres` y `pipo.tres`; con F1, secciones CHAMPAKA y PIPO)

- **Quién ataja dónde:** Champaka defiende el arco izquierdo (Equipo Champaka) y Pipo el derecho (Equipo Pipo). El arquero "básico" de la Fase 3 (`basic.tres`) se borró.
- **Los números de `ARQUERO_IA.md` se llevaron a la escala que ya se probó jugando.** El básico, que ya estaba ajustado, es la mitad de camino entre los dos:
  - **Alcance al tirarse:** Champaka 0,95 m y Pipo 0,75 m hacia cada lado. El básico tenía 0,85 m.
  - **Reacción:** Champaka 0,21 s y Pipo 0,15 s.
  - **Globos:** Champaka tarda +0,45 s y Pipo +0,2 s. El doc decía +0,25 y +0,05, pero el básico ya tenía +0,35 porque los globos entraban todos.
  - **Altura:** Champaka 1,9 m ("salta poco") y Pipo 2,4 m.
  - **Cuerpo:** Champaka 0,48 m de radio y Pipo 0,38 m.
  - Velocidad, distancia a la línea, extra por cruzado y tiempo en el piso: los del doc, con Champaka 1 s en el piso.
- **Salir a achicar, por arquero** (antes era común a los dos):
  - **Champaka casi no sale:** como mucho 1,8 m, desde 7 m, y se tira a los pies a menos de 1,8 m. La pelota suelta la va a buscar solo a menos de 3 m. Achica un poco igual, porque pediste que en el mano a mano cueste.
  - **Pipo sale a cortar:** hasta 4,5 m, desde 10 m, y puede salir 3 m más allá del área. La pelota suelta la va a buscar a menos de 5 m.
- **Punto ciego de Pipo:** su izquierda (el parche), visto desde donde mira. Los tiros hacia ese lado le suman +0,15 s, llega un 25 % menos y dice "¿Eh?". El parche se ve en la cápsula, del lado ciego.
- **Panzazo (Champaka):** un tiro rasante (menos de 0,5 m) a más de 20 m/s, si no lo atrapa, lo despeja de panza a 24 m/s para adelante. Sale "¡PLOF! ¡Panzazo!" con sacudida.
- **Abrazo de oso:** cuando Champaka la atrapa, se aplasta abrazándola el segundo que la retiene.
- **Cansancio (común):**
  - **Sube:** +25 por cada tiro que le llega (tope 100).
  - **Baja:** −10 por segundo mientras no le patean.
  - **Lo hace más lento:** +0,03 s de reacción por cada 25 (tope +0,12 s).
  - **Se nota:** pasando 50 jadea (sube y baja) y se pone colorado.
- **Errores cómicos:**
  - **Cuándo:** 4 % base, más 1 % por cada 25 de cansancio. Solo en un tiro al que se tiró, nunca cuando le saca la pelota a uno que conduce.
  - **Límite:** como mucho uno cada 60 s por arquero.
  - **Champaka:** se le escapa entre las piernas (solo rasantes).
  - **Pipo:** la ataja, se tropieza y le queda servida adelante.
  - **Aviso:** sale "¡MOCO!" y el relator se burla.
  - **En los tests están apagados** (`tests/pre_run.gd`) para que no fallen por azar, salvo en el test de errores.
- **Festejos y enojos:** duran 0,9 s, con una frase en un globito arriba (las frases están en los `.tres`).
  - **Ataja:** salta contento.
  - **Tres atajadas seguidas:** festejo grande con otra frase.
  - **Gol en contra:** tiembla y se pone rojo.
  - **Error:** se inclina con vergüenza.
- **Contador de debug:** en la línea de debug del HUD, las atajadas, los tiros y el porcentaje de cada arquero, y su cansancio.
- **Medición** (`tests/sim/sim_keeper.gd`, ahora con los dos arqueros y sin cámara lenta, que antes falseaba un poco los números):
  - **Tiros libres al arco:** Pipo ataja el 61 % y Champaka el 60 %.
  - **Partido de 3 min solo IA:** Champaka 58 % y Pipo 64 %. Entra en la meta del 55 al 65 %.
  - **Conduciendo de 5 a 11 m:** Pipo ataja 78–88 % y Champaka 55–67 %.
  - **Mano a mano de 3 a 5 m:** Pipo ataja todo, porque sale a cortar; se le gana picándola o pasándola al costado, y eso la simulación no lo prueba. Champaka ataja 73–95 %.

## 2026-11-30 — Fase 6: personajes y habilidades (Claude Code)

### Asumido (números en `data/characters/` y `data/abilities/`; con F1, secciones PERSONAJE y HABILIDAD)

- **Multiplicadores:** los de `PERSONAJES.md`, aplicados sobre los valores base de `player_base.tres`.
  - **Tali:** "Velocidad ×0,95" vale también para el sprint.
  - **Uwey:** la "precisión del pase" (×1,25) agranda la ayuda al apuntar los pases.
  - **Pases:** la potencia de pase afecta el pase rasante, no el centro, que se calcula para caer donde está el compañero.
  - **Tiros:** la potencia de tiro afecta todos los tiros, también el globo, el colocado y los remates de cabeza, volea y chilena.
- **Habilidad:** LB, o E en teclado (ya estaba en el mapeo). Arriba de cada jugador hay una barrita celeste que se llena con el cooldown; llena, titila y el cartel dice "★ LB".
- **Furia (Tali):** 5 s, con un cooldown de 18 s que cuenta desde que la usás.
  - **Más bestia:** velocidad ×1,15, aceleración ×1,10 y tiro ×1,15.
  - **Contacto:** gana todas las divididas, aunque el otro la haya agarrado hasta 0,2 s antes. La barrida llega ×1,4 y el empujón corre ×2.
  - **Pero no toca fino:** el pase sale ×1,3 más fuerte.
  - **Se ve:** mientras falta el modelo de Furia, la cápsula se agranda un 20 % y titila en rojo. Al activarla hay sacudida, un hitstop corto y "¡¡FURIAAA!!".
- **Tiro de mercenario (Croco):** cooldown 12 s. Solo con la pelota al pie; si no, no hace nada ni gasta el cooldown. No se puede usar en el saque del medio.
  - **Más de 15 m del arco:** cañonazo recto a 36 m/s, con hitstop y jugada épica si va al arco.
  - **De 8 a 15 m:** comba de 24° a 21 m/s.
  - **Menos de 8 m:** picada a 9 m/s + 8 m/s para arriba.
  - **Apunta** con el doble de ayuda que un tiro común (×1,5).
- **Paso de sombra (Agucci):** cooldown 8 s. Dash de 5 m en 0,15 s hacia donde apuntás, con la pelota pegada.
  - **Intangible:** lo atraviesan los rivales, no lo pueden barrer ni empujar, y la pelota no rebota en nadie. Los arqueros sí lo frenan.
  - **Al salir:** 0,2 s sin poder barrer.
  - **Se ve violeta.** La estela de humo es un puf de partículas violetas al arrancar.
- **La pared de Stewie (Uwey):** cooldown 14 s. Stewie aparece a 4 m, corriendo en diagonal hacia adelante y hacia el medio a 6,5 m/s, y dura 3 s.
  - **El pase va a él:** mientras está, el pase de Uwey (A con el stick quieto, o apuntando más o menos para su lado) va a Stewie, un poco teledirigido.
  - **La devuelve de primera:** a 17 m/s, adonde va a estar Uwey en 0,5 s.
  - **No choca a nadie.** Si no le llega la pelota, se va saludando ("¡Chau!"). Es una cápsula chiquita del color del jugador.
- **La IA usa las habilidades** cuando la situación lo pide, con un 25 % de chance cada vez que piensa:
  - **Furia:** con el rival con pelota o una dividida a menos de 4,5 m.
  - **Mercenario:** a menos de 22 m del arco.
  - **Paso de sombra:** con un rival adelante a menos de 3 m.
  - **Pared:** con un rival adelante a menos de 5 m, y después se la pasa a Stewie.
- **El relator** a veces comenta las habilidades.
- **Escena de prueba (F5 sin lobby):** los humanos son Tali; los lugares de IA o quietos son uno de cada personaje (P2 Croco, P3 Agucci, P4 Uwey), para ver todas las habilidades.
- **Medición:** en 3 min solo de IA se usan todas las habilidades (Furia 8–9, Mercenario 6–8, Paso de sombra 4–6, Pared 4–8). Las atajadas cambian mucho de partido a partido porque hay pocos tiros; la medición firme sigue siendo la de 500 tiros (60–61 %).
- **Modelos `.glb` y animaciones:** quedan pendientes. Los modelos se copian de TalinortIA y hay que pedirle al usuario dónde están (`CLAUDE.md`).
