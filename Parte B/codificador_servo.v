// ============================================================
// Codificador: posicion de 4 bits -> ciclos de reloj en alto
// ------------------------------------------------------------
// Con el reloj de 50 MHz cada ciclo dura 20 ns, entonces:
//
//   1 ms = 1 ms / 20 ns =  50_000 ciclos   ->   0 grados
//   2 ms = 2 ms / 20 ns = 100_000 ciclos   -> 180 grados
//
// Con 4 bits tenemos 16 valores (0 a 15), o sea 15 pasos entre
// 1 ms y 2 ms. Repartimos el rango en partes iguales:
//
//   50_000 / 15 = 3333.3 ciclos por paso  (unos 66.7 us)
//   180 / 15    = 12 grados por paso
//
// Redondeamos cada valor al ciclo mas cercano. Asi el 0 queda en
// 1 ms y el 15 en 2 ms, y se cubre todo el rango del servo.
// 90 grados (1.5 ms) no cae exacto: queda entre el 7 y el 8.
// ============================================================

module codificador_servo (
    input      [3:0]  posicion,
    output reg [19:0] ancho        // ciclos de clk que el pulso esta en alto
);

    always @(*) begin
        case (posicion)
            4'd0:  ancho = 20'd50000;    // 1.000 ms ->   0 grados
            4'd1:  ancho = 20'd53333;    // 1.067 ms ->  12 grados
            4'd2:  ancho = 20'd56667;    // 1.133 ms ->  24 grados
            4'd3:  ancho = 20'd60000;    // 1.200 ms ->  36 grados
            4'd4:  ancho = 20'd63333;    // 1.267 ms ->  48 grados
            4'd5:  ancho = 20'd66667;    // 1.333 ms ->  60 grados
            4'd6:  ancho = 20'd70000;    // 1.400 ms ->  72 grados
            4'd7:  ancho = 20'd73333;    // 1.467 ms ->  84 grados
            4'd8:  ancho = 20'd76667;    // 1.533 ms ->  96 grados
            4'd9:  ancho = 20'd80000;    // 1.600 ms -> 108 grados
            4'd10: ancho = 20'd83333;    // 1.667 ms -> 120 grados
            4'd11: ancho = 20'd86667;    // 1.733 ms -> 132 grados
            4'd12: ancho = 20'd90000;    // 1.800 ms -> 144 grados
            4'd13: ancho = 20'd93333;    // 1.867 ms -> 156 grados
            4'd14: ancho = 20'd96667;    // 1.933 ms -> 168 grados
            4'd15: ancho = 20'd100000;   // 2.000 ms -> 180 grados
            default: ancho = 20'd75000;  // 1.5 ms, por si acaso
        endcase
    end

endmodule
