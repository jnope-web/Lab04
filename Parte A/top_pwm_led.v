// ============================================================
// Top del generador PWM para la CoreEP4CE6
// ------------------------------------------------------------
// Usamos el montaje del lab 2 tal como quedo:
// - switches[3:0] (el duty) salen de los interruptores 1 a 4 del
//   DIP de 8. El interruptor 1 es el bit menos significativo.
// - switches[4] (el reinicio) sale del interruptor del DIP de 2.
//   Asi los cinco switches de la guia son interruptores reales.
// - La salida LED va al LED verde con su resistencia de 330 ohm
//   (PIN_74) y tambien a L1 de la Core.
// Los interruptores dan 0 en ON y los LEDs de la Core encienden
// con 0, por eso los negamos. El LED verde enciende con 1.
// ============================================================

module top_pwm_led (
    input        clk,          // PIN_23, 50 MHz
    input  [3:0] sw_duty,      // interruptores 1 a 4 del DIP de 8, dan 0 en ON
    input        sw_reset,     // interruptor del DIP de 2, da 0 en ON
    output [3:0] led,          // L1..L4, encienden con 0
    output       led_verde     // LED verde del lab 2, enciende con 1
);

    wire [4:0] switches = {~sw_reset, ~sw_duty};
    wire       pwm;

    generador_pwm gen (
        .clk(clk),
        .switches(switches),
        .LED(pwm)
    );

    assign led_verde = pwm;     // LED verde: cambia de brillo con el duty
    assign led[0]    = ~pwm;    // L1: lo mismo
    assign led[3:1]  = 3'b111;  // L2..L4 apagados

endmodule
