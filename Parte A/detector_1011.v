// ============================================================
// Detector de la secuencia 1011 (maquina de Moore)
// ------------------------------------------------------------
// Pensamos cada estado como "cuanto de la secuencia llevamos":
//
//   S0 : no llevamos nada
//   S1 : llevamos "1"
//   S2 : llevamos "10"
//   S3 : llevamos "101"
//   S4 : llego "1011"  -> secuencia detectada
//
// Dejamos que haya traslape: el ultimo 1 de una secuencia puede
// ser el primero de la siguiente. Por ejemplo, con 1011011 el
// circuito detecta dos veces.
//
// La guia pide que el LED quede encendido durante dos pulsos de
// reloj. La maquina solo pasa un pulso en S4, asi que agregamos
// el flip-flop "segundo_pulso", que guarda si en el pulso
// anterior estabamos en S4. El LED es S4 OR segundo_pulso.
// ============================================================

module detector_1011 (
    input  clk,
    input  rst,          // reinicio asincrono, activo en 1
    input  entrada,      // bit que leemos en cada flanco de subida
    output led           // 1 durante dos pulsos al detectar 1011
);

    // Codificamos los 5 estados en binario con 3 bits
    parameter S0 = 3'd0,
              S1 = 3'd1,
              S2 = 3'd2,
              S3 = 3'd3,
              S4 = 3'd4;

    reg [2:0] estado;
    reg [2:0] siguiente;
    reg       segundo_pulso;

    // ---------- Registro de estado ----------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            estado        <= S0;
            segundo_pulso <= 1'b0;
        end
        else begin
            estado        <= siguiente;
            segundo_pulso <= (estado == S4);
        end
    end

    // ---------- Logica de estado siguiente ----------
    // Para cada estado miramos que parte de 1011 nos queda
    // despues de recibir el bit nuevo.
    always @(*) begin
        case (estado)
            S0: if (entrada) siguiente = S1; else siguiente = S0;
            S1: if (entrada) siguiente = S1; else siguiente = S2;  // "11" -> nos sirve el ultimo 1
            S2: if (entrada) siguiente = S3; else siguiente = S0;  // "100" -> empezamos de cero
            S3: if (entrada) siguiente = S4; else siguiente = S2;  // "1010" -> nos sirve "10"
            S4: if (entrada) siguiente = S1; else siguiente = S2;  // traslape
            default: siguiente = S0;
        endcase
    end

    // ---------- Salida ----------
    assign led = (estado == S4) | segundo_pulso;

endmodule
