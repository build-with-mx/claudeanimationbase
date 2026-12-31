"""MUEVE: el enemigo de pixel art movido con las animaciones de verdad del juego (el mismo código que corre en Roblox).
    python mueve.py Saqueador [Esqueleto …]      → sal/<Tipo>_mueve.jpg: reposo, caminar, correr, alerta y todos sus ataques
    from mueve import *
    E = escena([("Saqueador", 0, 0, [("espera", .6), ("anda", 1.5, 15), ("hace", "golpe", .6), ("vuela", .7), ("golpeado", .6)])])   # (tipo, x, z, guion[, giro])
    hoja(E, "sal/prueba.jpg", n=12, vista="lado"); video(E, "sal/prueba.mp4")      # vistas: tresq frente lado ladoI atras arriba, o (giro, altura)
"""
import json, os, subprocess, tempfile, math, sys, time
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); SAL = AQUI + "/sal"; REPO = os.path.abspath(AQUI + "/../../.."); SRC = AQUI + "/../src/client/"; LUAU = REPO + "/.herramientas/bin/luau"
R15 = [("Root", "LowerTorso", ""), ("Waist", "UpperTorso", "LowerTorso"), ("Neck", "Head", "UpperTorso")] + [(l + a, l + b, (c if c.endswith("Torso") else l + c)) for l in ("Left", "Right") for a, b, c in (("Shoulder", "UpperArm", "UpperTorso"), ("Elbow", "LowerArm", "UpperArm"), ("Wrist", "Hand", "LowerArm"), ("Hip", "UpperLeg", "LowerTorso"), ("Knee", "LowerLeg", "UpperLeg"), ("Ankle", "Foot", "LowerLeg"))]
JUNTA = {h: j for j, h, _ in R15}
FUENTES = ["Biblioteca", "Huesos", "Titere", "Fieras", "Actores"]
CHICOS = {"Saqueador": 6, "Centinela": 6.8, "Espiritu": 6.4, "Momia": 6.6, "Chacal": 7, "Esqueleto": 7, "Brujo": 7, "Ejemplo": 6, "LoboCristal": 5.6, "Alfa": 9, "Escarchado": 7.4}  # alto en el juego
COMO = {"Ejemplo": "Saqueador"}  # con las animaciones de quién
def M(c): m = np.eye(4); m[:3, 3] = c[:3]; m[:3, :3] = np.array(c[3:]).reshape(3, 3); return m
def T(x, y, z): m = np.eye(4); m[:3, 3] = (x, y, z); return m
def cuerpo(tipo):
    """El modelo de sal/<Tipo>, armado como lo arma el servidor."""
    F = json.load(open(f"{SAL}/{tipo}.json")); alto = CHICOS[tipo]; f = alto / F["alto"]; piezas, sueltas = [], []
    for p in F["piezas"]:
        de = p["nombre"] if p["junta"] else p["padre"]
        piezas.append(dict(g=tipo, s=[f] * 3, c=[0, 0, 0], de=de, base=T(*[v * f for v in p["centro"]]), n=p["nombre"], tam=[v * f for v in p["tam"]], luz=p["color"] if p["luz"] else None))
        if p["junta"]: sueltas.append((JUNTA.get(p["nombre"], p["nombre"]), p["nombre"], p["padre"], np.array(p["articulacion"]) * f, p.get("cuelga"), p.get("flota")))
    juntas, puestas = [], {""}
    while sueltas:
        q = [j for j in sueltas if j[2] in puestas]; assert q, f"piezas que no cuelgan de nada: {[j[1] for j in sueltas]}"
        for j in q: juntas.append(j); puestas.add(j[1]); sueltas.remove(j)
    return dict(tipo=tipo, juntas=juntas, piezas=piezas, alto=alto, f=f)
def _junta(j, f):
    n, h, p, v, cu, fl = j; e = ""
    if cu: e += ", cuelga = { punta = Vector3.new(%.4f, %.4f, %.4f), tope = %g, dura = %g, atras = %s }" % (*[x * f for x in cu["punta"]], cu["tope"], cu["dura"], "true" if cu["atras"] else "false")
    if fl: e += ", flota = { eje = Vector3.new(%g, %g, %g), gira = %g, sube = %g, fase = %g }" % (*fl["eje"], fl["gira"], fl["sube"] * f, fl["fase"])
    return '{ nombre = "%s", hijo = "%s", padre = "%s", lugar = CFrame.new(%.5f, %.5f, %.5f), vuelta = CFrame.new(%.5f, %.5f, %.5f)%s }' % (n, h, p, *v, *(-v), e)
def _cf(m): return "CFrame.new(" + ", ".join("%.5f" % x for x in list(m[:3, 3]) + list(m[:3, :3].ravel())) + ")"
def escena(actores, fps=30, extra=""):
    """actores: [(tipo, x, z, guion[, giro°])]. guion: ("espera", s) ("anda", s, vel) ("hace", gesto, real[, s]) ("vuela", s) ("golpeado", s) ("gira", s, grados)"""
    motor = open(REPO + "/herramientas/simulador/motor.luau").read().rstrip(); assert motor.endswith("return M"); motor = motor[:-8] + "M.clases = { CFrame = CFrame, Vector3 = Vector3, Vector2 = { new = v2, zero = v2(0, 0) }, typeof = tipoDe }\nreturn M"
    cs, L, marcas, dur = [], [], [], 0
    for i, a in enumerate(actores):
        tipo, x, z, guion = a[:4]; giro = a[4] if len(a) > 4 else 0; c = cuerpo(tipo); cs.append(c); t, ev = 0., []
        for q in guion:
            k, s = q[0], (q[3] if len(q) > 3 else q[2] + .9) if q[0] == "hace" else q[1]
            if k == "turno": s = 0
            if k == "anda": ev.append((t, "vel", q[2]))
            if k in ("espera", "hace"): ev.append((t, "vel", 0))
            if k == "hace": ev.append((t, "hace", q[1], q[2])); marcas.append((i, t, q[1], t + q[2]))
            if k == "vuela": ev += [(t, "vel", 0), (t, "vuela", min(s, 0.7))]
            if k == "golpeado": ev.append((t, "sacude", 0))
            if k == "turno": ev.append((t, "turno", q[2], q[3])); continue  # ("turno", 0, gesto, k): cuál de la lista toca
            if k == "gira": ev += [(t, "giro", math.radians(q[2]) / s), (t + s, "giro", 0)]
            t += s
        dur = max(dur, t); J = ", ".join(_junta(j, c["f"]) for j in c["juntas"]); P = ", ".join('{ p = { Name = "%s", Size = Vector3.new(%.4f, %.4f, %.4f) }, de = "%s", base = %s }' % (p["n"], *(p.get("tam") or [1, 1, 1]), p["de"], _cf(p["base"])) for p in c["piezas"])
        E = ", ".join('{ t = %g, k = "%s", %s }' % (e[0], e[1], f'g = "{e[2]}", real = {e[3]}' if e[1] == "hace" else f'g = "{e[2]}", v = {e[3]}' if e[1] == "turno" else f"v = {e[2]}") for e in ev)
        L.append(f'{{ a = Actores.nuevo("{COMO.get(tipo, tipo)}", {{ {J} }}, {{ {P} }}, {c["alto"]}, {i + 1}), cf = CFrame.new({x}, {c["alto"] / 2}, {z}) * CFrame.Angles(0, {math.radians(giro):.5f}, 0), vel = 0, va = 0, giro = 0, vuelo = -9, dura = 1, i = 1, E = {{ {E} }} }}')
    fuentes = ",\n".join(f"{n} = [=====[{open(SRC + n + '.luau').read()}]=====]" for n in FUENTES)
    codigo = f"""local PERMISOS = {{}}\nlocal M = (function()\n{motor}\nend)()\nlocal CFrame, Vector3, Vector2, typeof = M.clases.CFrame, M.clases.Vector3, M.clases.Vector2, M.clases.typeof
local F, hechos = {{ {fuentes} }}, {{}}
local function traer(n)
	if hechos[n] == nil then
		local f, e = loadstring(F[n], "=" .. n)
		if not f then error(e) end
		setfenv(f, setmetatable({{ CFrame = CFrame, Vector3 = Vector3, Vector2 = Vector2, typeof = typeof, task = {{ spawn = function() end, wait = function() end }}, warn = print, script = {{ Parent = {{ WaitForChild = function(_, x) return x end }} }}, require = traer }}, {{ __index = getfenv(0) }}))
		hechos[n] = f()
	end
	return hechos[n]
end
local Actores, Titere = traer("Actores"), traer("Titere")
{extra}
local Q = {{ {", ".join(L)} }}
for n = 0, {int(dur * fps)} do
	local ahora, dt = n / {fps}, 1 / {fps}
	local sal = {{}}
	for _, q in Q do
		while q.E[q.i] and q.E[q.i].t <= ahora + 1e-6 do
			local e = q.E[q.i]
			q.i += 1
			if e.k == "vel" then q.vel = e.v elseif e.k == "giro" then q.giro = e.v elseif e.k == "vuela" then q.vuelo, q.dura = ahora, e.v
			elseif e.k == "sacude" then Titere.sacudir(q.a.t, Vector3.new(0, 0, 1), 5) elseif e.k == "turno" then q.a.turnos[e.g] = e.v else Actores.gesto(q.a, e.g, e.real) end
		end
		q.va += (q.vel - q.va) * (1 - math.exp(-12 * dt))
		q.cf = q.cf * CFrame.Angles(0, q.giro * dt, 0) * CFrame.new(0, 0, -q.va * dt)
		local v = (ahora - q.vuelo) / q.dura
		local arriba = if v >= 0 and v < 1 then 4 * 9 * v * (1 - v) else 0
		local ps, cfs = {{}}, {{}}
		Actores.paso(q.a, CFrame.new(0, arriba, 0) * q.cf, arriba, q.va, dt, ps, cfs)
		for _, c in cfs do
			local r, u, l = c.RightVector, c.UpVector, c.LookVector
			table.insert(sal, string.format("%.3f %.3f %.3f %.4f %.4f %.4f %.4f %.4f %.4f %.4f %.4f %.4f", c.X, c.Y, c.Z, r.X, u.X, -l.X, r.Y, u.Y, -l.Y, r.Z, u.Z, -l.Z))
		end
		table.insert(sal, string.format("%.3f %.3f %d", q.cf.X, q.cf.Z, if q.a.reloj > q.a.pega and q.a.reloj < q.a.hasta then 1 else 0))
	end
	print("F " .. table.concat(sal, " "))
end
"""
    with tempfile.TemporaryDirectory() as d:
        a = d + "/e.luau"; open(a, "w").write(codigo); r = subprocess.run([LUAU, "-O2", a], capture_output=True, text=True, timeout=120)
    fr = [np.array(l.split()[1:], float) for l in r.stdout.splitlines() if l.startswith("F ")]
    if r.returncode or not fr: raise SystemExit("falló:\n" + r.stdout[-500:] + r.stderr[-1800:])
    X = np.array(fr); o, Ms, cen, pega = 0, [], [], []
    for c in cs:
        k = len(c["piezas"]) * 12; Ms.append(X[:, o:o + k].reshape(len(X), -1, 12)); cen.append(X[:, o + k:o + k + 2]); pega.append(X[:, o + k + 2] > 0); o += k + 3
    return dict(cs=cs, M=Ms, cen=cen, pega=pega, t=[i / fps for i in range(len(X))], fps=fps, marcas=marcas)
def filo(c):
    w = [p for p in c["piezas"] if p["n"] == "Arma"]
    if not w: return None
    e = int(np.argmax(w[0]["tam"])); v = np.zeros(3); v[e] = w[0]["tam"][e] / 2; b = w[0]["base"][:3, :3] @ v; mano = [q[3] for q in c["juntas"] if q[1] == "RightHand"][0] - w[0]["base"][:3, 3]; s = 1 if np.linalg.norm(b - mano) > np.linalg.norm(-b - mano) else -1; return [(v * s * .1).tolist(), (v * s).tolist()]
VISTAS = {"tresq": (-32, 10), "frente": (0, 7), "lado": (-88, 5), "ladoI": (88, 5), "atras": (160, 10), "arriba": (-25, 48)}
def cinta(E, i, k, largo=4, dentro=.55, color=None):
    """La estela del filo del actor i en el cuadro k: por dónde pasó la parte de afuera del arma mientras pegaba."""
    c = E["cs"][i]; f = filo(c)
    if not f: return None
    w = [j for j, p in enumerate(c["piezas"]) if p["n"] == "Arma"][0]; q = [x for x in range(max(0, k - largo), k + 1) if E["pega"][i][x]]
    if len(q) < 2 or q[-1] != k: return None
    punta = np.array(f[1]); d = punta * dentro; fps = E["fps"]; pts = []
    for a, b in zip(q[:-1], q[1:]):
        A, B = M(E["M"][i][a][w]), M(E["M"][i][b][w]); qa, qb = _cuat(A[:3, :3]), _cuat(B[:3, :3])
        vel = np.linalg.norm((B @ np.append(punta, 1) - A @ np.append(punta, 1))[:3]) * fps
        for u in np.linspace(0, 1, 7)[(0 if a == q[0] else 1):]:
            R = _rot(_slerp(qa, qb, u)); p = A[:3, 3] * (1 - u) + B[:3, 3] * u
            edad = (k - (a + (b - a) * u)) / largo; fuerza = max(0., 1 - edad) ** 1.6 * min(1., max(0., (vel - 9) / 22))
            pts.append([[round(float(v), 3) for v in p + R @ d], [round(float(v), 3) for v in p + R @ punta], round(float(fuerza), 3)])
    if max(z[2] for z in pts) < .05: return None
    return dict(p=pts, col=color or [1, .97, .9])
def _cuat(R):
    t = np.trace(R)
    if t > 0: r = math.sqrt(1 + t) * 2; q = [r / 4, (R[2, 1] - R[1, 2]) / r, (R[0, 2] - R[2, 0]) / r, (R[1, 0] - R[0, 1]) / r]
    else:
        i = int(np.argmax(np.diag(R))); j, k = (i + 1) % 3, (i + 2) % 3; r = math.sqrt(max(1e-9, 1 + R[i, i] - R[j, j] - R[k, k])) * 2; q = [0, 0, 0, 0]
        q[0] = (R[k, j] - R[j, k]) / r; q[1 + i] = r / 4; q[1 + j] = (R[j, i] + R[i, j]) / r; q[1 + k] = (R[k, i] + R[i, k]) / r
    q = np.array(q); return q / np.linalg.norm(q)
def _slerp(a, b, u):
    d = float(a @ b)
    if d < 0: b, d = -b, -d
    if d > .9995: q = a + (b - a) * u
    else: th = math.acos(d); q = (math.sin((1 - u) * th) * a + math.sin(u * th) * b) / math.sin(th)
    return q / np.linalg.norm(q)
def _rot(q):
    w, x, y, z = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
COLOR_ESTELA = {"Espiritu": [.55, .95, 1], "Saqueador": [1, .96, .85], "Centinela": [1, .9, .6], "Chacal": [.8, 1, .55], "Esqueleto": [1, .93, .8]}
def dibujar(E, cuales, vista="tresq", tam=(300, 330), carpeta=None, zoom=1., centro=None, alto=None, partes=2, estela=True, arena=False, ruinas=None, extra=None):
    giro, alza = VISTAS.get(vista, vista) if isinstance(vista, str) else vista; ps = [dict(g=p["g"], n=p["n"], s=p["s"], c=p["c"], luz=p["luz"]) for c in E["cs"] for p in c["piezas"]]; cu = []
    for k in cuales:
        e = []
        for i, c in enumerate(E["cs"]):
            t = cinta(E, i, k, color=COLOR_ESTELA.get(c["tipo"])) if estela else None
            if t: e.append(t)
        q = dict(n=f"{k:05d}", m=[round(float(v), 4) for mm in E["M"] for v in mm[k].ravel()], c=list(centro) if centro else [float(np.mean([z[k][0] for z in E["cen"]])), float(np.mean([z[k][1] for z in E["cen"]]))], e=e)
        if extra: q.update(extra(k))
        cu.append(q)
    plan = dict(modelos={c["tipo"]: f"{SAL}/{c['tipo']}" for c in E["cs"]}, piezas=ps, alto=alto or max(c["alto"] for c in E["cs"]) * 1.1, ancho=tam[0], altoPx=tam[1], giro=giro, alza=alza, zoom=zoom, cuadros=cu, arena=arena, ruinas=ruinas or []); a = os.path.join(carpeta, "plan.json"); json.dump(plan, open(a, "w")); n = min(partes, 2, max(1, len(cu) // 6))
    pr = [subprocess.Popen(["node", AQUI + "/visor_mueve.mjs", a, carpeta, str(i), str(n)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for i in range(n)]
    for p in pr:
        o, _ = p.communicate(timeout=1800)
        if p.returncode or "listo" not in o: raise SystemExit("visor: " + o[-1500:])
        if "error" in o or "página" in o: print(o[-600:])
    return [os.path.join(carpeta, f"{k:05d}.jpg") for k in cuales]
def hoja(E, salida, desde=0, hasta=None, n=12, vista="tresq", columnas=6, tam=(300, 330), momentos=None, **k):
    from PIL import Image, ImageDraw, ImageFont
    hasta = E["t"][-1] if hasta is None else hasta; q = momentos or [desde + (hasta - desde) * i / max(1, n - 1) for i in range(n)]
    for _, _, _, g in E["marcas"]:
        if not momentos and desde <= g <= hasta: q[int(np.argmin([abs(x - g) for x in q]))] = g
    cu = [min(range(len(E["t"])), key=lambda i: abs(E["t"][i] - x)) for x in q]
    with tempfile.TemporaryDirectory() as d:
        u = sorted(set(cu)); R = dibujar(E, u, vista, tam, d, **k); im = {a: Image.open(r).convert("RGB") for a, r in zip(u, R)}; fi = (len(cu) + columnas - 1) // columnas; H = Image.new("RGB", (columnas * tam[0], fi * tam[1])); w = ImageDraw.Draw(H); fu = ImageFont.load_default(18)
        for i, a in enumerate(cu):
            x, y = i % columnas * tam[0], i // columnas * tam[1]; H.paste(im[a], (x, y)); t = E["t"][a]; txt = f"{t:.2f}" + (" GOLPE" if any(abs(t - g) < .02 for *_, g in E["marcas"]) else ""); w.text((x + 6, y + 4), txt, fill="#fff", font=fu, stroke_width=2, stroke_fill="#000")
    H.save(salida, quality=90); return salida
def video(E, salida, vista="tresq", tam=(640, 640), desde=0, hasta=None, partes=2, **k):
    hasta = E["t"][-1] if hasta is None else hasta; cu = [i for i, t in enumerate(E["t"]) if desde - 1e-6 <= t <= hasta + 1e-6]
    with tempfile.TemporaryDirectory() as d:
        dibujar(E, cu, vista, tam, d, partes=partes, **k)
        for i, a in enumerate(cu): os.rename(f"{d}/{a:05d}.jpg", f"{d}/v{i:05d}.jpg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(E["fps"]), "-i", d + "/v%05d.jpg", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", "-movflags", "+faststart", salida], check=True)
    return salida

from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw, ImageFont
VEL = {"Saqueador": 15, "Centinela": 12, "Espiritu": 14, "Momia": 13, "Chacal": 14, "Esqueleto": 14, "Brujo": 14, "Escarchado": 11}
NOMBRES = {
    "Saqueador": ["TAJO", "TAJO DE VUELTA", "TORBELLINO"], "Centinela": ["MACHAQUE", "BARRIDO", "ALZADA"],
    "Espiritu": ["MEDIA LUNA", "REMOLINO", "ALZADA"], "Momia": ["DOBLE ZARPAZO", "MANOTAZO", "AGARRÓN"],
    "Chacal": ["CETRO", "MOLINETE", "ESTAMPA"], "Esqueleto": ["HACHAZO", "SIEGA", "MOLINO"],
    "Brujo": ["PALMAS", "LANZAMIENTO", "ZARPAS"], "Escarchado": ["MAZAZO", "BARRIDA", "DESDE ABAJO"],
}
COL, TAM = 8, (220, 240)


def uno(n):
    q = COMO.get(n, n)
    g = "orbes" if q in ("Espiritu", "Chacal", "Brujo") else "golpe"
    r = .7 if q == "Esqueleto" else .6
    v = VEL[q]
    guion = [("espera", 3.6), ("anda", 1.6, v / 2), ("anda", 1.6, v), ("espera", .8), ("hace", "alerta", .5, 1.4)]
    m = [.3, 1.2, 2.1, 3.0, 4.5, 4.66, 4.82, 4.98] + [6.1, 6.23, 6.36, 6.49] + [7.6 + x for x in (.12, .3, .5, .62)]
    filas = ["REPOSO · CAMINAR", "CORRER · ALERTA"]
    t = 9.0
    for k in range(3):
        guion += [("turno", 0, g, k), ("hace", g, r, r + 1.0)]
        m += [t + x for x in (.07, r * .4, r * .7, r - .07, r, r + .09, r + .3, r + .65)]
        filas.append(NOMBRES[q][k])
        t += r + 1.0
    if q == "Brujo":
        guion += [("hace", "suelo", 1.0, 1.9)]
        m += [t + x for x in (.15, .45, .75, .93, 1.0, 1.1, 1.35, 1.7)]
        filas.append("SUELO ARDIENDO")
    E = escena([(n, 0, 0, guion)])
    salida = f"{SAL}/{n}_mueve.jpg"
    hoja(E, salida, momentos=m, columnas=COL, tam=TAM, vista=(30, 9), partes=1, zoom=.78)
    im = Image.open(salida)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 16)
    for i, txt in enumerate(filas):
        d.text((8, (i + 1) * TAM[1] - 24), f"{n}: {txt}", fill="#ffe27a", font=f, stroke_width=3, stroke_fill="#000")
    im.save(salida, quality=88)
    return salida


if __name__ == "__main__":
    t = time.time()
    with ThreadPoolExecutor(2) as ex:
        print(list(ex.map(uno, sys.argv[1:] or list(CHICOS))), round(time.time() - t, 1), "s")
