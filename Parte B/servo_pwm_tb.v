// ============================================================
// Testbench del generador PWM del servo
// ------------------------------------------------------------
// Aqui si simulamos con los valores reales (50 MHz y 20 ms) para
// comprobar los tiempos. Medimos con $realtime:
//   - el ancho de cada pulso (de subida a bajada)
//   - el periodo (entre dos subidas)
// y lo imprimimos en ms para las 16 posiciones.
//
// Al final probamos que si la posicion cambia a mitad de un
// pulso, ese pulso no se corta.
//
// En el .vcd solo guardamos posicion, pwm y el ancho cargado.
// El reloj y el contador cambian 50 millones de veces por
// segundo y con ellos el archivo quedaba de cientos de MB.
// ============================================================

`timescale 1ns/1ps

module servo_pwm_tb;

    reg        clk      = 1'b0;
    reg  [3:0] posicion = 4'd0;
    wire       pwm;

    servo_pwm uut (
        .clk(clk),
        .posicion(posicion),
        .pwm(pwm)
    );

    always #10 clk = ~clk;   // 20 ns -> 50 MHz

    // ---------- Medicion de tiempos ----------
    realtime t_sube     = 0;
    realtime t_sube_ant = 0;
    real     ancho_ms   = 0;
    real     periodo_ms = 0;

    always @(posedge pwm) begin
        t_sube_ant = t_sube;
        t_sube     = $realtime;
    end

    always @(negedge pwm) begin
        ancho_ms   = ($realtime - t_sube) / 1.0e6;
        periodo_ms = (t_sube - t_sube_ant) / 1.0e6;
    end

    integer i;

    initial begin
        $dumpfile("servo_pwm_tb.vcd");
        $dumpvars(1, posicion, pwm, uut.ancho_actual);

        // El primer pulso sale con el valor inicial, lo dejamos pasar
        @(negedge pwm);
        @(negedge pwm);

        $display("posicion | angulo | pulso (ms) | periodo (ms)");
        $display("---------+--------+------------+-------------");

        for (i = 0; i < 16; i = i + 1) begin
            posicion = i;     // cambia en la parte baja de la senal
            @(negedge pwm);   // este pulso ya sale con el valor nuevo
            #1;
            $display("   %2d    |  %3d   |   %6.3f   |   %6.3f", i, i * 12, ancho_ms, periodo_ms);
        end

        // ---------- Cambio a mitad de un pulso ----------
        @(posedge pwm);           // empieza un pulso de 2 ms (posicion 15)
        #500000 posicion = 4'd0;  // 0.5 ms despues pedimos posicion 0
        @(negedge pwm); #1;
        $display("Cambio a mitad del pulso: ese pulso dura %6.3f ms (no se corta)", ancho_ms);
        @(negedge pwm); #1;
        $display("Pulso siguiente:          %6.3f ms (ya con la posicion 0)", ancho_ms);

        $finish;
    end

endmodule
