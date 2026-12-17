// ============================================================
// Generador PWM para el servomotor
// ------------------------------------------------------------
// El servo necesita un periodo de 20 ms. Con el reloj de 50 MHz:
//
//   20 ms / 20 ns = 1_000_000 ciclos  -> contamos de 0 a 999_999
//
//   2^19 = 524_288   no alcanza
//   2^20 = 1_048_576 si alcanza  -> contador de 20 bits
//
// Seguimos los bloques de la arquitectura de la guia:
//   1. Contador de periodo
//   2. Comparador de reinicio   (contador == 999_999)
//   3. Codificador               (posicion -> ciclos en alto)
//   4. Comparador de PWM         (contador < ancho)
//
// El contador de periodo tambien hace de divisor de frecuencia:
// de 50 MHz pasamos a 50 MHz / 1_000_000 = 50 Hz.
// ============================================================

module servo_pwm (
    input        clk,        // 50 MHz
    input  [3:0] posicion,   // entrada del usuario (4 bits)
    output       pwm         // senal de control del servo
);

    parameter PERIODO = 1000000;   // ciclos en 20 ms

    reg  [19:0] contador;
    reg  [19:0] ancho_actual;
    wire [19:0] ancho;
    wire        fin_periodo;

    // Valores al encender (y para que la simulacion no arranque en X)
    initial begin
        contador     = 20'd0;
        ancho_actual = 20'd75000;
    end

    // ---------- 2. Comparador de reinicio ----------
    assign fin_periodo = (contador == PERIODO - 1);

    // ---------- 1. Contador de periodo ----------
    always @(posedge clk) begin
        if (fin_periodo)
            contador <= 20'd0;
        else
            contador <= contador + 20'd1;
    end

    // ---------- 3. Codificador ----------
    codificador_servo cod (
        .posicion(posicion),
        .ancho(ancho)
    );

    // La guia dice que hay que respetar el periodo de 20 ms antes
    // de mandar un valor nuevo. Por eso solo cargamos el ancho nuevo
    // cuando se acaba el periodo: si movemos los interruptores a
    // mitad de un pulso, ese pulso no se corta ni se alarga.
    always @(posedge clk) begin
        if (fin_periodo)
            ancho_actual <= ancho;
    end

    // ---------- 4. Comparador de PWM ----------
    // contador < ancho -> alto, si no -> bajo
    assign pwm = (contador < ancho_actual);

endmodule
