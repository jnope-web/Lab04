# Laboratorio 4: Circuitos secuenciales, contadores y PWM

**Integrantes:**
- Julian Ricardo Pinzón Rodríguez
- Carlos David Camacho Urrea
- John Harold Nope Aguilar

En este laboratorio diseñamos, simulamos e implementamos tres sistemas digitales en Verilog sobre una FPGA:

1. Una **máquina de estados finitos (FSM)** que detecta la secuencia `1011` (Laboratorio 4, parte 1).
2. Un **generador PWM** que cambia el brillo de un LED según los interruptores (Laboratorio 4, parte 1).
3. Un **generador PWM para posicionar un servomotor** (Laboratorio 4, parte 2).

## Resumen rápido

| Diseño | Idea central | Reloj de trabajo | Resultado clave |
|---|---|---|---|
| FSM `1011` | Máquina de **Moore** de 5 estados con traslape y salida extendida a 2 pulsos | 0,5 Hz (divisor `LIMITE = 50_000_000`) | 3 detecciones de 3 esperadas, LED en alto 4 s |
| PWM del LED | Divisor + contador de 4 bits + comparador estructural | 10 kHz → PWM de 625 Hz | Duty de 0 % a 93,75 % en pasos de 6,25 % |
| PWM del servo | Contador de 20 bits (periodo 20 ms) + codificador + registro de ancho | 50 MHz directo | Pulsos de 1 ms a 2 ms en 16 posiciones (12° por paso) |

## Contenido

1. [Tarjeta y herramientas](#1-tarjeta-y-herramientas)
2. [Organización de los archivos](#2-organización-de-los-archivos)
3. [FSM detectora de la secuencia 1011](#3-fsm-detectora-de-la-secuencia-1011)
4. [Generador PWM para un LED](#4-generador-pwm-para-un-led)
5. [Control de un servomotor con PWM](#5-control-de-un-servomotor-con-pwm)
6. [Cómo simular](#6-cómo-simular)
7. [Implementación en la tarjeta](#7-implementación-en-la-tarjeta)
8. [Tabla resumen de parámetros](#8-tabla-resumen-de-parámetros)
9. [Conclusiones](#9-conclusiones)

---

## 1. Tarjeta y herramientas

- Tarjeta: **CoreEP4CE6** (FPGA Cyclone IV `EP4CE6E22C8`) montada sobre la base **DVK601**.
- Reloj: oscilador de **50 MHz** de la Core, en el `PIN_23`.
- **Quartus Prime 25.1 Lite** para sintetizar y programar.
- **Icarus Verilog** y **GTKWave** para la simulación.

### Montaje físico

Quisimos usar lo menos posible por fuera de la tarjeta, para no llenar la protoboard de cables. Por eso hicimos todo sobre el **mismo montaje del laboratorio 2, sin desconectar nada**:

| Del montaje del lab 2 | Pin | En este laboratorio |
|---|---|---|
| Interruptores 1 a 4 del DIP de 8 | PIN_54, PIN_51, PIN_50, PIN_59 | los 4 bits de entrada (el 1 es el bit 0, el LSB) |
| Interruptores 5 a 8 del DIP de 8 | PIN_64, PIN_66, PIN_68, PIN_70 | no se usan |
| Interruptor del DIP de 2 | PIN_72 | reinicio (ON = reinicia) |
| LED verde con resistencia de 330 Ω | PIN_74 | salida de la FSM y del PWM; señal del servo |
| LEDs L1 a L4 de la Core | PIN_3, 7, 10, 11 | salidas de apoyo |

Los interruptores van a GND y usan la resistencia de *pull-up* interna de la FPGA, así que no llevan resistencias externas. Lo único que agregamos en la parte 2 es el servomotor y su fuente de 5 V.

Los pines que un proyecto no usa (por ejemplo los interruptores 5 a 8) Quartus los deja como entradas con *pull-up* débil, que es su opción por defecto en *Device and Pin Options → Unused Pins*. Por eso da igual en qué posición queden esos interruptores.

### Lógica negativa y módulos `top_...`

Los interruptores dan **0 cuando están en ON** y los LEDs de la Core **encienden con 0**. Por eso cada diseño tiene un módulo `top_...` que niega entradas y salidas; los módulos de adentro trabajan con lógica normal (1 = activo). El LED verde externo enciende con 1 y va sin negar.

---

## 2. Organización de los archivos

```
lab04/
├── README.md
├── figs/
│   ├── sim_detector_1011.png      captura de GTKWave de la FSM
│   ├── sim_generador_pwm.png      captura de GTKWave del PWM del LED
│   ├── sim_servo_pwm.png          captura de GTKWave del PWM del servo
│   └── fotos/                     fotos de los tres montajes
├── parte_a/
│   ├── fsm_1011/
│   │   ├── divisor_frecuencia.v
│   │   ├── detector_1011.v        FSM de Moore
│   │   ├── detector_1011_tb.v     testbench
│   │   ├── top_detector.v         top para la tarjeta
│   │   └── fsm_1011.qpf / .qsf    proyecto de Quartus con los pines
│   └── pwm_led/
│       ├── divisor_frecuencia.v
│       ├── contador4bit.v
│       ├── comparador4bit.v       comparador estructural
│       ├── generador_pwm.v        integración (clk, switches[4:0], LED)
│       ├── generador_pwm_tb.v     testbench
│       ├── top_pwm_led.v          top para la tarjeta
│       └── pwm_led.qpf / .qsf
└── parte_b/
    └── servo/
        ├── codificador_servo.v    4 bits -> ciclos de reloj
        ├── servo_pwm.v            contador, comparadores y registro del ancho
        ├── servo_pwm_tb.v         testbench
        ├── top_servo.v            top para la tarjeta
        └── servo.qpf / .qsf
```

`divisor_frecuencia.v` está repetido en las dos carpetas de la parte A para que cada proyecto de Quartus tenga sus archivos completos.

---

## 3. FSM detectora de la secuencia 1011

### Qué pide la guía

Detectar la secuencia `1011` en una entrada de 1 bit y, cuando aparezca, encender un LED durante dos pulsos de reloj.

### Cómo lo pensamos

Hicimos una máquina de **Moore**, donde la salida depende solo del estado, y cada estado dice cuánto de la secuencia llevamos:

| Estado | Lo que llevamos | entrada = 0 | entrada = 1 | Salida |
|:-----:|:---------------:|:-----------:|:-----------:|:------:|
| S0 | nada   | S0 | S1 | 0 |
| S1 | `1`    | S2 | S1 | 0 |
| S2 | `10`   | S0 | S3 | 0 |
| S3 | `101`  | S2 | S4 | 0 |
| S4 | `1011` | S2 | S1 | 1 |

### Diagrama de estados

```mermaid
stateDiagram-v2
    direction LR
    [*] --> S0 : rst = 1
    S0: S0 · nada
    S0: Y = 0
    S1: S1 · "1"
    S1: Y = 0
    S2: S2 · "10"
    S2: Y = 0
    S3: S3 · "101"
    S3: Y = 0
    S4: S4 · "1011"
    S4: Y = 1
    S0 --> S0 : 0
    S0 --> S1 : 1
    S1 --> S1 : 1
    S1 --> S2 : 0
    S2 --> S0 : 0
    S2 --> S3 : 1
    S3 --> S2 : 0
    S3 --> S4 : 1
    S4 --> S2 : 0
    S4 --> S1 : 1
```
<p align="center"><em>Figura 1. Diagrama de estados de la FSM de Moore. La salida Y está dentro de cada estado y las etiquetas de las flechas son el valor de la entrada.</em></p>

<p align="center">
  <img src="diagrama_estados_fsm.png" alt="Diagrama de estados del detector 1011 con las salidas y el código del LED" width="900">
</p>
<p align="center"><em>Figura 2. Versión dibujada del diagrama de estados del detector <code>1011</code>: cada flecha lleva el valor de la entrada leída en el flanco de subida del reloj (0,5 Hz en la tarjeta), S4 es el estado de detección (<code>led = 1</code>) y abajo está el código que alarga el LED a dos pulsos.</em></p>

La secuencia "feliz" es el camino `S0 → S1 → S2 → S3 → S4` con las entradas `1`, `0`, `1`, `1`. Todas las demás flechas son **regresos**: para cada uno nos preguntamos qué parte de `1011` nos sirve después del bit nuevo. Por ejemplo, en S3 llevamos `101`; si llega un 0 queda `1010`, y el final `10` sigue sirviendo, entonces volvemos a S2 y no a S0.

| Regreso | Por qué |
|---|---|
| `S0 --0--> S0` | seguimos sin llevar nada |
| `S1 --1--> S1` | `11`: el último `1` sigue siendo un posible inicio |
| `S2 --0--> S0` | `100`: no queda ningún sufijo útil |
| `S3 --0--> S2` | `1010`: el sufijo `10` sirve |
| `S4 --0--> S2` | `10110`: el sufijo `10` sirve |
| `S4 --1--> S1` | `10111`: el último `1` es un nuevo inicio |

Dejamos que haya **traslape**: el último 1 de una secuencia puede ser el primero de la siguiente. Con `1011011` el circuito detecta dos veces (`S4 --0--> S2` y `S2 --1--> S3 --1--> S4`).

> **¿Por qué Moore y no Mealy?** En Moore la salida solo cambia con el reloj (viene de un estado), así que no hay glitches por cambios de la entrada a mitad del ciclo, y encaja de forma natural con la extensión de la salida a dos pulsos.

### LED durante dos pulsos

La máquina solo pasa un pulso en S4. Para que el LED dure dos, agregamos un flip-flop `segundo_pulso` que guarda si en el pulso anterior estábamos en S4:

```verilog
segundo_pulso <= (estado == S4);
assign led = (estado == S4) | segundo_pulso;
```

Con `1011` no se puede volver a detectar antes de tres pulsos, así que los dos pulsos del LED nunca se cruzan con una detección nueva.

### Reloj de 0,5 Hz

Con los 50 MHz de la tarjeta el LED duraría 40 ns y no se vería. En el top bajamos el reloj a 0,5 Hz con el divisor de frecuencia (`LIMITE = 50_000_000`):

$$f = \frac{50\ \text{MHz}}{2 \times 50\,000\,000} = 0{,}5\ \text{Hz}$$

Primero probamos con 1 Hz, pero en la tarjeta era muy rápido para mover el interruptor a mano entre un pulso y otro. Con 0,5 Hz cada pulso dura 2 segundos y el LED queda encendido 4 segundos. Para contar hasta 50 000 000 el contador del divisor necesita 26 bits ($2^{25} = 33\,554\,432 < 50\,000\,000 \le 2^{26} = 67\,108\,864$). El reinicio es **asíncrono** para que actúe apenas subimos el interruptor del DIP de 2, sin esperar al reloj lento.

### Diagrama de bloques del montaje

```mermaid
flowchart TB
    CLK(["clk<br/>50 MHz<br/>PIN_23"]) --> DIV["divisor_frecuencia<br/>LIMITE = 50 000 000<br/>contador de 26 bits"]
    DIV -- "clk_div = 0,5 Hz" --> FSM
    SW1(["Interruptor 1<br/>PIN_54"]) --> N1["NOT<br/>(DIP activo en 0)"]
    N1 -- "entrada" --> FSM
    SW2(["DIP de 2<br/>PIN_72"]) --> N2["NOT"]
    N2 -- "rst (asíncrono)" --> FSM
    subgraph DET ["detector_1011"]
        direction TB
        FSM["FSM de Moore<br/>S0 · S1 · S2 · S3 · S4"] -- "estado == S4" --> OR(("OR"))
        FSM -- "estado == S4" --> FF["flip-flop<br/>segundo_pulso"]
        FF --> OR
    end
    OR -- "led" --> NL["NOT<br/>(L1 enciende con 0)"]
    NL --> L1(["L1 · PIN_3"])
    OR -- "led (sin negar)" --> LV(["LED verde<br/>PIN_74"])
    N1 -. "apoyo" .-> L2(["L2 · PIN_7"])
    DIV -. "apoyo" .-> L4(["L4 · PIN_11"])
```
<p align="center"><em>Figura 3. Diagrama de bloques de la FSM en la tarjeta: divisor de frecuencia, negación de las entradas (lógica negativa), detector con su flip-flop de segundo pulso y salidas a L1 y al LED verde.</em></p>

### Simulación

El testbench prueba la FSM sola, con un reloj de 10 ns, y le manda 20 bits: `0101 1011 0011 0101 1100` (`5B35C` en hexadecimal). Ahí hay una detección normal, una con traslape y un caso `1010` que no debe detectar.

```
pulso | entrada | estado | led
------+---------+--------+----
   1  |    0    |   S0   |  0
   2  |    1    |   S1   |  0
   3  |    0    |   S2   |  0
   4  |    1    |   S3   |  0
   5  |    1    |   S4   |  1
   6  |    0    |   S2   |  1
   7  |    1    |   S3   |  0
   8  |    1    |   S4   |  1
   9  |    0    |   S2   |  1
  10  |    0    |   S0   |  0
  11  |    1    |   S1   |  0
  12  |    1    |   S1   |  0
  13  |    0    |   S2   |  0
  14  |    1    |   S3   |  0
  15  |    0    |   S2   |  0
  16  |    1    |   S3   |  0
  17  |    1    |   S4   |  1
  18  |    1    |   S1   |  1
  19  |    0    |   S2   |  0
  20  |    0    |   S0   |  0
Detecciones: 3 (esperabamos 3)
```

Qué se comprueba en la tabla:

- **Pulsos 5 y 8:** `1011` y `1011` con traslape (el `1` del pulso 5 se reutiliza dentro de `1011` en los pulsos 5 a 8).
- **Pulso 15:** el caso `1010` **no** detecta: la máquina pasa por S3 pero vuelve a S2 con el 0.
- **Pulso 17:** detección final, con un `1` más en el pulso 18 que lleva a S1.
- En cada detección el LED queda en 1 ese pulso **y el siguiente** (pulsos 5-6, 8-9 y 17-18).

<p align="center">
  <img src="sim_detector_1011.png" alt="Simulación en GTKWave del detector 1011" width="900">
</p>
<p align="center"><em>Figura 4. Captura de GTKWave del testbench de la FSM. <code>bits</code> = 5B35C, <code>pulso</code> cuenta de 1 a 20, <code>detecciones</code> pasa de 0 a 3 y <code>led</code> sube en los pulsos 5, 8 y 17 durante dos ciclos de reloj.</em></p>

### En la tarjeta

| Señal | Dónde |
|-------|-------|
| Entrada | interruptor 1 del DIP de 8 (PIN_54) |
| Reinicio | interruptor del DIP de 2 (PIN_72) |
| LED verde y L1 | secuencia detectada (4 segundos) |
| L2 | lo que está leyendo el interruptor |
| L4 | reloj de 0,5 Hz: cuando enciende, la FSM lee el bit |

En la prueba se pone el bit con el interruptor 1 y se espera a que L4 encienda (ahí lo lee). Con ON, OFF, ON, ON, el LED verde y L1 se encienden 4 segundos.

<p align="center">
  <img src="montaje_fsm.png" alt="Montaje físico de la FSM en la CoreEP4CE6 sobre protoboard" width="300">
</p>
<p align="center"><em>Figura 5. Montaje de la FSM sobre la CoreEP4CE6/DVK601. El LED verde (abajo) se enciende cuando se detecta 1011.</em></p>

---

## 4. Generador PWM para un LED

### Diagrama de bloques

```mermaid
flowchart LR
    CLK(["clk<br/>50 MHz"]) --> DIV["divisor_frecuencia<br/>LIMITE = 2500"]
    DIV -- "clk_div<br/>10 kHz" --> CNT["contador4bit<br/>0 → 15 → 0<br/>reinicio síncrono"]
    CNT -- "contador[3:0]" --> CMP["comparador4bit<br/>(estructural)<br/>contador #lt; duty"]
    SWD(["switches[3:0]<br/>= duty"]) -- "duty[3:0]" --> CMP
    SWR(["switches[4]<br/>reinicio"]) --> CNT
    CMP -- "PWM<br/>625 Hz" --> LED(["LED<br/>verde + L1"])
```
<p align="center"><em>Figura 6. Arquitectura del generador PWM: divisor de frecuencia, contador de 4 bits y comparador estructural. <code>switches[3:0]</code> fija el duty y <code>switches[4]</code> reinicia el contador.</em></p>

Versión en texto, con la interfaz de la guía:

```
             +-------------+  clk_div   +-------------+  contador   +-----------------+
  clk ------>|  divisor de |----------->|  contador   |------------>|  comparador     |
  50 MHz     |  frecuencia |  10 kHz    |  de 4 bits  |   [3:0]     |  estructural    |-----> LED
             +-------------+            +-------------+             |  contador<duty  |
                                              ^                     +-----------------+
                                              |                              ^
  switches[4] --------------------------------+ reinicio                     |
  switches[3:0] = duty -------------------------------------------------------+
```

### Descripción de cada módulo

- **`divisor_frecuencia.v`**: cuenta ciclos de los 50 MHz y cada `LIMITE` ciclos invierte `clk_div`. Es un sistema secuencial y lo reutilizamos en la FSM.
- **`contador4bit.v`**: contador binario de 4 bits con el flanco de subida de `clk_div`. Va de 0 a 15 y vuelve solo a 0 al desbordarse. El reinicio es síncrono para que todo el sistema cambie solo con el reloj.
- **`comparador4bit.v`**: hecho de forma **estructural**, solo con compuertas `not`, `xnor`, `and` y `or`. Compara del bit más significativo hacia abajo: el primer bit donde son distintos decide.

  $$PWM = m_3 + i_3 m_2 + i_3 i_2 m_1 + i_3 i_2 i_1 m_0$$

  donde $i_k = \overline{c_k \oplus d_k}$ (los bits son iguales) y $m_k = \overline{c_k}\,d_k$ (el bit del contador es 0 y el del duty es 1), es decir, $c_k < d_k$ a nivel de bit.
- **`generador_pwm.v`**: une los tres módulos con la interfaz de la guía: entradas `clk` y `switches[4:0]`, salida `LED`. Tomamos `duty = switches[3:0]` y usamos `switches[4]` como reinicio del contador.
- **`top_pwm_led.v`**: adapta el diseño a la tarjeta con el montaje del lab 2. `switches[3:0]` salen de los interruptores 1 a 4 del DIP de 8 y `switches[4]` del interruptor del DIP de 2. La salida `LED` va al LED verde con su resistencia de 330 Ω (PIN_74) y también a L1 de la Core.

### El comparador estructural

```mermaid
flowchart LR
    C(["contador c3..c0"]) --> X["xnor por bit<br/>i_k = c_k ≡ d_k"]
    D(["duty d3..d0"]) --> X
    C --> M["not + and por bit<br/>m_k = ¬c_k · d_k"]
    D --> M
    X --> T["and de términos<br/>i3·m2 · i3·i2·m1 · i3·i2·i1·m0"]
    M --> T
    M -- "m3" --> O(("OR"))
    T --> O
    O --> P(["PWM = (contador #lt; duty)"])
```
<p align="center"><em>Figura 7. Estructura del comparador: un <code>xnor</code> por bit para saber si son iguales, <code>not</code> + <code>and</code> por bit para saber si el contador es menor, y una compuerta <code>or</code> que reúne los cuatro casos.</em></p>

La expresión se lee de izquierda a derecha como "el contador es menor que el duty si":

1. el bit 3 del contador es 0 y el del duty es 1 ($m_3$); **o**
2. el bit 3 es igual y en el bit 2 el contador es 0 y el duty 1 ($i_3 m_2$); **o**
3. los bits 3 y 2 son iguales y en el bit 1 se cumple $m_1$ ($i_3 i_2 m_1$); **o**
4. los bits 3, 2 y 1 son iguales y en el bit 0 se cumple $m_0$ ($i_3 i_2 i_1 m_0$).

Si los cuatro bits son iguales, `contador == duty` y la salida es 0 (no es estrictamente menor).

### Justificación del divisor de frecuencia

Si el contador fuera directo con los 50 MHz, el PWM quedaría en 50 MHz / 16 = 3,125 MHz. La guía pide reducir la frecuencia con un divisor, y para un LED no hace falta tanta. Escogimos `LIMITE = 2500`, que deja el reloj del contador en 10 kHz y el PWM en 625 Hz. Con eso el ojo no alcanza a ver el parpadeo (por encima de unos 100 Hz se ve como brillo continuo) y lo que cambia al mover los interruptores es el brillo.

Si se quiere ver el LED prendiendo y apagando para comprobar el ciclo útil, basta con poner `LIMITE = 1_562_500` en `generador_pwm.v`: el contador queda en 16 Hz y el PWM en 1 Hz.

### Cálculo de la frecuencia del PWM

$$f_{div} = \frac{f_{clk}}{2 \cdot LIMITE} = \frac{50\,000\,000}{2 \cdot 2500} = 10\ \text{kHz}$$

$$f_{PWM} = \frac{f_{div}}{2^N} = \frac{10\ \text{kHz}}{2^4} = 625\ \text{Hz} \qquad T_{PWM} = 1{,}6\ \text{ms}$$

Cada valor del duty suma $T_{PWM}/16 = 100\ \mu s$ en alto:

| duty (`switches[3:0]`) | Duty cycle | Tiempo en alto |
|:---:|:---:|:---:|
| 0  | 0 %     | 0 ms (apagado) |
| 1  | 6,25 %  | 0,1 ms |
| 4  | 25 %    | 0,4 ms |
| 8  | 50 %    | 0,8 ms |
| 12 | 75 %    | 1,2 ms |
| 15 | 93,75 % | 1,5 ms |

Con 4 bits el máximo es 15/16, así que el LED nunca queda encendido al 100 %. La fórmula general es

$$\text{Duty} = \frac{\text{duty}}{2^N} \times 100\ \%$$

### Formas de onda esperadas

```
PWM del LED  (1 carácter = 0,1 ms; periodo = 16 caracteres = 1,6 ms)

duty = 4   (25 %)  ████____________████____________
duty = 8   (50 %)  ████████________████████________
duty = 12  (75 %)  ████████████____████████████____
                   |<--- 1,6 ms --->|<--- 1,6 ms --->|

Señal del servo  (1 carácter = 0,5 ms; periodo = 40 caracteres = 20 ms)

pos. 0   (1,0 ms)  ██______________________________________██______________________________________
pos. 8   (1,5 ms*) ███_____________________________________███_____________________________________
pos. 15  (2,0 ms)  ████____________________________________████____________________________________
                   |<------------- 20 ms ------------->|<------------- 20 ms ------------->|
* 1,533 ms en el diseño; se dibuja con 1,5 ms por la resolución del dibujo.
```
<p align="center"><em>Figura 8. Arriba: PWM del LED para duty = 4, 8 y 12 (dos periodos de 1,6 ms). Abajo: señal del servo para las posiciones 0, 8 y 15 (dos periodos de 20 ms). Es una ilustración de los valores calculados, no una medición.</em></p>

### Simulación

Con `LIMITE = 2500` cada periodo son 80 000 ciclos de reloj y el `.vcd` quedaba muy pesado. En el testbench pusimos `LIMITE = 2` (la lógica es la misma, solo cambia la escala de tiempo) y contamos cuántos ciclos el LED está en 1 durante cuatro periodos (4 periodos × 16 cuentas × 4 ciclos de reloj = 256 ciclos):

```
duty | ciclos en alto (de 256) | medido   | esperado
-----+-------------------------+----------+---------
  0  |            0            |   0.00 % |   0.00 %
  1  |           16            |   6.25 % |   6.25 %
  4  |           64            |  25.00 % |  25.00 %
  8  |          128            |  50.00 % |  50.00 %
 12  |          192            |  75.00 % |  75.00 %
 15  |          240            |  93.75 % |  93.75 %
Con reinicio activo el contador queda en 0 y LED = 1
```

Todos los valores dan lo esperado. Con el reinicio activo el contador se queda en 0, y como 0 < duty, el LED queda encendido fijo; lo mismo se ve en la tarjeta al subir el interruptor del DIP de 2.

<p align="center">
  <img src="sim_generador_pwm.png" alt="Simulación en GTKWave del generador PWM" width="900">
</p>
<p align="center"><em>Figura 9. Captura de GTKWave del testbench del PWM. <code>k</code> es el valor de duty que se está probando, <code>n</code> cuenta los ciclos de reloj de la ventana de medición (llega a 256) y <code>alto</code> acumula los ciclos con <code>LED</code> en 1.</em></p>

### En la tarjeta

Con los interruptores 1 a 4 (el 1 es el bit menos significativo) cambia el brillo del LED verde y de L1. En 0000 están apagados y en 1111 brillan al máximo. Con el DIP de 2 en ON quedan encendidos fijos.

<p align="center">
  <img src="montaje_pwm_led.png" alt="Montaje físico del PWM para el LED" width="320">
</p>
<p align="center"><em>Figura 10. Montaje del PWM del LED: el LED verde con su resistencia de 330 Ω sobre la protoboard.</em></p>

---

## 5. Control de un servomotor con PWM

### Cálculos

El servo necesita un periodo de 20 ms y un pulso en alto entre 1 ms (0°) y 2 ms (180°). Con el reloj de 50 MHz cada ciclo dura 20 ns:

$$N_{periodo} = \frac{20\ \text{ms}}{20\ \text{ns}} = 1\,000\,000\ \text{ciclos}$$

Contamos de 0 a 999 999. Como $2^{19} = 524\,288$ no alcanza y $2^{20} = 1\,048\,576$ sí, el contador es de **20 bits**. Este mismo contador funciona como divisor de frecuencia: de 50 MHz pasamos a $50\ \text{MHz} / 1\,000\,000 = 50\ \text{Hz}$.

Para el pulso:

$$1\ \text{ms} \rightarrow 50\,000\ \text{ciclos} \qquad 2\ \text{ms} \rightarrow 100\,000\ \text{ciclos}$$

Con 4 bits hay 16 posiciones, o sea 15 pasos entre 1 ms y 2 ms:

$$\frac{100\,000 - 50\,000}{15} = 3333{,}3\ \text{ciclos} \approx 66{,}7\ \mu s \qquad \frac{180°}{15} = 12°\ \text{por paso}$$

El duty cycle va de 1/20 = 5 % a 2/20 = 10 %.

### Diagrama de bloques

```mermaid
flowchart TB
    CLK(["clk 50 MHz"]) --> CNT["contador de periodo<br/>20 bits<br/>0 a 999 999"]
    CNT -- "contador[19:0]" --> CR["comparador de reinicio<br/>contador == 999 999"]
    CR -- "fin_periodo" --> CNT
    CR -- "fin_periodo<br/>(habilita carga)" --> REG["registro del ancho<br/>carga cada 20 ms"]
    SW(["posicion[3:0]<br/>interruptores 1 a 4"]) --> COD["codificador_servo<br/>tabla: 4 bits → ciclos"]
    COD -- "ancho" --> REG
    REG -- "ancho_actual" --> CP["comparador de PWM<br/>contador #lt; ancho_actual"]
    CNT -- "contador[19:0]" --> CP
    CP -- "pwm" --> OUT(["PIN_74<br/>señal del servo"])
```
<p align="center"><em>Figura 11. Arquitectura del controlador del servo: el contador de periodo, su comparador de reinicio, el codificador de posición, el registro del ancho y el comparador que genera el PWM.</em></p>

Versión en texto:

```
              +---------------------+      contador[19:0]
   clk ------>| contador de periodo |--------+-------------------------------+
   50 MHz     |    0 a 999 999      |        |                               |
              +---------------------+        v                               v
                        ^         +------------------------+     +----------------------+
                        |         | comparador de reinicio |     |  comparador de PWM   |
                        +---------|  contador == 999 999   |     |  contador < ancho    |----> pwm (servo)
                       reinicio   +------------------------+     +----------------------+
                                             | fin_periodo                   ^
                                             v                               |
   posicion[3:0] ---> +--------------+  ancho  +---------------------+       |
   (4 bits)           | codificador  |-------->| registro del ancho  |-------+
                      |  (tabla)     |         | (carga cada 20 ms)  |  ancho_actual
                      +--------------+         +---------------------+
```

### Bloques

1. **Contador de periodo** (`servo_pwm.v`): 20 bits, sube en cada flanco del reloj.
2. **Comparador de reinicio**: `fin_periodo = (contador == 999_999)`. Cuando se cumple, el contador vuelve a 0, así la señal es periódica.
3. **Codificador** (`codificador_servo.v`): un `case` que pasa la posición de 4 bits a ciclos en alto.
4. **Registro del ancho**: guarda `ancho_actual` y solo se actualiza con `fin_periodo`.
5. **Comparador de PWM**: `pwm = (contador < ancho_actual)`. Si el contador es menor, la salida está en alto; si no, en bajo.

### Protección contra pulsos truncados

Agregamos un registro para el ancho porque la guía dice que hay que respetar el periodo de 20 ms antes de mandar un valor nuevo. El ancho nuevo solo se carga cuando termina el periodo; si movemos los interruptores a mitad de un pulso, ese pulso no se corta ni se alarga. Sin ese registro, un cambio a mitad del pulso haría que el comparador `contador < ancho` cambiara de resultado de inmediato y el pulso saldría más corto o más largo de lo que el servo espera, lo que puede causar vibraciones.

Como el contador se reinicia solo al llegar a 999 999, no le pusimos entrada de reinicio. Arranca en 0 al encender la FPGA.

### Tabla del codificador

| Posición | Ciclos | Pulso | Ángulo |
|:---:|:---:|:---:|:---:|
| 0  | 50 000  | 1,000 ms | 0°   |
| 1  | 53 333  | 1,067 ms | 12°  |
| 2  | 56 667  | 1,133 ms | 24°  |
| 3  | 60 000  | 1,200 ms | 36°  |
| 4  | 63 333  | 1,267 ms | 48°  |
| 5  | 66 667  | 1,333 ms | 60°  |
| 6  | 70 000  | 1,400 ms | 72°  |
| 7  | 73 333  | 1,467 ms | 84°  |
| 8  | 76 667  | 1,533 ms | 96°  |
| 9  | 80 000  | 1,600 ms | 108° |
| 10 | 83 333  | 1,667 ms | 120° |
| 11 | 86 667  | 1,733 ms | 132° |
| 12 | 90 000  | 1,800 ms | 144° |
| 13 | 93 333  | 1,867 ms | 156° |
| 14 | 96 667  | 1,933 ms | 168° |
| 15 | 100 000 | 2,000 ms | 180° |

Con 16 valores no cae exacto 90° (1,5 ms): queda entre la posición 7 (84°) y la 8 (96°). Preferimos cubrir todo el rango de 1 ms a 2 ms, como pide la guía.

### Simulación

Aquí sí simulamos con los valores reales (50 MHz y 20 ms). El testbench mide con `$realtime` el ancho de cada pulso y el periodo:

```
posicion | angulo | pulso (ms) | periodo (ms)
---------+--------+------------+-------------
    0    |    0   |    1.000   |   20.000
    1    |   12   |    1.067   |   20.000
    2    |   24   |    1.133   |   20.000
    3    |   36   |    1.200   |   20.000
    4    |   48   |    1.267   |   20.000
    5    |   60   |    1.333   |   20.000
    6    |   72   |    1.400   |   20.000
    7    |   84   |    1.467   |   20.000
    8    |   96   |    1.533   |   20.000
    9    |  108   |    1.600   |   20.000
   10    |  120   |    1.667   |   20.000
   11    |  132   |    1.733   |   20.000
   12    |  144   |    1.800   |   20.000
   13    |  156   |    1.867   |   20.000
   14    |  168   |    1.933   |   20.000
   15    |  180   |    2.000   |   20.000
Cambio a mitad del pulso: ese pulso dura  2.000 ms (no se corta)
Pulso siguiente:           1.000 ms (ya con la posicion 0)
```

El periodo siempre da 20 ms y los pulsos van de 1 ms a 2 ms. La última prueba cambia la posición de 15 a 0 a los 0,5 ms de empezar un pulso: ese pulso termina completo (2 ms) y el siguiente ya sale de 1 ms.

En el `.vcd` solo guardamos `posicion`, `pwm` y `ancho_actual`. El reloj y el contador cambian millones de veces y con ellos el archivo quedaba de cientos de MB. La simulación se demora unos 30 segundos porque son unos 380 ms de tiempo simulado a 50 MHz.

<p align="center">
  <img src="sim_servo_pwm.png" alt="Simulación en GTKWave del PWM del servo" width="900">
</p>
<p align="center"><em>Figura 12. Captura de GTKWave del testbench del servo. <code>posicion</code> se muestra en hexadecimal (2, 3, … E) y cada cambio de posición mueve el flanco de bajada del pulso <code>pwm</code>; un pulso por periodo de 20 ms.</em></p>

### Conexión del servo

```mermaid
flowchart LR
    subgraph FPGA ["CoreEP4CE6 + DVK601"]
        P74["PIN_74"]
        GNDF["GND"]
        SWS["Interruptores 1 a 4<br/>PIN_54 · 51 · 50 · 59"]
    end
    P74 --> R["Resistencia 330 Ω"] --> LV["LED verde<br/>(testigo)"] --> GND(("GND<br/>riel común"))
    P74 -- "cable naranja<br/>señal" --> SERVO["Servo SG90"]
    FUENTE["Fuente externa<br/>5 V"] -- "+ (rojo)" --> SERVO
    FUENTE -- "− " --> GND
    SERVO -- "GND (café)" --> GND
    GNDF --- GND
```
<p align="center"><em>Figura 13. Conexión eléctrica: la señal sale de PIN_74 hacia el servo y hacia el LED testigo; la fuente externa de 5 V alimenta el servo y comparte tierra con la FPGA.</em></p>

Versión en texto:

```
FPGA PIN_74 ---+---> 330 Ω ---> LED verde ---> GND      (montaje del lab 2)
               |
               +---> señal del servo (naranja)
riel GND de la protoboard ------> GND del servo (café) y negativo de la fuente
Fuente externa 5 V (+) ---------> Vcc del servo (rojo)
```

La FPGA solo manda la señal de control; el servo se alimenta con la fuente externa de 5 V y las tierras van unidas (**masa común**, imprescindible para que el nivel lógico tenga referencia). La señal no lleva potencia, así que no usamos driver.

Para no desconectar nada del lab 2, sacamos la señal por el mismo pin del LED verde: el cable naranja del servo entra en la fila de la protoboard donde el cable del PIN_74 llega a la resistencia. El LED se queda conectado y nos sirve de testigo: brilla poco porque el pulso está en alto solo entre el 5 % y el 10 % del periodo. El LED con su resistencia toma unos 4 mA cuando la salida está en alto, que la FPGA entrega sin problema, y el servo sigue recibiendo un nivel alto cercano a 3,3 V.

<p align="center">
  <img src="montaje_servo.png" alt="Montaje físico del servomotor conectado a la FPGA" width="620">
</p>
<p align="center"><em>Figura 14. Montaje del servomotor: el servo (azul) conectado a la protoboard y a la CoreEP4CE6, con la fuente externa de 5 V.</em></p>

### Observación con el servo real

Con nuestro SG90 el giro de la posición 0 a la 15 fue de unos **90°** y no de 180°: este servo, por las tolerancias internas de fábrica de un modelo económico, necesita pulsos de más de 1–2 ms para recorrer todo su giro. La guía pide 1–2 ms, así que dejamos el codificador así y respetamos los tiempos exigidos.

---

## 6. Cómo simular

Desde la carpeta de cada diseño:

```bash
# FSM
cd parte_a/fsm_1011
iverilog -o sim_fsm detector_1011.v detector_1011_tb.v
vvp sim_fsm
gtkwave detector_1011_tb.vcd

# PWM del LED
cd ../pwm_led
iverilog -o sim_pwm divisor_frecuencia.v contador4bit.v comparador4bit.v generador_pwm.v generador_pwm_tb.v
vvp sim_pwm
gtkwave generador_pwm_tb.vcd

# Servo
cd ../../parte_b/servo
iverilog -o sim_servo codificador_servo.v servo_pwm.v servo_pwm_tb.v
vvp sim_servo
gtkwave servo_pwm_tb.vcd
```


---

## 7. Implementación en la tarjeta

Cada carpeta tiene su proyecto de Quartus (`.qpf`) y en el `.qsf` dejamos los pines, el estándar 3.3-V LVTTL y la *pull-up* de las entradas. Abrimos el `.qpf`, compilamos y programamos el `.sof` que queda en `output_files/`.

### Pines

| Señal | Pin | En el montaje del lab 2 | Proyectos |
|-------|-----|-------------------------|-----------|
| `clk` | PIN_23 | oscilador de 50 MHz de la Core | los tres |
| bit 0 (`sw_entrada`, `sw_duty[0]`, `sw_pos[0]`) | PIN_54 | interruptor 1 del DIP de 8 | los tres |
| bit 1 (`sw_duty[1]`, `sw_pos[1]`) | PIN_51 | interruptor 2 | PWM y servo |
| bit 2 (`sw_duty[2]`, `sw_pos[2]`) | PIN_50 | interruptor 3 | PWM y servo |
| bit 3 (`sw_duty[3]`, `sw_pos[3]`) | PIN_59 | interruptor 4 | PWM y servo |
| `sw_reset` | PIN_72 | interruptor del DIP de 2 | FSM y PWM |
| `led_verde` / `servo` | PIN_74 | LED verde con 330 Ω (y señal del servo) | los tres |
| `led[0]` a `led[3]` | PIN_3, PIN_7, PIN_10, PIN_11 | L1 a L4 de la Core | los tres |

### Qué se ve en cada prueba

- **FSM:** se pone el bit con el interruptor 1 y se espera a que L4 encienda (ahí lo lee). Con ON, OFF, ON, ON, el LED verde y L1 se encienden 4 segundos. L2 muestra el bit que está leyendo. El DIP de 2 en ON reinicia la máquina.
- **PWM del LED:** con los interruptores 1 a 4 (el 1 es el bit menos significativo) cambia el brillo del LED verde y de L1. En 0000 están apagados y en 1111 brillan al máximo. Con el DIP de 2 en ON quedan encendidos fijos.
- **Servo:** con los interruptores 1 a 4 el brazo del servo cambia de posición en pasos de 12°. L1 a L4 muestran en binario la posición que lee la FPGA y el LED verde brilla poco, porque tiene la misma señal del servo. Con nuestro SG90 el giro de la posición 0 a la 15 fue de unos 90° y no de 180° (ver la [observación](#observación-con-el-servo-real)).

---

## 8. Tabla resumen de parámetros

| Parámetro | FSM 1011 | PWM del LED | PWM del servo |
|---|---|---|---|
| Reloj de entrada | 50 MHz | 50 MHz | 50 MHz |
| Divisor (`LIMITE`) | 50 000 000 | 2500 | no usa (contador directo) |
| Reloj interno | 0,5 Hz | 10 kHz | 50 MHz |
| Ancho del contador | 26 bits (divisor) | 4 bits (+ divisor) | 20 bits |
| Frecuencia de salida | — | 625 Hz | 50 Hz |
| Periodo de salida | 2 s por bit | 1,6 ms | 20 ms |
| Resolución | 1 bit de entrada | 4 bits (16 niveles) | 4 bits (16 posiciones) |
| Rango de salida | LED 4 s al detectar | 0 % a 93,75 % | 1 ms a 2 ms (5 % a 10 %) |
| Reinicio | asíncrono (DIP de 2) | síncrono (DIP de 2) | ninguno (autorreinicio) |
| Salida física | LED verde y L1 | LED verde y L1 | PIN_74 (servo) + LED testigo |
| Estilo de diseño | Moore + flip-flop extra | comparador estructural | tabla + registro de ancho |

---

## 9. Conclusiones

- Vimos que el tiempo en un sistema digital se maneja contando ciclos de reloj: con 50 MHz, 20 ms son 1 000 000 de ciclos, y de ahí salió el tamaño del contador del servo. Dimensionar bien los contadores permite derivar bases de tiempo exactas, de microsegundos a segundos, desde un único oscilador.
- El divisor de frecuencia nos sirvió en dos cosas distintas: para que la FSM fuera lo bastante lenta como para verla (0,5 Hz) y para dejar el PWM del LED en una frecuencia sin parpadeo (625 Hz).
- El PWM del LED y el del servo usan la misma idea (contador más comparador). Lo que cambia es el periodo y cómo se interpreta el ancho del pulso: en el LED es brillo (potencia media) y en el servo es posición (codificación temporal).
- En la simulación del servo comprobamos que era importante cargar el ancho nuevo solo al final del periodo; sin eso, un cambio a mitad del pulso lo habría cortado.
- La FSM de Moore con traslape se construyó preguntando, en cada regreso, qué sufijo de `1011` seguía sirviendo; un solo flip-flop adicional bastó para alargar la salida a dos pulsos sin cruzarse con nuevas detecciones.
- Reutilizar el montaje del laboratorio 2 sin mover cables, junto con la *pull-up* interna, nos ahorró cableado y errores: para el servo solo agregamos tres cables.
