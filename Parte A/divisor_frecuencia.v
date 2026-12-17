// ============================================================
// Divisor de frecuencia
// ------------------------------------------------------------
// Tomamos el reloj de 50 MHz de la CoreEP4CE6 y lo bajamos
// contando ciclos. Cada vez que el contador llega a LIMITE-1
// lo devolvemos a 0 e invertimos clk_div. Como clk_div cambia
// dos veces por periodo, la frecuencia de salida queda:
//
//      f_div = 50 MHz / (2 * LIMITE)
//
// Usamos el mismo modulo en la FSM (0.5 Hz) y en el PWM (10 kHz),
// solo cambiamos LIMITE cuando lo instanciamos.
// ============================================================

module divisor_frecuencia #(
    parameter LIMITE = 2500          // con 2500 nos da 10 kHz
)(
    input      clk,                  // reloj de 50 MHz
    output reg clk_div               // reloj dividido
);

    // Para el reloj de 0.5 Hz de la FSM necesitamos llegar hasta
    // 50_000_000. Con 25 bits (2^25 = 33_554_432) no alcanza, con
    // 26 bits (2^26 = 67_108_864) si.
    reg [25:0] cuenta;

    // Valores iniciales: Quartus los toma como el valor al encender
    // y en la simulacion evitan que todo arranque en X.
    initial begin
        cuenta  = 26'd0;
        clk_div = 1'b0;
    end

    always @(posedge clk) begin
        if (cuenta == LIMITE - 1) begin
            cuenta  <= 26'd0;
            clk_div <= ~clk_div;
        end
        else begin
            cuenta <= cuenta + 26'd1;
        end
    end

endmodule
