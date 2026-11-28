# GDD — Juego de fútbol de TalinortIA (versión 0)

Nov 28, 2026 · Nombre del juego: **a definir** (mientras tanto, "el juego").

Cada punto está marcado como **[decidido]** o **[propuesta]**. Lo decidido no se toca sin pasar por `DECISIONES.md`; las propuestas se pueden ajustar explicando por qué.

---

## 1. En una frase

Fulbito arcade 2 vs 2 en cancha chica y cerrada, con los personajes de TalinortIA, habilidades locas y un arquero IA con personalidad en cada arco. Partidos cortos, cero pausas y que patear se sienta bárbaro.

## 2. Pilares

1. **Que se sienta bien jugar** [decidido]. Patear, pasar y chocarse responde al toque y tiene peso. Si algo no se siente bien, se arregla antes de sumar cosas.
2. **Frenético y sin pausas** [decidido]. La pelota nunca sale, no hay faltas y los festejos se saltean.
3. **Nuestro** [decidido]. Los personajes, el humor y el lore de TalinortIA. Cada personaje se tiene que sentir como el amigo en el que está basado.
4. **Un arquero al que se le puede ganar** [decidido]. Los arqueros IA atajan mucho, pero tienen puntos débiles que se aprenden.

## 3. Formato

- **2 vs 2 humanos**, cada equipo con un **arquero IA** [decidido]. Total: 4 humanos y 2 IA.
- **Máximo 4 jugadores humanos:** hasta 4 joysticks, o 3 joysticks + 1 teclado [decidido].
- **Si faltan humanos**, el lugar vacío lo ocupa un jugador de campo IA, simple [propuesta]. Permite jugar 1 vs 1, 2 vs 1 o solo contra la IA. No entra en el MVP básico.
- **Equipos:** Equipo Champaka y Equipo Pipo, según quién ataja en su arco [propuesta]. Al empezar se sortea qué lado de la cancha le toca a cada uno [propuesta].
- **Colores:** cada jugador conserva su color de TalinortIA en el aro bajo los pies (P1 azul, P2 rojo, P3 verde lima, P4 amarillo) [decidido]. El equipo se distingue por la camiseta: verde hongo para el Equipo Champaka y naranja chatarra para el Equipo Pipo [propuesta].

## 4. Partido

- **Duración:** se elige antes de empezar [decidido]. Por defecto, **tiempo fijo + gol de oro** si hay empate [decidido].
  - Opciones de tiempo: 2, 3 (por defecto) o 5 minutos corridos [propuesta].
  - Opción alternativa: el primero a 3, 5 o 7 goles [propuesta].
  - El reloj no se frena nunca, salvo en el festejo de gol [propuesta].
- **Faltas:** no hay faltas, tarjetas ni penales en el partido normal. Todo vale [asumido, ver `DECISIONES.md`].
- **Después de un gol:** festejo corto de 2-3 segundos, salteable apretando cualquier botón, y saque del medio para el equipo que recibió el gol [asumido]. Mientras saca, el rival tiene que estar en su mitad durante 1 segundo [propuesta].
- **Saque inicial:** del medio, para el equipo sorteado [propuesta].

## 5. Cancha

- **Cerrada, con paredes que rebotan.** La pelota nunca sale [decidido].
- **Chica**, para que los 4 jugadores de campo estén siempre cerca de la pelota [decidido]. Medida inicial: **30 × 18 metros** (de pared a pared), arcos de 6 m de ancho y 2,2 m de alto (eran 5 × 2; se agrandaron probando, ver `DECISIONES.md`) [propuesta; se ajusta en el prototipo].
- **Esquinas redondeadas**, para que la pelota no quede trabada [propuesta].
- **Techo invisible** a unos 6 m, así un globo no se va al espacio [propuesta].
- **Cancha principal: el patio del Salón Beláustegui**, en el asteroide Birig Bamba [decidido]. Pinta de baby fútbol de club de barrio, pero espacial: paredes con publicidades truchas del lore, el cielo estrellado arriba y vecinos alienígenas mirando [propuesta].
- **Canchas futuras:** Talinorthland y un claro del Bosque Tuerto [propuesta]. No van en el MVP.

## 6. Cámara

- **Desde arriba en 3/4, mostrando toda la cancha**, como en TalinortIA [decidido].
- Fija, sin seguir a nadie. Como mucho un zoom muy leve según dónde está la pelota [propuesta].
- Sacudida corta en tiros cargados, choques fuertes y goles [propuesta].

## 7. La pelota

- **Física arcade, con código propio**, no un RigidBody [decidido]. Así controlamos el feel.
- Lo que maneja el código [propuesta]:
  - posición en el piso + **altura** aparte (para globos y piques);
  - velocidad con fricción del piso y del aire;
  - **rebote** en paredes y piso con pérdida de energía configurable;
  - **efecto** leve: un tiro con el stick girando curva un poquito;
  - tope de velocidad.
- **Conducción** [propuesta]: no hay "posesión" pegada como en el FIFA. Si corrés hacia la pelota, queda un poquito adelante tuyo con un imán suave. Un rival te la puede sacar metiéndose y tocándola antes, o barriendo. Así todo se siente vivo y peleado.
- **Estela** cuando va rápido [propuesta].
- Todos los números en `data/ball.tres` (o el formato de datos que se use), nunca en el código [decidido].

## 8. Controles

### Acciones [decidido]

- **Pase:** rasante, hacia el compañero o hacia donde apuntás.
- **Tiro:** fuerte y rasante.
- **Tiro cargado:** mantenés apretado tiro y sale más fuerte. Si cargás de más, sale alto y torcido [propuesta].
- **Globo:** tiro alto, para pasar por arriba de un rival o del arquero.
- **Tiro colocado** [decidido 2026-11-28]: más suave, levantado a media altura y **con comba**: sale abierto y se cierra hacia donde apuntaste. Se hace con R1 + Tiro.
- **Sprint:** correr más rápido, con stamina que se recarga [propuesta].
- **Barrida / empujón:** sin la pelota, para robarla.
- **Habilidad:** una por personaje, con cooldown (ver sección 9).

### Apuntar [decidido]

Con el stick izquierdo (el mismo con el que te movés), con **ayuda automática suave**: si apuntás más o menos al arco o al compañero, el juego corrige unos grados. En teclado la ayuda es un poco más fuerte [propuesta].

### Mapeo de botones [propuesta]

| Acción | Joystick (estilo Xbox) | Teclado |
| --- | --- | --- |
| Moverse / apuntar | Stick izquierdo | WASD |
| Pase (con pelota) / empujón (sin pelota) | A | J |
| Tiro (mantener = cargado; solo carga con la pelota cerca) | X | Espacio |
| Tiro colocado | RB + X [decidido] | I + Espacio |
| Globo | Y | K |
| Amague (esquiva barridas si lo hacés justo) | Stick derecho de golpe para un lado | U |
| Barrida (sin pelota) / pase aéreo o centro (con la pelota cerca) | B [decidido 2026-11-28] | L |
| Sprint | RT (gatillo derecho) | Shift izquierdo |
| Habilidad | LB (antes RB; ver `DECISIONES.md`) | E |
| Pausa | Start | Esc |

El que juega con teclado no usa mouse para apuntar, así todos juegan igual [propuesta].

### Choques y robos

- Se puede chocar, empujar y barrer, sin faltas [asumido].
- **El peso influye poco: gana el que llega a la pelota** [decidido]. Para robar hay que tapar el pase o el tiro, o barrer. Chocar con el cuerpo al que la lleva no se la saca.
- **El que lleva la pelota tiene mucho control** [decidido 2026-11-28]: tocándosela no se la sacás, solo barriendo. La barrida es sólida: se lleva la pelota puesta y la deja en disputa, y el que barre tarda en levantarse.
- **El choque importa en la pelota dividida**, cuando está suelta y la buscan dos o más [decidido].
- Solo la barrida que toca primero al jugador lo voltea. El que cae queda tirado **menos de 1 segundo** (0,6 s) y se levanta solo [asumido].
- El que hace la barrida queda clavado un momento si erra, para que no se pueda barrer sin parar [propuesta].
- Las reglas detalladas y los números están en `PERSONAJES.md`.

## 9. Personajes

### Jugadores de campo [decidido]

Tali, Mercenario Croco, Agucci y Maestro Uwey y Stewie. **Se pueden repetir:** si dos quieren a Tali, juegan dos Talis, cada uno con su color.

**Stats distintos pero sutiles** [decidido]: velocidad, potencia de tiro y peso al chocar cambian poco. Lo que más los diferencia es la habilidad. Los números van en `PERSONAJES.md`.

### Habilidades [decidido: una por personaje, con cooldown]

Las habilidades concretas son [propuesta]:

| Personaje | Habilidad | Qué hace |
| --- | --- | --- |
| Tali | **Furia** | Unos segundos más fuerte y más rápido; gana todas las pelotas divididas y barre más lejos. Cambia al modelo de Furia. |
| Mercenario Croco | **Tiro de mercenario** | Un tiro que cambia según la distancia al arco: de lejos, cañonazo recto; de cerca, picado sutil. |
| Agucci | **Paso de sombra** | Un dash corto con la pelota pegada al pie, que atraviesa a un rival. |
| Maestro Uwey y Stewie | **La pared de Stewie** | Stewie aparece corriendo solo un par de segundos; si le pasás la pelota, te la devuelve al toque (una pared). Estilo "uno maneja y el otro va solo", como en TalinortIA. |

### Arqueros [decidido]

**Capitán Champaka** ataja para un equipo y **General Pipo** para el otro. Son **fijos de arqueros**: no se eligen para jugar de campo. Su comportamiento detallado va en `ARQUERO_IA.md`. En resumen [propuesta]:

- **Champaka:** la muralla. Enorme, lento para salir. Atrapa con el **Abrazo de Oso** y despeja rasantes con el **Panzazo**. Flojo en los globos y en los cruzados.
- **Pipo:** el táctico tuerto. Más ágil y se anima a salir, pero tiene un **punto ciego del lado del parche**. De vez en cuando planta una **torretita de chatarra** en un palo que desvía un tiro.

Ninguno es perfecto: tienen tiempo de reacción, se cansan si les patean seguido y cada tanto se mandan un error cómico [decidido como principio; los números van en `ARQUERO_IA.md`].

## 10. Modos

Todos decididos como parte del juego; el MVP arranca **solo con Partido rápido** [decidido].

1. **Partido rápido:** elegís personaje, equipo y duración, y a jugar.
2. **Torneo entre amigos:** varias rondas cambiando las parejas, con una tabla individual de quién ganó más partidos e hizo más goles [propuesta para el formato].
3. **Modo loco:** reglas raras que se pueden combinar [propuesta]: varias pelotas, cancha que se achica, habilidades sin cooldown, pelota de hongo que rebota el doble.
4. **Penales contra el arquero:** para practicar contra Champaka y Pipo, y como desempate opcional en el Torneo [propuesta].

## 11. Progresión

- **Skins y festejos desbloqueables** jugando [decidido]. Nada que cambie cómo se juega [decidido].
- Se desbloquean por logros chistosos (ejemplos [propuesta]: "Hacele 3 goles a Champaka entre las piernas", "Ganá un partido sin usar la habilidad") o por partidos jugados.
- Además se guardan estadísticas por jugador: goles, partidos ganados, atajadas sufridas, para cargarse entre amigos [propuesta].
- Va después del MVP.

## 12. Flujo y menús [propuesta]

1. Pantalla de título.
2. **"Apretá un botón para unirte"** (reusado de TalinortIA). Cada jugador elige equipo moviéndose a izquierda o derecha.
3. Elección de personaje (se pueden repetir).
4. Opciones del partido: duración y cancha.
5. Partido.
6. Resultado, con el jugador destacado y un festejo. Botón para revancha inmediata.

## 13. Presentación

- **Estilo visual:** semirrealista estilizado, como TalinortIA, con contorno fino en los personajes y el aro del color del jugador bajo los pies [decidido].
- **Modelos:** se copian los `.glb` de Tali, Pipo y Champaka. Croco, Agucci y Uwey/Stewie van con cápsulas del color del jugador hasta tener modelo [decidido].
- **Animaciones que faltan:** patear, pasar, barrer, atajar y festejar [decidido que hacen falta].
- **Feel** [propuesta]: hitstop corto (unos 60 ms) en tiros cargados y choques fuertes, sacudida de cámara, estela en la pelota, partículas al rebotar en la pared.
- **Sonido** [propuesta]: patada con mucho cuerpo, rebote seco en la pared, hinchada alienígena que reacciona, un relator con frases cortas y bobas.
- **Textos:** todo en español rioplatense, con humor [decidido].

## 14. Tecnología

- Godot 4.7 con GDScript tipado, Forward+, 60 fps a 1080p, presets de calidad para Remote Play [decidido].
- Datos separados del código, autoloads (`Events`, `MatchState`, `PlayerManager`, `Balance`, `GameSettings`), tests de lógica con GUT [decidido].
- Proyecto, carpeta y repositorio aparte de TalinortIA; lo que se reusa se copia, nunca se enlaza [decidido].

## 16. El vicio [decidido 2026-11-28 como rumbo; los detalles en propuesta]

Lo que hace adictivo a un fútbol arcade de contacto, hecho a nuestra manera:

1. ~~**Súper tiro:** cargás a fondo y aparece un minijuego de timing (frenar una barra en el punto justo). Si lo clavás, sale un tiro especial que puede valer 2 goles. El arquero tiene su propio minijuego para tapar.~~ *(Reemplazado el 2026-11-28 por las jugadas épicas: al probarlo era imposible y no gustó.)*
   **Jugadas épicas** [decidido 2026-11-28]: con una chilena, o con un bombazo al arco o al palo, todo pasa a súper cámara lenta desde que patea hasta que se define (gol, atajada o afuera), con la cámara acercándose a la pelota.
2. **Pegar es parte del juego:** se puede voltear a cualquiera, tenga o no la pelota. Si a tu equipo le pegan, recibe un **objeto** del mundo TalinortIA (por ejemplo: esporas de Champaka que marean, chatarra de Pipo que hace tropezar, una lata que rebota). Ayuda solo al que va perdiendo.
3. **Pase de primera:** si tocás de primera al recibir, el tiro sale más fuerte y el arquero reacciona peor.
4. **Amague:** un botón para esquivar una barrida si lo hacés justo a tiempo.
5. **Paredes que aturden:** si empujás a un rival contra la pared del patio del Salón Beláustegui, queda aturdido un momento.
6. **Todo exagerado:** goles con cámara lenta, gritos, el relator bobo y la hinchada alienígena.

## 15. Fuera del MVP

Torneo, Modo loco, Penales, progresión, canchas extra, jugadores de campo IA para rellenar, repetición de goles y relator. Todo esto ya está pensado, pero va después de que patear sea divertido.
