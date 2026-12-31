"""Una cría movida con las animaciones de verdad del juego.
    python mueve_cria.py CriaPiedra [tresq|lado|frente|atras …]   → sal/<Tipo>_mueve.jpg: todo lo que hace
    python mueve_cria.py celular CriaPiedra [CriaGuerra …]        → sal/crias_celular.jpg: como se ven junto a ti en un celular (y agrandado 3 veces)
"""
import sys
import mueve
from mueve import *
from cria import CRIAS
from PIL import Image, ImageDraw, ImageFont
if "Crias" not in mueve.FUENTES: mueve.FUENTES.append("Crias")
for n, (_, _, alto, _) in CRIAS.items(): CHICOS[n] = alto
CHICOS["Cazador"], COMO["Cazador"] = 5.4, "Saqueador"  # alguien del tamaño de un jugador, para comparar
EXTRA = """
local Crias = traer("Crias")
local CRIAS = { %s }
local suyo = Actores
Actores = { nuevo = function(tipo, j, p, alto, semilla)
	local c = CRIAS[tipo]
	if not c then return suyo.nuevo(tipo, j, p, alto, semilla) end
	local papel = Crias.papel(c[1], c[2])
	return { cria = papel, t = Titere.nuevo(j, p, alto, papel.andar), reloj = 0, pega = 1e9, hasta = 0, turnos = {}, sube = c[3] }
end, gesto = function(a, g, real)
	if not a.cria then return suyo.gesto(a, g, real) end
	local c = a.cria[g]
	if c[1] then c = c[(a.turnos[g] or 0) %% #c + 1] end
	Titere.hacer(a.t, c, real > 0 and real or nil)
end, paso = function(a, cf, arriba, vel, dt, ps, cfs)
	if not a.cria then return suyo.paso(a, cf, arriba, vel, dt, ps, cfs) end
	Titere.paso(a.t, cf * CFrame.new(0, a.sube - a.t.alto / 2, 0), vel, dt, ps, cfs)
end }
""" % ", ".join(f'{n} = {{ "{m}", "{g}", {s} }}' for n, (m, g, _, s) in CRIAS.items())


def ensena(actores, **k): return escena(actores, extra=EXTRA, **k)


def hojas(n, vista="tresq", tam=(236, 236), zoom=1.):
    filas, m, guion, t = [], [], [], 0.
    def fila(que, pasos, momentos, dura):
        nonlocal t
        filas.append(que); guion.extend(pasos); m.extend([t + x for x in momentos]); t += dura
    fila("QUIETA", [("espera", 3.6)], [.05 + .45 * i for i in range(8)], 3.6)
    fila("DESPACIO", [("anda", 1.6, 4)], [.9 + .07 * i for i in range(8)], 1.6)
    fila("CORRIENDO CONTIGO", [("anda", 1.8, 20)], [1.1 + .045 * i for i in range(8)], 1.8)
    guion.append(("espera", .7)); t += .7
    fila("ATACA", [("hace", "ataca", .45, 1.5)], [.1, .22, .34, .42, .46, .56, .72, .95], 1.5)
    fila("FELIZ", [("hace", "feliz", 0, 1.5)], [.1, .2, .3, .4, .5, .62, .78, .95], 1.5)
    for k in range(2):
        fila("CURIOSEA" if k == 0 else "SE SACUDE", [("turno", 0, "curiosea", k), ("hace", "curiosea", 0, 2.6 if k == 0 else 1.3)], [.3 * i + .1 for i in range(8)] if k == 0 else [.1 * i + .06 for i in range(8)], 2.6 if k == 0 else 1.3)
    fila("DUERME", [("hace", "duerme", 0, 3.4)], [.25, .7, 1.1, 1.5, 1.9, 2.3, 2.7, 3.1], 3.4)
    E = ensena([(n, 0, 0, guion)]); s = f"{SAL}/{n}_mueve{'' if vista == 'tresq' else '_' + vista}.jpg"
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 14)
    hoja(E, s, momentos=m, columnas=8, tam=tam, vista=vista, zoom=zoom, partes=2, alto=4.6, estela=False); im = Image.open(s); d = ImageDraw.Draw(im)
    for i, q in enumerate(filas): d.text((8, (i + 1) * tam[1] - 22), q, fill="#ffe27a", font=f, stroke_width=3, stroke_fill="#000")
    im.save(s, quality=88); return s


def celular(tipos):
    """Tu personaje visto por la espalda, a la distancia de la cámara del juego (23 pixeles por stud), con la mascota a su izquierda."""
    hojas = []
    for n in tipos:
        E = ensena([("Cazador", 0, 0, [("espera", 1.2), ("anda", 1.2, 20)]), (n, -3.3, 1.3, [("espera", 1.2), ("anda", 1.2, 20)])]); s = f"{SAL}/_cel_{n}.jpg"
        w, h = 300, 210; a = h / 23 / 1.262; hoja(E, s, momentos=[.6, 1.9], columnas=2, tam=(w, h), vista=(170, 18), zoom=1., partes=2, alto=a, estela=False, centro=None); im = Image.open(s).convert("RGB"); os.remove(s)
        g = im.resize((im.width * 3, im.height * 3), Image.NEAREST).crop((0, 0, im.width * 3, im.height * 3)); H = Image.new("RGB", (g.width, g.height + im.height), "#141228"); H.paste(im, (0, 0)); H.paste(g, (0, im.height)); hojas.append(H)
    T = Image.new("RGB", (hojas[0].width, sum(q.height for q in hojas))); y = 0
    for q in hojas: T.paste(q, (0, y)); y += q.height
    if T.height > 2000: T = T.resize((T.width * 2000 // T.height, 2000), Image.LANCZOS)
    T.save(f"{SAL}/crias_celular.jpg", quality=92); return f"{SAL}/crias_celular.jpg"


if __name__ == "__main__":
    if sys.argv[1] == "celular": print(celular(sys.argv[2:])); sys.exit()
    for v in sys.argv[2:] or ["tresq"]: print(hojas(sys.argv[1], v))
