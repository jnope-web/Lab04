// ============================================================
// Comparador de 4 bits estructural (solo compuertas)
// ------------------------------------------------------------
// La salida pwm vale 1 cuando contador < duty.
//
// Lo pensamos como cuando se comparan dos numeros a mano: se
// mira desde el bit mas significativo, y el primer bit en el
// que son distintos decide. contador es menor si en ese bit
// tiene 0 y duty tiene 1.
//
//   ig[i] = 1 si contador[i] y duty[i] son iguales   (XNOR)
//   me[i] = 1 si contador[i] = 0 y duty[i] = 1       (AND)
//
//   pwm = me3 + ig3*me2 + ig3*ig2*me1 + ig3*ig2*ig1*me0
// ============================================================

module comparador4bit (
    input  [3:0] contador,
    input  [3:0] duty,
    output       pwm
);

    wire [3:0] nc;          // contador negado
    wire [3:0] ig;          // bit a bit iguales
    wire [3:0] me;          // bit del contador menor que el del duty
    wire       t2, t1, t0;  // terminos para la OR final

    // Negamos el contador
    not  n0 (nc[0], contador[0]);
    not  n1 (nc[1], contador[1]);
    not  n2 (nc[2], contador[2]);
    not  n3 (nc[3], contador[3]);

    // Igualdad de cada bit
    xnor x0 (ig[0], contador[0], duty[0]);
    xnor x1 (ig[1], contador[1], duty[1]);
    xnor x2 (ig[2], contador[2], duty[2]);
    xnor x3 (ig[3], contador[3], duty[3]);

    // Bit del contador en 0 y bit del duty en 1
    and  m0 (me[0], nc[0], duty[0]);
    and  m1 (me[1], nc[1], duty[1]);
    and  m2 (me[2], nc[2], duty[2]);
    and  m3 (me[3], nc[3], duty[3]);

    // Terminos de la ecuacion
    and  a2 (t2, ig[3], me[2]);
    and  a1 (t1, ig[3], ig[2], me[1]);
    and  a0 (t0, ig[3], ig[2], ig[1], me[0]);

    or   o0 (pwm, me[3], t2, t1, t0);

endmodule
