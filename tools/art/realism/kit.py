"""Shared helpers for the realism pass: a small mesh writer, PBR materials and card baking."""
import bpy, os, random
import numpy as np
from math import pi, cos, sin, tau
from mathutils import Vector, Matrix, noise

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
BAKE = os.environ.get('REALISM_BAKE') or os.path.join(ROOT, 'build', 'realism')
os.makedirs(BAKE, exist_ok=True)
UP = Vector((0, 0, 1))

def lin(h, a=None):
    c = tuple(((k/255+.055)/1.055)**2.4 if k > 10 else k/3294.6 for k in bytes.fromhex(h))
    return c if a is None else c+(a,)

def radial(a): return Vector((cos(a), sin(a), 0))

class Shape:
    """Collects faces with UVs, a tint per vertex and optional custom normals."""
    def __init__(self):
        self.v, self.f, self.uv, self.m, self.c, self.n, self.mats = [], [], [], [], [], [], []
    def slot(self, mat):
        if mat not in self.mats: self.mats.append(mat)
        return self.mats.index(mat)
    def vert(self, p, tint=1.0, normal=None):
        self.v.append(tuple(p))
        self.c.append(tuple(tint) if hasattr(tint, '__len__') else (tint,)*3)
        self.n.append(tuple(normal) if normal is not None else None)
        return len(self.v)-1
    def face(self, idx, uvs, mat):
        self.f.append(tuple(idx)); self.uv.extend(uvs); self.m.append(self.slot(mat))

    def tube(self, pts, radii, mat, sides=8, u=1.0, vscale=1.0, tint=1.0, cap=False, v0=0.0, bump=0.0, seed=0):
        pts = [Vector(p) for p in pts]
        t = (pts[1]-pts[0]).normalized()
        side = t.orthogonal().normalized()
        rows, dist = [], v0
        for i, p in enumerate(pts):
            d = (pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized()
            side = (side-d*side.dot(d)).normalized()
            other = d.cross(side)
            if i: dist += (p-pts[i-1]).length*vscale
            tn = tint(i/(len(pts)-1)) if callable(tint) else tint
            row = []
            for k in range(sides+1):
                a = tau*(k % sides)/sides
                q = side*cos(a)+other*sin(a)
                r = radii[i]
                if bump: r *= 1+bump*noise.noise(p*1.3+q*1.2+Vector((seed, 0, 0)))
                row.append((self.vert(p+q*r, tn, q), (u*k/sides, dist)))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for k in range(sides):
                q = [a[k], a[k+1], b[k+1], b[k]]
                self.face([x[0] for x in q], [x[1] for x in q], mat)
        if cap:
            for row, p, d in ((rows[-1], pts[-1], (pts[-1]-pts[-2]).normalized()), (rows[0], pts[0], (pts[0]-pts[1]).normalized())):
                ids = [self.vert(self.v[x[0]], 1, d) for x in row[:-1]]
                if row is rows[0]: ids = ids[::-1]
                self.face(ids, [(.5+.5*cos(tau*k/sides), .5+.5*sin(tau*k/sides)) for k in range(sides)], mat)

    def card(self, pos, up, face, w, h, mat, normal=None, tint=1.0, bend=0.0):
        """A quad hanging from pos along up. The texture's bottom edge sits on pos."""
        up = Vector(up).normalized(); face = Vector(face)
        face = (face-up*face.dot(up)).normalized()
        side = up.cross(face)
        if bend:
            mid = pos+up*h*.55+face*bend*h
            rows = [(pos, 0), (mid, .55), (pos+up*h, 1)]
        else: rows = [(pos, 0), (pos+up*h, 1)]
        ids = []
        for p, v in rows:
            for s in (-1, 1):
                n = normal(p+side*s*w*.5) if callable(normal) else (normal if normal is not None else face)
                ids.append((self.vert(p+side*s*w*.5, tint, n), (.5+s*.5, v)))
        for i in range(0, len(ids)-2, 2):
            q = [ids[i], ids[i+1], ids[i+3], ids[i+2]]
            self.face([x[0] for x in q], [x[1] for x in q], mat)

    def block(self, pos, size, mat, rot=None, bevel=.02, scale=1.0, tint=1.0):
        """A bevelled box, box-mapped in metres."""
        h = [s/2 for s in size]; b = min(bevel, min(h)*.45)
        rot = rot or Matrix.Identity(3); pos = Vector(pos)
        ou, ov = (pos.x*.731+pos.z*.377) % 1, (pos.y*.619+pos.z*.213+pos.x*.127) % 1     # so neighbours do not share the same scratches
        def add(ps, n=None):
            uvs = []
            nn = (ps[1]-ps[0]).cross(ps[2]-ps[0]).normalized()
            ax = max(range(3), key=lambda i: abs(nn[i]))
            for p in ps:
                q = [p[i] for i in range(3) if i != ax]
                uvs.append((q[0]*scale+ou, q[1]*scale+ov))
            self.face([self.vert(rot @ p+pos, tint, rot @ (nn if n is None else n[i])) for i, p in enumerate(ps)], uvs, mat)
        for ax in range(3):
            a1, a2 = (ax+1) % 3, (ax+2) % 3
            for s in (-1, 1):
                ps = []
                for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = Vector((0, 0, 0)); p[ax] = s*h[ax]; p[a1] = i*(h[a1]-b); p[a2] = j*(h[a2]-b); ps.append(p)
                add(ps if s > 0 else ps[::-1])
                if b <= 0: continue
                for t in (-1, 1):      # bevel strip between +-ax and +-a1
                    ps = []; ns = []
                    for q, j in ((0, -1), (1, -1), (1, 1), (0, 1)):
                        p = Vector((0, 0, 0)); n = Vector((0, 0, 0))
                        p[ax] = s*(h[ax]-(b if q else 0)); p[a1] = t*(h[a1]-(0 if q else b)); p[a2] = j*(h[a2]-b)
                        n[a1 if q else ax] = t if q else s
                        ps.append(p); ns.append(n)
                    if s*t < 0: ps, ns = ps[::-1], ns[::-1]
                    add(ps, ns)
        if b > 0:
            for x in (-1, 1):
                for y in (-1, 1):
                    for z in (-1, 1):
                        s = Vector((x, y, z)); ps = []; ns = []
                        for ax in range(3):
                            p = Vector([s[i]*(h[i]-(0 if i == ax else b)) for i in range(3)])
                            n = Vector((0, 0, 0)); n[ax] = s[ax]; ps.append(p); ns.append(n)
                        if x*y*z < 0: ps, ns = ps[::-1], ns[::-1]
                        add(ps, ns)

    def lathe(self, pos, prof, mat, sides=16, u=1.0, vscale=1.0, tint=1.0, sharp=35, square=False, phase=0.0):
        """Revolve (radius, height) pairs. Corners tighter than sharp degrees stay smooth."""
        pos = Vector(pos); dist = 0
        for i in range(len(prof)-1):
            (r0, z0), (r1, z1) = prof[i], prof[i+1]
            L = ((r1-r0)**2+(z1-z0)**2)**.5
            if L < 1e-6: continue
            n = Vector((z1-z0, r0-r1)).normalized()
            def nb(j):
                if not 0 <= j < len(prof)-1: return n
                a, b = prof[j], prof[j+1]
                m = Vector((b[1]-a[1], a[0]-b[0]))
                if m.length < 1e-6: return n
                m.normalize()
                return (n+m).normalized() if n.dot(m) > cos(sharp*pi/180) else n
            na, nz = nb(i-1), nb(i+1)
            for k in range(sides):
                q = []; N = []; uv = []
                for r, z, nn, kk, vv in ((r0, z0, na, k, dist), (r0, z0, na, k+1, dist), (r1, z1, nz, k+1, dist+L), (r1, z1, nz, k, dist+L)):
                    a = tau*kk/sides+phase; mid = tau*(k+.5)/sides+phase
                    q.append(pos+radial(a)*r+UP*z)
                    N.append((radial(mid if square else a)*nn.x+UP*nn.y))
                    uv.append((u*kk/sides, vv*vscale))
                if r1 < 1e-5: q.pop(); N.pop(); uv.pop()
                elif r0 < 1e-5: q.pop(1); N.pop(1); uv.pop(1)
                self.face([self.vert(p, tint, x) for p, x in zip(q, N)], uv, mat)
            dist += L

    def mesh(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.v, [], self.f)
        for m in self.mats: me.materials.append(m)
        me.polygons.foreach_set('material_index', self.m)
        me.polygons.foreach_set('use_smooth', [True]*len(self.f))
        uv = me.uv_layers.new(name='UVMap')
        uv.data.foreach_set('uv', [x for p in self.uv for x in p])
        col = me.color_attributes.new('Tint', 'FLOAT_COLOR', 'POINT')
        col.data.foreach_set('color', [x for c in self.c for x in (*c, 1)])
        me.color_attributes.active_color = col
        if any(n is not None for n in self.n):
            me.normals_split_custom_set_from_vertices([n or (0, 0, 0) for n in self.n])
        me.update()
        return me

def image(path, data=False):
    im = bpy.data.images.load(path, check_existing=True)
    im.colorspace_settings.name = 'Non-Color' if data else 'sRGB'
    return im

def scan(name, kind, size=512, gain=1.0, grey=0.0):
    """A resized copy of one of the game's own CC0 Poly Haven scans."""
    from PIL import Image
    src = f'{ROOT}/assets/textures/{name}/{name}_{kind}.jpg'
    out = f'{BAKE}/{name}_{kind}_{size}_{round(gain*100)}_{round(grey*100)}.jpg'
    a = np.asarray(Image.open(src).convert('RGB').resize((size, size), Image.LANCZOS)).astype(float)/255
    if grey: a = a*(1-grey)+a.mean(-1, keepdims=True)*grey
    if gain != 1: a = np.clip(a*gain, 0, 1)
    Image.fromarray((a*255).astype('uint8')).save(out, quality=88)
    return out

def pbr(name, color=None, nor=None, orm=None, tint='ffffff', rough=.7, metal=0.0, mask=False, emit=None, strength=1.0, nscale=1.0, tinted=True, double=False):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; p = nt.nodes['Principled BSDF']; N, L = nt.nodes.new, nt.links.new
    p.inputs['Roughness'].default_value = rough; p.inputs['Metallic'].default_value = metal
    base = None
    if color:
        tex = N('ShaderNodeTexImage'); tex.image = image(color); base = tex.outputs['Color']
        if mask:
            g = N('ShaderNodeMath'); g.operation = 'GREATER_THAN'; g.inputs[1].default_value = .4
            L(tex.outputs['Alpha'], g.inputs[0]); L(g.outputs[0], p.inputs['Alpha'])
    def mul(a, b):
        x = N('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1
        L(a, x.inputs[6])
        if isinstance(b, tuple): x.inputs[7].default_value = b
        else: L(b, x.inputs[7])
        return x.outputs[2]
    t = lin(tint, 1)
    if base is None:
        rgb = N('ShaderNodeRGB'); rgb.outputs[0].default_value = t; base = rgb.outputs[0]
        p.inputs['Base Color'].default_value = t
    elif tint != 'ffffff': base = mul(base, t)
    if tinted:
        vc = N('ShaderNodeVertexColor'); vc.layer_name = 'Tint'; base = mul(base, vc.outputs['Color'])
    if color or tinted: L(base, p.inputs['Base Color'])
    if nor:
        tex = N('ShaderNodeTexImage'); tex.image = image(nor, True); nm = N('ShaderNodeNormalMap')
        nm.inputs['Strength'].default_value = nscale
        L(tex.outputs['Color'], nm.inputs['Color']); L(nm.outputs[0], p.inputs['Normal'])
    if orm:
        tex = N('ShaderNodeTexImage'); tex.image = image(orm, True); s = N('ShaderNodeSeparateColor')
        L(tex.outputs['Color'], s.inputs[0]); L(s.outputs['Green'], p.inputs['Roughness'])
        if metal: L(s.outputs['Blue'], p.inputs['Metallic'])
    if emit:
        p.inputs['Emission Strength'].default_value = strength
        if emit.endswith(('png', 'jpg')):
            tex = N('ShaderNodeTexImage'); tex.image = image(emit); L(tex.outputs['Color'], p.inputs['Emission Color'])
        else: p.inputs['Emission Color'].default_value = lin(emit, 1)
    m.use_backface_culling = not (double or mask)
    m.diffuse_color = t
    return m

# ---------------------------------------------------------------- texture helpers
def save_map(name, a, data=False):
    from PIL import Image
    path = f'{BAKE}/{name}'
    Image.fromarray((np.clip(a, 0, 1)*255+.5).astype('uint8')).save(path, quality=90)
    return path

def fbm(h, w, cells, octaves=5, seed=0):
    """Tiling value noise, 0..1. cells is (rows, columns)."""
    r = np.random.default_rng(seed); out = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(octaves):
        cy, cx = int(cells[0]*2**o), int(cells[1]*2**o)
        if cy > h or cx > w: break
        g = r.random((cy, cx))
        y, x = np.arange(h)*cy/h, np.arange(w)*cx/w
        yi, xi = y.astype(int), x.astype(int); fy, fx = y-yi, x-xi
        fy, fx = (fy*fy*(3-2*fy))[:, None], (fx*fx*(3-2*fx))[None]
        a = g[yi][:, xi]; b = g[yi][:, (xi+1) % cx]; c = g[(yi+1) % cy][:, xi]; d = g[(yi+1) % cy][:, (xi+1) % cx]
        out += amp*((a*(1-fx)+b*fx)*(1-fy)+(c*(1-fx)+d*fx)*fy); tot += amp; amp *= .55
    return out/tot

def normal_from(h, strength):
    dx = (np.roll(h, -1, 1)-np.roll(h, 1, 1))*strength; dy = (np.roll(h, -1, 0)-np.roll(h, 1, 0))*strength
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    return n/np.linalg.norm(n, axis=-1, keepdims=True)*.5+.5

def ramp(t, stops):
    t = np.clip(t, 0, 1); xs = [s[0] for s in stops]
    cs = np.array([[k/255 for k in bytes.fromhex(s[1])] for s in stops])
    return np.stack([np.interp(t, xs, cs[:, i]) for i in range(3)], -1)

def bake_card(name, objs, w, h, px, samples=48):
    """Photograph real geometry from the front under flat light: colour + soft occlusion with alpha."""
    from PIL import Image
    path = f'{BAKE}/{name}.png'
    sc = bpy.context.scene
    keep = {o: o.hide_render for o in bpy.data.objects}
    for o in bpy.data.objects: o.hide_render = o not in objs
    cam = bpy.data.objects.new('bakecam', bpy.data.cameras.new('bakecam')); sc.collection.objects.link(cam)
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(w, h); cam.location = (0, h/2, 20)
    sc.camera = cam
    old = sc.world; sc.world = bpy.data.worlds.new('flat'); sc.world.use_nodes = True
    bg = sc.world.node_tree.nodes['Background']; bg.inputs[0].default_value = (1, 1, 1, 1); bg.inputs[1].default_value = 1
    sc.render.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.use_denoising = False
    sc.render.film_transparent = True; sc.view_settings.view_transform = 'Standard'
    big = max(w, h); sc.render.resolution_x = int(px*w/big); sc.render.resolution_y = int(px*h/big); sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)
    for o, x in keep.items(): o.hide_render = x
    bpy.data.objects.remove(cam); sc.world = old; sc.render.film_transparent = False
    # push colour out under the transparent edge so mipmaps do not grow a dark halo
    a = np.asarray(Image.open(path).convert('RGBA')).astype(float)/255
    rgb, al = a[..., :3].copy(), a[..., 3]
    known = al > .5; col = np.where(known[..., None], rgb, 0); wt = known.astype(float)
    for _ in range(48):
        s = sum(np.roll(col*wt[..., None], d, ax) for ax in (0, 1) for d in (-1, 1)); k = sum(np.roll(wt, d, ax) for ax in (0, 1) for d in (-1, 1))
        grow = (wt == 0) & (k > 0); col[grow] = s[grow]/k[grow][:, None]; wt[grow] = 1
    if known.any(): col[wt == 0] = rgb[known].mean(0)
    Image.fromarray((np.dstack([col, al])*255).astype('uint8')).save(path)
    return path

def add(name, me, loc=(0, 0, 0)):
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.location = loc
    return o
