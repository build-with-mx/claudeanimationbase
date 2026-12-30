# Valle nevado (`Nieve`)

**Terminado (versión mejorada, 5 vueltas de mirar y corregir).** `sal/Nieve.glb` / `.json` con las 35 piezas (39 mallas con las `_luz`),
6 200 triángulos, una textura de 1024×512. Nombres, origen (centro de la base, y = 0, frente −Z) y medidas no cambiaron desde la versión sencilla.

`nieve.py [carpeta] [Pieza,…]` → `Nieve.glb` / `.json` / `_color.png` / `_choques.json` (revisa topes y que cada caja de choque quepa en su ficha).
Fotos: `fotos_nieve.py [hoja|talud|lejos|orillas|guarida|campamento|bestia|fila A,B|todo] [carpeta_del_modelo]` → `sal/Nieve_*.png`.

## Piezas (studs ancho × alto × fondo, triángulos / tope)

| Pieza | Medida real | Triángulos |
|---|---|---|
| OrillaNieveA / B / C | 8 × 2.10 × 1.0 (C 0.88) | 98 / 98 / 94 de 100 |
| OrillaNieveD | 4 × 2.10 × 0.88 | 52 / 60 |
| PenaNieveA / B | 8 × 4.10 × 1.5 | 108 / 126 de 150 |
| PenaNieveC | 4 × 4.10 × 1.38 | 64 / 90 |
| HuellaNieve | 10 × 0.13 × 6 | 50 / 60 |
| FlecoNieveA / B / C (la orilla de la nieve sobre la tierra y el hielo; la raya va en z = 0 y lo otro queda hacia −Z) | 8 × 0.25 × 2 · 8 × 0.25 × 1.75 · 4 × 0.25 × 1.75 | 180 / 156 / 102 de 190, 190, 110 |
| PinoNieveA | 12.8 × 29.8 × 12.8 | 406 / 420 |
| PinoNieveB | 10.3 × 21.0 × 10.9 | 294 / 300 |
| PinoNieveC | 5.9 × 10.8 × 5.7 | 138 / 150 |
| PinoSeco | 9.3 × 20.8 × 6.8 | 200 / 200 |
| TroncoNieve | 12.6 × 3.4 × 3.1 | 120 / 120 |
| RocaNieveA / B / C | 9 × 7 × 8 · 6 × 4.5 × 5 · 14 × 10.3 × 10 | 106/120 · 72/80 · 142/170 |
| MataNieveA / B | 2.0 × 2.25 × 2.0 · 2.25 × 1.75 × 2.0 | 40/44 · 36/36 |
| MonticuloA / B | 13.5 × 2.5 × 8.5 · 7.5 × 1.75 × 6 | 58/60 · 40/40 |
| GuaridaLobos | 30 × 16 × 19.25 | 444 / 560 |
| HuesosNieve | 3.5 × 1.25 × 2.4 | 50 / 60 |
| PiedraAlfa | 22 × 8 × 15 | 156 / 220 |
| Atalaya | 16.5 × 36.8 × 17.3 | 512 / 780 |
| MuroHelado | 14 × 9 × 3.5 | 142 / 200 |
| MuroHeladoRoto | 14 × 6 × 3.5 | 148 / 220 |
| TiendaNieve | 12.3 × 9.5 × 13 | 306 / 330 |
| FogataAzul | 5.75 × 1.0 × 5.75 (brasas `_luz` planas, sin llama de bulto) | 118 / 130 |
| Trineo | 5.75 × 5.5 × 11.5 | 230 / 260 |
| PendonHielo | 5.3 × 15 × 1.9 | 98 / 130 |
| CostillaBestia | 29.25 × 21 × 4.5 (paso libre x ±8.5, y 0..14.5) | 260 / 260 |
| CraneoBestia | 18.5 × 15.5 × 24 | 526 / 620 |

Con luz (`_luz`): GuaridaLobos (cristales), Atalaya (cuenco de brasa), FogataAzul, CraneoBestia (cristal en la cuenca).

## Cómo están hechas
- **Orillas**: cara de tierra helada pintada (un rectángulo) + labio gordo de nieve (banda de 6 cubitos que sale 5, lenguas anchas en lámina,
  un lomo de bulto por pieza) + piedras con gorro + carámbanos de lámina. Cara de arriba del labio a 2.09 (peñas 4.09) con el tono del piso `#C6D8F0`;
  en los dos extremos el labio sale 0.6 y cuelga medio lóbulo igual, así casan en cualquier orden. Peñas: bloques de roca que salen abajo (repisas nevadas)
  y se meten arriba para que el labio vuele; veta de hielo pintada.
- **Pinos**: tronco + un lienzo por piso de ramas, cada piso girado distinto (silueta de sierra desde cualquier lado), nieve pintada en el canto y lomos de bulto.
  PinoNieveA: el tronco va corrido (x ≈ −0.4) y los pisos se van a +x: se ve ladeado; le falta un piso entre el 2.º y el 3.º (el hueco).
- **Tienda**: dos lienzos (abajo y arriba, el de arriba girado 11°) con pieles cosidas pintadas (`parches`).
- **Pendón**: verga a un solo lado, punta de lanza, cabeza de lobo color hueso sobre paño azul marino (dibujo `LOBO`, 13 × 13).
- **Cráneo**: hocico en cuña, dos colmillos al frente que suben, cuernos atrás (uno quebrado), cresta, dientes pintados; cristal verde agua en la cuenca izquierda.

## Choques
`CHOQUES` en `nieve.py` → `sal/Nieve_choques.json` (centro, tamaño, giro en studs, sentido del juego). Pinos: sólo el tronco (14 de alto; el C, 10.5).
PiedraAlfa lleva sus escalones; CostillaBestia, pilar + arco por lado (paso libre); PendonHielo, el asta.

## Lo flojo
- Los pinos de cerca todavía se leen como platos apilados; de la cámara del juego funcionan.
- El labio de las orillas es un bloque recto visto de lado; entre lenguas la tierra oscura hace «dientes» puntiagudos.
- Montículos: placas anidadas (escalonados), no lomas suaves. MataNieveA es muy chica (2 × 2.25 × 2, no 3.2 × 2.4 × 3).
- Guarida y cráneo: cuadrados; el cráneo se lee «bestia con cuernos», no una especie clara.
- Atalaya 16.5 de ancho (pedían 18); FogataAzul mide 1.0 de alto (pedían 2.2): las brasas son parches planos de luz, no hay llama de bulto.
