// ============================================================
// Testbench del detector 1011
// ------------------------------------------------------------
// Aqui probamos la maquina directamente, sin el divisor, con un
// reloj de 10 ns para que la simulacion sea corta.
// Metemos 20 bits que incluyen:
//   - una deteccion normal         (0 1 0 1 1)
//   - una deteccion con traslape   (1011 011)
//   - un caso que casi es 1011     (1 0 1 0) y luego si llega
// Deben salir 3 detecciones, cada una con el LED 2 pulsos.
// ============================================================

`timescale 1ns/1ps

module detector_1011_tb;

    reg  clk     = 1'b0;
    reg  rst     = 1'b1;
    reg  entrada = 1'b0;
    wire led;

    detector_1011 uut (
        .clk(clk),
        .rst(rst),
        .entrada(entrada),
        .led(led)
    );

    always #5 clk = ~clk;

    // Bits que mandamos, se leen de izquierda a derecha
    reg [19:0] bits = 20'b0101_1011_0011_0101_1100;

    integer i;
    integer pulso = 0;
    integer detecciones = 0;

    initial begin
        $dumpfile("detector_1011_tb.vcd");
        $dumpvars(0, detector_1011_tb);

        $display("pulso | entrada | estado | led");
        $display("------+---------+--------+----");

        #12 rst = 1'b0;   // soltamos el reinicio

        for (i = 19; i >= 0; i = i - 1) begin
            @(negedge clk);           // cambiamos la entrada lejos del flanco
            entrada = bits[i];
            @(posedge clk);
            #1;
            pulso = pulso + 1;
            $display("  %2d  |    %b    |   S%0d   |  %b", pulso, entrada, uut.estado, led);
            if (uut.estado == uut.S4)
                detecciones = detecciones + 1;
        end

        // dejamos correr un par de pulsos mas para ver apagar el LED
        @(negedge clk); entrada = 1'b0;
        repeat (3) @(posedge clk);

        $display("Detecciones: %0d (esperabamos 3)", detecciones);
        $finish;
    end

endmodule
