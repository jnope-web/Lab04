// ============================================================
// Top del control del servo para la CoreEP4CE6
// ------------------------------------------------------------
// - La posicion sale de los interruptores 1 a 4 del DIP de 8 del
//   lab 2 (el 1 es el bit menos significativo). Dan 0 en ON por
//   la pull-up interna, asi que los negamos.
// - La senal del servo sale por PIN_74, el mismo pin del LED verde
//   del lab 2. No quitamos el LED: el cable de senal del servo va
//   en la misma fila de la protoboard donde el cable del PIN_74
//   llega a la resistencia. El LED queda de testigo y brilla poco,
//   porque el pulso esta en alto solo entre el 5 y el 10 % del
//   tiempo. Es solo senal de control, no necesita driver.
// - Los LEDs L1..L4 de la Core muestran en binario la posicion
//   que esta leyendo la FPGA (encienden con 0).
// ============================================================

module top_servo (
    input        clk,       // PIN_23, 50 MHz
    input  [3:0] sw_pos,    // interruptores 1 a 4, dan 0 en ON
    output       servo,     // PIN_74 -> senal del servo (y LED verde)
    output [3:0] led        // L1..L4
);

    wire [3:0] posicion = ~sw_pos;

    servo_pwm generador (
        .clk(clk),
        .posicion(posicion),
        .pwm(servo)
    );

    assign led = ~posicion;

endmodule
