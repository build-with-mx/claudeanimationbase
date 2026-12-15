"""Idioma de la ficha técnica y del patrón: español (el de siempre) o inglés.

Los textos fijos de las herramientas se escriben en español dentro del código, envueltos en _( ); aquí está su versión
en inglés. Los textos de cada prenda (materiales, pasos, bordado…) van en su medidas.json en español; para otro idioma
se pone junto a él un medidas.<idioma>.json (p. ej. medidas.en.json) con los mismos textos traducidos y nada más: las
medidas, colores y archivos se toman siempre del de español.
"""
import json, math, os

IDIOMA = 'es'
FALTAN = []                                                    # textos que se pidieron en inglés y no están en EN


def usar(idioma):
    global IDIOMA
    IDIOMA = idioma


def _(s):
    """El texto en el idioma elegido (en español, tal cual)."""
    if IDIOMA == 'es': return s
    if s not in EN and s not in _HECHOS:                        # (un texto ya traducido se deja pasar)
        if s not in FALTAN: FALTAN.append(s)
        return s
    return EN.get(s, s)


def ya(s):
    """Marca un texto que ya salió de _( ) y se completó con sus números, para que otra _( ) no lo pida de nuevo."""
    _HECHOS.add(s)
    return s


def pulg(mm):
    """Milímetros a pulgadas redondeadas al octavo, como se acostumbra en las fichas en inglés: 620 → '24 3/8'."""
    o = round(mm / 25.4 * 8); e, f = divmod(o, 8)
    if f == 0: return '%d' % e
    g = math.gcd(f, 8); fr = '%d/%d' % (f // g, 8 // g)
    return '%d %s' % (e, fr) if e else fr


def _mezclar(a, b, donde, avisos):
    if isinstance(a, dict) and isinstance(b, dict):
        for k in b:
            if k not in a: avisos.append('%s%s no está en el archivo en español' % (donde, k))
        return {k: (_mezclar(a[k], b[k], donde + k + '.', avisos) if k in a and k in b else b.get(k, a.get(k))) for k in {**a, **b}}
    if isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b): avisos.append('%s tiene %d elementos en español y %d traducidos' % (donde.rstrip('.'), len(a), len(b)))
        if a and all(isinstance(x, dict) for x in a):                # listas de objetos (rótulos, fotos): uno por uno
            return [_mezclar(x, y, '%s%d.' % (donde, i), avisos) for i, (x, y) in enumerate(zip(a, b))] + a[len(b):]
    return b


FIJOS = ('medidas_mm', 'tolerancias_mm', 'ancho_tela_mm', 'colores')    # nunca se traducen


def textos(cfg, ruta_medidas, idioma):
    """cfg con los textos del idioma pedido encima. Devuelve (cfg, avisos)."""
    if idioma == 'es': return cfg, []
    otro = os.path.splitext(ruta_medidas)[0] + '.' + idioma + '.json'
    if not os.path.exists(otro): return cfg, ['falta %s: los textos de la prenda salen en español' % os.path.basename(otro)]
    tr = json.load(open(otro, encoding='utf-8')); avisos = []
    for k in FIJOS:
        if k in tr: avisos.append('%s no se traduce: se toma del archivo en español' % k); del tr[k]
    return _mezclar(cfg, tr, '', avisos), avisos


EN = {
    # --- encabezado y pie de cada hoja
    'Talla': 'Size', 'Versión': 'Version', 'Fecha': 'Date', 'Hoja': 'Page', '%d de %d': '%d of %d', 'Ficha técnica': 'Tech pack',
    # --- piezas y telas
    'Frente': 'Front', 'Espalda': 'Back', 'Manga': 'Sleeve', 'Tira de cuello': 'Neckband', 'Puño': 'Cuff',
    'Forro del frente': 'Front lining', 'Vista de cuello': 'Back neck facing',
    'Tela principal': 'Shell fabric', 'Canalé del cuello': 'Neck rib', 'Canalé de los puños': 'Cuff rib', 'Tela de forro': 'Lining fabric',
    'Los canales del canalé, a lo corto de la pieza': 'Rib wales parallel to the short side of the piece',
    'La flecha de hilo, a lo largo de la tela': 'Grain arrow along the length of the fabric',
    'largo de la tela: %.2f m ocupados →': 'fabric length: %.2f m used →', 'ancho de la tela: %.2f m': 'fabric width: %.2f m',
    # --- tabla de medidas
    'Ancho de pecho': 'Chest width', 'De costado a costado, 2.5 cm abajo de la axila': 'Side to side, 2.5 cm below the underarm',
    'Largo total': 'Body length', 'Del punto alto del hombro (junto al cuello) al bajo': 'From the high point shoulder (HPS, next to the neck) to the hem',
    'Ancho de hombros': 'Shoulder width', 'De costura a costura, en línea recta': 'Seam to seam, straight across',
    'Largo de manga': 'Sleeve length', 'De la costura del hombro a la orilla de la manga': 'From the shoulder seam to the sleeve edge',
    'De la costura del hombro al final del puño': 'From the shoulder seam to the end of the cuff',
    'Sisa': 'Armhole', 'En línea recta, de la punta del hombro a la axila': 'Straight, from the shoulder point to the underarm',
    'Boca de manga': 'Sleeve opening', 'En plano, en la orilla de la manga': 'Laid flat, at the sleeve edge',
    'Manga en plano, antes de recogerla en el puño': 'Sleeve laid flat, before it is gathered into the cuff',
    'Ancho de puño': 'Cuff width', 'En plano y sin estirar': 'Laid flat, relaxed', 'Alto de puño': 'Cuff height', 'Ya doblado y cosido': 'Folded and sewn',
    'Ancho de cuello': 'Neck width', 'De costura a costura, entre los puntos altos del hombro': 'Seam to seam, between the two HPS',
    'Caída de cuello, frente': 'Front neck drop', 'Del nivel del punto alto del hombro a la costura, al centro': 'From the HPS level down to the neck seam, at centre front',
    'Caída de cuello, espalda': 'Back neck drop', 'Igual que %s, por la espalda (dibujada en la hoja 2)': 'Same as %s, at centre back (drawn on page 2)',
    'Alto del canalé de cuello': 'Neck rib height', 'Ancho de bajo': 'Hem width', 'De costado a costado, en la orilla': 'Side to side, at the bottom edge',
    'Dobladillo': 'Hem height', 'Dobladillo del bajo': 'Bottom hem height', 'De la orilla al pespunte de arriba': 'From the edge to the upper row of topstitching',
    'Dobladillo de la manga': 'Sleeve hem height', 'De la orilla de la manga al pespunte de arriba': 'From the sleeve edge to the upper row of topstitching',
    'Medida': 'Measurement', 'Cómo se mide': 'How to measure', 'Tolerancia': 'Tolerance', 'Muestra': 'Sample',
    # --- cantidades que se escriben en los textos de la prenda
    '%.1f m de largo, en tela de %.2f m de ancho o más': '%.1f m, in fabric %.2f m wide or more',
    'Un tramo de %d × %d cm': 'One piece of %d × %d cm',
    # --- largo de cada costura
    'Costado (cada uno)': 'Side seam (each)', 'Frente con espalda': 'Front to back', 'Hombro (cada uno)': 'Shoulder (each)',
    'Sisa (cada una, en frente y en espalda)': 'Armhole (each, on front and on back)',
    'Las dos juntas reciben la copa de la manga': 'Together they take the sleeve cap',
    'Copa de la manga': 'Sleeve cap', 'Igual a dos sisas': 'Equals the two armholes', 'Bajo del brazo': 'Underarm seam',
    'La manga consigo misma': 'Sleeve to itself', 'Escote completo': 'Full neckline', 'Frente %s + espalda %s': 'Front %s + back %s',
    'El %d %% del escote: se cose estirándola': '%d %% of the neckline: stretched while sewing',
    'Contorno completo': 'Full circumference', 'Orilla del dobladillo de la manga': 'Sleeve hem, raw edge',
    'Más larga que la boca: al doblarla queda del ancho de la manga a esa altura':
        'Longer than the opening: once turned up it matches the sleeve width at that height',
    'Se estira al coser hasta igualar la boca de la manga': 'Stretched while sewing to match the sleeve opening',
    # --- corte y tela
    'Las piezas grandes caben de dos en dos a lo ancho. Con el patrón de plotter se corta con la tela abierta. Con el de hojas carta '
    '(medias piezas), se doblan las dos orillas de la tela hacia el centro para tener dos dobleces: sobre uno va el frente y sobre el otro la espalda, '
    'y más abajo una manga en cada doblez (las líneas punteadas del dibujo).':
        'The large pieces fit two across. With the plotter pattern, cut with the fabric open. With the letter-size pattern (half pieces), '
        'fold both selvedges to the centre to get two folds: the front goes on one fold and the back on the other, and below them one sleeve '
        'on each fold (the dashed lines in the drawing).',
    'Las piezas no caben de dos en dos a lo ancho de esta tela: van una tras otra, con la tela doblada por la mitad a lo largo.':
        'The pieces do not fit two across this fabric: lay them one after another, with the fabric folded in half lengthwise.',
    'pespunte con hilo lila': 'topstitch, lilac thread', 'pespunte al tono': 'topstitch, matching thread', 'etiqueta tejida': 'woven label',
    'forro o vista, por dentro': 'lining or facing, inside',
    # --- detalles de cerca
    'Cuello': 'Neck', 'Hombro y sisa': 'Shoulder and armhole', 'Orilla de la manga': 'Sleeve edge',
    'canalé lila, pespunte a 4 mm y etiqueta de la nuca por dentro': 'lilac rib, topstitch at 4 mm and neck label inside',
    'canalé lila, pespunte a 4 mm; por dentro, la vista de la nuca con la etiqueta': 'lilac rib, topstitch at 4 mm; inside, the back neck facing with the label',
    'costura por fuera: orilla cruda a 6 mm y pespunte lila a 3 mm': 'exposed seam: raw edge trimmed to 6 mm, lilac topstitch at 3 mm',
    'sin puño: dobladillo de %s cm con doble pespunte al tono, como el bajo': 'no cuff: %s cm hem, two-needle coverstitch in matching thread, like the bottom hem',
    'canalé al tono; la manga llega recogida, con pespunte lila a 4 mm': 'matching rib; the sleeve is gathered into it, lilac topstitch at 4 mm',
    # --- títulos y notas de las hojas
    '<b>Propuesta.</b> %s. Va junto con el patrón a tamaño real.': '<b>Proposal.</b> %s. Sent together with the full-size pattern.',
    'Vista de frente': 'Front view', 'prenda tendida en plano · escala 1:10': 'garment laid flat · scale 1:10',
    'Medidas de la prenda terminada': 'Finished garment measurements', 'en centímetros': 'in centimetres and inches',
    'Se mide la prenda ya cosida, tendida sobre una mesa y sin estirar. La última columna se llena a mano con lo que mida la muestra. '
    'El hombro baja %d°: su punta queda %s cm más abajo que el punto alto del hombro. %s':
        'Measure the finished garment laid flat on a table, without stretching. Fill in the last column by hand with the sample\'s '
        'measurements. The shoulder slopes %d°: the shoulder point sits %s cm below the HPS. Inches are rounded to the nearest 1/8; '
        'the centimetre value rules. %s',
    'Vista de espalda': 'Back view', 'escala 1:10': 'scale 1:10', 'De cerca': 'Close-up',
    'escala 1:4, con los pespuntes a su distancia real': 'scale 1:4, topstitch distances to scale',
    'Detalles de confección': 'Construction details', 'Materiales': 'Bill of materials', 'para una pieza': 'for one garment',
    'Material': 'Material', 'Cuál': 'Specification', 'Cuánto': 'Quantity',
    'Piezas a cortar': 'Cutting list', 'medidas con márgenes incluidos, en centímetros': 'sizes include seam allowances, in centimetres',
    'Pieza': 'Piece', 'Cortar': 'Cut', 'En': 'Fabric', 'Ancho × alto': 'Width × height', 'Se acomoda siguiendo': 'Lay along',
    'El patrón ya trae los márgenes: %s cm en todas las costuras y %s cm de dobladillo%s. Los piquetes (rayitas en la orilla) marcan dónde casan las piezas: '
    'se cortan 3 mm hacia adentro, no más.':
        'The pattern includes the allowances: %s cm on every seam and %s cm hem%s. Notches (small cuts on the edge) show where pieces '
        'match: cut them 3 mm deep, no more.',
    ' en el bajo (%s cm en la boca de cada manga)': ' at the bottom (%s cm at each sleeve opening)',
    'Acomodo sobre la tela': 'Marker layout', 'tela principal de %.2f m de ancho': 'shell fabric, %.2f m wide',
    'Ocupan <b>%.2f m</b> de largo. Conviene comprar <b>%.1f m</b>: el resto cubre lo que encoge la tela al lavarla y el emparejado de las orillas.':
        'They take <b>%.2f m</b> of length. Buy <b>%.1f m</b>: the extra covers shrinkage when the fabric is pre-washed and squaring the ends.',
    'Todas las piezas van en el mismo sentido, con su flecha de hilo a lo largo de la tela.':
        'All pieces face the same direction, with their grain arrow along the length of the fabric.',
    'El canalé es otra tela: la tira del cuello se corta con sus canales a lo corto de la pieza, para que estire a lo largo.':
        'The rib is a separate fabric: cut the neckband with the wales parallel to its short side, so it stretches along its length.',
    'El canalé es otra tela: la tira del cuello y los puños se cortan con sus canales a lo corto de la pieza, para que estiren a lo largo.':
        'The rib is a separate fabric: cut the neckband and cuffs with the wales across their short side, so they stretch along their length.',
    'El forro y la vista de cuello van en otra tela: ver la tabla de materiales.':
        'The lining and the back neck facing are cut from a separate fabric: see the bill of materials.',
    'Largo de cada costura': 'Seam lengths', 'en centímetros, sobre la línea de costura': 'in centimetres, on the stitching line',
    'Sirve para revisar el patrón antes de cortar: dos orillas que se cosen juntas deben medir lo mismo, salvo el canalé, que va más corto a propósito.':
        'Use it to check the pattern before cutting: two edges sewn together must measure the same, except the rib, which is shorter on purpose.',
    'Orden de costura': 'Order of work', 'Puntadas y agujas': 'Stitches and needles', 'Acabados': 'Finishing', 'Estampado': 'Print',
    'Cuidado de la prenda': 'Garment care', 'propuesta: se confirma con la tela y el estampado definitivos': 'proposal: confirm with the final fabric and print',
    'Plan de la muestra': 'Sample plan',
    # --- bordado
    'Dónde va': 'Placement', 'medidas de la prenda terminada; escala %s': 'finished garment measurements; scale %s', ' y ': ' and ',
    'Rótulo': 'Lettering', 'Posición': 'Position', 'Técnica': 'Technique', 'Arte para ponchar': 'Artwork for digitizing',
    'Centrado; la orilla de arriba se mide desde la costura del cuello, al centro del frente.':
        'Centred; the top edge is measured from the neck seam, at centre front.',
    'Centrado; la orilla de arriba se mide desde la costura del cuello, al centro de la espalda.':
        'Centred; the top edge is measured from the neck seam, at centre back.',
    'Indicaciones para el taller de bordado': 'Instructions for the embroidery workshop',
    'Antes de pedir la cotización': 'Before requesting a quote', 'preguntar al taller': 'ask the workshop',
    'Prueba antes de bordar la prenda': 'Test before embroidering the garment',
    # --- fotos de referencia
    'Fotos de referencia': 'Reference photos',
    'otras prendas, solo para mostrar la técnica': 'other garments, shown only to illustrate the technique',
    'Foto': 'Photo', 'recortada y con marcas agregadas': 'cropped, callouts added', 'con marcas agregadas': 'callouts added',
    'Fotos que faltan': 'Photos still needed', 'tomarlas de la muestra y agregarlas aquí': 'take them of the sample and add them here',
    # --- patrón (patron.py)
    'FRENTE': 'FRONT', 'ESPALDA': 'BACK', 'MANGA': 'SLEEVE', 'TIRA DE CUELLO': 'NECKBAND', 'PUÑO': 'CUFF',
    'FORRO DEL FRENTE': 'FRONT LINING', 'VISTA DE CUELLO': 'BACK NECK FACING',
    'principal': 'shell', 'canalé del cuello': 'neck rib', 'canalé de los puños': 'cuff rib', 'de forro': 'lining',
    'tela principal': 'shell fabric', 'tela de forro': 'lining fabric',
    'cuello': 'neckline', 'bajo': 'hem', 'costado': 'side seam', 'sisa': 'armhole', 'hombro': 'shoulder', 'bajo el brazo': 'underarm',
    'copa': 'sleeve cap', 'boca': 'sleeve opening', 'centro': 'centre', 'centro frente': 'centre front', 'doblar aquí': 'fold here',
    'orilla': 'edge', 'vista': 'facing edge', 'orilla libre': 'free edge',
    'DOBLEZ DE LA TELA · no cortar por esta línea': 'FABRIC FOLD · do not cut on this line',
    ' · dobladillo de %.1f cm': ' · %.1f cm hem', 'boca · %.1f cm · doblar aquí: dobladillo de %.1f cm': 'opening · %.1f cm · fold here: %.1f cm hem',
    'hacia aquí estira el canalé (los canales corren a lo corto)': 'rib stretches this way (wales run parallel to the short side)',
    '%s · cortar %d en %s · margen de %.0f mm incluido': '%s · cut %d in %s · %.0f mm seam allowance included',
    'La línea del centro es el doblez: la tira va doble.': 'The centre line is the fold: the band is doubled.',
    'Los dos extremos se unen en el centro de la espalda.': 'The two ends are joined at centre back.',
    'Los extremos se unen y esa costura va con la de abajo del brazo.': 'Join the ends; that seam lines up with the underarm seam.',
    'HILO · a lo largo de la tela': 'GRAIN · along the length of the fabric', ' (mitad)': ' (half)', ' al doblez': ' on the fold',
    'Cortar %d%s · tela %s': 'Cut %d%s · %s fabric', 'Márgenes incluidos: %.0f mm de costura': 'Allowances included: %.0f mm seams',
    ' · %.0f mm de dobladillo': ' · %.0f mm hem', ' · %.0f mm de dobladillo en la boca': ' · %.0f mm hem at the opening',
    'CUADRO DE PRUEBA': 'TEST SQUARE', 'Mídelo con regla antes de cortar.': 'Measure it with a ruler before cutting.',
    'Si no mide 10 cm, la impresión': 'If it does not measure 10 cm, the print', 'no está a tamaño real (100 %).': 'is not at full size (100 %).',
    '%s%s — cortar %d%s en %s': '%s%s — cut %d%s in %s', 'línea de corte (ya incluye el margen)': 'cutting line (allowance included)',
    'línea de costura': 'stitching line', 'piquete: marca para casar dos piezas (corte de 3 mm en la orilla)': 'notch: matching mark between two pieces (3 mm cut into the edge)',
    'hilo: esta flecha va a lo largo de la tela (el tejido estira más a lo ancho)': 'grain: this arrow runs along the length of the fabric (the knit stretches more across)',
    ' · patrón a tamaño real': ' · full-size pattern', ' · ESCALA 1:1 · imprimir al 100 %, sin "ajustar a la hoja"': ' · SCALE 1:1 · print at 100 %, without "fit to page"',
    '%s · hoja de %.0f × %.0f cm · márgenes de costura incluidos': '%s · sheet %.0f × %.0f cm · seam allowances included',
    ' · patrón en hojas carta': ' · pattern on letter-size sheets',
    '1. Imprime todas las hojas al 100 % (tamaño real). En la ventana de impresión NO elijas "ajustar a la página".':
        '1. Print every sheet at 100 % (full size). In the print dialog do NOT choose "fit to page".',
    '2. Antes de seguir, mide con regla el cuadro de prueba de la hoja %s: debe medir 10 × 10 cm.':
        '2. Before going on, measure the test square on sheet %s with a ruler: it must be 10 × 10 cm.',
    '3. Cada hoja trae un marco. Recorta el margen blanco de la derecha y el de abajo, justo por el marco.':
        '3. Each sheet has a frame. Trim the white margin on the right and at the bottom, exactly on the frame.',
    '4. Pega las hojas con cinta siguiendo el mapa: la letra es la fila (A arriba) y el número la columna (1 a la izquierda).':
        '4. Tape the sheets together following the map: the letter is the row (A at the top) and the number the column (1 on the left).',
    '   Los rombos de los bordes deben coincidir con los de la hoja vecina.': '   The diamonds on the edges must meet those of the next sheet.',
    '5. Recorta cada pieza por la línea continua. La línea punteada es la costura: ahí no se corta.':
        '5. Cut each piece on the solid line. The dashed line is the stitching line: do not cut there.',
    '6. FRENTE, ESPALDA y MANGA vienen a la mitad: su orilla recta marcada "doblez" se pone sobre el doblez de la tela.':
        '6. FRONT, BACK and SLEEVE are half pieces: place their straight edge marked "fold" on the fold of the fabric.',
    '7. Son %d hojas. Las casillas grises del mapa quedan vacías y no se imprimen.': '7. There are %d sheets. The grey squares on the map are empty and are not printed.',
    '8. Si prefieres una sola hoja grande, lleva patron-ploteo.pdf a un centro de copiado con plotter.':
        '8. For one large sheet instead, take pattern-plotter.pdf to a print shop with a plotter.',
    'Mapa de armado (%.0f × %.0f cm ya pegado)': 'Assembly map (%.0f × %.0f cm once taped)',
    '%s · hoja %s%d (fila %s, columna %d) · tamaño real (100 %%)': '%s · sheet %s%d (row %s, column %d) · full size (100 %%)',
    '%s  CORTAR %d': '%s  CUT %d',
    'Las dos capas se cosen por la curva de abajo, derecho con derecho, y se voltean.': 'Sew the two layers along the lower curve, right sides together, and turn.', '%s · versión %s · %s': '%s · version %s · %s',
    # --- forro, vista y bloques (ficha.py)
    '(espalda)': '(back)',
    'costura por fuera, cargada hacia la espalda en el hombro y hacia el cuerpo en la sisa: orilla cruda a 6 mm y pespunte lila a 3 mm':
        'exposed seam, pressed toward the back at the shoulder and toward the body at the armhole: raw edge trimmed to 6 mm, lilac topstitch at 3 mm',
    'prueba': 'test',
    'Frente y espalda se cortan primero como bloques, %s cm más grandes por cada lado (rectángulos punteados), '
    'para estamparlos y bordarlos en plano; se recortan con el patrón hasta después del bordado y del reposo. El cuadro de %d × %d cm es para la prueba de bordado.':
        'Front and back are first cut as blocks, %s cm larger on every side (dashed rectangles), so they can be printed and embroidered flat; '
        'they are re-cut to the pattern only after embroidery and the rest period. The %d × %d cm square is for the embroidery test.',
    # --- cortes «Por dentro»
    'Por dentro': 'Inside the garment', 'cortes sin escala': 'cross-sections, not to scale',
    'por fuera': 'outside', 'por dentro (piel)': 'inside (skin side)', 'por dentro': 'inside', 'frente': 'front', 'espalda': 'back',
    'fuera': 'outside', 'dentro': 'inside',
    'Pecho, en corte': 'Chest, cross-section',
    'Bordado: hilo sobre espuma, por fuera.': 'Embroidery: thread over foam, on the outside.',
    'Tela principal (waffle pesada).': 'Shell fabric (heavyweight waffle).',
    'Entretela recortable, recortada a 6 mm del bordado y con las esquinas redondeadas.': 'Cutaway backing, trimmed to 6 mm around the embroidery, rounded corners.',
    'Forro del frente: tapa todo el revés del bordado; es lo que toca la piel.': 'Front lining (flat-lined): covers the whole reverse of the embroidery; it is what touches the skin.',
    'Hombro, en corte': 'Shoulder, cross-section',
    'Márgenes por fuera, cargados hacia la espalda; el de la tela principal, recortado a 6 mm.': 'Exposed seam allowances, pressed toward the back; the shell allowance trimmed to 6 mm.',
    'Forro (y vista de cuello): recortado a 3 mm, queda escondido entre los márgenes.': 'Lining (and back neck facing): graded to 3 mm, hidden between the allowances.',
    'Pespunte lila a 3 mm, del lado de la espalda. La sisa es igual, cargada hacia el cuerpo.': 'Lilac topstitch at 3 mm, on the back side. The armhole is the same, pressed toward the body.',
    'Bajo, en corte': 'Hem, cross-section',
    'Tela principal: dobladillo de %s cm hacia adentro.': 'Shell fabric: %s cm hem turned to the inside.',
    'Forro: termina %s cm antes del doblez y queda dentro del dobladillo.': 'Lining: ends %s cm short of the fold and sits inside the hem.',
    'Recubridora de dos agujas al tono: atraviesa todas las capas.': 'Two-needle coverstitch in matching thread: goes through all layers.',
    'Nuca, en corte': 'Back neck, cross-section',
    'Bordado chico de la nuca, por fuera.': 'Small back-neck embroidery, on the outside.',
    'Entretela recortable, por dentro.': 'Cutaway backing, inside.',
    'Vista de cuello de jersey, doble: tapa el revés del bordado.': 'Double-layer jersey back neck facing: covers the reverse of the embroidery.',
    'Etiqueta de la nuca, cosida solo a la vista, por sus 4 lados.': 'Neck label, sewn to the facing only, on all 4 sides.',
    'Orilla de abajo suelta y limpia: ninguna puntada de la vista se ve por fuera.': 'Free, clean lower edge: no facing stitches show on the outside.',
}
_HECHOS = set(EN.values())
