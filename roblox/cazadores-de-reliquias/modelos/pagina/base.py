# Escenas para la página del juego: los modelos del juego con luz de verdad (Cycles), tomados en chiquito y terminados como pixel art (pixel.py).
import bpy, json, math, os, re, sys, time
from pathlib import Path
import numpy as np
from mathutils import Matrix, Vector, Euler, Quaternion
RAIZ = Path(__file__).resolve().parents[4]
M = str(RAIZ / '.herramientas/mallas') + '/'  # los modelos ya hechos (.glb y .json)
SALE = RAIZ / '.herramientas/pagina'  # aquí caen las fotos; no van al repositorio
G2B = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # del juego (−Z al frente) a Blender (−Y al frente)
B2G = G2B.inverted()
NUM = [0]

def lin(c):  # 0-255 sRGB → lineal
    c = np.asarray(c, float) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def hexa(t): return tuple(int(t[i:i + 2], 16) for i in (0, 2, 4))

def limpia(cielo=(6, 10, 30), fuerza=1.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    w = bpy.data.worlds.new('m'); bpy.context.scene.world = w; w.use_nodes = True
    f = w.node_tree.nodes['Background']; f.inputs[0].default_value = (*lin(cielo), 1); f.inputs[1].default_value = fuerza

def marca(o, grupo=0):
    NUM[0] += 1
    o.color = ((NUM[0] % 250 + 1) / 255, (NUM[0] // 250) / 255, grupo / 255, 1)

def _a_la_vista(nt, b, ver, luz):
    p = nt.nodes.new('ShaderNodeLightPath'); k = nt.nodes.new('ShaderNodeMix'); k.data_type = 'FLOAT'
    k.inputs[2].default_value = luz; k.inputs[3].default_value = ver
    nt.links.new(p.outputs['Is Camera Ray'], k.inputs[0]); nt.links.new(k.outputs[0], b.inputs['Emission Strength'])
def arregla(mats, metal=.35, rugoso=.5, luz=5.0, propia=.0, tinte=None):
    for m in mats:
        nt = m.node_tree; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
        for n in nt.nodes:
            if n.type == 'TEX_IMAGE': n.interpolation = 'Closest'
        if m.name.startswith('luz'):
            c = b.inputs['Base Color'].default_value
            b.inputs['Emission Color'].default_value = tuple(c); _a_la_vista(nt, b, 1.0, luz)
            b.inputs['Base Color'].default_value = (0, 0, 0, 1); b.inputs['Roughness'].default_value = 1
            continue
        for l in list(nt.links):
            if l.to_node == b and l.to_socket.name == 'Metallic':
                de = l.from_socket; nt.links.remove(l)
                k = nt.nodes.new('ShaderNodeMath'); k.operation = 'MULTIPLY'; k.inputs[1].default_value = metal
                nt.links.new(de, k.inputs[0]); nt.links.new(k.outputs[0], b.inputs['Metallic'])
            elif l.to_node == b and l.to_socket.name == 'Roughness':
                de = l.from_socket; nt.links.remove(l)
                k = nt.nodes.new('ShaderNodeMath'); k.operation = 'MAXIMUM'; k.inputs[1].default_value = rugoso
                nt.links.new(de, k.inputs[0]); nt.links.new(k.outputs[0], b.inputs['Roughness'])
        if propia > 0:
            t = next((l.from_socket for l in nt.links if l.to_node == b and l.to_socket.name == 'Base Color'), None)
            if t:
                nt.links.new(t, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = propia

class Kit:
    """Un modelo del juego: sus piezas en su lugar, con sus articulaciones."""
    def __init__(self, kit, solo=None, sin=None, grupo=1, **mat):
        antes, mb = set(bpy.data.objects), set(bpy.data.materials)
        so = os.dup(1); no = os.open(os.devnull, os.O_WRONLY); sys.stdout.flush(); os.dup2(no, 1)
        try: bpy.ops.import_scene.gltf(filepath=M + kit + '.glb')
        finally: sys.stdout.flush(); os.dup2(so, 1); os.close(so); os.close(no)
        arregla([m for m in bpy.data.materials if m not in mb], **mat)
        self.p, self.reposo = {}, {}
        self.hoja = {p['nombre']: p for p in json.load(open(M + kit + '.json'))['piezas']}
        for o in list(bpy.data.objects):
            if o in antes: continue
            n = re.sub(r'\.\d+$', '', o.name)
            if o.type != 'MESH' or (solo and not re.search(solo, n)) or (sin and re.search(sin, n)):
                bpy.data.objects.remove(o); continue
            self.p[n] = o; self.reposo[n] = o.matrix_world.copy(); marca(o, grupo)
        self.giro, self.corre, self.base = {}, {}, Matrix()
    def gira(self, nombre, x=0, y=0, z=0):  # grados, en los ejes del juego
        self.giro[nombre] = Euler([math.radians(v) for v in (x, y, z)], 'XYZ').to_matrix().to_4x4(); return self
    def mueve(self, nombre, x=0, y=0, z=0): self.corre[nombre] = Matrix.Translation((x, y, z)); return self
    def pon(self, pos=(0, 0, 0), giro=(0, 0, 0), escala=1, centro=(0, 0, 0)):  # en Blender; `centro` (del juego) queda en `pos`
        r = Euler([math.radians(v) for v in giro], 'XYZ').to_matrix().to_4x4()
        self.base = Matrix.Translation(pos) @ r @ Matrix.Scale(escala, 4) @ Matrix.Translation(-(G2B @ Vector(centro))); return self
    def lleva(self, n):  # lo que se movió esa pieza, en el juego
        h = self.hoja.get(n)
        if not h: return Matrix()
        a = Vector(h['articulacion'])
        t = Matrix.Translation(a) @ self.corre.get(n, Matrix()) @ self.giro.get(n, Matrix()) @ Matrix.Translation(-a)
        return (self.lleva(h['padre']) @ t) if h['padre'] else t
    def listo(self):
        for n, o in self.p.items(): o.matrix_world = self.base @ G2B @ self.lleva(n) @ B2G @ self.reposo[n]
        return self
    def punto(self, n, dx=0, dy=0, dz=0):  # dónde quedó un punto (del juego) de esa pieza
        c = Vector(self.hoja[n]['centro']) + Vector((dx, dy, dz)); return self.base @ G2B @ self.lleva(n) @ c

MATV = {}
def mat_vox(nombre='vox', rugoso=.7, metal=0.0, luz=3.0):
    clave = (nombre, rugoso, metal, luz)
    m = bpy.data.materials.new(nombre); m.use_nodes = True; nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    c = nt.nodes.new('ShaderNodeVertexColor'); c.layer_name = 'Col'
    e = nt.nodes.new('ShaderNodeVertexColor'); e.layer_name = 'Luz'
    nt.links.new(c.outputs[0], b.inputs['Base Color']); nt.links.new(e.outputs[0], b.inputs['Emission Color'])
    _a_la_vista(nt, b, 1.0, luz); b.inputs['Roughness'].default_value = rugoso; b.inputs['Metallic'].default_value = metal
    return m

CARAS = [((1, 0, 0), ((1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1))), ((-1, 0, 0), ((0, 1, 0), (0, 0, 0), (0, 0, 1), (0, 1, 1))),
         ((0, 1, 0), ((1, 1, 0), (0, 1, 0), (0, 1, 1), (1, 1, 1))), ((0, -1, 0), ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1))),
         ((0, 0, 1), ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1))), ((0, 0, -1), ((0, 1, 0), (1, 1, 0), (1, 0, 0), (0, 0, 0)))]
def vox(nombre, a, paleta, lado=.1, pivote=(0, 0, 0), brilla=None, azar=.05, grupo=2, sem=1, mat=None):
    """Una figura de cubitos. a[x, y, z] = tono (0 = nada); `pivote`, en cubitos, queda en el origen del objeto."""
    pad = np.pad(a > 0, 1); vs, cs, ls = [], [], []
    pal = np.array([(0, 0, 0)] + [lin(c) for c in paleta]); luz = np.zeros(len(pal))
    for k, v in (brilla or {}).items(): luz[k] = v
    r = np.random.default_rng(sem).uniform(1 - azar, 1 + azar, a.shape)
    for d, esq in CARAS:
        libre = (a > 0) & ~pad[1 + d[0]:pad.shape[0] - 1 + d[0], 1 + d[1]:pad.shape[1] - 1 + d[1], 1 + d[2]:pad.shape[2] - 1 + d[2]]
        i = np.argwhere(libre)
        if not len(i): continue
        vs.append((i[:, None, :] + np.array(esq)[None]).reshape(-1, 3)); t = a[libre]
        cs.append(np.repeat(pal[t] * r[libre][:, None], 4, 0)); ls.append(np.repeat(pal[t] * luz[t][:, None], 4, 0))
    v = (np.concatenate(vs) - np.array(pivote)) * lado; c = np.concatenate(cs); l = np.concatenate(ls); n = len(v)
    me = bpy.data.meshes.new(nombre); me.vertices.add(n); me.vertices.foreach_set('co', v.astype(np.float32).ravel())
    me.loops.add(n); me.loops.foreach_set('vertex_index', np.arange(n, dtype=np.int32))
    me.polygons.add(n // 4); me.polygons.foreach_set('loop_start', np.arange(0, n, 4, dtype=np.int32))
    me.update(calc_edges=True)
    for nom, q in (('Col', c), ('Luz', l)):
        at = me.color_attributes.new(nom, 'FLOAT_COLOR', 'CORNER'); at.data.foreach_set('color', np.c_[q, np.ones(n)].astype(np.float32).ravel())
    o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o); me.materials.append(mat or mat_vox(nombre)); marca(o, grupo)
    return o

def coloca(o, pos=(0, 0, 0), giro=(0, 0, 0), escala=1, padre=None):  # grados
    m = Matrix.Translation(pos) @ Euler([math.radians(v) for v in giro], 'XYZ').to_matrix().to_4x4() @ Matrix.Scale(escala, 4)
    o.matrix_world = (padre.matrix_world @ m) if padre else m; return o

def _hacia(o, pos, mira, giro=0):
    q = (Vector(mira) - Vector(pos)).to_track_quat('-Z', 'Y'); o.matrix_world = Matrix.Translation(pos) @ q.to_matrix().to_4x4() @ Matrix.Rotation(math.radians(giro), 4, 'Z')
def camara(pos, mira, campo=40, giro=0):
    c = bpy.data.cameras.new('c'); o = bpy.data.objects.new('c', c); bpy.context.scene.collection.objects.link(o); c.angle = math.radians(campo); c.sensor_fit = 'VERTICAL'
    c.clip_end = 5000; _hacia(o, pos, mira, giro); bpy.context.scene.camera = o; return o
def area(pos, mira, tam, potencia, color=(255, 255, 255), alto=None):
    l = bpy.data.lights.new('a', 'AREA'); l.energy = potencia; l.color = lin(color); l.size = tam
    if alto: l.shape = 'RECTANGLE'; l.size_y = alto
    o = bpy.data.objects.new('a', l); bpy.context.scene.collection.objects.link(o); _hacia(o, pos, mira); o.visible_camera = False; return o
def punto(pos, potencia, color=(255, 255, 255), radio=.5):
    l = bpy.data.lights.new('p', 'POINT'); l.energy = potencia; l.color = lin(color); l.shadow_soft_size = radio
    o = bpy.data.objects.new('p', l); bpy.context.scene.collection.objects.link(o); o.location = pos; return o
def sol(hacia, fuerza, color=(255, 255, 255), blando=3):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = fuerza; l.color = lin(color); l.angle = math.radians(blando)
    o = bpy.data.objects.new('s', l); bpy.context.scene.collection.objects.link(o); _hacia(o, (0, 0, 0), hacia); return o

def _emite(nombre, arma):
    m = bpy.data.materials.new(nombre); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    s = nt.nodes.new('ShaderNodeOutputMaterial'); e = nt.nodes.new('ShaderNodeEmission'); nt.links.new(e.outputs[0], s.inputs[0]); arma(nt, e); return m
def _lee(f):
    i = bpy.data.images.load(f); i.colorspace_settings.name = 'Non-Color'; w, h = i.size
    a = np.empty(w * h * 4, np.float32); i.pixels.foreach_get(a); bpy.data.images.remove(i); return a.reshape(h, w, 4)[::-1].copy()
def foto(salida, w, h, muestras=96, pases=True):
    """Toma la escena y deja <salida>.npz con: color (lineal, con alfa), numero (pieza y grupo), normal y lejos."""
    s = bpy.context.scene; v = s.view_layers[0]; t = time.time()
    s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = w, h, 100
    s.render.film_transparent = True; s.cycles.pixel_filter_type = 'BOX'; s.cycles.filter_width = .01
    s.view_settings.view_transform = 'Raw'; s.render.image_settings.file_format = 'OPEN_EXR'; s.render.image_settings.color_depth = '32'; s.render.image_settings.color_mode = 'RGBA'
    s.cycles.max_bounces = 5; s.cycles.sample_clamp_indirect = 4; s.cycles.use_adaptive_sampling = False
    s.cycles.samples = muestras; s.cycles.use_denoising = True; s.cycles.denoiser = 'OPENIMAGEDENOISE'; s.cycles.denoising_input_passes = 'RGB_ALBEDO_NORMAL'
    def una(nombre):
        f = f'{SALE}/{os.path.basename(salida)}_{nombre}.exr'; s.render.filepath = f
        so = os.dup(1); no = os.open(os.devnull, os.O_WRONLY); sys.stdout.flush(); os.dup2(no, 1)
        try: bpy.ops.render.render(write_still=True)
        finally: sys.stdout.flush(); os.dup2(so, 1); os.close(so); os.close(no)
        return _lee(f)
    r = {'color': una('color')}
    if pases:
        s.cycles.samples = 1; s.cycles.use_denoising = False
        def num(nt, e): o = nt.nodes.new('ShaderNodeObjectInfo'); nt.links.new(o.outputs['Color'], e.inputs[0])
        def nor(nt, e):
            g = nt.nodes.new('ShaderNodeNewGeometry'); x = nt.nodes.new('ShaderNodeVectorTransform'); x.vector_type = 'NORMAL'; x.convert_from = 'WORLD'; x.convert_to = 'CAMERA'
            k = nt.nodes.new('ShaderNodeVectorMath'); k.operation = 'MULTIPLY_ADD'; k.inputs[1].default_value = (.5,) * 3; k.inputs[2].default_value = (.5,) * 3
            nt.links.new(g.outputs['Normal'], x.inputs[0]); nt.links.new(x.outputs[0], k.inputs[0]); nt.links.new(k.outputs[0], e.inputs[0])
        def dep(nt, e): c = nt.nodes.new('ShaderNodeCameraData'); nt.links.new(c.outputs['View Z Depth'], e.inputs[0])
        for nombre, arma in (('numero', num), ('normal', nor), ('lejos', dep)):
            v.material_override = _emite(nombre, arma); r[nombre] = una(nombre)
        v.material_override = None; fo = s.world.node_tree.nodes['Background'].inputs[1]; antes = fo.default_value; fo.default_value = 0; nl = [(n, n.inputs[2].default_value) for m in bpy.data.materials if m.node_tree for n in m.node_tree.nodes if n.type == 'MIX' and n.data_type == 'FLOAT']
        for n, _ in nl: n.inputs[2].default_value = 0
        ls = [o for o in bpy.data.objects if o.type == 'LIGHT']
        for o in ls: o.hide_render = True
        s.cycles.max_bounces = 0; r['luz'] = una('luz'); s.cycles.max_bounces = 5; fo.default_value = antes
        for n, k in nl: n.inputs[2].default_value = k
        for o in ls: o.hide_render = False
    c = s.camera; inv = c.matrix_world.inverted(); r['cam'] = np.array(inv); r['campo'] = np.array(c.data.angle)
    np.savez_compressed(salida + '.npz', **r); print(f'{os.path.basename(salida)} {w}x{h} {muestras} muestras {time.time() - t:.1f} s'); return r
def donde(p, w, h):  # en qué cuadrito de la foto cae ese punto
    s = bpy.context.scene; c = s.camera; q = c.matrix_world.inverted() @ Vector(p); f = h / 2 / math.tan(c.data.angle / 2)
    return (w / 2 + q.x / -q.z * f, h / 2 - q.y / -q.z * f)
SALE.mkdir(parents=True, exist_ok=True)
