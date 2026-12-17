# \[Gestión de Pedidos\]
**Asignatura:** \[UCOM250 Organizacion y Arquitectura de Computadores\]  
**Integrantes:** \[Diego Vayas y José Layedra\]  
**Año:** 2026  
**Fecha:** \[11/20/2026\]
---
## Descripción
### Escenario
Describa de manera clara y resumida el **escenario seleccionado por el grupo**, explicando la situación planteada.
\[El tema principal del proyecto es la gestión de pedidos de una cafetería durante un turno de atención, cuenta con un registro inicial de 18 productos que se encuentran disponibles y 30 unidades que están asociadas a los pedidos, con las instrucciones aritméticas en ensamblador MIPS se calculara los valores intermedios de cantidades procesadas, diferencias y acumulaciones, se reusara registros para ver como es que surgen dependencias entre instrucciones consecutivas. Por ultimo el programa inspecciona si el calculo final es diferente de 0 para dar el código 202 o 0, este resultado será guardado en la variable estado en memoria.\]
---
### Análisis de localidad y memoria caché
**Accesos a la memoria de datos** (dirección efectiva = registro base + 0):

| Instrucción | Operación | Dirección efectiva | Variable |
|---|---|---|---|
| I4 `lw $t1, 0($s3)` | Lectura (18) | `0x10010000` | productos |
| I13 `lw $t8, 0($s4)` | Lectura (30) | `0x10010014` | pedidos |
| I17 `sw $t0, 0($s5)` | Escritura (202) | `0x10010028` | estado |

**Registros usados repetidamente** (lecturas / escrituras): `$t2` 6/1, `$t1` 5/2, `$t3` 3/1, `$zero` 3/0. Los demás se escriben una vez y se leen a lo sumo una vez.

**Patrones de localidad**
- Banco de registros (no es caché): localidad temporal en `$t1`, `$t2` y `$t3`.
- Memoria de instrucciones: localidad espacial (acceso secuencial, PC + 4); sin localidad temporal porque no hay ciclos.
- Memoria de datos: localidad espacial moderada (3 variables contiguas en 44 bytes); sin localidad temporal.

**Mapeo en caché** (23 referencias, bloque de 16 B, reemplazo LRU):

| Caché | Directo | 2 vías | Asociativo total |
|---|---|---|---|
| 32 B (2 líneas) | 12 aciertos / 11 fallos | 14 / 9 | 14 / 9 |
| 64 B (4 líneas) | 14 / 9 | 14 / 9 | 14 / 9 |

En la caché de 32 B el mapeo directo pierde dos aciertos (I14 e I18) por conflicto entre datos e instrucciones. Con bloques de 4 B a 64 B, la tasa de aciertos de instrucciones sube de 0 % a 90 %. El detalle completo está en el reporte PDF.
---
### Referencias utilizadas
1. \[Mipsy Web\]. (\[s.f\]). *\[Mipsy Web Simulator\]*. \[[URL](https://mipsy.io/)\]
2. \[Patterson, D. A., & Hennessy, J. L\]. (\[2020\]). *\[Computer Organization and Design MIPS Edition: The Hardware/Software Interface (6.ª ed.)\]*. \[Morgan Kaufmann\]
