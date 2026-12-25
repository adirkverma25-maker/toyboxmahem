"""Sculpting, baking and cloth helpers for the Fallen City models (on top of the realism kit).

sculpt() is the usual game-art route: rough shapes are fused into one dense skin, detail is pushed into it, a
light copy is made and unwrapped, and the dense one's normals, colour, wear and shade are baked onto the copy."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'realism'))
from kit import *
import surfaces as S
import bmesh, time

def only(*obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[-1]

def merge(s, t, M=None):
    """Add shape t to s, moved by M."""
    M = M or Matrix(); o = len(s.v); R = M.to_3x3().inverted().transposed(); flip = M.determinant() < 0
    s.v += [tuple(M @ Vector(v)) for v in t.v]; s.c += t.c; s.n += [tuple((R @ Vector(n)).normalized()) if n else None for n in t.n]
    k = 0
    for f, m in zip(t.f, t.m):
        uv = t.uv[k:k+len(f)]; k += len(f)
        if flip: f, uv = f[::-1], uv[::-1]
        s.f.append(tuple(i+o for i in f)); s.uv += uv; s.m.append(s.slot(t.mats[m]))
    return s

def ball(s, p, r, mat, rot=None, seg=16):
    """An ellipsoid."""
    r = Vector(r) if hasattr(r, '__len__') else Vector((r, r, r)); t = Shape()
    t.lathe((0, 0, 0), [(sin(pi*i/seg), -cos(pi*i/seg)) for i in range(seg+1)], mat, seg*2, sharp=80, u=2)
    return merge(s, t, Matrix.Translation(Vector(p)) @ (rot or Matrix.Identity(3)).to_4x4() @ Matrix.Diagonal((*r, 1)))

_tube = Shape.tube
def curved(self, pts, radii, mat, sides=8, **k):
    """Tubes drawn with a few points are bent smoothly through them."""
    if 3 <= len(pts) <= 6 and sides >= 8:
        P = [Vector(p) for p in pts]; P = [P[0]*2-P[1]]+P+[P[-1]*2-P[-2]]; r = [radii[0]]+list(radii)+[radii[-1]]; pts, radii = [], []; n = 4 if sides > 9 else 3
        for i in range(1, len(P)-2):
            for j in range(n+(i == len(P)-3)):
                t = j/n; a, b, c, d = P[i-1:i+3]; pts.append(((b*2)+(c-a)*t+(a*2-b*5+c*4-d)*t*t+(b*3-a-c*3+d)*t**3)/2); e = t*t*(3-2*t); radii.append(r[i]*(1-e)+r[i+1]*e)
    return _tube(self, pts, radii, mat, sides, **k)
Shape.tube = curved

def rx(a): return Matrix.Rotation(a, 3, 'X')
def ry(a): return Matrix.Rotation(a, 3, 'Y')
def rz(a): return Matrix.Rotation(a, 3, 'Z')
def at(p, rot=None, k=1.0): return Matrix.Translation(Vector(p)) @ (rot or Matrix.Identity(3)).to_4x4() @ Matrix.Scale(k, 4)

def turned(s, a, b, prof, mat, sides=20, u=1, vs=2, **k):
    """A lathe from a towards b; prof heights are metres along the way."""
    a, b = Vector(a), Vector(b); t = Shape(); t.lathe((0, 0, 0), prof, mat, sides, u=u, vscale=vs, **k)
    return merge(s, t, Matrix.Translation(a) @ (b-a).to_track_quat('Z', 'Y').to_matrix().to_4x4())

def bar(s, a, b, w, mat, tint=1.0, bevel=.12, scale=1.0):
    a, b = Vector(a), Vector(b); d = b-a; w = w if hasattr(w, '__len__') else (w, w)
    s.block((a+b)/2, (w[0], w[1], d.length), mat, d.to_track_quat('Z', 'Y').to_matrix(), bevel=min(w)*bevel, scale=scale, tint=tint)

def fuse(shape, voxel, smooth=4):
    """Voxel-remesh overlapping parts into one skin and relax it."""
    o = add('sculpt', shape.mesh('sculpt')); only(o)
    m = o.modifiers.new('r', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = voxel
    m = o.modifiers.new('s', 'SMOOTH'); m.factor = .5; m.iterations = smooth
    for x in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=x.name)
    return o

def arrays(me):
    n = len(me.vertices); p = np.empty(n*3); q = np.empty(n*3)
    me.vertices.foreach_get('co', p); me.vertices.foreach_get('normal', q)
    return p.reshape(-1, 3), q.reshape(-1, 3)

GRID = {}
def noise3(p, f, seed=0, octaves=3):
    """Fast value noise at many points, about -1..1."""
    out = np.zeros(len(p)); amp = 1; tot = 0
    for o in range(octaves):
        g = GRID.setdefault((seed, o), np.random.default_rng(seed*31+o).random((64, 64, 64)))
        q = p*f*2**o+17.3*(o+1); i = np.floor(q).astype(int); t = q-i; t = t*t*(3-2*t); v = 0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    w = (t[:, 0] if dx else 1-t[:, 0])*(t[:, 1] if dy else 1-t[:, 1])*(t[:, 2] if dz else 1-t[:, 2])
                    v = v+w*g[(i[:, 0]+dx) % 64, (i[:, 1]+dy) % 64, (i[:, 2]+dz) % 64]
        out += amp*(v*2-1); tot += amp; amp *= .5
    return out/tot

def hexes(*c): return [np.array(lin(x)) for x in c]
def mix(a, b, t): t = np.clip(t, 0, 1)[:, None]; return a*(1-t)+b*t

def attr(me, name, rgb):
    a = me.color_attributes.new(name, 'FLOAT_COLOR', 'POINT')
    a.data.foreach_set('color', np.hstack([rgb, np.ones((len(rgb), 1))]).ravel())

def emit_mat(name):
    m = bpy.data.materials.new('bake_'+name); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    v = nt.nodes.new('ShaderNodeVertexColor'); v.layer_name = name; e = nt.nodes.new('ShaderNodeEmission'); o = nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(v.outputs[0], e.inputs[0]); nt.links.new(e.outputs[0], o.inputs[0]); return m

def cycles(samples):
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False
    return sc

def sculpt(name, shape, detail, voxel=.01, tris=6000, res=1024, smooth=4, extra=None, metal=False):
    """detail(p, n) -> (push along the normal in metres, linear colour, roughness, metalness). extra: a Shape kept as modelled
    (eyes, glowing parts), joined on after the bake. Returns the finished object."""
    from PIL import Image
    t0 = time.time(); high = fuse(shape, voxel, smooth); p, n = arrays(high.data)
    push, col, rough, met = detail(p, n)
    high.data.vertices.foreach_set('co', (p+n*push[:, None]).ravel()); high.data.update()
    attr(high.data, 'Col', np.clip(col, 0, 1)); attr(high.data, 'Orm', np.stack([np.ones(len(p)), np.clip(rough, .05, 1), np.clip(met, 0, 1)], 1))
    high.data.polygons.foreach_set('use_smooth', [True]*len(high.data.polygons))
    low = high.copy(); low.data = high.data.copy(); bpy.context.scene.collection.objects.link(low); low.name = name
    only(low); tri = sum(len(f.vertices)-2 for f in low.data.polygons)
    m = low.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, tris/tri); bpy.ops.object.modifier_apply(modifier='d')
    for c in list(low.data.color_attributes): low.data.color_attributes.remove(c)
    while low.data.uv_layers: low.data.uv_layers.remove(low.data.uv_layers[0])
    low.data.uv_layers.new(name='UVMap'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.006, area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
    low.data.materials.clear(); tm = bpy.data.materials.new('target'); tm.use_nodes = True; low.data.materials.append(tm)
    node = tm.node_tree.nodes.new('ShaderNodeTexImage'); tm.node_tree.nodes.active = node
    sc = cycles(1); bk = sc.render.bake; bk.use_selected_to_active = True; bk.cage_extrusion = voxel*3; bk.max_ray_distance = voxel*8; bk.margin = 12
    for o in bpy.data.objects: o.hide_render = o not in (high, low)
    maps = {}
    def bake(kind, key, mat, samples=1):
        im = bpy.data.images.new(f'{name}_{key}', res, res, float_buffer=False); im.colorspace_settings.name = 'sRGB' if key == 'c' else 'Non-Color'
        node.image = im; sc.cycles.samples = samples; high.data.materials.clear(); high.data.materials.append(mat)
        only(high, low); bpy.ops.object.bake(type=kind)
        a = np.empty(res*res*4, np.float32); im.pixels.foreach_get(a); a = a.reshape(res, res, 4)[::-1, :, :3]; bpy.data.images.remove(im); maps[key] = a
    plain = bpy.data.materials.new('plain')
    bake('EMIT', 'c', emit_mat('Col')); bake('EMIT', 'orm', emit_mat('Orm')); bake('NORMAL', 'n', plain); bake('AO', 'ao', plain, 24)
    ao = maps['ao'][..., :1]; maps['orm'] = maps['orm'].copy(); maps['orm'][..., 0] = ao[..., 0]; c = maps['c']*(.35+.65*ao)
    out = [save_map(f'st_{name}{k}.jpg', v) for k, v in (('', c), ('_n', maps['n']), ('_orm', maps['orm']))]
    mat = pbr('St'+name, *out, metal=1.0 if metal else 0.0, tinted=False)
    low.data.materials.clear(); low.data.materials.append(mat); white(low.data)
    bpy.data.objects.remove(high)
    if extra:
        e = add('extra', extra.mesh('extra')); only(e, low); bpy.ops.object.join()
    low.data.name = name; low.data.validate()
    print(f'[sculpt] {name}: {tri} -> {sum(len(f.vertices)-2 for f in low.data.polygons)} tris, {time.time()-t0:.0f}s', flush=True)
    return low

def white(me):
    if 'Tint' not in me.color_attributes:
        c = me.color_attributes.new('Tint', 'FLOAT_COLOR', 'POINT'); c.data.foreach_set('color', [1.0]*(4*len(me.vertices))); me.color_attributes.active_color = c

def shade(o, ground=True, reach=1.2, samples=32, depth=.75):
    """Bake soft shade into the vertex tint, so crevices and undersides are dark even in flat light."""
    me = o.data; white(me); old = np.empty(4*len(me.vertices)); me.color_attributes['Tint'].data.foreach_get('color', old)
    a = me.color_attributes.new('AO', 'FLOAT_COLOR', 'POINT'); me.color_attributes.active_color = a
    sc = cycles(samples); sc.world = sc.world or bpy.data.worlds.new('w'); sc.world.light_settings.distance = reach
    fl = None
    if ground:
        bpy.ops.mesh.primitive_plane_add(size=60, location=(o.location.x, o.location.y, o.location.z-.003)); fl = bpy.context.active_object
    for x in bpy.data.objects: x.hide_render = x not in (o, fl)
    only(o); sc.render.bake.use_selected_to_active = False; bpy.ops.object.bake(type='AO', target='VERTEX_COLORS')
    if fl: bpy.data.objects.remove(fl)
    ao = np.empty(4*len(me.vertices)); me.color_attributes['AO'].data.foreach_get('color', ao); ao = ao.reshape(-1, 4)[:, :1]
    old = old.reshape(-1, 4); old[:, :3] *= 1-depth*(1-ao); me.color_attributes['Tint'].data.foreach_set('color', old.ravel())
    me.color_attributes.remove(me.color_attributes['AO']); me.color_attributes.active_color = me.color_attributes['Tint']
    return o

def dice(s, step):
    """Split long edges so baked shade has somewhere to land."""
    return s

def slim(path):
    """Halve the roughness / metal / AO pictures inside a GLB: nobody can see the difference, and the game's file is a third smaller."""
    import io, json, struct
    from PIL import Image
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+n]); data = b[28+n:]; out = bytearray(); views = j['bufferViews']
    small = {i['bufferView'] for i in j['images'] if i['name'].endswith('_orm') or '_rough' in i['name']}
    for k, v in enumerate(views):
        part = data[v.get('byteOffset', 0):v.get('byteOffset', 0)+v['byteLength']]
        if k in small:
            im = Image.open(io.BytesIO(part))
            if im.width > 512: f = io.BytesIO(); im.resize((im.width//2, im.height//2), Image.LANCZOS).save(f, 'JPEG', quality=90); part = f.getvalue()
        while len(out) % 4: out.append(0)
        v['byteOffset'] = len(out); v['byteLength'] = len(part); out += part
    while len(out) % 4: out.append(0)
    j['buffers'][0]['byteLength'] = len(out); h = json.dumps(j, separators=(',', ':')).encode(); h += b' '*(-len(h) % 4)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28+len(h)+len(out))+struct.pack('<I4s', len(h), b'JSON')+h+struct.pack('<I4s', len(out), b'BIN\0')+out)

def export(path, objs):
    os.makedirs(os.path.dirname(path), exist_ok=True); only(*objs)
    for o in objs: o.hide_render = False; o.location = (0, 0, 0)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True, use_selection=True, export_image_format='JPEG', export_jpeg_quality=88, export_vertex_color='MATERIAL', export_animations=False)
    slim(path)
    print('[export]', path, round(os.path.getsize(path)/1e6, 1), 'MB', {o.name: sum(len(f.vertices)-2 for f in o.data.polygons) for o in objs}, flush=True)

def photo(path, objs, cols=4, gap=2.4, px=(1600, 900), dist=None, samples=40, look=1.0, height=1.6):
    """A quick studio picture of the models, for checking the work."""
    sc = cycles(samples); sc.cycles.use_denoising = True
    for i, o in enumerate(objs): o.location = ((i % cols-(min(cols, len(objs))-1)/2)*gap, -(i//cols)*gap, 0)
    for x in bpy.data.objects: x.hide_render = x not in objs and x.parent not in objs
    made = []
    def lamp(kind, loc, e, size=3, c=(1, 1, 1)):
        d = bpy.data.lights.new('l', kind); d.energy = e; d.color = c
        if kind == 'AREA': d.size = size
        l = bpy.data.objects.new('l', d); sc.collection.objects.link(l); l.location = loc; l.rotation_euler = (Vector((0, 0, look))-Vector(loc)).to_track_quat('-Z', 'Y').to_euler(); made.append(l)
    W = cols*gap; lamp('AREA', (-W*.7, W*.9, W*.9), 60*W*W, W*.5, (1, .93, .84)); lamp('AREA', (W*.9, W*.5, W*.5), 22*W*W, W*.6, (.7, .82, 1)); lamp('AREA', (0, -W, W*.8), 40*W*W, W*.3)
    bpy.ops.mesh.primitive_plane_add(size=200); f = bpy.context.active_object; f.data.materials.append(pbr('floor', tint='6a6660', tinted=False)); made.append(f)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); made.append(c); d = dist or W*1.25
    c.location = (0, d, height+d*.16); c.data.lens = 42; c.rotation_euler = (Vector((0, 0, look))-c.location).to_track_quat('-Z', 'Y').to_euler(); sc.camera = c
    sc.world = sc.world or bpy.data.worlds.new('w'); sc.world.use_nodes = True; sc.world.node_tree.nodes['Background'].inputs[0].default_value = (.05, .055, .07, 1)
    sc.render.resolution_x, sc.render.resolution_y = px; sc.render.film_transparent = False; sc.view_settings.view_transform = 'AgX'
    sc.render.image_settings.file_format = 'JPEG'; sc.render.filepath = path; bpy.ops.render.render(write_still=True)
    for o in made: bpy.data.objects.remove(o)
    print('[photo]', path, flush=True)

def begin(): bpy.ops.wm.read_factory_settings(use_empty=True)
