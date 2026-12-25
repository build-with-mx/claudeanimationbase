# PoderMar: el agua esculpida del Leviatán

Sale de `poder_mar.py` (`python poder_mar.py [hoja] [escena] [negro] [miradas Pieza…]`). Archivos: `sal/PoderMar.glb`, `.json`, `_color.png` (una textura de 256×256), `sal/PoderMar_hoja.png`, `sal/PoderMar_escena.png`.
Total: 3948 triángulos con sus luces (tope 5,200). Cada pieza trae su malla `<Nombre>_luz` (lo que el juego pinta de celeste o violeta); las espinas la traen en lila.

Studs, +Y arriba, el agua avanza hacia −Z. Las medidas de la tabla incluyen la luz. Las cajas van respecto al **origen de la pieza**, no al centro de su caja:
el `.json` da `centro` y `tam` de la caja de cada malla, así que el origen queda en `−centro` desde el centro de la caja (igual que en PoderFenix).

| Pieza | ancho × alto × fondo | x | y | z | origen | triángulos |
|---|---|---|---|---|---|---|
| `OlaMarA` | 15.0 × 11.3 × 9.0 | -7.5…7.5 | -0.7…10.5 | -4.5…4.5 | centro en x, z; piso en y = 0 | 333 / 420 |
| `OlaMarB` | 15.0 × 11.5 × 9.0 | -7.5…7.5 | -0.8…10.8 | -4.5…4.5 | centro en x, z; piso en y = 0 | 354 / 420 |
| `OlaBajaA` | 15.0 × 3.2 × 5.0 | -7.5…7.5 | -0.3…2.9 | -2.5…2.5 | centro en x, z; piso en y = 0 | 156 / 170 |
| `OlaBajaB` | 15.0 × 3.3 × 5.1 | -7.5…7.5 | -0.3…3.0 | -2.6…2.5 | centro en x, z; piso en y = 0 | 156 / 170 |
| `CoronaMar` | 20.0 × 9.4 × 20.0 | -10.0…10.0 | -0.4…9.0 | -10.0…10.0 | centro en x, z; piso en y = 0 | 476 / 520 |
| `CoronaMarB` | 10.0 × 15.4 × 10.0 | -5.0…5.0 | -0.4…15.0 | -5.0…5.0 | centro en x, z; piso en y = 0 | 345 / 350 |
| `EspinaMarA` | 7.0 × 8.3 × 6.0 | -3.5…3.5 | -0.3…8.0 | -3.0…3.0 | centro en x, z; piso en y = 0 | 164 / 260 |
| `EspinaMarB` | 6.0 × 11.3 × 5.0 | -3.0…3.0 | -0.3…11.0 | -2.5…2.5 | centro en x, z; piso en y = 0 | 132 / 260 |
| `EspinaMarC` | 8.0 × 14.3 × 7.0 | -4.0…4.0 | -0.3…14.0 | -3.5…3.5 | centro en x, z; piso en y = 0 | 189 / 260 |
| `RemolinoMar` | 44.4 × 3.7 × 21.7 | -10.4…34.0 | -0.3…3.4 | 0.0…21.7 | centro del remolino (el brazo queda de r = 34 a r = 12) | 318 / 420 |
| `RemolinoMarB` | 20.0 × 2.0 × 10.8 | -5.0…15.0 | -0.3…1.7 | -1.0…9.8 | centro del remolino (r = 15 a r = 3) | 240 / 260 |
| `AnilloMar` | 13.8 × 2.3 × 13.8 | -6.9…6.9 | -0.2…2.1 | -6.9…6.9 | centro en x, z; piso en y = 0 | 228 / 260 |
| `EstelaMar` | 16.0 × 4.4 × 11.0 | -8.0…8.0 | -0.2…4.2 | -0.2…10.8 | la punta de la V (abre hacia +Z) | 248 / 280 |
| `ChorroMar` | 5.4 × 5.2 × 8.2 | -2.6…2.8 | -2.6…2.6 | -4.1…4.1 | centro del tramo | 118 / 220 |
| `ChorroMarPunta` | 7.5 × 7.5 × 8.0 | -3.8…3.8 | -3.8…3.8 | -4.0…4.0 | centro (revienta hacia −Z; empalma por +Z) | 260 / 300 |
| `GotaMarA` | 1.8 × 2.6 × 1.8 | -0.9…0.9 | -1.3…1.3 | -0.9…0.9 | centro de la pieza | 25 / 60 |
| `GotaMarB` | 1.2 × 1.8 × 1.3 | -0.6…0.5 | -0.9…0.9 | -0.6…0.6 | centro de la pieza | 21 / 60 |
| `GotaMarC` | 0.9 × 1.2 × 0.9 | -0.4…0.4 | -0.6…0.6 | -0.4…0.4 | centro de la pieza | 17 / 60 |
| `EspumaMarA` | 4.4 × 2.2 × 3.2 | -2.2…2.2 | -1.1…1.1 | -1.6…1.6 | centro de la pieza | 88 / 90 |
| `EspumaMarB` | 3.0 × 1.6 × 2.2 | -1.5…1.5 | -0.8…0.8 | -1.1…1.1 | centro de la pieza | 80 / 90 |

## Cómo se arman

- **OlaMarA / OlaMarB**: una cada 14 (miden 15: se montan medio stud por lado). Sus dos costados son el mismo corte, así que empalman en cualquier orden y también en espejo (escala −1 en X). Van enterradas 0.6–0.8. La cresta llega a z = −4.5 y el pie de atrás a z = +4.5.
- **OlaBajaA / OlaBajaB**: igual, cada 14; costados iguales entre sí (no empalman con las altas).
- **CoronaMar + CoronaMarB**: las dos en el mismo punto; el chorro cabe en el hueco de la corona (radio libre ≈ 4).
- **RemolinoMar / RemolinoMarB**: tres copias giradas 0°, 120° y 240° sobre Y cierran el remolino (cada brazo da 150° o 200°, así que se enciman). Visto desde arriba, de afuera hacia adentro el brazo va como las manecillas (de +X hacia +Z). Para que gire, girar las copias en ese mismo sentido.
- **AnilloMar**: radio 7 por fuera, ocho lomos.
- **EstelaMar**: origen en la punta; las dos hojas se abren hacia +Z (11 de largo, 16 de ancho al final), 4.2 de alto junto a la punta y 0.8 al final.
- **ChorroMar**: tramos de 8 a lo largo de Z; cada tramo siguiente va girado 45° más sobre Z (para cualquiera de los dos lados empalma exacto; la cuerda sigue de corrido girando +45°). El cuerpo mide ∅5; dos cubos de espuma asoman hasta ∅5.4 y las rayas de luz pasan 0.1 de cada punta.
- **ChorroMarPunta**: va al final, en −Z, con el mismo giro que le tocaría a un tramo más.
- **GotaMar A/B/C**: 2.6, 1.8 y 1.2 de largo; la cola apunta a +Y (girarlas para que la cola quede hacia atrás del vuelo).
- **EspumaMar A/B**: montones sueltos, centrados.

## Las dos imágenes

`efectos_t6.py` (`python -I efectos_t6.py` las pinta, rehace `imagenes/efectos.json` y sus hojas `imagenes/Fx_rev_SelloAbismo.jpg` y `Fx_rev_CintaMarea.jpg`):

- `FxSelloAbismo` (grande, 512×512): el ojo con su rendija, seis ojos chicos, aro de diez olas con gancho y dos aros de letras. Trazos de 3.0 y 1.6 como `FxSelloFenix`. Aro de afuera a 113/128 del medio lado.
- `FxCintaMarea` (cinta continua, 128×512): la espuma es la orilla izquierda; empata a lo largo.

Pendiente de quien lleva `efectos.py`: agregar `"efectos_t6"` a su lista de tandas. Sin eso, correr `efectos.py` entero no pinta estas dos y las saca de `efectos.json`.
