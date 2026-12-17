// ============================================================
// Contador binario de 4 bits
// ------------------------------------------------------------
// Cuenta de 0 a 15 con el flanco de subida del reloj dividido.
// Al pasar de 15 vuelve solo a 0 porque se desborda, asi que no
// necesitamos compararlo con nada para reiniciarlo.
// El reinicio lo hicimos sincrono para que todo el sistema
// cambie solo con el reloj, como pide la guia.
// ============================================================

module contador4bit (
    input            clk,    // reloj dividido
    input            rst,    // reinicio sincrono, activo en 1
    output reg [3:0] q       // valor de la cuenta
);

    always @(posedge clk) begin
        if (rst)
            q <= 4'd0;
        else
            q <= q + 4'd1;
    end

endmodule
