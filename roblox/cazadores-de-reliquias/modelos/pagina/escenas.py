# Las opciones del icono, cada una en su escena. Uso: escenas.py <cual> [lado] [muestras]
from espada import *
cual = sys.argv[1]; LADO = int(sys.argv[2]) if len(sys.argv) > 2 else 256; MU = int(sys.argv[3]) if len(sys.argv) > 3 else 40
def orbita(az, el, d, mira, campo, giro=0):
    a, e = math.radians(az), math.radians(el); m = Vector(mira)
    return camara(m + Vector((math.sin(a) * math.cos(e) * d, -math.cos(a) * math.cos(e) * d, math.sin(e) * d)), m, campo, giro)
def leviatan(abre=34):
    L = Kit('JefeLeviatan', sin='Tentac|Arco|Cola|Silla|Ancla|Mastil', luz=6, propia=.03, metal=.3, rugoso=.45)
    L.gira('QuijadaD', x=-abre).gira('QuijadaI', x=-abre).gira('HocicoD', x=12).gira('HocicoI', x=12).gira('Mascara', x=12).gira('AletaD', y=14).gira('AletaI', y=-14)
    return L.pon((0, 0, 0), centro=L.hoja['Craneo']['centro']).listo()
def dragon(abre=20):
    D = Kit('JefeDragon', solo=r'^(Cabeza|Mandibula|Bigote[DI][12]|Cuello[' + os.environ.get('CUELLO', '2-4') + r'])(_luz2?)?$|GrietaCabeza', sin='Cuello._luz', luz=6, propia=.03, metal=.3, rugoso=.45)
    D.gira('Mandibula', x=-abre); return D.pon((0, 0, 0), centro=(0, 27, -17)).listo()
def en_la_foto(o_pos, giro, x, y, dist):  # pone algo en ese lugar de la foto (0..1), a esa distancia de la cámara
    c = bpy.context.scene.camera; f = math.tan(c.data.angle / 2) * dist
    return c.matrix_world @ Matrix.Translation(((x * 2 - 1) * f, (1 - y * 2) * f, -dist)) @ Euler([math.radians(v) for v in giro], 'XYZ').to_matrix().to_4x4()
def luces_mar():
    area((-24, -30, 30), (0, -4, 0), 12, 20000, (255, 240, 210)); area((22, 20, 22), (0, 0, 2), 14, 26000, (90, 220, 255)); area((-26, 14, 6), (0, 0, 0), 12, 9000, (60, 190, 255)); area((26, -26, -10), (0, -4, -4), 12, 7000, (90, 160, 255))
def de_espaldas(x, y, dist, escala, gira=-24, incl=-10):  # el cazador, visto por la espalda, con la espada en alto
    h = Heroe(cola_=dict(largo=54, alto=12, sube=16)); m = en_la_foto(None, (-90, 0, 0), x, y, dist) @ Euler((math.radians(incl), 0, math.radians(gira)), 'XYZ').to_matrix().to_4x4() @ Matrix.Scale(escala, 4)
    h.pose(base=m, cabeza=(-14, 0, -10), braD=(-150, 16, 0), codoD=(-14, 0, 0), braI=(18, -24, 0), codoI=(-30, 0, 0), cola=(0, 0, 190)); return h
if cual.startswith('lev'):  # el Leviatán, de cerca, con la boca abierta
    az, el, dist, giro, abre, mx, mz = {'lev1': (42, 5, 45, 6, 34, -1.2, -3.4), 'lev2': (36, 3, 50, 6, 36, -.4, -4.0), 'levc': (40, 5, 47, 6, 34, -2.4, -4.6)}[cual]
    limpia((20, 80, 140), .9); L = leviatan(abre); orbita(az, el, dist, (mx, -4, mz), 40, giro); luces_mar()
    if cual == 'levc':  # el cazador, de espaldas, abajo a la izquierda, con la espada en alto
        m = en_la_foto(None, (-90, 0, 0), .285, 1.06, 20) @ Euler((math.radians(6), 0, math.radians(158)), 'XYZ').to_matrix().to_4x4() @ Matrix.Scale(.80, 4)
        h = Heroe(cola_=dict(largo=40, alto=11, sube=10)); h.pose(base=m, cabeza=(-10, 0, 12), braI=(-158, -8, 0), codoI=(-8, 0, 0), braD=(16, 18, 0), codoD=(-34, 0, 0), cola=(0, 0, 14))
        e = espada(34, 13); p = h.manI.matrix_world.translation; cm = bpy.context.scene.camera.matrix_world; c = cm.to_3x3(); e.matrix_world = Matrix.Translation(p + c @ Vector((-.05, .25, .1))) @ c.to_4x4() @ Euler((math.radians(-90), 0, 0), 'XYZ').to_matrix().to_4x4() @ Euler((0, math.radians(-12), 0), 'XYZ').to_matrix().to_4x4() @ Matrix.Scale(.80, 4); punto(p + c @ Vector((.3, 1.6, 1.2)), 200, (255, 150, 50), .6)
        area(cm.translation + c @ Vector((-9, 9, -2)), p, 6, 2200, (255, 240, 216)); print('mano', [round(v / LADO, 2) for v in donde(p, LADO, LADO)])
elif cual in ('caz', 'par'):  # el cazador de cerca, con la espada de fuego
    limpia((60, 100, 170), .8)
    h = Heroe(cola_=dict(largo=70, alto=13, sube=22, vueltas=1.2)); h.pose(giro=(0, 0, -24), cabeza=(5, 0, 14), braD=(-62, -4, 0), codoD=(-64, 0, 10), manD=(0, 0, 0), braI=(14, -16, 0), codoI=(-30, 0, 0), cola=(0, 0, 12))
    m = h.manD.matrix_world.translation
    e = espada(31, 13); e.matrix_world = Matrix.Translation(m + Vector((0, -.05, -.45))) @ Euler((math.radians(-16), math.radians(-11), math.radians(10)), 'XYZ').to_matrix().to_4x4()
    if cual == 'caz': camara((.7, -13, 3.0), (-.72, 0, 3.6), 39, -3)
    else: camara((.4, -13, 2.6), (.9, 0, 4.7), 46, -3)
    area((-6, -10, 9), (0, 0, 3), 4, 900, (255, 236, 206)); area((7, 6, 8), (0, 0, 3), 4, 1500, (90, 210, 255)); area((6, -9, 1), (0, 0, 2), 6, 260, (150, 170, 255)); punto(m + Vector((-.2, -1.2, 2.2)), 90, (255, 150, 50), .6)
    if cual == 'par':  # el Leviatán, atrás, enorme
        L = leviatan(34); L.pon((3.6, 20, 9.4), (4, -6, -26), .62, L.hoja['Craneo']['centro']).listo()
        area((14, 6, 26), (4, 20, 10), 8, 9000, (120, 230, 255)); area((-12, 4, 18), (3, 16, 9), 8, 5200, (255, 240, 214))
elif cual.startswith('dra'):  # el Dragón de Jade frente a la luna. dra = luz menta; dram = luz morada
    limpia((70, 74, 150), .9); D = dragon(20); morado = cual == 'dram'
    for m in bpy.data.materials:
        if m.name.startswith('luz'):
            b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
            if not morado: b.inputs['Emission Color'].default_value = (*lin((150, 255, 206)), 1)
            for n in m.node_tree.nodes:
                if n.type == 'MIX': n.inputs[2].default_value = 3.2
    orbita(38, -9, 47, (-.6, -1, -.4), 38, -2)
    area((-24, -30, 28), (0, -4, 0), 12, 17000, (255, 240, 214)); area((24, 20, 20), (0, 0, 2), 14, 24000, (190, 170, 255) if morado else (150, 220, 255)); area((-26, 16, 4), (0, 0, 0), 12, 9000, (90, 240, 210)); area((4, -34, -8), (0, -6, -2), 12, 6500, (150, 235, 220))
if cual.startswith('dra') and not os.environ.get('SINOJO'):  # el ojo: dorado, con la pupila de rendija, bajo la ceja (x = hacia atrás)
    T = ["00000011111",
         "00001122221",
         "00112244221",
         "01223244221",
         "12232244321",
         "12322244321",
         "12332244221",
         "01223344210",
         "00112221100",
         "00001110000"]
    a = np.zeros((11, 1, len(T)), int)
    for k, f in enumerate(T):
        for i, v in enumerate(f): a[i, 0, len(T) - 1 - k] = int(v)
    o = vox('ojo', a, [(34, 18, 66), (255, 196, 40), (255, 240, 150), (30, 14, 44)], .25, (5.5, 0, 5), {2: 1, 3: 1}, azar=0, grupo=1)
    q = [float(v) for v in os.environ.get('OJO', '.640,.436,41,.235,10,-14').split(',')]
    c = bpy.context.scene.camera; f = math.tan(c.data.angle / 2) * q[2]
    o.matrix_world = c.matrix_world @ Matrix.Translation(((q[0] * 2 - 1) * f, (1 - q[1] * 2) * f, -q[2])) @ Euler((math.radians(-90), 0, 0), 'XYZ').to_matrix().to_4x4() @ Euler((0, math.radians(q[5]), math.radians(q[4])), 'XYZ').to_matrix().to_4x4() @ Matrix.Scale(q[3] / .25, 4)
foto(f'{SALE}/{cual}', LADO, LADO, MU)
