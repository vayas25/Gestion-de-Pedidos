# proyecto02.s - Version 1.02: documentacion de formatos MIPS, datapath y localidad/cache
# Cambio realizado: solo se agregan los comentarios (el codigo no cambia).
#
# Objetivo: identificar formatos R, I y J, registros usados, efecto en el estado
# del procesador, componentes del datapath y dependencias relevantes.
#
# Formatos MIPS:
# R: opcode(6) | rs(5) | rt(5) | rd(5) | shamt(5) | funct(6)
# I: opcode(6) | rs(5) | rt(5) | immediate(16)
# J: opcode(6) | address(26)
#
# Instrucciones seleccionadas:
#
# R1: add $t2, $t1, $t1
#   Formato R. opcode=0, rs=$t1(9), rt=$t1(9), rd=$t2(10), shamt=0, funct=0x20.
#   Efecto: $t2 = $t1 + $t1. Lee banco de registros, usa ALU y escribe $t2.
#   No accede a memoria de datos. El PC avanza normalmente a PC+4.
#
# R2: sub $t3, $t2, $t1
#   Formato R. opcode=0, rs=$t2(10), rt=$t1(9), rd=$t3(11), shamt=0, funct=0x22.
#   Efecto: $t3 = $t2 - $t1. Lee rs y rt, usa ALU y escribe rd. PC avanza a PC+4.
#
# I1: lw $t1, 0($s3)
#   Formato I. opcode=0x23(35), rs=$s3(19), rt=$t1(9), immediate=0.
#   Efecto: $t1 = Mem[$s3 + 0]. La ALU calcula la direccion, se lee memoria de datos
#   y se escribe el dato en $t1. El PC avanza a PC+4.
#
# I2: addi $t1, $zero, 8
#   Formato I. opcode=0x08(8), rs=$zero(0), rt=$t1(9), immediate=8.
#   Efecto: $t1 = $zero + 8. Usa la ALU con el inmediato extendido con signo y
#   escribe el resultado en $t1. PC avanza a PC+4.
#
# I3: beq $t9, $zero, CERO
#   Formato I. opcode=0x04(4), rs=$t9(25), rt=$zero(0), immediate=offset a CERO.
#   Efecto: si $t9 == $zero, PC = PC+4+(imm<<2); si no, PC = PC+4.
#   Es un salto condicional y afecta el flujo de control.
#
# I4: sw $t0, 0($s5)
#   Formato I. opcode=0x2B(43), rs=$s5(21), rt=$t0(8), immediate=0.
#   Efecto: Mem[$s5 + 0] = $t0. La ALU calcula la direccion y se escribe en
#   memoria de datos. PC avanza a PC+4.
#
# J1: j FIN
#   Formato J. opcode=0x02(2), address=26 bits (indice de destino).
#   Efecto: PC = (PC+4)[31:28] || (address<<2). No usa registros directamente;
#   cambia el PC al destino del salto.
#
# Datapath:
# PC: registro con la direccion de la instruccion actual. Se actualiza a PC+4
#     o al destino de un salto/beq.
# Memoria de instrucciones: entrega la instruccion apuntada por el PC.
# Banco de registros: 32 registros; permite dos lecturas (rs y rt) y una escritura
#     (rd en tipo R, rt en lw/addi). $zero siempre vale 0.
# ALU: realiza suma, resta, calculo de direccion y comparacion. Recibe operandos
#     desde registros o desde el inmediato, segun la senal ALUSrc.
# Memoria de datos: usada por lw para leer y por sw para escribir.
# Multiplexores: seleccionan fuente de la ALU, dato de escritura, direccion del PC,
#     entre otros.
# Unidad de control: decodifica opcode/funct y genera senales como RegWrite,
#     MemRead, MemWrite, ALUSrc, PCSrc, etc.
#
# Dependencias relevantes:
# - RAW tipo load-use: lw $t1,0($s3) -> add $t2,$t1,$t1.
# - RAW: add $t2... -> sub $t3,$t2,$t1; add $t4,$t1,$t2;
#        add $t5,$t2,$t3; add $t6,$t2,$t3; sub $t7,$t2,$t3.
# - addi $t1,$zero,8 sobreescribe $t1 despues de sus usos; luego
#   sub $t5,$t2,$t1 depende del nuevo valor de $t1.
# - add $t5,$t2,$t3 y luego sub $t5,$t2,$t1: hay dependencia por $t5
#   (escritura/lectura).
# - beq depende de $t9; sw depende de $t0.
# - beq y j generan hazards de control.
#
# ---------------------------------------------------------------------------
# Version 1.02: localidad de acceso y memoria cache
# ---------------------------------------------------------------------------
# Supuestos: segmento de texto desde 0x00400000, una palabra de 4 bytes por
# instruccion (la y li cuentan como una); segmento de datos desde 0x10010000.
# Direcciones base (se ven en Mipsy): $s3=0x10010000, $s4=0x10010014,
# $s5=0x10010028. Camino ejecutado: 20 instrucciones (beq no salta porque
# $t9 = 72). j FIN salta las 2 instrucciones de CERO.
#
# 1) Instrucciones que acceden a la memoria de datos (direccion efectiva)
#    I4  lw $t1, 0($s3)  lectura  EA = $s3 + 0 = 0x10010000  (productos = 18)
#    I13 lw $t8, 0($s4)  lectura  EA = $s4 + 0 = 0x10010014  (pedidos   = 30)
#    I17 sw $t0, 0($s5)  escritura EA = $s5 + 0 = 0x10010028 (estado    = 202)
#    Las otras 17 instrucciones solo acceden a la memoria de instrucciones
#    (1 lectura en IF cada una): 0x00400000 a 0x00400044 (I1 a I18) y
#    0x00400050, 0x00400054 (I19 e I20).
#
# 2) Registros usados repetidamente (lecturas / escrituras)
#    $t2: 6/1   $t1: 5/2   $t3: 3/1   $zero: 3/0
#    $s3, $s4, $s5, $t0, $t6, $t7, $t9, $v0: 1/1 cada uno
#    $t5: 0/2 (nunca se lee)   $t4 y $t8: 0/1 (nunca se leen)
#
# 3) Patrones de acceso y localidad
#    Banco de registros (no es memoria cache; sin etiquetas ni fallos):
#      - Temporal: $t2 se escribe en I5 y se lee hasta I12; $t1 se lee en I5,
#        I6 e I7 antes de reescribirse en I8; $t3 se lee en I9, I11 e I12.
#      - $zero es un operando fijo (I8, I15, I16).
#    Memoria de instrucciones:
#      - Espacial fuerte: el PC avanza de 4 en 4 (acceso secuencial).
#      - Temporal nula: no hay ciclos, cada direccion se lee una sola vez.
#    Memoria de datos:
#      - Espacial moderada: las 3 variables estan contiguas (44 bytes) y
#        caben en un bloque de 64 B.
#      - Temporal nula: cada direccion se accede una sola vez.
#
# 4) Cache (23 referencias: 20 de instrucciones + 3 de datos, LRU, inicia vacia)
#    Unificada, bloque de 16 B, aciertos/fallos:
#      Cache      Directo   2 vias    Asociativa total
#      32 B (2 lineas)    12/11     14/9      14/9
#      64 B (4 lineas)    14/9      14/9      14/9
#    Unificada de 32 B con bloque de 8 B (4 lineas): directo 9/14,
#      2 vias 10/13, asociativa total 10/13.
#    En la cache de 32 B / 16 B el mapeo directo falla en I14 e I18 por
#    conflicto: los datos de I13 e I17 caen en la misma linea que el bloque de
#    instrucciones en ejecucion. Los mapeos asociativos evitan esos fallos.
#    Todos los fallos de la cache de 64 B son compulsorios.
#    Efecto del tamano de bloque (caches separadas, sin conflictos):
#      bloque   4 B   8 B   16 B   32 B   64 B
#      instr.   0 %   50 %  70 %   85 %   90 %    (aciertos)
#      datos    0 %   0 %   0 %    33 %    67 %    (aciertos)

.data
productos:    .word 18
              .space 16
pedidos:      .word 30
              .space 16
estado:       .word 0

.text
.globl main

main:
    la   $s3, productos
    la   $s4, pedidos
    la   $s5, estado

    lw   $t1, 0($s3)
    add  $t2, $t1, $t1
    sub  $t3, $t2, $t1

    add  $t4, $t1, $t2
    addi $t1, $zero, 8

    add  $t5, $t2, $t3
    sub  $t5, $t2, $t1

    add  $t6, $t2, $t3
    sub  $t7, $t2, $t3

    lw   $t8, 0($s4)
    add  $t9, $t6, $t7

    beq  $t9, $zero, CERO
    addi $t0, $zero, 202

    sw   $t0, 0($s5)
    j    FIN

CERO:
    addi $t0, $zero, 0
    sw   $t0, 0($s5)

FIN:
    li   $v0, 10
    syscall
