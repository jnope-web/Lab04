// ============================================================
// Top del detector 1011 para la CoreEP4CE6
// ------------------------------------------------------------
// Lo montamos sobre el mismo circuito del lab 2, sin mover cables:
// - entrada: interruptor 1 del DIP de 8 (PIN_54)
// - reinicio: el interruptor del DIP de 2 (PIN_72), ON = reinicia
// - salida: el LED verde con su resistencia de 330 ohm (PIN_74)
//   y tambien L1 de la Core
//
// Con 50 MHz el LED duraria 40 ns y no se veria, entonces bajamos
// el reloj a 0.5 Hz con el divisor. Primero probamos con 1 Hz, pero
// era muy rapido para mover el interruptor a mano entre pulso y
// pulso. Con 0.5 Hz cada pulso dura 2 s y el LED queda encendido
// 4 segundos.
//
// Igual que en el lab 2, los interruptores van a GND con la
// pull-up interna (ON = 0) y los LEDs de la Core encienden con 0,
// por eso los negamos. El LED verde enciende con 1 y va sin negar.
// ============================================================

module top_detector (
    input        clk,          // PIN_23, oscilador de 50 MHz
    input        sw_entrada,   // interruptor 1 del DIP de 8, da 0 en ON
    input        sw_reset,     // interruptor del DIP de 2, da 0 en ON
    output [3:0] led,          // L1..L4 de la Core, encienden con 0
    output       led_verde     // LED verde del lab 2, enciende con 1
);

    wire clk_lento;
    wire detectado;

    wire entrada = ~sw_entrada;
    wire rst     = ~sw_reset;

    // 50 MHz / (2 * 50_000_000) = 0.5 Hz
    divisor_frecuencia #(.LIMITE(50000000)) divisor (
        .clk(clk),
        .clk_div(clk_lento)
    );

    detector_1011 fsm (
        .clk(clk_lento),
        .rst(rst),
        .entrada(entrada),
        .led(detectado)
    );

    assign led_verde = detectado;   // LED verde: secuencia detectada (2 pulsos)
    assign led[0] = ~detectado;     // L1: lo mismo que el LED verde
    assign led[1] = ~entrada;       // L2: lo que esta leyendo el interruptor
    assign led[2] = 1'b1;           // L3: no lo usamos, queda apagado
    assign led[3] = ~clk_lento;     // L4: reloj de 0.5 Hz, al encenderse se lee el bit

endmodule
