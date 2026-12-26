# Zona roja (`Roja`): piezas listas

`batalla.py` → `sal/Roja.glb` / `.json` / `_color.png` (una textura 1024×1024, 50 mallas, 4,386 triángulos). Fotos: `fotos_batalla.py [hoja|talud|lejos|escena|porton|orillas|todo]`.
Comprobación: `sal/Roja_tmp/revisa.py` (medidas, topes, espalda, labio, extremos): todo bien.

## Choques (studs, respecto al origen de la pieza, ejes del juego: frente −Z, +Y arriba). Caja = centro / tamaño (X, Y, Z).

### Flechas (cilindro de 1.1 de diámetro; el montón del pie y las plumas no chocan)
| pieza | de | a | centro | largo | inclinación |
|---|---|---|---|---|---|
| FlechaA | (0, 0, 0) | (3.78, 26.71, 2.81) | (1.89, 13.36, 1.41) | 27.1 | 10°, cae hacia +X +Z |
| FlechaB, tocón | (0, 0, 0) | (−1.20, 13.70, 0) | (−0.60, 6.85, 0) | 13.75 | 5° hacia −X |
| FlechaB, pedazo colgado | (−0.71, 12.70, 0) | (5.39, 1.25, −0.80) | (2.34, 6.98, −0.40) | 13.0 | cuelga hacia +X |

Plumas de A: de y 16 a 26.2 sobre el asta, radio ~3. Plumas de B: entre x 0.7..6.7, y 1.4..11, z −3.5..2.7.

### Árbol
ArbolBrasa, tronco: caja (0.55, 6.25, −0.05) / (3.4, 12.5, 2.4). Las copas (de y 7.75 a 17) no chocan.

### Basaltos (una caja por columna; o una sola caja si hace falta ahorrar)
| pieza | cajas: centro / tamaño |
|---|---|
| BasaltoA | (0.25,4.5,0.75)/(3.75,9,3.75) · (−3.13,3.13,0.25)/(3.5,6.25,3.5) · (3.38,3.63,1)/(3.25,7.25,3.25) · (−1.13,1.88,−2.75)/(3.25,3.75,3.25) · (2.13,2.63,−2.63)/(3,5.25,3) · (−2.25,1.5,3.13)/(2.75,3,2.75) · (0.75,2.38,3.75)/(2,4.75,2) |
| BasaltoB | (−1,3,0.5)/(3.5,6,3.5) · (2,2.06,−0.38)/(3,4.13,3) · (−1.25,1.25,−2.25)/(2.5,2.5,2.5) · (1.25,1.5,2.38)/(2.25,3,2.25) |
| BasaltoC | (−0.75,7,1)/(4.25,14,4.25) · (3.25,5.63,1.75)/(3.75,11.25,3.75) · (−4.5,4.75,0.75)/(3.5,9.5,3.5) · (1,3.75,−2.88)/(3.5,7.5,3.5) · (−2.5,2.5,−2.5)/(3.25,5,3.25) · (5.38,3.13,−1.25)/(3.25,6.25,3.25) · (−5.38,1.75,−2.25)/(2.75,3.5,2.75) · (0.25,5,4.25)/(3.5,10,3.5) |

Una sola: A (0.06,3.5,0.19)/(9.9,7,9.1) · B (0.38,2.5,0)/(6.25,5,7) · C (0.15,5,0.57)/(13.8,10,10.45).

### Costras (y = 0 es la lava; cara de arriba plana en y 0.85)
- CostraA: (−0.25,0.43,0.13)/(5.0,0.85,3.25) + (0.38,0.43,−0.63)/(4.75,0.85,3.25) + (0.25,0.43,0)/(2.5,0.85,4.5). Extensión: x ±2.75, z ±2.25.
- CostraB: (−0.38,0.43,0.25)/(7.25,0.85,5.0) + (0.5,0.43,−1.0)/(7.0,0.85,5.0) + (0.38,0.43,0)/(3.75,0.85,7.0) + (0.25,0.43,0.75)/(7.5,0.85,3.5). Extensión: x ±4, z ±3.5.

### Fortines (todas: y 0 = patio, bajan a −4.25)
- FuerteMuro: muro (0,2.88,0)/(14,14.25,3); cornisa (0,10.38,0)/(14,0.75,3.5); almenas y 10.75..13, z ±1.75, en x [−7,−5.63] [−3.88,−0.88] [0.88,3.88] [5.63,7]. Contrafuerte fuera: (0,0.75,−1.81)/(3,10,0.62).
- FuerteRoto (z ±1.5), tramos x → tope y: [−7,−5.25]→9 · [−5.25,−4.13]→6.75 · [−4.13,−3]→4.25 · **[−3,3]→1.75 (hueco de 6)** · [3,3.88]→3.5 · [3.88,5.38]→6.25 · [5.38,7]→9. Escombro dentro: x −5..−3.5 (y 1, z 1.5..2.25) y x 3.38..5.13 (y 0.9..1.5, z 1.5..2.13).
- FuertePuerta: torretas (±7.5,5.5,0)/(5,19.5,5); remate (±7.5,15.75,0)/(5,1,6); almenas hasta y 18. Dintel (0,14.38,0)/(10,2.75,3.5), almenas hasta 17. **Hueco libre x −5..5, y 0..12**; umbral: caja (0,−2.13,0)/(10,4.25,5). La cara de fiera (y 12.5..16.6, z −2.25) y la reja (y ≥ 12) no estorban.
- FuerteTorre: cuerpo (0,7.25,0)/(11,23,11); zócalo (0,−1.63,0)/(12,5.25,12); corona (0,20.9,0)/(13,2.25,13) (y 19.75..22); almenas hasta 23.75; brasero hasta 25.1.

### No chocan
MataCeniza, FlorBrasa, Huesitos, Laja, Fumarola (si se quiere: caja (0,0.7,0)/(4,1.4,4)), Restos, Estacas, pendones, orillas (sus paredes ya chocan con la meseta).
