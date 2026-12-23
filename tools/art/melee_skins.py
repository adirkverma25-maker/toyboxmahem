"""Melee skins. python3 tools/art/melee_skins.py (pip bpy) or blender -b --factory-startup -P tools/art/melee_skins.py
Blender +Y is the way the weapon points (Godot -Z), +Z is up, the grip sits at the origin. Sizes match MeleeModel."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'realism'))
from kit import *
import surfaces as S, models as K

def blade(s, rows, mat, edge=None, squash=.32):
    """Loft a bevelled blade. rows: (y, x centre, half width, half thickness, z)."""
    def ring(r):
        y, x, w, t, z = r
        return [Vector((x-w, y, z)), Vector((x-w*squash, y, z+t)), Vector((x+w*squash, y, z+t)), Vector((x+w, y, z)), Vector((x+w*squash, y, z-t)), Vector((x-w*squash, y, z-t))]
    R = [ring(r) for r in rows]
    for a, b in zip(R, R[1:]):
        for k in range(6):
            q = [a[k], b[k], b[(k+1) % 6], a[(k+1) % 6]]
            n = (q[1]-q[0]).cross(q[3]-q[0])
            if n.length < 1e-9: n = (q[2]-q[1]).cross(q[3]-q[1])
            n.normalize(); c = sum(q, Vector())/4; mid = (sum(a, Vector())+sum(b, Vector()))/12
            if n.dot(c-mid) < 0: q = q[::-1]; n = -n
            ids = [s.vert(p, 1, n) for p in q]; s.face(ids, [(p.x*6, p.y*3) for p in q], edge if edge and k in (0, 2, 3, 5) else mat)

def along(prof, y0=0): return [(r, y0+z) for r, z in prof]
def turned(s, prof, mat, sides=16, at=(0, 0, 0), u=1, vs=4):
    """A lathe lying along +Y."""
    t = Shape(); t.lathe((0, 0, 0), prof, mat, sides, u=u, vscale=vs)
    merge(s, t, Matrix.Translation(Vector(at)) @ Matrix.Rotation(-pi/2, 4, 'X'))
def merge(s, t, M):
    o = len(s.v); R = M.to_3x3().normalized()
    s.v += [tuple(M @ Vector(v)) for v in t.v]; s.c += t.c; s.n += [tuple(R @ Vector(n)) if n else None for n in t.n]
    s.f += [tuple(i+o for i in f) for f in t.f]; s.uv += t.uv; s.m += [s.slot(t.mats[i]) for i in t.m]

def wrap(s, y0, y1, r, mat, cord):
    turned(s, [(r*1.02, y0), (r, y0+.01), (r*.94, (y0+y1)/2), (r, y1-.01), (r*1.05, y1)], mat, 14)
    n = 7
    for i in range(n):
        for sg in (-1, 1):
            pts = []
            for k in range(9):
                a = sg*(k/8)*pi+(i % 2)*pi; y = y0+(y1-y0)*(i+k/8)/n*.96+.003; pts.append((cos(a)*r*1.05, y, sin(a)*r*1.05))
            s.tube(pts, [.0032]*9, cord, 5)

def run():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    K.materials(); M = K.M; out = {}
    steel = pbr('MirrorSteel', tint='dfe6ec', rough=.16, metal=.85); dark = pbr('BlueSteel', tint='1f3450', rough=.25, metal=.7)
    cyan = pbr('GlowCyan', tint='7ff4ff', emit='53e6ff', strength=2.2); warm = pbr('GlowEmber', tint='ffc27a', emit='ff8a2b', strength=2.4); cold = pbr('GlowIce', tint='bfe0ff', emit='6aa8ff', strength=2.4)
    koi = pbr('KoiOrange', tint='f0581c', rough=.3); white = pbr('KoiWhite', tint='f7f1e6', rough=.32); ink = pbr('KoiInk', tint='15202c', rough=.35)
    amethyst = pbr('GlowAmethyst', tint='8b4fe0', rough=.08, emit='6a22d6', strength=.75); pale = pbr('PaleQuartz', tint='e6d6ff', rough=.12); basalt = pbr('Basalt', scan('rock_04', 'diff', gain=.75, grey=.9), scan('rock_04', 'nor'), scan('rock_04', 'rough'), tint='6f6a78')
    leather = pbr('Leather', scan('fine_grained_wood', 'diff', grey=.6), scan('fine_grained_wood', 'nor'), tint='8a5a3c', rough=.8)
    # ---- Koi Current (sword): a gentle curve, cyan waterline, two koi round the guard
    s = Shape(); n = 14
    curve = lambda y: .10*((y-.05)/.72)**2
    rows = [(.05+.62*i/n, curve(.05+.62*i/n), .034-.006*i/n, .0085-.002*i/n, 0) for i in range(n+1)]+[(.72, curve(.72)+.004, .02, .005, 0), (.775, curve(.775)+.022, .001, .0008, 0)]
    blade(s, rows, dark, steel)
    s.tube([(curve(y)-.004, y, .0085) for y in [.08+.6*i/12 for i in range(13)]], [.0022]*13, cyan, 5); s.tube([(curve(y)-.004, y, -.0085) for y in [.08+.6*i/12 for i in range(13)]], [.0022]*13, cyan, 5)
    wrap(s, -.135, .03, .024, M['indigo'], white)
    turned(s, [(0, -.165), (.022, -.163), (.029, -.152), (.027, -.138), (.024, -.133)], M['brass'], 16); turned(s, [(.03, .03), (.038, .033), (.038, .043), (.03, .046)], M['brass'], 20)
    for sd in (-1, 1):                       # each fish curls half way round
        pts, rad = [], []
        for i in range(13):
            t = i/12; a = pi*(.05+.95*t)+(pi if sd > 0 else 0); r = .066-.008*t; pts.append((cos(a)*r, .040+.010*sin(t*pi*2), sin(a)*r)); rad.append(.0165*sin(pi*min(1, .10+t*.95))**.7+.002)
        body = Shape(); body.tube(pts, rad, koi if sd > 0 else white, 10); merge(s, body, Matrix())
        for k in (3, 6, 8): s.lathe(Vector(pts[k])+Vector((0, .012, 0)), [(0, -.005), (.009, 0), (0, .006)], white if sd > 0 else koi, 8)
        e = Vector(pts[-1]); d = (Vector(pts[-1])-Vector(pts[-2])).normalized()
        for f in (-.5, .5): blade_fin(s, e, d, f, koi if sd > 0 else white)
        h = Vector(pts[1]); s.lathe(h+Vector((0, .013, .004)), [(0, -.002), (.0028, 0), (0, .003)], ink, 6)
    for i in range(5): s.tube([(0, -.165, 0), (.006*(i-2), -.185, -.01), (.009*(i-2), -.215, -.05-.004*(i % 2))], [.003, .0028, .0016], M['madder'], 5)
    out['koi'] = s
    # ---- Lantern Pike (spear)
    s = Shape()
    turned(s, [(.021, -.17), (.0215, .3), (.0205, 1.0)], M['lacquer'], 14, vs=1)
    for y in (-.17, -.02, .34, .70, .93): turned(s, [(.022, y), (.028, y+.004), (.028, y+.022), (.022, y+.026)], M['brass'], 16)
    turned(s, [(0, -.225), (.012, -.215), (.03, -.19), (.022, -.17)], M['brass'], 12)
    wrap(s, -.10, .10, .0225, leather, M['indigo'])
    turned(s, [(.02, .98), (.034, 1.0), (.03, 1.035), (.016, 1.06)], M['brass'], 16)
    blade(s, [(1.04, 0, .012, .008, 0), (1.09, 0, .05, .011, 0), (1.14, 0, .046, .010, 0), (1.22, 0, .028, .008, 0), (1.32, 0, .0008, .0006, 0)], steel, steel, .2)
    for sd in (-1, 1): blade(s, [(1.02, sd*.02, .010, .007, 0), (1.045, sd*.062, .012, .006, 0), (1.09, sd*.088, .009, .005, 0), (1.14, sd*.092, .0008, .0006, 0)], M['brass'], None, .3)
    s.tube([(0, .955, -.02), (0, .962, -.05), (0, .955, -.058)], [.004]*3, M['iron'], 6)
    out['lanternPike'] = s
    l = Shape(); t = Shape(); K.chochin(t, (0, 0, -.57)); merge(l, t, Matrix.Scale(.16, 4)); out['lanternPike_sway'] = l       # pivots at its hook
    # ---- Geode (pickaxe)
    s = Shape(); turned(s, [(.021, -.10), (.0225, -.06), (.019, .2), (.021, .50)], M['darkwood'], 12, vs=2); wrap(s, -.09, .10, .0225, leather, M['iron'])
    turned(s, [(0, -.125), (.02, -.12), (.028, -.108), (.022, -.095)], M['iron'], 10)
    r = random.Random(5)
    for i in range(9): s.block((r.uniform(-.012, .012), .53+r.uniform(-.03, .03), r.uniform(-.035, .035)), (r.uniform(.05, .066), r.uniform(.05, .07), r.uniform(.045, .06)), basalt, Matrix.Rotation(r.uniform(-.5, .5), 3, 'X') @ Matrix.Rotation(r.uniform(-.4, .4), 3, 'Y'), bevel=.009, scale=6)
    def crystal(base, tip, w, mat):
        a, b = Vector(base), Vector(tip); d = (b-a); q = d.to_track_quat('Z', 'Y').to_matrix().to_4x4(); c = Shape(); L = d.length
        c.lathe((0, 0, 0), [(w*.85, 0), (w, L*.12), (w*.8, L*.72), (0, L)], mat, 6, sharp=5, square=True); merge(s, c, Matrix.Translation(a) @ q)
    crystal((0, .53, .03), (0, .50, .265), .030, amethyst); crystal((.014, .545, .03), (.03, .56, .15), .016, pale); crystal((-.016, .515, .03), (-.034, .49, .14), .015, amethyst); crystal((.004, .565, .02), (.006, .61, .11), .014, pale)
    crystal((0, .53, -.03), (0, .515, -.175), .032, amethyst); crystal((.018, .54, -.03), (.05, .555, -.12), .017, pale); crystal((-.018, .52, -.03), (-.05, .50, -.115), .016, amethyst)
    out['geode'] = s
    g = Shape()
    for i in range(6):
        a = tau*i/6; c = Shape(); L = .028+.008*(i % 3); c.lathe((0, 0, -L/2), [(0, 0), (.007, L*.4), (0, L)], amethyst if i % 2 else pale, 5, sharp=5, square=True); merge(g, c, Matrix.Translation((cos(a)*.075, 0, sin(a)*.075)) @ Matrix.Rotation(i*1.3, 4, 'X'))
    out['geode_spin'] = g
    # ---- Rosette (riot shield): leaded sun window in a black iron frame
    s = Shape(); W, H, cz, y = .25, .38, .08, .06
    glass = {}
    for nme, hx in (('Sun', 'ffc42e'), ('Rose', 'e8324f'), ('Sky', '2f8fe8'), ('Leaf', '29b07a'), ('Violet', '7d4be0')):
        m = pbr('Glass'+nme, tint=hx, rough=.08, tinted=False, double=True, emit=hx, strength=.18); m.node_tree.nodes['Principled BSDF'].inputs['Alpha'].default_value = .62; glass[nme] = m
    def edge(a):                              # rounded-rectangle outline
        c, d = cos(a), sin(a); k = 1/max((abs(c/W)**5+abs(d/H)**5)**.2, 1e-6); return Vector((c*k, y, cz+d*k))
    N = 24; ctr = Vector((0, y, cz)); names = ['Sun', 'Rose', 'Sky', 'Leaf', 'Violet', 'Rose', 'Sky', 'Sun']
    rad = lambda a, r: ctr+Vector((cos(a)*r, 0, sin(a)*r))
    def pane(ps, m): s.face([s.vert(p, 1, (0, 1, 0)) for p in ps], [(p.x, p.z) for p in ps], glass[m])
    lead = lambda a, b, w=.0055: s.tube([a, b], [w, w], M['iron'], 6)
    for i in range(N):
        a0, a1 = tau*i/N, tau*(i+1)/N
        pane([ctr, rad(a0, .062), rad(a1, .062)], 'Sun')
        pane([rad(a0, .062), rad(a0, .155), rad(a1, .155), rad(a1, .062)], names[(i//2) % 8] if i//2 % 2 else 'Sun')
        e0, e1 = edge(a0), edge(a1); pane([rad(a0, .155), e0, e1, rad(a1, .155)], ['Sky', 'Violet', 'Leaf'][(i//2) % 3])
        for q in (.062, .155): lead(rad(a0, q), rad(a1, q))
        if i % 2 == 0: lead(rad(a0, .062), edge(a0))
        s.tube([e0, e1], [.017, .017], M['iron'], 8)
        if i % 3 == 0: s.lathe(e0+Vector((0, .012, 0)), [(0, -.004), (.008, 0), (0, .006)], M['brass'], 8)
    turned(s, [(.03, y-.006), (.034, y), (.022, y+.014), (0, y+.018)], M['brass'], 20, at=(0, 0, cz))
    s.block((0, .02, 0), (.045, .05, .15), leather, bevel=.012, scale=5); s.block((0, .032, .15), (.3, .022, .045), leather, bevel=.008, scale=5)
    for x in (-.12, .12): s.tube([(x, .035, .15), (x*1.7, .055, .15)], [.008]*2, M['iron'], 6)
    out['rosette'] = s
    # ---- Comet Twins (Twin Tacks)
    for nme, sx, gl, met in (('comets_L', -.07, warm, M['brass']), ('comets_R', .07, cold, steel)):
        s = Shape(); k = 1 if sx > 0 else -1; cv = lambda y: k*.055*((y-.04)/.45)**2
        wrap(s, -.10, .02, .021, M['darkwood'] if k < 0 else M['indigo'], met); turned(s, [(0, -.13), (.018, -.126), (.026, -.112), (.02, -.098)], met, 12)
        blade(s, [(.035+.36*i/10, cv(.035+.36*i/10), .026-.004*i/10, .0075, 0) for i in range(11)]+[(.45, cv(.45)+k*.004, .013, .005, 0), (.505, cv(.505)+k*.012, .0008, .0006, 0)], met if k < 0 else dark, steel)
        for z in (.0078, -.0078): s.tube([(cv(y), y, z) for y in [.05+.36*i/8 for i in range(9)]], [.0055-.0005*i for i in range(9)], gl, 6)
        for i in range(5):                    # star guard
            a = tau*i/5+pi/2; d = Vector((cos(a), 0, sin(a))); c = Shape(); c.lathe((0, 0, 0), [(.016, 0), (.012, .02), (0, .05)], gl if i == 0 else met, 5, sharp=5, square=True); merge(s, c, Matrix.Translation((0, .026, 0)) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4())
        turned(s, [(0, .012), (.02, .014), (.024, .026), (.02, .038), (.012, .04)], met, 14); out[nme] = s
    objs = [add(n, s.mesh(n), (i*.8, 0, 0)) for i, (n, s) in enumerate(out.items())]
    for o in objs: o.data.calc_loop_triangles(); print(o.name, len(o.data.loop_triangles))
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    os.makedirs(f'{ROOT}/assets/melee', exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=f'{ROOT}/assets/melee/skins.glb', export_format='GLB', export_yup=True, use_selection=True, export_vertex_color='MATERIAL', export_animations=False)
    return objs

def blade_fin(s, e, d, f, mat):
    side = Vector((0, 1, 0)); tip = e+d*.026+side*f*.03
    ids = [s.vert(p, 1, None) for p in (e-side*.004*f, e+d*.012+side*f*.004, tip)]; s.face(ids, [(0, 0)]*3, mat); s.face([s.vert(s.v[i], 1, None) for i in ids[::-1]], [(0, 0)]*3, mat)

if __name__ == '__main__': run()
