"""Una tarjeta por jefe nuevo: su dibujo y abajo nombre, lugar, regla y premio.  python3 tarjetas.py clave=imagen …"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
S = Path("/tmp/claude-0/s/223692685799/scratchpad")
FUENTE = "/home/user/claudeanimationbase/.herramientas/fuente/paquete/package/files/fredoka-one-latin-400-normal.woff2"
E = 2
letra = lambda t: ImageFont.truetype(FUENTE, int(t * E))
JEFES = dict(
    gorgona=("1", "Reina Gorgona", "nivel 9", "Selva · Jardín de las Estatuas", "Cuando le brillan los ojos, voltéate o escóndete detrás de una estatua: si la miras, te hace piedra.", "Poder del Veneno", (140, 236, 120)),
    tiempo=("2", "Guardián del Tiempo", "nivel 16", "Desierto · Reloj Enterrado", "Peleas sobre un reloj gigante: sus manecillas barren el piso, y a veces regresa el tiempo.", "Poder del Tiempo", (90, 236, 220)),
    fenix=("3", "Fénix de Fuego Azul", "nivel 24", "Volcán · Nido del Cráter", "Cuando lo vences se vuelve huevo: rómpelo rápido o renace con más fuerza.", "Poder del Fénix: su fuego azul quema a los demás y a ti te cura", (120, 170, 255)),
    leviatan=("4", "Leviatán", "nivel 28", "Mar · Ciudad Hundida", "Cuando suba la marea, trépate a una columna. Al bajar el agua descansa la cabeza en la plaza: ahí pégale.", "Poder de la Marea", (90, 220, 240)),
    viento=("5", "Señor de los Vientos", "nivel 32", "Cielo · Islas Flotantes", "Sus ráfagas te empujan al vacío: cúbrete detrás de las columnas.", "Poder del Viento", (214, 238, 255)),
    cazador=("6", "El Primer Cazador", "jefe final · nivel 40", "Cripta debajo del refugio · es la estatua encapuchada", "Pelea con la misma arma y el mismo poder que TÚ traes. Si los cambias a media pelea, tarda en cambiar los suyos: ahí pégale.", "Cualquier reliquia, o una que sólo él tiene", (255, 214, 100)),
)
def parte(d, texto, f, ancho):
    lineas, l = [], ""
    for w in texto.split():
        if d.textlength((l + " " + w).strip(), font=f) > ancho: lineas.append(l); l = w
        else: l = (l + " " + w).strip()
    return lineas + [l]
for a in sys.argv[1:]:
    k, ruta = a.split("=", 1); n, nombre, nivel, lugar, regla, premio, c = JEFES[k]
    foto = Image.open(ruta).convert("RGB"); W = 1280; foto = foto.resize((W, round(foto.height * W / foto.width)), Image.LANCZOS)
    d0 = ImageDraw.Draw(Image.new("RGB", (8, 8)))
    filas = [("Dónde", lugar), ("Su truco", regla), ("Te puede dar", premio)]
    f = letra(33); margen, col = 40, 232
    partes = [(t, parte(d0, x, f, (W - margen * 2 - col) * E)) for t, x in filas]
    alto = 104 + sum(len(p) * 42 + 10 for _, p in partes) + 22
    im = Image.new("RGB", (W * E, (foto.height + alto) * E), (14, 14, 24)); im.paste(foto.resize((W * E, foto.height * E), Image.LANCZOS), (0, 0)); d = ImageDraw.Draw(im)
    y0 = foto.height; d.rectangle([0, y0 * E, W * E, (y0 + 6) * E], fill=c)
    d.ellipse([margen * E, (y0 + 28) * E, (margen + 62) * E, (y0 + 90) * E], fill=c); d.text(((margen + 31) * E, (y0 + 59) * E), n, font=letra(40), fill=(14, 14, 24), anchor="mm")
    d.text(((margen + 82) * E, (y0 + 59) * E), nombre, font=letra(54), fill=c, anchor="lm"); d.text(((W - margen) * E, (y0 + 62) * E), nivel, font=letra(34), fill=(236, 236, 246), anchor="rm")
    y = y0 + 108
    for t, p in partes:
        d.text((margen * E, y * E), t, font=f, fill=c)
        for l in p: d.text(((margen + col) * E, y * E), l, font=f, fill=(240, 240, 248)); y += 42
        y += 10
    r = S / f"jefe-{n}-{k}.png"; im.resize((W, im.height // E), Image.LANCZOS).save(r); print(r)
