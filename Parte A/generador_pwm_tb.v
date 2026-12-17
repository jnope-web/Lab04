// ============================================================
// Testbench del generador PWM
// ------------------------------------------------------------
// Con LIMITE = 2500 un periodo del PWM son 80_000 ciclos de
// 50 MHz, y simular varios duty daba un .vcd muy grande. Por eso
// aqui ponemos LIMITE = 2: el reloj dividido queda de 12.5 MHz y
// cada periodo del PWM son 16 * 4 = 64 ciclos de clk.
// La logica es la misma, solo cambia la escala de tiempo.
//
// Para cada duty contamos cuantos ciclos de clk el LED esta en 1
// durante 4 periodos completos (256 ciclos) y lo pasamos a %.
// Debe dar duty/16.
// ============================================================

`timescale 1ns/1ps

module generador_pwm_tb;

    reg        clk      = 1'b0;
    reg  [4:0] switches = 5'b10000;   // arrancamos con el reinicio activo
    wire       LED;

    generador_pwm #(.LIMITE(2)) uut (
        .clk(clk),
        .switches(switches),
        .LED(LED)
    );

    always #10 clk = ~clk;   // 50 MHz

    integer k;
    integer n;
    integer alto;

    // Probamos estos valores de duty
    reg [3:0] valores [0:5];

    initial begin
        valores[0] = 4'd0;
        valores[1] = 4'd1;
        valores[2] = 4'd4;
        valores[3] = 4'd8;
        valores[4] = 4'd12;
        valores[5] = 4'd15;

        $dumpfile("generador_pwm_tb.vcd");
        $dumpvars(0, generador_pwm_tb);

        // Esperamos unos flancos del reloj dividido con el reinicio activo
        repeat (10) @(posedge clk);
        switches[4] = 1'b0;

        $display("duty | ciclos en alto (de 256) | medido   | esperado");
        $display("-----+-------------------------+----------+---------");

        for (k = 0; k < 6; k = k + 1) begin
            switches[3:0] = valores[k];

            // dejamos pasar un periodo para que se acomode
            repeat (64) @(posedge clk);

            alto = 0;
            for (n = 0; n < 256; n = n + 1) begin
                @(posedge clk);
                if (LED) alto = alto + 1;
            end

            $display(" %2d  |          %3d            | %6.2f %% | %6.2f %%",
                     valores[k], alto, alto * 100.0 / 256.0, valores[k] * 100.0 / 16.0);
        end

        // Probamos el reinicio: el contador se queda en 0
        switches[3:0] = 4'd8;
        switches[4]   = 1'b1;
        repeat (128) @(posedge clk);
        $display("Con reinicio activo el contador queda en %0d y LED = %b", uut.contador, LED);
        switches[4] = 1'b0;
        repeat (128) @(posedge clk);

        $finish;
    end

endmodule
