"""Fotos de estudio de la prenda con Blender (motor Cycles): luz de cajas suaves, fondo sin fin,
tela con relieve y pelusa, maniquí sin cabeza. Se corre con el Python que trae Blender instalado:

  .herramientas/blender/venv/bin/python estudio.py <carpeta_sim> <carpeta_salida> [opciones]

  --tomas a,b,c     qué fotos sacar (por defecto todas las de TOMAS, más abajo; "ninguna" = solo el giro)
                    además, solo si se piden: cuerpo-frente, cuerpo-tres-cuartos, cuerpo-lado, cuerpo-espalda (maniquí entero)
  --lado 1600       pixeles por lado de las fotos generales (los detalles salen al 80 %)
  --muestras 96     calidad de la luz (más = menos grano y más tiempo)
  --giro 0          cuadros del video giratorio (0 = no hacerlo); --lado_giro 800, --muestras_giro 32
  --prueba          fotos chicas y rápidas (nombre prueba-<toma>.png) para revisar luz y materiales
  --sin_maniqui     todas las fotos sin maniquí (las tomas "fantasma-..." ya salen así)
  --continuar       no repite las fotos ni los cuadros del giro que ya existen en la carpeta de salida
  --guardar x.blend guarda la escena para abrirla en Blender

Lee de la carpeta de simulación: malla.json, textura.png, material.png, maniqui.json, uv.json y pattern.json.
En 4 núcleos sin tarjeta gráfica: ~3 min por foto de 1600 px y ~2 min por detalle.
"""
import sys, os, json, base64, math, argparse, time
import numpy as np
import bpy, bmesh
from mathutils import Vector, Matrix

ap = argparse.ArgumentParser()
ap.add_argument('sim'); ap.add_argument('salida')
ap.add_argument('--tomas', default=''); ap.add_argument('--lado', type=int, default=1600); ap.add_argument('--muestras', type=int, default=96)
ap.add_argument('--giro', type=int, default=0); ap.add_argument('--lado_giro', type=int, default=800); ap.add_argument('--muestras_giro', type=int, default=32)
ap.add_argument('--prueba', action='store_true'); ap.add_argument('--textura', default=''); ap.add_argument('--sin_maniqui', action='store_true')
ap.add_argument('--guardar', default=''); ap.add_argument('--continuar', action='store_true')
A = ap.parse_args()
SIM = os.path.abspath(A.sim); OUT = os.path.abspath(A.salida); os.makedirs(OUT, exist_ok=True)
MM = 0.001                                           # la escena va en metros

def a_blender(P):
    """Del motor (mm, Y arriba, frente hacia +Z) a Blender (m, Z arriba, frente hacia -Y)."""
    P = np.asarray(P, np.float64); return np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1) * MM

# ---------- datos ----------
mj = json.load(open(SIM + '/malla.json')); meta = mj['meta']
dec = lambda k, t: np.frombuffer(base64.b64decode(mj[k]), t)
POS = dec('pos', '<f4').reshape(-1, 3); NOR = dec('nor', np.int8).reshape(-1, 3).astype(np.float64) / 127
UV = dec('uv', '<u2').reshape(-1, 2).astype(np.float64) / 65535; IDX = dec('idx', '<u4').reshape(-1, 3).astype(np.int64)
NEXT = meta['tris_ext']; NV = meta.get('nv', len(POS) // 2)     # los primeros NV vértices son la cara de afuera; los NV siguientes, la de adentro
uvj = json.load(open(SIM + '/uv.json')); ISL = {i['name']: i for i in uvj['islands']}
MMUV = 1 / ISL['Frente']['scale']
pat = json.load(open(SIM + '/pattern.json')); MED = pat['medidas']
TEX = A.textura or SIM + '/textura.png'

def punto3d(pieza, lx, ly, afuera=0.0, dentro=False):
    """Punto de la prenda (mm, ejes del motor) que corresponde a un lugar del patrón: lx, ly en mm desde la esquina de la pieza.
    dentro=True da el punto de la cara interior de la tela. La dirección que devuelve siempre apunta hacia afuera."""
    i = ISL[pieza]; u = i['offset'][0] + lx * i['scale']; v = i['offset'][1] + ly * i['scale']
    T = IDX[:NEXT]; a, b, c = UV[T[:, 0]], UV[T[:, 1]], UV[T[:, 2]]
    d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1]); d = np.where(np.abs(d) < 1e-14, 1e-14, d)
    w0 = ((b[:, 1] - c[:, 1]) * (u - c[:, 0]) + (c[:, 0] - b[:, 0]) * (v - c[:, 1])) / d
    w1 = ((c[:, 1] - a[:, 1]) * (u - c[:, 0]) + (a[:, 0] - c[:, 0]) * (v - c[:, 1])) / d
    w2 = 1 - w0 - w1; k = int(np.argmax(np.minimum(np.minimum(w0, w1), w2)))
    t = T[k]; w = np.array([w0[k], w1[k], w2[k]])
    n = (NOR[t] * w[:, None]).sum(0); n /= np.linalg.norm(n) + 1e-9
    p = (POS[t + NV if dentro else t] * w[:, None]).sum(0)
    return p + n * afuera, n

# ---------- escena ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.unit_settings.system = 'METRIC'
sc.render.engine = 'CYCLES'; cy = sc.cycles
cy.device = 'CPU'; cy.samples = A.muestras; cy.use_adaptive_sampling = True; cy.adaptive_threshold = 0.02
cy.use_denoising = True; cy.denoiser = 'OPENIMAGEDENOISE'; cy.denoising_input_passes = 'RGB_ALBEDO_NORMAL'
cy.max_bounces = 6; cy.diffuse_bounces = 3; cy.glossy_bounces = 3; cy.transmission_bounces = 2; cy.transparent_max_bounces = 4
cy.sample_clamp_indirect = 6.0; cy.caustics_reflective = False; cy.caustics_refractive = False
sc.render.use_persistent_data = True
sc.render.film_transparent = False
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; sc.view_settings.exposure = 0.0; sc.view_settings.gamma = 1.0
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGB'; sc.render.image_settings.compression = 30
sc.render.threads_mode = 'AUTO'

def malla(nombre, P, T, uv=None, normales=None, mats=None, mat_idx=None, liso=True):
    me = bpy.data.meshes.new(nombre); nt = len(T)
    me.vertices.add(len(P)); me.vertices.foreach_set('co', np.asarray(P, np.float32).ravel())
    me.loops.add(3 * nt); me.loops.foreach_set('vertex_index', np.asarray(T, np.int32).ravel())
    me.polygons.add(nt); me.polygons.foreach_set('loop_start', np.arange(0, 3 * nt, 3, dtype=np.int32)); me.polygons.foreach_set('loop_total', np.full(nt, 3, np.int32))
    if mat_idx is not None: me.polygons.foreach_set('material_index', np.asarray(mat_idx, np.int32))
    me.polygons.foreach_set('use_smooth', np.full(nt, liso, bool))
    if uv is not None:
        l = me.uv_layers.new(name='UVMap'); l.data.foreach_set('uv', np.asarray(uv, np.float32)[np.asarray(T).ravel()].ravel())
    me.update(); me.validate(clean_customdata=False)
    if normales is not None: me.normals_split_custom_set_from_vertices(np.asarray(normales, np.float32).tolist())
    ob = bpy.data.objects.new(nombre, me); sc.collection.objects.link(ob)
    for m in (mats or []): me.materials.append(m)
    return ob

def nodo(nt, tipo, **k):
    n = nt.nodes.new(tipo)
    for a, v in k.items(): setattr(n, a, v)
    return n

def waffle(nt, uvsock, mmuv, celda=3.2):
    """Tejido waffle calculado: 0 en el fondo de cada cuadro, 1 en los hilos que lo rodean."""
    L = nt.links
    # el tejido real no es una cuadrícula perfecta: un ruido suave la ondula unas décimas de milímetro
    e = nodo(nt, 'ShaderNodeVectorMath', operation='SCALE'); e.inputs['Scale'].default_value = mmuv / 34.0; L.new(uvsock, e.inputs[0])
    ru = nodo(nt, 'ShaderNodeTexNoise', noise_dimensions='2D'); ru.inputs['Scale'].default_value = 1.0; ru.inputs['Detail'].default_value = 2.0; L.new(e.outputs[0], ru.inputs['Vector'])
    c0 = nodo(nt, 'ShaderNodeVectorMath', operation='SUBTRACT'); c0.inputs[1].default_value = (0.5, 0.5, 0.5); L.new(ru.outputs['Color'], c0.inputs[0])
    c1 = nodo(nt, 'ShaderNodeVectorMath', operation='SCALE'); c1.inputs['Scale'].default_value = 1.5 / mmuv; L.new(c0.outputs[0], c1.inputs[0])
    uo = nodo(nt, 'ShaderNodeVectorMath', operation='ADD'); L.new(uvsock, uo.inputs[0]); L.new(c1.outputs[0], uo.inputs[1])
    s = nodo(nt, 'ShaderNodeVectorMath', operation='SCALE'); s.inputs['Scale'].default_value = mmuv / celda; L.new(uo.outputs[0], s.inputs[0])
    f = nodo(nt, 'ShaderNodeVectorMath', operation='FRACTION'); L.new(s.outputs[0], f.inputs[0])
    d = nodo(nt, 'ShaderNodeVectorMath', operation='SUBTRACT'); d.inputs[1].default_value = (0.5, 0.5, 0.5); L.new(f.outputs[0], d.inputs[0])
    a = nodo(nt, 'ShaderNodeVectorMath', operation='ABSOLUTE'); L.new(d.outputs[0], a.inputs[0])
    x = nodo(nt, 'ShaderNodeSeparateXYZ'); L.new(a.outputs[0], x.inputs[0])
    r = []
    for o in ('X', 'Y'):
        m = nodo(nt, 'ShaderNodeMapRange', interpolation_type='SMOOTHSTEP'); m.inputs['From Min'].default_value = 0.15; m.inputs['From Max'].default_value = 0.475
        L.new(x.outputs[o], m.inputs['Value']); r.append(m.outputs['Result'])
    mx = nodo(nt, 'ShaderNodeMath', operation='MAXIMUM'); L.new(r[0], mx.inputs[0]); L.new(r[1], mx.inputs[1])
    return mx.outputs[0]

def mat_tela(nombre, textura=None, material=None, color=(0.022, 0.021, 0.025), relieve=0.48):
    m = bpy.data.materials.new(nombre); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); L = nt.links
    out = nodo(nt, 'ShaderNodeOutputMaterial'); b = nodo(nt, 'ShaderNodeBsdfPrincipled'); L.new(b.outputs[0], out.inputs[0])
    uv = nodo(nt, 'ShaderNodeUVMap', uv_map='UVMap').outputs[0]
    h0 = waffle(nt, uv, MMUV)
    if material:
        im = bpy.data.images.load(material); im.colorspace_settings.name = 'Non-Color'
        tm = nodo(nt, 'ShaderNodeTexImage', image=im, interpolation='Cubic', extension='EXTEND'); L.new(uv, tm.inputs[0])
        sp = nodo(nt, 'ShaderNodeSeparateColor'); L.new(tm.outputs[0], sp.inputs[0]); alto, donde, puff = sp.outputs[0], sp.outputs[1], sp.outputs[2]
    # relieve en mm: waffle (donde lo hay) + canalé, costuras y pespuntes del mapa de material
    w = nodo(nt, 'ShaderNodeMath', operation='MULTIPLY'); L.new(h0, w.inputs[0]); w.inputs[1].default_value = relieve
    if material:
        w2 = nodo(nt, 'ShaderNodeMath', operation='MULTIPLY'); L.new(w.outputs[0], w2.inputs[0]); L.new(donde, w2.inputs[1])
        d = nodo(nt, 'ShaderNodeMath', operation='MULTIPLY_ADD'); L.new(alto, d.inputs[0]); d.inputs[1].default_value = 2.6; d.inputs[2].default_value = -1.3
        hh = nodo(nt, 'ShaderNodeMath', operation='ADD'); L.new(w2.outputs[0], hh.inputs[0]); L.new(d.outputs[0], hh.inputs[1]); alt = hh.outputs[0]
    else: alt = w.outputs[0]
    # hilo: un grano fino (medio milímetro) que rompe lo liso del relieve calculado
    hs = nodo(nt, 'ShaderNodeVectorMath', operation='SCALE'); hs.inputs['Scale'].default_value = MMUV / 0.55; L.new(uv, hs.inputs[0])
    hn = nodo(nt, 'ShaderNodeTexNoise', noise_dimensions='2D'); hn.inputs['Scale'].default_value = 1.0; hn.inputs['Detail'].default_value = 1.0; L.new(hs.outputs[0], hn.inputs['Vector'])
    hm = nodo(nt, 'ShaderNodeMath', operation='MULTIPLY_ADD'); L.new(hn.outputs['Fac'], hm.inputs[0]); hm.inputs[1].default_value = 0.10; L.new(alt, hm.inputs[2])
    def segun_puff(tela, tinta):
        """Un valor para la tela y otro para la tinta puff (canal azul del mapa de material)."""
        mz = nodo(nt, 'ShaderNodeMix', data_type='FLOAT'); mz.inputs['A'].default_value = tela; mz.inputs['B'].default_value = tinta
        L.new(puff, mz.inputs['Factor']); return mz.outputs['Result']
    if material: L.new(segun_puff(0.10, 0.03), hm.inputs[1])            # la tinta puff no tiene hilo: su grano va en el mapa
    bp = nodo(nt, 'ShaderNodeBump'); bp.inputs['Strength'].default_value = 1.0; bp.inputs['Distance'].default_value = MM; L.new(hm.outputs[0], bp.inputs['Height'])
    L.new(bp.outputs[0], b.inputs['Normal'])
    # color: el fondo de cada cuadro del waffle recibe menos luz
    cav = nodo(nt, 'ShaderNodeMapRange'); cav.inputs['To Min'].default_value = 0.84; cav.inputs['To Max'].default_value = 1.03; L.new(h0, cav.inputs['Value'])
    if textura:
        im = bpy.data.images.load(textura)
        ti = nodo(nt, 'ShaderNodeTexImage', image=im, interpolation='Cubic', extension='EXTEND'); L.new(uv, ti.inputs[0]); col = ti.outputs[0]
        cm = nodo(nt, 'ShaderNodeMix', data_type='FLOAT'); cm.inputs['A'].default_value = 1.0; L.new(donde, cm.inputs['Factor']); L.new(cav.outputs[0], cm.inputs['B']); k = cm.outputs['Result']
    else:
        rgb = nodo(nt, 'ShaderNodeRGB'); rgb.outputs[0].default_value = (*color, 1); col = rgb.outputs[0]; k = cav.outputs[0]
    mu = nodo(nt, 'ShaderNodeVectorMath', operation='SCALE'); L.new(col, mu.inputs[0]); L.new(k, mu.inputs['Scale'])
    L.new(mu.outputs[0], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = 0.92; b.inputs['Specular IOR Level'].default_value = 0.18
    b.inputs['Sheen Weight'].default_value = 0.30; b.inputs['Sheen Roughness'].default_value = 0.5; b.inputs['Sheen Tint'].default_value = (0.82, 0.82, 0.9, 1)
    if material:
        # tinta puff: una espuma de plástico, mate pero sin la pelusa de la tela y con un brillo apenas más vivo
        L.new(segun_puff(0.92, 0.74), b.inputs['Roughness']); L.new(segun_puff(0.18, 0.34), b.inputs['Specular IOR Level'])
        L.new(segun_puff(0.30, 0.03), b.inputs['Sheen Weight'])
    return m

def mat_hilo(nombre, r):
    """Hilo de bordar de un rótulo (mapas finos de bordado.py): color y alto de cada hilo, orilla dentada y un brillo de
    seda que se alarga atravesado al hilo, de modo que cambia con el sentido de la puntada."""
    m = bpy.data.materials.new(nombre); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); L = nt.links
    out = nodo(nt, 'ShaderNodeOutputMaterial'); b = nodo(nt, 'ShaderNodeBsdfPrincipled'); L.new(b.outputs[0], out.inputs[0])
    def mate(op, a, b_=None, c=None):
        n = nodo(nt, 'ShaderNodeMath', operation=op)
        for i, v in enumerate((a, b_, c)):
            if v is None: continue
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L.new(v, n.inputs[i])
        return n.outputs[0]
    def vec(op, a, b_=None, escala=None):
        n = nodo(nt, 'ShaderNodeVectorMath', operation=op); L.new(a, n.inputs[0])
        if b_ is not None: L.new(b_, n.inputs[1])
        if escala is not None: L.new(escala, n.inputs['Scale'])
        return n.outputs[0]
    # los mapas ocupan un rectángulo de la textura de la prenda: (u0, v0) a (u1, v1)
    u0, v0, u1, v1 = r['uv']; uv = nodo(nt, 'ShaderNodeUVMap', uv_map='UVMap').outputs[0]
    mp = nodo(nt, 'ShaderNodeMapping', vector_type='POINT'); L.new(uv, mp.inputs['Vector'])
    mp.inputs['Scale'].default_value = (1 / (u1 - u0), 1 / (v1 - v0), 1); mp.inputs['Location'].default_value = (-u0 / (u1 - u0), -v0 / (v1 - v0), 0)
    def mapa(suf, color=False):
        im = bpy.data.images.load(os.path.join(SIM, r['mapas'] + suf + '.png'))
        if not color: im.colorspace_settings.name = 'Non-Color'
        t = nodo(nt, 'ShaderNodeTexImage', image=im, interpolation='Cubic', extension='EXTEND'); L.new(mp.outputs[0], t.inputs[0]); return t.outputs[0]
    tono = nodo(nt, 'ShaderNodeVectorMath', operation='SCALE'); tono.inputs['Scale'].default_value = HILO['tono']    # bajo luz fuerte el vino se aclara: se compensa
    L.new(mapa('', True), tono.inputs[0]); L.new(tono.outputs[0], b.inputs['Base Color'])
    sm = nodo(nt, 'ShaderNodeSeparateColor'); L.new(mapa('_m'), sm.inputs[0])
    L.new(mate('GREATER_THAN', sm.outputs[1], 0.5), b.inputs['Alpha'])                               # orilla dentada: donde no llega el hilo, no hay nada
    bp = nodo(nt, 'ShaderNodeBump'); bp.inputs['Strength'].default_value = 1.0; bp.inputs['Distance'].default_value = MM
    L.new(mate('MULTIPLY_ADD', sm.outputs[0], 2 * r.get('fibra_mapa', 0.3), -r.get('fibra_mapa', 0.3)), bp.inputs['Height']); L.new(bp.outputs[0], b.inputs['Normal'])
    # dirección del hilo: el mapa guarda el coseno y el seno del doble del ángulo (medido con la imagen: y hacia abajo)
    sd = nodo(nt, 'ShaderNodeSeparateColor'); L.new(mapa('_d'), sd.inputs[0])
    ang = mate('MULTIPLY', mate('ARCTAN2', mate('MULTIPLY_ADD', sd.outputs[1], 2.0, -1.0), mate('MULTIPLY_ADD', sd.outputs[0], 2.0, -1.0)), 0.5)
    T = nodo(nt, 'ShaderNodeTangent', direction_type='UV_MAP', uv_map='UVMap').outputs[0]
    B = vec('CROSS_PRODUCT', nodo(nt, 'ShaderNodeNewGeometry').outputs['Normal'], T)
    # Blender alarga el brillo a lo largo de la tangente, y un hilo brilla atravesado (es un cilindro): la tangente que
    # se le da es la perpendicular al hilo.
    L.new(vec('NORMALIZE', vec('ADD', vec('SCALE', T, escala=mate('SINE', ang)), vec('SCALE', B, escala=mate('COSINE', ang)))), b.inputs['Tangent'])
    b.inputs['Roughness'].default_value = HILO['rugoso']; b.inputs['Specular IOR Level'].default_value = HILO['brillo']
    b.inputs['Anisotropic'].default_value = HILO['aniso']; b.inputs['Specular Tint'].default_value = HILO['tinte']
    b.inputs['Sheen Weight'].default_value = HILO['pelusa']; b.inputs['Sheen Roughness'].default_value = 0.45; b.inputs['Sheen Tint'].default_value = HILO['tinte']
    return m

def relieve_bordado(nombre, r, paso=None):
    """El bordado como pieza con volumen, montada sobre la tela: una malla fina que sigue la superficie de la prenda y se
    levanta lo que dice el mapa de relieve del rótulo. Así el lomo del bordado tiene perfil, sombra propia y sombra
    sobre la tela (un relieve pintado no las tiene). Lo que queda fuera de las letras se hunde bajo la tela."""
    from PIL import Image, ImageDraw
    isl = ISL[r['pieza']]; e = isl['scale']; u0, v0, u1, v1 = r['uv']; ancho, alto = (u1 - u0) / e, (v1 - v0) / e
    paso = paso or float(np.clip(ancho / 1400.0, 0.07, 0.22))                                           # mm entre puntos de la malla
    nx, ny = int(round(ancho / paso)) + 1, int(round(alto / paso)) + 1
    base = os.path.join(SIM, r['mapas'])
    chico = lambda a: np.asarray(Image.fromarray(np.ascontiguousarray(a, np.float32), 'F').resize((nx, ny), Image.BILINEAR))
    h = chico(np.asarray(Image.open(base + '_h.png')).astype(np.float32) / 65535.0 * r.get('tope_mapa', 3.0))    # mm; fila 0 = arriba
    cubre = chico(np.asarray(Image.open(base + '_m.png'))[..., 1].astype(np.float32) / 255.0)
    # a qué triángulo de la prenda (cara de afuera) corresponde cada punto de la malla
    T = IDX[:NEXT]; a, b, c = UV[T[:, 0]], UV[T[:, 1]], UV[T[:, 2]]
    lo = np.minimum(np.minimum(a, b), c); hi = np.maximum(np.maximum(a, b), c)
    toca = np.flatnonzero((hi[:, 0] >= u0) & (lo[:, 0] <= u1) & (hi[:, 1] >= v0) & (lo[:, 1] <= v1))
    px = lambda q: ((q[0] - u0) / (u1 - u0) * (nx - 1), (v1 - q[1]) / (v1 - v0) * (ny - 1))
    im = Image.new('I', (nx, ny), 0); dr = ImageDraw.Draw(im)
    for k in toca: dr.polygon([px(a[k]), px(b[k]), px(c[k])], fill=int(k) + 1, outline=int(k) + 1)
    tid = np.asarray(im).astype(np.int64) - 1
    jj, ii = np.mgrid[0:ny, 0:nx]; U = u0 + ii / (nx - 1) * (u1 - u0); V = v1 - jj / (ny - 1) * (v1 - v0)
    # se quedan los cuadros que tienen hilo (y un margen), siempre que caigan sobre la prenda
    hay = cubre > 0.02; hay[1:] |= hay[:-1].copy(); hay[:-1] |= hay[1:].copy(); hay[:, 1:] |= hay[:, :-1].copy(); hay[:, :-1] |= hay[:, 1:].copy()
    hay &= tid >= 0
    cuad = hay[:-1, :-1] & hay[1:, :-1] & hay[:-1, 1:] & hay[1:, 1:]
    usa = np.zeros((ny, nx), bool); usa[:-1, :-1] |= cuad; usa[1:, :-1] |= cuad; usa[:-1, 1:] |= cuad; usa[1:, 1:] |= cuad
    num = np.full((ny, nx), -1, np.int64); num[usa] = np.arange(int(usa.sum()))
    t = T[tid[usa]]; A_, B_, C_ = UV[t[:, 0]], UV[t[:, 1]], UV[t[:, 2]]; uu, vv = U[usa], V[usa]
    den = (B_[:, 1] - C_[:, 1]) * (A_[:, 0] - C_[:, 0]) + (C_[:, 0] - B_[:, 0]) * (A_[:, 1] - C_[:, 1]); den = np.where(np.abs(den) < 1e-14, 1e-14, den)
    w0 = ((B_[:, 1] - C_[:, 1]) * (uu - C_[:, 0]) + (C_[:, 0] - B_[:, 0]) * (vv - C_[:, 1])) / den
    w1 = ((C_[:, 1] - A_[:, 1]) * (uu - C_[:, 0]) + (A_[:, 0] - C_[:, 0]) * (vv - C_[:, 1])) / den; w2 = 1 - w0 - w1
    P = POS[t[:, 0]] * w0[:, None] + POS[t[:, 1]] * w1[:, None] + POS[t[:, 2]] * w2[:, None]
    N = NOR[t[:, 0]] * w0[:, None] + NOR[t[:, 1]] * w1[:, None] + NOR[t[:, 2]] * w2[:, None]; N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    # hacia dónde quedan, en la prenda, la derecha y el arriba del patrón (por mm): con eso el relieve inclina la normal
    E1, E2 = POS[t[:, 1]] - POS[t[:, 0]], POS[t[:, 2]] - POS[t[:, 0]]; d1, d2 = B_ - A_, C_ - A_
    k = (d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]); k = e / np.where(np.abs(k) < 1e-14, 1e-14, k)
    Tx = (E1 * d2[:, 1:2] - E2 * d1[:, 1:2]) * k[:, None]; Ty = (E2 * d1[:, 0:1] - E1 * d2[:, 0:1]) * k[:, None]
    gy, gx = np.gradient(h, paso); gx, gy = gx[usa], -gy[usa]                                             # mm de alto por mm; la fila crece hacia abajo
    Nn = N - gx[:, None] * Tx - gy[:, None] * Ty; Nn /= np.linalg.norm(Nn, axis=1, keepdims=True) + 1e-12
    P = P + N * (h[usa] - 0.22)[:, None]                                                                 # lo que no se levanta queda 0.2 mm bajo la tela
    q = np.argwhere(cuad); i00 = num[q[:, 0], q[:, 1]]; i10 = num[q[:, 0] + 1, q[:, 1]]; i01 = num[q[:, 0], q[:, 1] + 1]; i11 = num[q[:, 0] + 1, q[:, 1] + 1]
    tri = np.concatenate([np.stack([i00, i10, i11], 1), np.stack([i00, i11, i01], 1)])
    o = malla(nombre, a_blender(P), tri, np.stack([uu, vv], 1), a_blender(Nn) / MM, [mat_hilo(nombre, r)]); o.parent = raiz
    print('bordado %s: relieve hasta %.1f mm, malla de %d puntos cada %.2f mm' % (nombre, float(h.max()), len(P), paso)); sys.stdout.flush()
    return o

def mat_liso(nombre, color, rugosidad=0.5, brillo=0.5, capa=0.0):
    m = bpy.data.materials.new(nombre); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*color, 1); b.inputs['Roughness'].default_value = rugosidad; b.inputs['Specular IOR Level'].default_value = brillo
    b.inputs['Coat Weight'].default_value = capa; b.inputs['Coat Roughness'].default_value = 0.25
    return m

HC, L, FD, BD, RIB = [MED[k] for k in ('HC', 'L', 'FD', 'BD', 'RIB')]
raiz = bpy.data.objects.new('prenda_y_maniqui', None); sc.collection.objects.link(raiz)

# ---------- prenda ----------
ROT = json.load(open(SIM + '/rotulos.json')) if os.path.exists(SIM + '/rotulos.json') else {}     # rótulos del pecho y la nuca (estampado.py)
BORDADO = [k for k in ('pecho', 'nuca') if ROT.get('tecnica') == 'bordado' and 'mapas' in ROT.get(k, {})]
# hilo de bordar: liso, con brillo de seda alargado y un poco de pelusa en el canto
HILO = dict(rugoso=0.52, brillo=0.60, aniso=0.65, tinte=(1.0, 0.84, 0.87, 1), pelusa=0.10, tono=0.84)
M_TELA = mat_tela('tela', TEX, SIM + '/material.png')
M_INT = mat_tela('interior', None, None, color=(0.020, 0.0195, 0.023))
mi = np.zeros(len(IDX), np.int32); mi[NEXT:] = 1
prenda = malla('prenda', a_blender(POS), IDX, UV, a_blender(NOR) / MM, [M_TELA, M_INT], mi); prenda.parent = raiz
print('prenda: %d vértices, %d triángulos, %.0f mm por unidad de textura' % (len(POS), len(IDX), MMUV))
for _k in BORDADO: relieve_bordado('bordado_' + _k, ROT[_k])

# ---------- etiqueta tejida por dentro, en la nuca ----------
def etiqueta_nuca(ancho=46.0, alto=17.0, baja=7.0):
    """Etiqueta de marca cosida por dentro de la espalda, bajo el cuello. Se ve por la abertura del cuello."""
    from PIL import Image, ImageDraw, ImageFont, ImageFilter
    fuente = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fuentes', 'UnifrakturCook-Bold.ttf')
    ppm = 24; W_, H_ = int(ancho * ppm), int(alto * ppm)
    yy, xx = np.mgrid[0:H_, 0:W_]
    trama = 0.90 + 0.10 * np.cos(yy / ppm / 0.5 * 2 * np.pi) * (0.6 + 0.4 * np.cos(xx / ppm / 0.9 * 2 * np.pi))
    base = np.array([150, 136, 168], np.float32)[None, None, :] * trama[..., None]
    im = Image.new('L', (W_, H_), 0); d = ImageDraw.Draw(im); f = ImageFont.truetype(fuente, int(11.0 * ppm))
    bb = d.textbbox((0, 0), 'Reliq', font=f); d.text(((W_ - (bb[2] - bb[0])) / 2 - bb[0], (H_ - (bb[3] - bb[1])) / 2 - bb[1]), 'Reliq', font=f, fill=255)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.0)), np.float32)[..., None] / 255
    img = base * (1 - a) + np.array([112, 44, 62], np.float32)[None, None, :] * a
    for x in (int(1.3 * ppm), W_ - int(1.3 * ppm)):                       # costura en los dos extremos
        for y in range(int(0.8 * ppm), H_ - int(0.8 * ppm), int(2.2 * ppm)): img[y:y + int(1.4 * ppm), x - 4:x + 4] = (48, 44, 54)
    ruta = os.path.join(SIM, '_etiqueta.png'); Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(ruta)
    nx, ny = 13, 6; P = []; Uv = []
    y0 = L - (BD + RIB + baja)                                            # borde alto de la etiqueta, en mm del patrón de la espalda
    for j in range(ny):
        for i in range(nx):
            fx, fy = i / (nx - 1), j / (ny - 1)
            p, n = punto3d('Espalda', HC + (fx - 0.5) * ancho, y0 - fy * alto, dentro=True)
            P.append(p - n * (0.5 + 0.7 * math.sin(fy * math.pi))); Uv.append((1 - fx, 1 - fy))        # sobre la cara interior, un poco abombada
    T = []
    for j in range(ny - 1):
        for i in range(nx - 1):
            a0 = j * nx + i; T += [[a0, a0 + nx, a0 + 1], [a0 + 1, a0 + nx, a0 + nx + 1]]
    m = bpy.data.materials.new('etiqueta'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    ti = nodo(m.node_tree, 'ShaderNodeTexImage', image=bpy.data.images.load(ruta)); m.node_tree.links.new(ti.outputs[0], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = 0.6; b.inputs['Sheen Weight'].default_value = 0.2
    o = malla('etiqueta', a_blender(P), T, Uv, mats=[m]); o.parent = raiz
    for pol in o.data.polygons: pol.use_smooth = True
    return o

# ---------- maniquí sin cabeza ----------
man = None
if not A.sin_maniqui and os.path.exists(SIM + '/maniqui.json'):
    bj = json.load(open(SIM + '/maniqui.json'))
    BP = np.frombuffer(base64.b64decode(bj['pos']), np.float32).reshape(-1, 3); BT = np.frombuffer(base64.b64decode(bj['idx']), np.uint32).reshape(-1, 3)
    M_MAN = mat_liso('maniqui', (0.33, 0.32, 0.30), rugosidad=0.5, brillo=0.35)
    man = malla('maniqui', a_blender(BP), BT, mats=[M_MAN]); man.parent = raiz
    sub = man.modifiers.new('redondear', 'SUBSURF'); sub.levels = sub.render_levels = 1                  # el cuerpo del motor trae pocas caras: se le ven en el cuello y las manos
    lisa = bpy.data.meshes.new_from_object(man.evaluated_get(bpy.context.evaluated_depsgraph_get())); man.modifiers.remove(sub); man.data = lisa
    # corte del cuello, como en los maniquíes de tienda: un plano inclinado, más alto en la nuca
    J = bj['joints']; ycab = J['head'][1]; ycue = J['neck01'][1]
    y_frente = ycue + 0.30 * (ycab - ycue); y_nuca = ycue + 0.66 * (ycab - ycue)          # altura del corte al frente (z=+60) y en la nuca (z=-60)
    pend = (y_nuca - y_frente) / -120.0
    bm = bmesh.new(); bm.from_mesh(man.data)
    co = Vector(a_blender([[0, y_frente + pend * (0 - 60), 0]])[0]); no = Vector((0, pend, 1.0)).normalized()     # en Blender: Y = -z del motor
    r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no, clear_outer=True, clear_inner=False)
    bordes = [e for e in r['geom_cut'] if isinstance(e, bmesh.types.BMEdge)]
    bmesh.ops.holes_fill(bm, edges=bordes, sides=0)
    bm.to_mesh(man.data); bm.free(); man.data.update()
    for p in man.data.polygons: p.use_smooth = len(p.vertices) < 8
    print('maniquí: %d vértices; corte del cuello a %.0f mm (frente) y %.0f mm (nuca)' % (len(man.data.vertices), y_frente, y_nuca))

# ---------- estudio: fondo sin fin y luces ----------
def luz(nombre, pos, hacia, tam, potencia, color=(1, 1, 1), forma='RECTANGLE', abre=1.0):
    d = bpy.data.lights.new(nombre, 'AREA'); d.shape = forma; d.size = tam[0]; d.size_y = tam[1]; d.energy = potencia; d.color = color; d.spread = math.radians(180 * abre)
    o = bpy.data.objects.new(nombre, d); sc.collection.objects.link(o); o.location = pos
    o.rotation_euler = (Vector(hacia) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler(); return o
C = Vector((0, 0, 1.12))                                # centro de la prenda
luz('principal', (-1.9, -2.6, 2.55), C, (1.7, 1.7), 84, (1.0, 0.975, 0.94))                       # caja suave grande, arriba a la izquierda
luz('relleno', (2.4, -2.2, 1.25), C, (2.2, 2.2), 13)                          # relleno amplio y débil a la derecha
luz('cenital', (0.0, 0.5, 3.1), C + Vector((0, 0.1, 0.2)), (1.6, 0.9), 22)    # desde arriba y un poco atrás: separa los hombros
luz('contra_izq', (-1.7, 1.7, 1.7), C, (0.5, 1.9), 34, (0.93, 0.96, 1.0))                        # tiras de contraluz: dibujan el borde de la tela negra
luz('contra_der', (1.7, 1.7, 1.5), C, (0.5, 1.9), 28, (0.93, 0.96, 1.0))
luz('fondo', (0.0, 0.9, 0.2), (0, 3.0, 1.5), (3.2, 0.7), 62)                  # baña el fondo desde abajo, detrás del maniquí
luz('fondo_alto', (0.0, 0.9, 3.4), (0, 3.0, 1.2), (3.2, 0.7), 46)             # y desde arriba, para que quede parejo
# fondo sin fin: piso + pared con curva
bm = bmesh.new(); R = 1.2; yw = 3.0; zf = -0.02; seg = 14; perfil = [(-6.0, zf), (yw - R, zf)]
perfil += [(yw - R + R * math.sin(t), zf + R - R * math.cos(t)) for t in np.linspace(0, math.pi / 2, seg)[1:]] + [(yw, 6.0)]
filas = [[bm.verts.new((x, y, z)) for (y, z) in perfil] for x in (-7.0, 7.0)]
for i in range(len(perfil) - 1): bm.faces.new((filas[0][i], filas[1][i], filas[1][i + 1], filas[0][i + 1]))
me = bpy.data.meshes.new('fondo'); bm.to_mesh(me); bm.free()
for p in me.polygons: p.use_smooth = True
fondo = bpy.data.objects.new('fondo', me); sc.collection.objects.link(fondo); me.materials.append(mat_liso('fondo', (0.415, 0.405, 0.39), rugosidad=0.9, brillo=0.1))
w = bpy.data.worlds.new('mundo'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.9, 0.9, 0.92, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.07

# ---------- cámara ----------
cd = bpy.data.cameras.new('camara'); cd.lens = 85; cd.sensor_width = 36; cd.sensor_fit = 'HORIZONTAL'; cd.clip_start = 0.05; cd.clip_end = 60
cam = bpy.data.objects.new('camara', cd); sc.collection.objects.link(cam); sc.camera = cam
def encuadra(giro, punto_mm, alto_mm, inclina=0.0, foco=None):
    """giro: grados que gira la prenda (0 = frente). punto_mm: a dónde mira (ejes del motor, antes de girar). alto_mm: alto que abarca la foto."""
    raiz.rotation_euler = (0, 0, math.radians(giro))
    p = Matrix.Rotation(math.radians(giro), 4, 'Z') @ Vector(a_blender([punto_mm])[0])
    d = (alto_mm * MM / 2) / (18.0 / cd.lens); e = math.radians(inclina)
    cam.location = p + Vector((0, -d * math.cos(e), d * math.sin(e)))
    cam.rotation_euler = (p - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cd.dof.use_dof = foco is not None
    if foco: cd.dof.focus_distance = d; cd.dof.aperture_fstop = foco

ymin, ymax = meta['min'][1], meta['max'][1]; ycen = (ymin + ymax) / 2
p_cuello, _ = punto3d('Frente', HC, L - (FD + RIB + 60))
p_nuca, _ = punto3d('Espalda', HC, L - (BD + RIB + 95))
p_etiqueta, _ = punto3d('Espalda', HC, L - (BD + RIB + 30))
p_pecho, _ = punto3d('Frente', HC, L - 330)
p_bajo, _ = punto3d('Frente', 95, 60)
isp = ISL.get('Puno L') or ISL['Manga L']
p_puno, _ = punto3d('Puno L' if 'Puno L' in ISL else 'Manga L', isp['size_mm'][0] / 2, 40 if 'Puno L' in ISL else 70)
general = (0, ycen + 12, 0)
# nombre: (giro de la prenda, punto al que mira, alto que abarca en mm, inclinación de la cámara, diafragma o None[, con maniquí])
TOMAS = {
    'frente': (0, general, 960, 2, None),
    'espalda': (180, general, 960, 2, None),
    'tres-cuartos': (-35, general, 960, 4, None),
    'tres-cuartos-espalda': (145, general, 960, 4, None),
    'lado': (-90, general, 960, 2, None),
    'fantasma-frente': (0, general, 960, 2, None, False),          # sin maniquí, como las fotos de tienda en línea: se ve el interior del cuello
    'fantasma-espalda': (180, general, 960, 2, None, False),
    'detalle-cuello': (0, p_cuello, 400, 10, 11),
    'detalle-espalda': (180, p_nuca, 430, 8, 11),
    'detalle-frente': (0, p_pecho, 480, 2, 11),
    'detalle-bajo': (12, p_bajo, 380, 4, 11),
    'detalle-manga': (-62, p_puno + np.array([0, 110 if 'Puno L' in ISL else 80, 0]), 420, 6, 11),   # sin puño se baja un poco: que se vea la orilla y la mano
    'detalle-etiqueta': (0, p_etiqueta, 300, 5, 13, False),      # la etiqueta tejida de la nuca, vista por la abertura del cuello
}
if 'pecho' in ROT:
    # el rótulo del pecho visto de lado, que es como se nota el relieve (y, si va bordado, el brillo del hilo)
    _r = ROT['pecho']
    TOMAS['detalle-rotulo'] = (-32, punto3d(_r['pieza'], _r['x'], _r['y'])[0], 1.12 * _r['ancho'], 9, 16)
    if BORDADO:                                                   # y muy de cerca, donde ya se distingue cada hilo
        TOMAS['detalle-bordado'] = (-14, punto3d(_r['pieza'], _r['x'] - 0.27 * _r['ancho'], _r['y'] + 0.04 * _r['alto'])[0], 0.36 * _r['ancho'], 12, 32)
# De cuerpo entero (del corte del cuello a los pies): no entran en la entrega normal; se piden por nombre con --tomas
# para ver hasta dónde llega la prenda en el cuerpo (largo, mangas). La foto sale cuadrada: se recorta a lo alto después.
# El encuadre deja aire bajo los pies: con el cuerpo girado, el pie más cercano a la cámara se ve más grande y más abajo.
# Junto a cada una se guarda <toma>.json con lo que abarca la foto; de ahí lo lee largos.py.
CUERPO, ALTO_CUERPO = (0, 860, 0), 1920
EXTRA = {
    'cuerpo-frente': (0, CUERPO, ALTO_CUERPO, 2, None),
    'cuerpo-tres-cuartos': (-35, CUERPO, ALTO_CUERPO, 2, None),
    'cuerpo-lado': (-90, CUERPO, ALTO_CUERPO, 2, None),
    'cuerpo-espalda': (180, CUERPO, ALTO_CUERPO, 2, None),
}
def toma(n):
    t = TOMAS.get(n) or EXTRA[n]; encuadra(*t[:5])
    # de cuerpo entero se ve el piso: la luz que baña el fondo desde abajo deja una franja blanca detrás de los pies; ahí se apaga
    bpy.data.lights['fondo'].energy = 0 if n in EXTRA else 62
    if man: man.hide_render = not (t[5] if len(t) > 5 else True)
def render(nombre, lado, muestras, carpeta=OUT):
    sc.render.resolution_x = sc.render.resolution_y = lado; sc.render.resolution_percentage = 100; cy.samples = muestras
    sc.render.filepath = os.path.join(carpeta, nombre + '.png'); t = time.time()
    if A.continuar and os.path.exists(sc.render.filepath): print('foto %s: ya estaba' % nombre); return False
    bpy.ops.render.render(write_still=True); print('foto %s: %d px, %d muestras, %.0f s' % (nombre, lado, muestras, time.time() - t)); sys.stdout.flush()
    return True
def foto(n, nombre, lado):
    toma(n)
    if render(nombre, lado, A.muestras) and n in EXTRA:
        json.dump({'alto_mm': EXTRA[n][2], 'centro_mm': EXTRA[n][1][1], 'giro': EXTRA[n][0]}, open(os.path.join(OUT, nombre + '.json'), 'w'))

etiqueta_nuca()
if A.guardar: bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(A.guardar))
if A.prueba:
    for n in (A.tomas.split(',') if A.tomas else ['frente']):
        foto(n, 'prueba-' + n, A.lado)
else:
    for n in (A.tomas.split(',') if A.tomas else list(TOMAS)):
        if n == 'ninguna': continue
        foto(n, n, A.lado if not n.startswith('detalle') else int(A.lado * 0.8))
    if A.giro:
        g = os.path.join(OUT, 'giro'); os.makedirs(g, exist_ok=True)
        if man: man.hide_render = False
        for i in range(A.giro):
            encuadra(-360.0 * i / A.giro, general, 1000, 3, None); render('f%03d' % i, A.lado_giro, A.muestras_giro, g)
print('listo')
