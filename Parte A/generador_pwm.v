// ============================================================
// Generador PWM (integracion de los modulos)
// ------------------------------------------------------------
// Dejamos la interfaz que pide la guia:
//   entradas: clk, switches[4:0]      salida: LED
//
//   duty        = switches[3:0]
//   switches[4] = reinicio del contador
//
//   clk ---> divisor ---> clk_div ---> contador4bit ---> contador
//                                                           |
//   switches[3:0] = duty ---------------------------> comparador4bit ---> LED
//
// Con LIMITE = 2500:
//   f_div = 50 MHz / (2 * 2500) = 10 kHz
//   f_PWM = f_div / 2^4 = 10 kHz / 16 = 625 Hz
// ============================================================

module generador_pwm #(
    parameter LIMITE = 2500
)(
    input        clk,
    input  [4:0] switches,
    output       LED
);

    wire       clk_div;
    wire [3:0] contador;
    wire [3:0] duty = switches[3:0];
    wire       rst  = switches[4];

    divisor_frecuencia #(.LIMITE(LIMITE)) divisor (
        .clk(clk),
        .clk_div(clk_div)
    );

    contador4bit cont (
        .clk(clk_div),
        .rst(rst),
        .q(contador)
    );

    comparador4bit comp (
        .contador(contador),
        .duty(duty),
        .pwm(LED)
    );

endmodule
