"""Letreros de pixeles para el video: la letra del juego (Press Start 2P), con las tildes en cuadritos, contorno y tono dorado."""
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

from guion import RAIZ

LETRA = ImageFont.truetype(str(next((RAIZ / ".herramientas/fuente/press-start-2p").rglob("press-start-2p-latin-400-normal.woff"))), 8)
LISAS = dict(zip("ÁÉÍÓÚÀÂÊÔÃÕáéíóúàâêôãõ", "AEIOUAAEOAOaeiouaaeoao"))
# cada tilde: rayitas (x, y, ancho) en unidades de la rejilla
AGUDA, GRAVE = [(8, -5, 4), (6, -3, 4)], [(4, -5, 4), (6, -3, 4)]
GORRO, ONDA = [(6, -5, 4), (4, -3, 2), (10, -3, 2)], [(4, -5, 4), (12, -5, 2), (2, -3, 2), (8, -3, 4)]
TILDE = {"À": GRAVE, "Â": GORRO, "Ê": GORRO, "Ô": GORRO, "Ã": ONDA, "Õ": ONDA}
ORO = [(255, 250, 206), (255, 244, 176), (255, 232, 140), (255, 214, 96), (248, 196, 66), (240, 170, 52), (222, 140, 44), (206, 122, 40)]


def mascara(t):
    """La letra en una rejilla de 16 unidades por letra (cada pixel de la fuente son 2), con 8 de aire arriba y 4 a los lados."""
    n = len(t)
    m, chica = Image.new("L", (n * 16 + 8, 28), 0), Image.new("1", (n * 8, 8), 0)
    d = ImageDraw.Draw(chica)
    d.fontmode = "1"
    for i, c in enumerate(t):
        d.text((i * 8, 0), LISAS.get(c, c), font=LETRA, fill=1)
    m.paste(chica.convert("L").resize((n * 16, 16), Image.NEAREST), (4, 8))
    d = ImageDraw.Draw(m)
    for i, c in enumerate(t):
        if c in LISAS and c.isupper():
            for x, y, w in TILDE.get(c, AGUDA):
                d.rectangle([4 + i * 16 + x, 8 + y, 3 + i * 16 + x + w, 9 + y], fill=255)
    return m


def rotulo(t, k, tono=None, borde=(24, 14, 34), sombra=(58, 22, 62)):
    """El letrero ya pintado. `k`: cuántos pixeles de pantalla mide cada unidad (la letra mide 16·k). Sin `tono`, va en oro."""
    m = mascara(t)
    w, h = m.size[0] + 8, m.size[1] + 10
    letra = Image.new("L", (w, h), 0)
    letra.paste(m, (4, 4))
    orilla = letra.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MaxFilter(3))
    r = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    r.paste(sombra + (255,), (0, 0), ImageChops.offset(orilla, 0, 3))
    r.paste(borde + (255,), (0, 0), orilla)
    if tono:
        r.paste(tono + (255,), (0, 0), letra)
    else:
        oro = Image.new("RGB", (w, h))
        d = ImageDraw.Draw(oro)
        for y in range(h):
            d.line([(0, y), (w, y)], fill=ORO[min(7, max(0, (y - 12) // 2))])
        r.paste(oro, (0, 0), letra)
    return r.resize((w * k, h * k), Image.NEAREST)
