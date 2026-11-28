# ARQUERO_IA — cómo piensan Champaka y Pipo (versión 0)

Nov 28, 2026. Todos los números son **iniciales, para ajustar jugando**. Van en `data/goalkeepers/champaka.tres` y `data/goalkeepers/pipo.tres`, nunca en el código.

Marcas: **[decidido]** viene de lo que charlamos; **[propuesta]** es un detalle o un número para probar.

---

## Principios

1. **Ataja mucho, pero se le puede ganar** [decidido]. Un arquero perfecto frustra. Cada uno tiene puntos débiles que se aprenden jugando.
2. **Los dos son muy distintos** [decidido]: Champaka es una muralla que no sale; Pipo sale a cortar, pero tiene un punto ciego.
3. **Lo que hace se entiende mirándolo** [propuesta]. Si tarda en reaccionar o está cansado, se tiene que notar en la animación, no solo en un número.
4. **Nunca hace trampa** [propuesta]. Reacciona al tiro cuando sale, no antes, y no sabe lo que va a apretar el jugador.

**Meta de balance** [propuesta]: que ataje entre el **55 % y el 65 %** de los tiros que van al arco. Si ataja más, frustra; si ataja menos, los goles no valen nada.

## Reglas que valen para los dos

- **No se los puede mover ni voltear** [propuesta]. Chocar o barrer a un arquero no hace nada.
- **Son fijos en su área** [propuesta]: un rectángulo de 7 m de ancho × 4 m de largo delante del arco. Solo Pipo puede salir un poco más (ver su sección).
- **Cuando atrapan la pelota, nadie se la puede sacar** [propuesta]. La tienen hasta sacar.
- **No meten goles** [propuesta]: sus saques no pueden entrar en el arco rival. Si llegan a entrar, rebotan en una "pared invisible" con un efecto de chispa y una carcajada del público.

## Cómo piensa: los estados

El arquero es una máquina de estados simple. Cada estado es un pedazo de lógica pura, fácil de testear con GUT.

| Estado | Cuándo | Qué hace |
| --- | --- | --- |
| **Ubicarse** | Por defecto | Se para en la línea entre la pelota y el centro del arco, a cierta distancia de la línea. |
| **Atento** | Un rival con la pelota está a menos de 12 m del arco | Se agacha, se mueve más rápido y achica un poco el ángulo. |
| **Reaccionar** | Sale un tiro hacia su arco | Espera su tiempo de reacción sin moverse (todavía no "vio" el tiro). |
| **Atajar** | Terminó la reacción | Calcula por dónde va a pasar la pelota y se tira. Ver "Atajadas". |
| **Salir** | Solo Pipo, y Champaka en un caso | Va a cortar la pelota fuera de la línea. |
| **Con la pelota** | La atrapó | La retiene y saca. |
| **En el piso** | Después de tirarse | Se levanta. Mientras tanto, el arco queda medio regalado: hay que aprovechar el rebote. |
| **Festejar / enojarse** | Atajada buena o gol en contra | Reacción corta, sin cortar el juego. |

### Ubicarse [propuesta]

- Se para sobre la línea **pelota → centro del arco**.
- Distancia a la línea de gol: Champaka **0,8 m**, Pipo **1,5 m**.
- Se mueve con suavidad (no salta de un lado a otro con cada toque de la pelota): sigue el punto ideal con un retraso de **0,15 s**.
- Si la pelota está en la otra mitad de la cancha, se relaja en el centro del arco y hace alguna animación de aburrido.

### Reaccionar [propuesta]

Cuando sale un tiro hacia el arco, el arquero espera su **tiempo de reacción** antes de moverse. Ese tiempo se suma así:

```
reacción = base
         + extra por tiro cruzado (si el tiro cambia mucho de lado)
         + extra por globo (si la pelota va alta)
         + extra por punto ciego (solo Pipo)
         + extra por cansancio
```

Un **tiro cruzado** es el que entra por el lado contrario al que estaba cubriendo: el ángulo entre el arquero y el punto de llegada supera los **35°**.

### Atajadas [propuesta]

Terminada la reacción, el arquero calcula **dónde va a cruzar la pelota su línea** y se mueve o se tira hacia ahí.

- Si el punto queda dentro de su **alcance** (lo que se mueve en el tiempo que le queda + lo que estira el cuerpo), la ataja.
- Si no llega, es gol (o palo, si la pelota pega en el poste).

**Qué pasa cuando la toca** depende de lo fuerte que viene la pelota:

| Velocidad de la pelota | Resultado |
| --- | --- |
| Menos de 20 m/s | **La atrapa.** Pasa a "Con la pelota". |
| 20 a 30 m/s | **La desvía** al costado, hacia una esquina. |
| Más de 30 m/s (tiro cargado a fondo) | **Rebote al frente**, a 6-10 m/s. Peligro: hay que estar atento al rebote. |

Esto hace que los tiros cargados valgan la pena aunque los ataje: dejan rebotes.

### Con la pelota [propuesta]

- La retiene **1 s** antes de sacar.
- Saca con un pase fuerte al **compañero humano más libre** (el que tiene menos rivales cerca). Si los dos están marcados, la tira larga a una esquina.
- Mientras la tiene, los rivales no se pueden acercar a menos de 2 m (los empuja suavemente un campo invisible).

### En el piso [propuesta]

- Después de tirarse, queda en el piso **0,5 s** (Champaka **0,8 s**, que es grandote).
- Si la pelota rebota y vuelve, no la puede atajar hasta levantarse.

## Capitán Champaka

Tanque enorme y lento. Abajo del arco, una muralla; afuera, un ropero que no sabe para dónde ir.

### Números [propuesta]

| Stat | Valor |
| --- | --- |
| Distancia a la línea de gol | 0,8 m |
| Velocidad lateral | 4,5 m/s |
| Alcance al tirarse | 2,6 m (el más grande) |
| Alcance en altura | 2,1 m |
| Reacción base | 0,22 s |
| Extra por tiro cruzado | +0,12 s |
| Extra por globo | +0,25 s |
| Tiempo en el piso | 0,8 s |

### Movimientos

- **Abrazo de Oso** [decidido]: cuando atrapa la pelota, la abraza y la retiene 1 s antes de sacar. Animación de oso apretando un peluche.
- **Panzazo** [decidido]: si la pelota viene **rasante** (menos de 0,5 m de altura) y a más de 20 m/s, en lugar de desviarla la despeja de panza, lejos y hacia adelante. Sacudida de cámara y un "¡PLOF!".

### Cuándo sale [propuesta]

Casi nunca. Solo si la pelota está **suelta** a menos de **3 m** de él. Si no, se queda en el arco.

### Puntos débiles [decidido como idea; números en propuesta]

1. **Los cruzados:** tarda +0,12 s en reaccionar cuando el tiro va al lado contrario.
2. **Los globos:** tarda +0,25 s y salta poco. Un buen globo por arriba es la forma más clara de ganarle.
3. **El cansancio:** si le patean muchas veces seguidas, reacciona cada vez más lento (ver "Cansancio").
4. **El error cómico:** se le escapa entre las piernas (ver "Errores cómicos").

## General Pipo

Táctico tuerto. Más ágil y se anima a salir a cortar, pero del lado del parche no ve nada.

### Números [propuesta]

| Stat | Valor |
| --- | --- |
| Distancia a la línea de gol | 1,5 m |
| Velocidad lateral | 6,0 m/s |
| Velocidad saliendo | 7,0 m/s |
| Alcance al tirarse | 2,0 m |
| Alcance en altura | 2,4 m (bueno arriba) |
| Reacción base | 0,16 s |
| Extra por tiro cruzado | +0,06 s |
| Extra por globo | +0,05 s |
| Tiempo en el piso | 0,5 s |

### El punto ciego [propuesta]

- El **lado del parche** (a confirmar con el modelo: si el parche está en el ojo izquierdo, el punto ciego es su izquierda) es su debilidad.
- Los tiros que van hacia ese lado le suman **+0,15 s** de reacción y le restan **25 %** de alcance.
- Para que se aprenda: cuando un tiro entra por ahí, Pipo gira la cabeza tarde, con cara de "¿eh?".

### Cuándo sale [propuesta]

- Si un rival con la pelota está a menos de **6 m** del arco y no tiene un compañero cerca para pasarla, Pipo sale a achicar.
- Si la pelota está suelta a menos de **5 m**, sale a buscarla.
- Puede salir hasta **3 m** fuera del área; después vuelve corriendo.
- **Debilidad:** cuando sale, el arco queda vacío. Un pase atrás o un picado lo dejan pagando.

### La torretita de chatarra [propuesta]

- Como mucho cada **30 s**, si hay un rival con la pelota en su mitad, Pipo planta una torretita en uno de los palos (el de su punto ciego).
- Dura **8 s**, o hasta que desvíe un tiro.
- Si un tiro pasa a menos de **1 m** de ese palo, tiene un **50 %** de desviarlo afuera con un "¡PIUM!".
- Se ve clarito, así el rival sabe que tiene que patear al otro lado. Es una pista, no una trampa.
- **Va después del MVP** (ver `PLAN_MVP.md`).

### Puntos débiles

1. **El punto ciego** del lado del parche.
2. **Las salidas:** cuando sale, deja el arco vacío.
3. **Menos alcance** que Champaka: los tiros bien a los palos se le escapan.
4. **El cansancio y el error cómico**, como todos.

## Cansancio [propuesta]

Para que un ataque sostenido termine en gol.

- Cada tiro que le llega le suma **25** de cansancio (máximo 100).
- El cansancio baja **10 por segundo** cuando nadie le patea.
- Cada 25 de cansancio suma **+0,03 s** de reacción (como mucho, +0,12 s).
- Se nota: con cansancio alto jadea, transpira y se apoya en las rodillas entre tiro y tiro.

## Errores cómicos [propuesta]

De vez en cuando, en una pelota que debería atajar, se manda un moco.

- Probabilidad base: **4 %** por cada tiro que llega a atajar. Se suma **+1 %** por cada 25 de cansancio.
- Como mucho, **un error cada 60 s** por arquero, para que no parezca que el juego está roto.
- **Champaka:** la pelota se le escapa entre las piernas. Solo pasa con tiros rasantes.
- **Pipo:** la ataja, pero se tropieza con su propia torretita (o con nada) y le queda servida adelante.
- Después del error: animación de vergüenza y la hinchada que lo silba.

## Personalidad: festejos y enojos [decidido como idea; detalles en propuesta]

Las reacciones duran como mucho **1 s** y nunca frenan el juego.

| Situación | Champaka | Pipo |
| --- | --- | --- |
| Ataja | Aplaude y le salen esporas de alegría | Saludo militar |
| Ataja tres seguidas | Se golpea el pecho, que retumba | Le grita órdenes a sus defensores |
| Le hacen un gol | Pisa fuerte, se enoja y larga una nube de esporas | Se agarra la cabeza y se acomoda el parche |
| Error cómico | Se tapa la cara con las manos | Mira para los costados como si nada |

**Frases** [propuesta], en un globito o con voz más adelante:

- Champaka: "¡Acá no pasa ni el viento!", "Eso fue... un descuido táctico del hongo".
- Pipo: "¡Lo vi venir! Con un ojo, pero lo vi", "¿Por dónde entró eso?".

## Dificultad [propuesta, después del MVP]

Una opción antes del partido, que multiplica los tiempos de reacción:

| Nivel | Reacción | Errores cómicos |
| --- | --- | --- |
| Manco | ×1,4 | ×2 |
| Normal (por defecto) | ×1,0 | ×1 |
| Muralla | ×0,8 | ×0,5 |

Los dos arqueros tienen siempre el mismo nivel, para que nadie se queje.

## Qué testear con GUT [propuesta]

Toda esta lógica se escribe como funciones puras, así se testea sin abrir la cancha:

- El cálculo del punto donde la pelota cruza la línea del arquero.
- La suma del tiempo de reacción (cruzado, globo, punto ciego, cansancio).
- Si llega o no a una pelota, según su alcance y el tiempo que le queda.
- El resultado según la velocidad: atrapa, desvía o rebota.
- El cansancio: cómo sube y cómo baja.
- El límite de un error cómico cada 60 s.

## Formato de los datos [propuesta]

```gdscript
class_name GoalkeeperStats
extends Resource

@export var id: StringName
@export var line_distance: float          # m desde la línea de gol
@export var lateral_speed: float          # m/s
@export var rush_speed: float             # m/s al salir (0 si no sale)
@export var dive_reach: float             # m
@export var height_reach: float           # m
@export var reaction_base: float          # s
@export var reaction_cross_extra: float   # s
@export var reaction_lob_extra: float     # s
@export var blind_side_extra: float       # s (0 si no tiene punto ciego)
@export var blind_side_reach_mult: float  # 1.0 si no tiene punto ciego
@export var ground_time: float            # s en el piso
@export var catch_max_speed: float        # m/s; por debajo, la atrapa
@export var parry_max_speed: float        # m/s; por debajo, la desvía
@export var blunder_chance: float         # 0.04 = 4 %
```

Los valores comunes (cansancio, límite de errores, multiplicadores de dificultad) van en `data/goalkeeper_common.tres`.
