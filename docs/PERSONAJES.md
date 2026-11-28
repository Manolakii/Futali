# PERSONAJES — stats y habilidades (versión 0)

Nov 28, 2026. Todos los números son **iniciales, para ajustar jugando**. Van en archivos de datos (`data/characters/`), nunca en el código.

Marcas: **[decidido]** viene de lo que charlamos; **[propuesta]** es un número o detalle para probar.

---

## Cómo funcionan los stats

- **Stats distintos pero sutiles** [decidido]. Cada personaje usa los **valores base** multiplicados por un multiplicador propio. Ningún multiplicador se aleja más de ±15 % de 1,0 [propuesta], así nadie es "el roto". Lo que más los diferencia es la habilidad.
- Los arqueros tienen sus propios números en `ARQUERO_IA.md`.

## Valores base (jugadores de campo) [propuesta]

| Stat | Valor base | Notas |
| --- | --- | --- |
| Velocidad corriendo | 7,0 m/s | Con el stick a fondo. |
| Velocidad en sprint | 9,5 m/s | |
| Aceleración | 45 m/s² | Alta, para que responda al toque. |
| Frenado | 60 m/s² | Más que la aceleración: frenar se siente firme. |
| Giro | 720 °/s | Casi instantáneo. |
| Stamina de sprint | 100 | |
| Consumo de sprint | 35 por segundo | Unos 3 s de sprint seguido. |
| Recarga de stamina | 25 por segundo | Arranca 0,5 s después de soltar el sprint. |
| Velocidad del pase | 15 m/s | Rasante. |
| Velocidad del tiro | 22 m/s | Rasante. |
| Tiro cargado máximo | 32 m/s | |
| Tiempo de carga completa | 0,7 s | Pasado 1,0 s, sale alto y torcido. |
| Globo | 12 m/s horizontal + 9 m/s hacia arriba | |
| Tiro colocado | 17 m/s horizontal + 6,5 m/s hacia arriba | Más ayuda al apuntar (×1,5). |
| Peso | 1,0 | Solo desempata pelotas divididas, y pesa poco (ver abajo). |
| Barrida: distancia | 2,8 m | Era 3,5 m; se achicó probando (ver `DECISIONES.md`). |
| Barrida: si erra, queda clavado | 0,6 s | Para que no se barra sin parar. |
| Barrida: si toca algo, tarda en levantarse | 0,4 s | La barrida es sólida: no se levanta al toque. |
| Tiempo en el piso al caer | 0,6 s | |
| Invulnerable al levantarse | 0,4 s | Para que no lo volteen dos veces seguidas. |
| Ayuda al apuntar (joystick) | 8° | Corrige hacia el arco o el compañero. |
| Ayuda al apuntar (teclado) | 14° | |

### Choques y robos [decidido el principio; números en propuesta]

**El peso influye poco. Gana el que llega a la pelota** [decidido 2026-11-28]. Así los grandotes no quedan chetados.

Para sacarle la pelota a un rival hay tres formas, y ninguna depende del peso:

1. ~~**Tocar la pelota antes que él.**~~ *(Reemplazado el 2026-11-28: al que la lleva no se la sacan tocándola, solo barriendo. Tocarla sí sirve con la pelota suelta o en un pase. Ver `DECISIONES.md`.)*
2. **Tapar el pase o el tiro.** Si la pelota te pega en el cuerpo, rebota o queda para vos.
3. **Barrer.** La barrida que toca primero la pelota se la lleva puesta hasta el final y la deja en disputa, sin voltear a nadie *(cambiado el 2026-11-28)*. La que toca primero al jugador lo voltea (0,6 s en el piso), y la pelota queda suelta.

**Chocarse con el cuerpo no roba la pelota.** Si empujás al que la lleva, se tambalea un poquito (0,15 s, frena a la mitad), pero sigue con la pelota.

**El choque importa en la pelota dividida**, cuando está suelta y dos o más van a buscarla [propuesta]:

- La gana el que la toca primero.
- Si llegan casi juntos (menos de 0,1 s de diferencia), desempata un puntaje: **70 % quién está más cerca y mejor orientado hacia la pelota, 30 % el peso**.
- El empujón sirve para correr al rival de la línea de la pelota: lo desplaza un poco, pero no lo voltea.

El peso solo va de ×0,92 a ×1,05, así que en la práctica decide muy poco.

## Jugadores de campo

Los cuatro se pueden elegir y repetir [decidido].

### Tali, el Especial Superviviente

Tiene dos estados, como en TalinortIA: Normal (más flojito, con suerte) y Furia (una bestia).

| Stat | Normal | En Furia |
| --- | --- | --- |
| Velocidad | ×0,95 | ×1,15 |
| Potencia de tiro | ×1,00 | ×1,15 |
| Peso | ×1,05 | ×1,05 (igual; la Furia gana por otro lado) |
| Aceleración | ×0,95 | ×1,10 |

- **Suerte (pasiva, Normal)** [propuesta]: cuando la pelota rebota en una pared cerca suyo, un 15 % de las veces se desvía un poquito hacia él. Fuera del MVP; primero hay que ver si se nota.
- **Habilidad: Furia** [propuesta]
  - Dura **5 s**. Cooldown **18 s**.
  - Cambia al modelo de Furia, con un rugido y una sacudida corta de cámara al activarse.
  - **Gana todas las pelotas divididas**, aunque llegue un toque más tarde (hasta 0,2 s).
  - Su barrida llega más lejos (×1,4) y su empujón corre al rival el doble.
  - Mientras dura, no puede hacer pases finos: el pase sale ×1,3 más fuerte. Una bestia no toca de primera.

### Mercenario Croco

El más rápido del grupo.

| Stat | Multiplicador |
| --- | --- |
| Velocidad | ×1,08 |
| Sprint | ×1,05 |
| Aceleración | ×1,05 |
| Potencia de tiro | ×1,00 |
| Peso | ×0,97 |

- **Habilidad: Tiro de mercenario** [propuesta]. Como su arma, cambia según la distancia al arco.
  - Cooldown **12 s**. Se activa con la pelota al pie; sin pelota no hace nada (ni gasta el cooldown).
  - **Lejos (más de 15 m):** cañonazo recto a **36 m/s**, con estela fuerte y hitstop al salir.
  - **Media distancia (8 a 15 m):** tiro con mucha curva, que se abre y se cierra al palo.
  - **Cerca (menos de 8 m):** picado sutil por arriba del arquero.

### Agucci

El más escurridizo: gira y arranca más rápido que nadie, ideal para llegar primero a la pelota.

| Stat | Multiplicador |
| --- | --- |
| Velocidad | ×1,03 |
| Aceleración | ×1,12 |
| Giro | ×1,15 |
| Potencia de tiro | ×0,92 |
| Peso | ×0,92 |

- **Habilidad: Paso de sombra** [propuesta]
  - Cooldown **8 s** (el más corto, pero es un movimiento chico).
  - Dash de **5 m en 0,15 s** hacia donde apuntás. Si tiene la pelota, la lleva pegada.
  - Durante el dash es intangible: atraviesa rivales y no le pueden tapar la pelota ni barrerlo.
  - Deja una estela de humo violeta. Al salir, 0,2 s sin poder volver a usarlo ni barrer.

### Maestro Uwey y Stewie

Un personaje que son dos: el jugador maneja a Uwey y Stewie va solo.

| Stat | Multiplicador |
| --- | --- |
| Velocidad | ×1,00 |
| Potencia de pase | ×1,10 |
| Precisión del pase (ayuda al apuntar) | ×1,25 |
| Potencia de tiro | ×0,97 |
| Peso | ×1,00 |

- **Habilidad: La pared de Stewie** [propuesta]
  - Cooldown **14 s**.
  - Stewie aparece corriendo en diagonal hacia adelante, a unos 4 m de Uwey, y queda en la cancha **3 s**.
  - Si Uwey le pasa la pelota, Stewie la devuelve **de primera** al lugar hacia donde corre Uwey: una pared perfecta.
  - Si un rival le pasa por al lado, Stewie no lo marca ni lo choca: es puro apoyo.
  - Si Stewie no recibe la pelota, se va saludando.
  - Mientras falte el modelo: una cápsula chiquita del mismo color que el jugador.

## Arqueros

Son fijos, no se eligen para jugar de campo [decidido]. El comportamiento, los tiempos de reacción y los puntos débiles van en `ARQUERO_IA.md`. Acá solo va el resumen físico [propuesta]:

| Stat | Capitán Champaka | General Pipo |
| --- | --- | --- |
| Velocidad lateral en el arco | 4,5 m/s | 6,0 m/s |
| Alcance para atajar | Grande (2,6 m) | Mediano (2,0 m) |
| Peso (si alguien lo choca) | No se lo puede mover ni voltear | No se lo puede mover ni voltear |
| Estilo | Muralla que no sale | Sale a cortar, con punto ciego |

## Skins y festejos (para después del MVP) [propuesta]

Ideas para desbloquear jugando. Ninguna cambia los stats [decidido].

- **Tali:** camiseta de suplente con el número 0. Festejo: se tira de panza.
- **Croco:** casco de mercenario dorado. Festejo: cuenta billetes imaginarios.
- **Agucci:** capa con capucha. Festejo: desaparece y aparece en la otra punta.
- **Uwey y Stewie:** camisetas iguales. Festejo: Stewie lo levanta en andas.
- **Champaka:** sombrero de hongo gigante. Festejo de atajada: aplaude con esporas.
- **Pipo:** parche de oro. Festejo de atajada: saludo militar.

## Formato de los datos [propuesta]

Un archivo por personaje en `data/characters/`, con un `Resource` tipado de GDScript (`CharacterStats`). Ejemplo de los campos:

```gdscript
class_name CharacterStats
extends Resource

@export var id: StringName
@export var display_name: String
@export var speed_mult: float = 1.0
@export var sprint_mult: float = 1.0
@export var accel_mult: float = 1.0
@export var turn_mult: float = 1.0
@export var shot_power_mult: float = 1.0
@export var pass_power_mult: float = 1.0
@export var aim_assist_mult: float = 1.0
@export var weight_mult: float = 1.0
@export var ability: AbilityData
```

Los valores base van aparte, en `data/player_base.tres`, para cambiar a todos juntos de una.
