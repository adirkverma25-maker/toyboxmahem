"""First Snow: the Lamplighter, its lanterns and everything on the sill and in the attic.
python3 tools/art/story/snow.py [--photo=<folder>]"""
from skit import *
import mats as T

R = random.Random(2412)

def flame_shape(s, p, h, mat, r=.24):
    s.lathe(p, [(0, 0), (r*.55*h, .06*h), (r*h, .24*h), (r*.92*h, .40*h), (r*.55*h, .64*h), (r*.18*h, .87*h), (0, h)], mat, 14, sharp=70, vscale=1/(1.12*h))

def gown(name, rows, folds, seed, pins, frames, bodies, cols=112, lev=52, hem=.0, wind=(0, 0, 0), keep=.10):
    """Hang a gathered tube of cloth from its top row over a body and let it fall, then tear the hem."""
    vs, fs = [], []
    for j in range(lev+1):
        t = j/lev; k = t*(len(rows)-1); i = min(int(k), len(rows)-2); r0, z0 = rows[i]; r1, z1 = rows[i+1]; r, z = r0+(r1-r0)*(k-i), z0+(z1-z0)*(k-i)
        for c in range(cols):
            a = tau*c/cols; g = .11*t**.6*cos(folds*a+1.7*sin(2*a+seed))+.05*t*cos((folds*2+1)*a+seed); q = radial(a)*r*(1+g); vs.append((q.x, q.y*.86, z))
    for j in range(lev):
        for c in range(cols): fs.append((j*cols+c, j*cols+(c+1) % cols, (j+1)*cols+(c+1) % cols, (j+1)*cols+c))
    me = bpy.data.meshes.new(name); me.from_pydata(vs, [], [f[::-1] for f in fs]); me.update(); o = add(name, me)
    vg = o.vertex_groups.new(name='pin')
    for j in range(pins): vg.add(list(range(j*cols, (j+1)*cols)), 1.0 if j < pins-1 else .6, 'REPLACE')
    for j in range(pins, lev+1): vg.add(list(range(j*cols, (j+1)*cols)), keep*(.4+.6*j/lev), 'REPLACE')      # stiff old cloth: it half remembers its cut
    hard = []
    for p, r in bodies:
        s = Shape(); ball(s, p, r, None or bpy.data.materials.new('b'), seg=14); b = add('body', s.mesh('body')); only(b); b.modifiers.new('c', 'COLLISION'); b.collision.thickness_outer = .02; hard.append(b)
    if any(wind):
        w = bpy.data.objects.new('wind', None); bpy.context.scene.collection.objects.link(w); only(w); bpy.ops.object.forcefield_toggle(); w.field.type = 'WIND'; w.field.strength = Vector(wind).length*400; w.field.noise = 2.5; w.field.seed = seed; w.rotation_euler = Vector(wind).to_track_quat('Z', 'Y').to_euler(); hard.append(w)
    only(o); m = o.modifiers.new('cloth', 'CLOTH'); st = m.settings; st.vertex_group_mass = 'pin'; st.quality = 7; st.mass = .35; st.tension_stiffness = 18; st.compression_stiffness = 14; st.shear_stiffness = 6; st.bending_stiffness = .6; st.air_damping = 2.2
    m.collision_settings.use_self_collision = False; m.collision_settings.distance_min = .02; sc = bpy.context.scene; sc.frame_start = 1; m.point_cache.frame_end = frames
    for f in range(1, frames+1): sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); out = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); sc.frame_set(1); bpy.data.objects.remove(o)
    for h in hard: bpy.data.objects.remove(h)
    # tears: long notches run up from the hem
    tear = [0.0]*cols; r = random.Random(seed)
    for k in range(int(cols*.24)):
        c = r.randrange(cols); d = r.uniform(.06, 1)**2*hem
        for w in range(-2, 3): tear[(c+w) % cols] = max(tear[(c+w) % cols], d*(1-abs(w)/3.2))
    bm = bmesh.new(); bm.from_mesh(out); bm.faces.ensure_lookup_table()
    gone = [f for i, f in enumerate(bm.faces) if (i//cols)/lev > 1-tear[i % cols]-.02*r.random()]
    bmesh.ops.delete(bm, geom=gone, context='FACES'); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    top = max(v.co.z for v in bm.verts); edge = [v for v in bm.verts if v.is_boundary and v.co.z < top-.2]; go = []
    for v in edge:
        q = [e.other_vert(v).co for e in v.link_edges]; go.append(v.co.lerp(sum(q, Vector())/len(q), r.uniform(0, .95))+Vector((r.uniform(-.01, .01), r.uniform(-.01, .01), r.uniform(-.03, .015))))
    for v, c in zip(edge, go): v.co = c
    bm.to_mesh(out); bm.free()
    uv = out.uv_layers.new(name='UVMap').data
    for p in out.polygons:
        i0 = [out.vertices[v].co for v in p.vertices]; ang = [atan2(q.y, q.x)/tau for q in i0]
        for li, q, a in zip(p.loop_indices, i0, ang): uv[li].uv = ((a+1 if a < -.25 and max(ang) > .25 else a)*5, q.z*.9)
        p.use_smooth = True
    white(out); return out

def lamplighter(M):
    soot = brim = None; X = bpy.data.materials.new('x'); burnt, ash, bone, ember = hexes('120e0f', '3a2f2b', '8d7a62', '6b2a12')
    # arms and ribs: charred, dry, bound at the joints
    s = Shape(); A = lambda p, r, k=12: s.tube(p, r, X, k, cap=True)
    A([(0, -.05, 1.2), (0, -.10, 1.9), (0, -.05, 2.5), (0, 0, 2.86)], [.16, .22, .26, .13], 14)
    grip = Vector((1.42, 1.20, 1.95))
    for side, pts in ((1, [(.35, 0, 2.62), (.82, .02, 2.60), (1.22, .30, 1.98), (1.42, 1.02, 1.93)]), (-1, [(-.35, 0, 2.62), (-.84, .02, 2.58), (-1.38, .38, 2.12), (-1.62, 1.15, 2.42)])):
        pts = [Vector(p) for p in pts]; A(pts, [.17, .15, .095, .06]); ball(s, pts[1], (.20, .19, .18), X, seg=10); ball(s, pts[2], .125, X, seg=10); ball(s, pts[3], (.10, .12, .07), X, seg=10)
        A([pts[1], pts[1].lerp(pts[2], .5)+Vector((side*.05, -.07, .02)), pts[2]], [.07, .08, .05], 9); A([pts[2], pts[2].lerp(pts[3], .5)+UP*-.05, pts[3]], [.05, .05, .035], 9)
        f = (pts[3]-pts[2]).normalized(); sd = f.cross(UP).normalized(); up = sd.cross(f)
        for k in range(5):
            b = pts[3]+f*.07+sd*(k-1.5)*.055 if k < 4 else pts[3]-sd*.09
            if side > 0: c = [b, b+f*.13+up*.05, b+f*.17-up*.07, b+f*.06-up*.14] if k < 4 else [b, b+f*.06-up*.09, b+f*.13-up*.13]     # closed on the pole
            else: q = (f*(1.0 if k < 4 else .55)+sd*(k-1.5)*.20*(1 if k < 4 else 0)+(-sd*.8 if k == 4 else Vector())).normalized(); c = [b, b+q*.20+up*.09, b+q*.40+up*.06, b+q*.56-up*.08]
            A(c, [.034, .030, .022, .006][:len(c)] if len(c) == 4 else [.036, .03, .012], 8)
            for q in c[1:-1]: ball(s, q, .036, X, seg=6)
    def char(p, n):
        big = noise3(p, 5, 60); grain = noise3(p*np.array([1, 1, .25]), 34, 61); cr = np.exp(-(noise3(p, 13, 62, 2)/.05)**2); f = noise3(p, 40, 63)
        col = mix(np.tile(burnt, (len(p), 1)), ash, .5+.8*big+.5*grain); col = mix(col, bone, np.clip(grain*1.5+f-.35, 0, .55)); col = mix(col, ember, .55*cr*np.clip(big*2+.3, 0, 1))
        return .008*big+.006*grain-.011*cr+.002*f, col, .72+.2*f, np.zeros(len(p))
    body = sculpt('LampArms', s, char, .011, 9000, 1024, 3)
    # the cloak: a long gown, then a torn mantle on top
    torso = [((0, -.05, 2.42), (.62, .44, .40)), ((0, -.10, 1.75), (.46, .40, .75)), ((.80, .02, 2.58), (.21, .20, .19)), ((-.80, .02, 2.58), (.21, .20, .19))]
    g1 = gown('gown', [(.40, 2.86), (.72, 2.60), (.80, 2.2), (.98, 1.2), (1.35, 0), (1.62, -1.0)], 9, 5, 3, 64, torso, 120, 62, .34, (0, -.55, .1)); g1.materials.append(M['cloak'])
    g2 = gown('mantle', [(.37, 2.98), (.66, 2.82), (1.08, 2.60), (1.22, 2.25), (1.30, 1.72)], 11, 8, 3, 54, [(p, Vector(r)*1.10) for p, r in torso], 120, 34, .50, (0, -.5, .1)); g2.materials.append(M['mantle'])
    # head: a street lantern with the wick still burning
    s = Shape(); B, I = M['brass'], M['iron']; z = 2.86; H = lambda p, m=B, k=6, **q: s.lathe((0, 0, z), p, m, k, sharp=5, square=True, u=2, vscale=2, phase=pi/6, **q)
    s.lathe((0, 0, z-.10), [(.30, -.10), (.36, -.04), (.33, .03), (.20, .06), (.18, .11), (.30, .15)], B, 28, u=3, vscale=2)
    H([(0, .02), (.40, .02), (.47, .06), (.47, .10), (.40, .14), (.36, .15)]); s.lathe((0, 0, z), [(.375, .15), (.475, .80)], M['pane'], 6, sharp=5, square=True, u=6, vscale=1.52, phase=pi/6)
    for k in range(6):
        a = pi/6+k*tau/6; q = radial(a); bar(s, q*.385+UP*(z+.12), q*.49+UP*(z+.83), .042, B); ball(s, q*.50+UP*(z+.86), .042, B, seg=7)
        b = radial(a+pi/6); bar(s, b*.345+UP*(z+.15), b*.425+UP*(z+.81), .014, I); s.tube([q*.40+UP*(z+.42), radial(a+tau/6)*.40+UP*(z+.42)], [.010]*2, I, 6)
        s.tube([q*.50+UP*(z+.84), q*.62+UP*(z+.88), q*.66+UP*(z+.98), q*.60+UP*(z+1.03)], [.02, .017, .014, .006], B, 7)
    H([(.49, .80), (.60, .84), (.60, .89), (.46, .95), (.30, 1.12), (.24, 1.16)], M['copper']); H([(.24, 1.16), (.28, 1.18), (.28, 1.30), (.24, 1.32)], I); H([(.33, 1.32), (.30, 1.36), (.14, 1.50), (.05, 1.56)], M['copper'])
    s.lathe((0, 0, z), [(.05, 1.55), (.075, 1.59), (.04, 1.64), (.02, 1.72), (0, 1.86)], B, 14, u=1, vscale=2); flame_shape(s, (0, 0, z+.16), .52, M['flame'])
    s.lathe((0, -.04, 2.70), [(.60, -.05), (.64, -.02), (.62, .03), (.46, .10), (.33, .15)], M['copper'], 36, u=4, vscale=2)       # the yoke
    for k in range(10): a = k*tau/10; ball(s, Vector((0, -.04, 2.70))+radial(a)*.635+UP*.0, .026, I, seg=6)
    for sd in (-1, 1):                    # chains across the chest, a row of dead lamps on them
        c = [Vector((sd*.58, .22, 2.62)).lerp(Vector((-sd*.30, .62, 1.55)), i/18)+Vector((0, .16*sin(pi*i/18), -.18*sin(pi*i/18))) for i in range(19)]
        for i, (a, b) in enumerate(zip(c, c[1:])):
            t = Shape(); ring = [radial(tau*k/10)*.036 for k in range(11)]; t.tube([Vector((q.x, q.y*1.0, 0)) for q in ring], [.010]*11, I, 6); d = (b-a); merge(s, t, at((a+b)/2, (d.to_track_quat('X', 'Z').to_matrix() @ rx(pi/2*(i % 2)))) @ Matrix.Diagonal((1.35, .8, 1, 1)))
        for i in (5, 9, 13): small_lamp(s, c[i]+Vector((0, .05, -.16)), .5, M, False)
    # the pole, hook and snuffer bell
    p0 = Vector((1.44, 1.24, -.95)); p1 = Vector((1.40, 1.14, 4.55)); d = (p1-p0).normalized(); turned(s, p0, p1, [(0, 0), (.02, .02), (.045, .10), (.036, .14), (.034, 3.0), (.030, 5.36), (.05, 5.40), (.05, 5.50), (.03, 5.54)], M['pole'], 12, u=1, vs=.7)
    for h in (1.2, 2.4, 3.4, 4.3): turned(s, p0+d*h, p1, [(.034, 0), (.05, .01), (.05, .07), (.034, .08)], B, 14)
    hook = [p1+Vector((0, .30*sin(t)*1.15*(1 if t < pi else .7)+0, .30-.30*cos(t))) for t in [i*.33 for i in range(14)]]; s.tube(hook, [.032]*12+[.022, .006], I, 9, cap=True)
    e = hook[8]; s.tube([e, e+UP*-.16], [.008]*2, I, 5); s.lathe(e+UP*-.50, [(.0, .34), (.03, .33), (.05, .26), (.10, .12), (.155, .02), (.165, 0), (.145, .005), (.04, .24)], B, 20, u=2, vscale=2)
    head = shade(add('head', s.mesh('head')), False, .5, 20, .8)
    for o in ((c1 := add('g1', g1)), (c2 := add('g2', g2))): shade(o, False, .7, 24, .8)
    only(head, c1, c2, body); bpy.ops.object.join(); body.name = body.data.name = 'Lamplighter'; body.data.validate(); return body

def small_lamp(s, p, k, M, lit=True):
    """A hand lantern, pivot at its middle."""
    p = Vector(p); L = lambda pr, m, n=8, **q: s.lathe(p, [(r*k, z*k) for r, z in pr], m, n, u=2, vscale=2/k, **q); B = M['brass']
    L([(0, -.36), (.24, -.36), (.27, -.33), (.27, -.27), (.20, -.23)], B, 16); L([(.19, -.23), (.23, -.05), (.19, .17)], M['pane'] if lit else M['deadglass'], 16, sharp=50); L([(.21, .16), (.27, .19), (.27, .23), (.17, .31), (.08, .36), (.08, .42), (.11, .43), (.0, .48)], M['copper'], 16)
    for i in range(4): q = radial(i*tau/4+.4)*k; s.tube([p+q*.235+UP*k*-.26, p+q*.265+UP*k*-.04, p+q*.24+UP*k*.19], [.014*k]*3, B, 6)
    for z in (-.12, .06): s.tube([p+radial(tau*i/16)*k*(.252)+UP*k*z for i in range(17)], [.009*k]*17, B, 5)
    s.tube([p+Vector((k*.24*cos(t), 0, k*(.22+.42*sin(t)))) for t in [pi*i/12 for i in range(13)]], [.012*k]*13, M['iron'], 6)

def nutcracker(M):
    s = Shape(); W, N, V, F, G, K = M['red'], M['navy'], M['ivory'], M['skin'], M['gold'], M['black']; BL = lambda p, z, r=None, b=.03, m=W: s.block(p, z, m, r, bevel=b, scale=1.2)
    s.lathe((0, 0, 0), [(0, 0), (.50, 0), (.53, .03), (.53, .10), (.49, .13), (.46, .20), (0, .20)], M['walnut'], 40, u=4, vscale=1.5); s.lathe((0, 0, 0), [(.535, .055), (.545, .065), (.535, .075)], G, 40)
    for sd in (-1, 1):
        x = sd*.185; s.lathe((x, 0, .20), [(.0, .0), (.145, .0), (.150, .03), (.135, .10), (.125, .30), (.14, .42), (.150, .44), (.135, .46)], K, 22, u=1.5, vscale=1.5); s.block((x, .13, .255), (.20, .30, .11), K, bevel=.05, scale=1); ball(s, (x, .27, .25), (.10, .09, .065), K, seg=9)      # boots
        s.lathe((x, 0, .20), [(.152, .43), (.160, .445), (.152, .46)], G, 22); s.lathe((x, 0, .66), [(.125, 0), (.118, .10), (.135, .34), (.155, .46)], V, 22, u=1.5, vscale=1.5); s.block((x+sd*.128, 0, .88), (.012, .055, .44), G, bevel=.004)
    # coat, belt, tails
    s.lathe((0, 0, 1.08), [(.0, 0), (.36, 0), (.385, .03), (.35, .13), (.325, .28), (.345, .48), (.385, .66), (.375, .74), (.26, .82), (.16, .85)], W, 36, u=3, vscale=1.5)
    s.lathe((0, 0, 1.08), [(.352, .165), (.372, .175), (.366, .265), (.342, .275)], K, 36, u=3, vscale=1.5); s.block((0, .362, 1.30), (.17, .035, .13), G, bevel=.012); s.block((0, .378, 1.30), (.10, .012, .07), K, bevel=.003); s.lathe((0, 0, 1.08), [(.362, .0), (.394, .015), (.394, .045), (.375, .06)], G, 36)
    for sd in (-1, 1):
        s.block((sd*.17, -.33, .96), (.27, .06, .46), W, rx(.10), bevel=.025, scale=1.2); s.block((sd*.055, -.365, .97), (.018, .022, .44), G, rx(.10), bevel=.005)
        for k in range(4): z = 1.45+k*.095; ball(s, (sd*.095, .345+.010*k, z), (.026, .022, .026), G, seg=8); s.tube([(0, .357+.010*k, z), (sd*.05, .357+.010*k, z+.006), (sd*.17, .325+.010*k, z)], [.009, .008, .006], G, 6)
        # arms hang stiff, hands closed, epaulettes with a bullion fringe
        x = sd*.475; s.tube([(sd*.36, 0, 1.76), (x, 0, 1.73), (x+sd*.015, .0, 1.45), (x, .035, 1.13)], [.12, .115, .098, .092], W, 18, u=2, vscale=1.5, cap=True); s.tube([(x, .035, 1.19), (x, .037, 1.12)], [.112, .108], K, 18, cap=True); s.tube([(x, .035, 1.195), (x, .035, 1.18)], [.118]*2, G, 18, cap=True); ball(s, (x, .05, 1.05), (.078, .092, .092), F, seg=10)
        for k in range(4): s.tube([(x-.05+k*.033, .10, 1.09), (x-.05+k*.033, .148, 1.055), (x-.05+k*.033, .115, 1.0)], [.021, .023, .019], F, 7, cap=True)
        ball(s, (sd*.42, 0, 1.835), (.165, .155, .040), G, seg=12)
        for k in range(16): a = -pi*.62+k*pi*1.24/15; q = Vector((sd*(.42+cos(a)*.155), sin(a)*.148, 1.83)); s.tube([q, q+Vector((sd*cos(a)*.022, sin(a)*.02, -.065)), q+Vector((sd*cos(a)*.024, sin(a)*.022, -.13))], [.013, .015, .010], G, 6)
    s.tube([(.30, .27, 1.86), (.05, .40, 1.62), (-.24, .33, 1.36)], [.03]*3, V, 6); s.tube([(-.26, .30, 1.84), (-.02, .405, 1.60), (.24, .33, 1.36)], [.03]*3, V, 6)      # crossed belts
    # head: carved face, the jaw block, moustache and a combed beard
    z = 2.12; s.lathe((0, 0, z), [(.10, -.20), (.225, -.15), (.262, -.05), (.268, .12), (.262, .26), (.25, .30)], F, 32, u=2, vscale=1.5); s.lathe((0, 0, 1.90), [(.20, 0), (.225, .03), (.20, .07)], G, 28)
    s.block((0, .205, z-.085), (.27, .16, .155), F, bevel=.02); s.block((0, .286, z-.010), (.235, .012, .045), M['mouth'], bevel=.002); s.block((0, .292, z-.045), (.30, .02, .018), M['mouth'], bevel=.004)
    for r0, zz in ((0, .012), (1, -.024)):
        for k in range(6): s.block((-.0875+k*.035, .291, z+zz), (.031, .022, .031), V, bevel=.006)
    ball(s, (0, .305, z+.105), (.040, .065, .045), F, seg=12); s.tube([(0, .255, z+.20), (0, .285, z+.13)], [.024, .032], F, 9)
    for sd in (-1, 1):
        ball(s, (sd*.098, .245, z+.165), (.054, .030, .046), V, seg=12); ball(s, (sd*.092, .268, z+.160), (.026, .014, .028), M['eye'], seg=10); ball(s, (sd*.088, .280, z+.160), (.012, .008, .014), K, seg=8)
        s.tube([(sd*.035, .285, z+.215), (sd*.10, .285, z+.250), (sd*.165, .235, z+.222)], [.013, .020, .009], K, 8, cap=True); s.tube([(sd*.045, .27, z+.128), (sd*.10, .272, z+.118), (sd*.152, .24, z+.14)], [.008, .010, .006], F, 7)
        ball(s, (sd*.165, .205, z+.075), (.045, .022, .040), M['cheek'], seg=9); ball(s, (sd*.268, .0, z+.09), (.028, .045, .065), F, seg=9)
        for k in range(5): s.tube([(sd*.012, .318, z+.055-k*.004), (sd*.08, .335-.004*k, z+.052-k*.011), (sd*.165, .295-.006*k, z+.045-k*.006), (sd*.225, .235, z+.085+.004*k)], [.012, .017, .012, .003], M['beard'], 6)
    for k in range(34):         # beard, two rows
        a = -1.22+2.44*(k % 17)/16; o = k//17; r = .245+.018*o; q = Vector((sin(a)*r, cos(a)*r*1.02+.03, z-.12+.03*o)); L = (.30-.10*abs(a))*(1-.25*o); w = R.uniform(-.03, .03)
        s.tube([q, q+Vector((sin(a)*.05+w, cos(a)*.055, -L*.45)), q+Vector((w*1.6, cos(a)*.03, -L))], [.024, .024, .004], M['beard'], 7)
    for k in range(15): a = pi*.60+k*pi*.8/14; q = Vector((sin(a+pi/2-pi/2)*0, 0, 0))+Vector((cos(a+pi/2)*.25, sin(a+pi/2)*.25, z+.20)); s.tube([q, q*1.0+Vector((q.x*.22, q.y*.22, -.24)), q+Vector((q.x*.05, q.y*.05, -.42))], [.036, .036, .006], M['beard'], 7)
    s.block((0, -.30, z-.10), (.13, .035, .62), M['walnut'], rx(-.16), bevel=.012); ball(s, (0, -.37, z-.42), (.06, .035, .05), M['walnut'], seg=9)          # the lever
    # shako
    h = z+.27; s.lathe((0, 0, h), [(.262, 0), (.272, .02), (.255, .10), (.262, .34), (.292, .50), (.30, .52), (.285, .545), (0, .55)], K, 36, u=3, vscale=1.5); s.lathe((0, 0, h), [(.268, .0), (.284, .012), (.284, .05), (.268, .062)], G, 36); s.lathe((0, 0, h), [(.292, .47), (.306, .48), (.306, .515), (.296, .525)], G, 36)
    pk = Shape(); ball(pk, (0, 0, 0), (.225, .13, .022), K, seg=14); merge(s, pk, at((0, .235, h+.0), rx(-.28)))
    t = Shape(); t.lathe((0, 0, 0), [(0, .028), (.05, .024), (.085, .008), (.095, 0)], G, 16); merge(s, t, at((0, .258, h+.27), rx(-pi/2)))
    for k in range(8): a = k*tau/8; s.tube([(cos(a)*.07, .27, h+.27+sin(a)*.07), (cos(a)*.13, .262, h+.27+sin(a)*.13)], [.014, .003], G, 6)
    c = [Vector((cos(t)*.285, sin(t)*.285, h+.44-.13*sin((t-.2)/(pi-.4)*pi))) for t in [.2+(pi-.4)*i/16 for i in range(17)]]; s.tube(c, [.012]*17, G, 7)
    s.lathe((0, .20, h+.5), [(0, 0), (.035, .02), (.03, .08), (.055, .14), (.068, .24), (.045, .34), (0, .40)], W, 14, u=2, vscale=2, sharp=60)
    return s

def candle(M):
    s = Shape(); s.lathe((0, 0, 0), [(0, 0), (.62, 0), (.92, .05), (1.06, .14), (1.08, .19), (1.04, .20), (.86, .12), (.55, .08), (.52, .16), (.0, .16)], M['brass'], 44, u=5, vscale=1.5)
    s.tube([(1.02+.24*(1-cos(t)), 0, .16+.20*sin(t)) for t in [tau*i/16 for i in range(15)]], [.035]*15, M['brass'], 9)
    s.lathe((0, 0, .10), [(.50, 0), (.47, .05), (.43, .25), (.425, 1.1), (.43, 1.42), (.445, 1.48), (.40, 1.53), (.30, 1.47), (.12, 1.42), (0, 1.41)], M['wax'], 36, u=2, vscale=.65, sharp=70)
    for i in range(17):
        a = i*2.4; q = radial(a); top = 1.50+R.uniform(0, .05); L = R.uniform(.25, 1.35)*(1 if i % 3 else .6); w = R.uniform(.035, .062); b = top-L; pts = [q*.33+UP*(top-.02), q*.40+UP*(top+.025), q*.442+UP*(top-.02), q*.450+UP*(top-L*.4), q*.450+UP*(b+.12)]+[q*.446+UP*(b+.05-w*1.25*sin(t)) for t in (0, .5, 1.0, 1.3, 1.55)]
        s.tube(pts, [w*.6, w*.9, w, w*.72, w*.85]+[w*1.25*max(.05, cos(t)) for t in (0, .5, 1.0, 1.3, 1.55)], M['wax'], 12, vscale=.25)
    for i in range(9): a = i*2.4+.5; ball(s, radial(a)*R.uniform(.46, .66)+UP*.125, (R.uniform(.11, .20), R.uniform(.10, .15), .045), M['wax'], rz(a), 8)
    s.tube([(0, 0, 1.50), (.01, .01, 1.62), (.03, .0, 1.72), (.055, 0, 1.78)], [.026, .024, .02, .012], M['black'], 8, cap=True); return s

def brazier(M):
    s = Shape(); s.lathe((0, 0, .92), [(.0, 0), (.16, .0), (.34, .06), (.54, .22), (.64, .44), (.70, .47), (.70, .52), (.62, .52), (.50, .30), (.30, .17), (0, .13)], M['brass'], 40, u=5, vscale=1.5); s.tube([radial(tau*i/36)*.70+UP*1.415 for i in range(37)], [.032]*37, M['brass'], 8)
    for i in range(12): a = i*tau/12; ball(s, radial(a)*.60+UP*1.24, .028, M['iron'], seg=6)
    for i in range(3):
        a = i*tau/3+.3; q = radial(a); s.tube([q*.24+UP*.98, q*.38+UP*.72, q*.30+UP*.42, q*.44+UP*.14, q*.58+UP*.04], [.045, .04, .035, .04, .05], M['iron'], 10, cap=True); ball(s, q*.60+UP*.05, (.075, .075, .05), M['iron'], seg=8); ball(s, q*.38+UP*.74, .058, M['brass'], seg=8)
        b = radial(a+tau/3); s.tube([q*.31+UP*.44, (q+b)*.12+UP*.44, b*.31+UP*.44], [.018]*3, M['iron'], 7)
        t = Shape(); t.tube([radial(tau*k/18)*.10 for k in range(19)], [.017]*19, M['iron'], 7); merge(s, t, at(radial(a+1.05)*.73+UP*1.26, rz(a+1.05) @ ry(pi/2)))
    for i in range(26): a = i*2.4; r = .50*(i/26)**.5; s.block((cos(a)*r, sin(a)*r, 1.24+R.uniform(0, .10)), (R.uniform(.10, .19), R.uniform(.09, .15), R.uniform(.09, .14)), M['coal'] if i % 3 else M['cinder'], rz(a) @ rx(R.uniform(-.6, .6)), bevel=.025, scale=2)
    return s

def boxes(M, w, h, seed):
    """An aisle of attic boxes that exactly fills w x h x 1.8 m."""
    s = Shape(); r = random.Random(seed); z = 0; rows = max(1, round(h/1.15)); hh = h/rows
    for j in range(rows):
        n = max(1, round(w/r.uniform(1.4, 1.9))); cuts = [0]+sorted(w*(i+r.uniform(-.18, .18))/n for i in range(1, n))+[w]
        for a, b in zip(cuts, cuts[1:]):
            m = M[r.choice(['card', 'card', 'card2', 'kraft', 'crate'])]; bw = b-a-.03; d = 1.8*r.uniform(.90, .985); c = Vector(((a+b)/2-w/2, (1.8-d)/2*r.choice((-1, 1))*.8, z+hh/2)); tw = rz(r.uniform(-.018, .018)); tn = r.uniform(.82, 1.12)
            if m is M['crate']:
                s.block(c, (bw-.06, d-.06, hh-.03), m, tw, .008, .8, tn*.75)
                for q in (-1, 1):
                    for k in range(4): s.block(c+Vector((0, q*(d/2-.02), -hh/2+hh*(k+.5)/4)), (bw, .045, hh/4-.022), m, tw, .008, .9, tn*r.uniform(.85, 1.1))
                    for x in (-1, 1): s.block(c+Vector((x*(bw/2-.06), q*(d/2+.012), 0)), (.12, .03, hh-.02), m, tw, .006, .9, tn)
                continue
            s.block(c, (bw, d, hh-.015), m, tw, .022, .7, tn); t = c.z+hh/2-.006
            for q in (-1, 1): s.block(c+Vector((0, q*d*.25, hh/2-.004)), (bw-.02, d*.485, .012), m, tw @ rx(q*r.uniform(0, .03)), .003, .7, tn*1.05)
            s.block((c.x, c.y, t+.012), (bw*.98, .13, .006), M['tape'], tw, .001, 2)
            for q in (-1, 1):
                if q*c.y < .1: s.block(c+Vector((0, q*(d/2+.004), hh/2-.13)), (.13, .006, .26), M['tape'], tw, .001, 2)
                if r.random() < .5: s.block(c+Vector((r.uniform(-.2, .2)*bw, q*(d/2+.004), -.12)), (.34, .006, .22), M['label'], tw @ ry(r.uniform(-.05, .05)), .001, 2)
        z += hh
    for i in range(3 if h < 2.5 else 1):       # something left on top
        x = r.uniform(-.35, .35)*w
        if r.random() < .5: ball(s, (x, r.uniform(-.4, .4), h+.16), .16, M[r.choice(['red', 'gold', 'green'])], seg=12)
        else: s.block((x, 0, h+.12), (.55, .42, .24), M['kraft'], rz(r.random()), .015, .8); s.block((x, 0, h+.245), (.08, .43, .012), M['red'], rz(0), .002)
    return s

def chest(M):
    s = Shape(); W, B = M['oak'], M['brass']
    for k in range(4): s.block((0, 0, .13+k*.235), (2.30, 1.24, .225), W, bevel=.018, scale=.6, tint=R.uniform(.85, 1.08))
    for k in range(9): a = pi*(k+.5)/9; s.block((0, cos(a)*.60, .97+sin(a)*.36), (2.34, .23, .07), W, rx(a-pi/2), .015, .6, R.uniform(.85, 1.08))
    for x in (-1.15, 1.15):
        e = [Vector((x, cos(pi*i/14)*.60, .97+sin(pi*i/14)*.36)) for i in range(15)]; i0 = [s.vert(p, 1, (1 if x > 0 else -1, 0, 0)) for p in (e if x > 0 else e[::-1])]; s.face(i0, [(p.y*.6, p.z*.6) for p in (e if x > 0 else e[::-1])], W)
    for x in (-1.05, -.42, .42, 1.05):
        for q in (-1, 1): s.block((x, q*.632, .50), (.13, .03, .98), B, bevel=.008, scale=2); [ball(s, (x, q*.655, z), .022, M['iron'], seg=6) for z in (.10, .37, .64, .90)]
        c = [Vector((x, cos(pi*i/16)*.655, .97+sin(pi*i/16)*.415)) for i in range(17)]
        for a, b in zip(c, c[1:]): s.block((a+b)/2, (.13, (b-a).length*1.04, .028), B, (b-a).to_track_quat('Y', 'Z').to_matrix(), .006, 2)
    for z in (.03, .96):
        for q in (-1, 1): s.block((0, q*.628, z), (2.36, .035, .09), B, bevel=.008, scale=2)
    s.block((0, .67, .90), (.30, .05, .36), B, bevel=.02, scale=2); s.lathe((0, 0, 0), [(0, 0)]*2, B, 3); ball(s, (0, .70, .93), (.035, .015, .035), M['black'], seg=8); s.block((0, .70, .87), (.022, .02, .08), M['black'], bevel=.004)
    for sd in (-1, 1): s.tube([(sd*1.17, -.18, .62), (sd*1.27, -.14, .52), (sd*1.29, 0, .49), (sd*1.27, .14, .52), (sd*1.17, .18, .62)], [.024]*5, M['iron'], 8)
    return s

def ice(M, seed):
    """A block sawn from a pond: chipped edges, a cap of snow. 2.2 x 1.8 x 2.2, scaled to fit in the game."""
    s = Shape(); X = M['ice']; s.block((0, 0, 1.1), (2.2, 1.8, 2.2), X, bevel=.10)
    o = add('ice', s.mesh('ice')); only(o); m = o.modifiers.new('r', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = .06; bpy.ops.object.modifier_apply(modifier='r'); p, n = arrays(o.data)
    k = noise3(p, 1.3, seed, 2); e = np.abs(p/np.array([1.1, .9, 1.1])-np.array([0, 0, 1])); ed = np.clip((np.sort(e, 1)[:, 1]-.80)/.2, 0, 1); f = np.round(noise3(p, 1.7, seed+5, 1)*5)/5
    o.data.vertices.foreach_set('co', (p+n*(.05*k-.16*ed*np.clip(.4+f, 0, 1))[:, None]).ravel()); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = 2600/(2*len(o.data.polygons)); bpy.ops.object.modifier_apply(modifier='d'); boxmap(o.data, .45); o.data.materials.clear(); o.data.materials.append(X)
    c = np.empty(3*len(o.data.vertices)); o.data.vertices.foreach_get('co', c); c = c.reshape(-1, 3); t = np.clip(.62+.42*c[:, 2]/2.2, 0, 1.0); white(o.data); o.data.color_attributes['Tint'].data.foreach_set('color', np.stack([t*.90, t*.97, np.minimum(1, t*1.05), np.ones(len(t))], 1).ravel())
    o.data.set_sharp_from_angle(angle=.55); d = drift(M, 1.02, .78, .20, seed+20, 26); d.location.z = 2.10; only(d); bpy.ops.object.transform_apply(); only(d, o); bpy.ops.object.join(); return o

def boxmap(me, k):
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    uv = me.uv_layers.new(name='UVMap').data
    for p in me.polygons:
        n = p.normal; ax = max(range(3), key=lambda i: abs(n[i])); a, b = [i for i in range(3) if i != ax]; p.use_smooth = True
        for li in p.loop_indices: q = me.vertices[me.loops[li].vertex_index].co; uv[li].uv = (q[a]*k, q[b]*k)

def drift(M, rx_, ry_, h, seed, n=40):
    """Wind-packed snow, thin at the rim, with a lip on the lee side."""
    vs, fs = [(0, 0, 0)], []; r = random.Random(seed); ph = [r.random()*tau for _ in range(4)]
    P = []
    for j in range(0, 15):
        t = j/14
        for i in range(n):
            a = tau*i/n; w = 1+.13*sin(2*a+ph[0])+.08*sin(3*a+ph[1])+.05*sin(5*a+ph[2]); P.append((cos(a)*rx_*t*w, sin(a)*ry_*t*w, t))
    p = np.array(P); q = p.copy(); q[:, 2] = 0; t = p[:, 2]; z = h*(1-t**2.2)**1.0*(.80+.35*noise3(q, 1.6/max(rx_, .5), seed, 2)+.05*np.sin(q[:, 0]*9+q[:, 1]*3+4*noise3(q, 1, seed+2, 1)))+.010; z[t >= .999] = -.03
    me = bpy.data.meshes.new('drift'); f = [(j*n+i, (j+1)*n+i, (j+1)*n+(i+1) % n, j*n+(i+1) % n) for j in range(14) for i in range(n)]; me.from_pydata([tuple(x) for x in np.column_stack([p[:, :2], z])], [], f); me.validate(); me.update(); boxmap(me, .5); white(me); me.materials.append(M['snow']); return add('drift', me)

def window(M):
    """One bay of a tall sash window: 15 m along, 16 m high, glass facing +X. Pivot at the sill, middle of the bay."""
    s = Shape(); P = M['sash']
    def rail(a, b, w, d): a, b = Vector(a), Vector(b); L = (b-a); s.block((a+b)/2, (d, abs(L.y) or w, abs(L.z) or w), P, bevel=.05, scale=.35); s.block((a+b)/2+Vector((d*.32, 0, 0)), (d*.7, abs(L.y) or w*.62, abs(L.z) or w*.62), P, bevel=.07, scale=.35)
    for y in (-7.5, 7.5): rail((0, y, 0), (0, y, 16), .9, .8)
    for z, w in ((.35, .7), (8.3, .75), (15.7, .7)): rail((0, -7.5, z), (0, 7.5, z), w, .75)
    rail((0, 0, .6), (0, 0, 8.0), .34, .5); rail((0, 0, 8.6), (0, 0, 15.4), .34, .5)
    for y in (-3.72, 3.72):
        for z0, z1 in ((.7, 7.95), (8.65, 15.4)):
            q = [(-.05, y-3.55, z0), (-.05, y+3.55, z0), (-.05, y+3.55, z1), (-.05, y-3.55, z1)]; s.face([s.vert(p, 1, (1, 0, 0)) for p in q], [(0, 0), (1, 0), (1, 1), (0, 1)], M['frost'])
    s.lathe((.45, 0, 8.72), [(0, 0), (.20, 0), (.24, .05), (.12, .10), (.10, .22), (0, .24)], M['brass'], 18, u=2); s.block((.52, .30, 8.90), (.14, .85, .12), M['brass'], bevel=.05); return s

def snowbank(M):
    """Snow blown up against the glass, 15 m of it."""
    n, m = 90, 12; vs, fs = [], []
    for i in range(n+1):
        for j in range(m+1): t = j/m; vs.append((t*1.9*(1+.0*i), -7.5+15*i/n, 0))
    p = np.array(vs); t = p[:, 0]/1.9; e = noise3(p*np.array([0, 1, 0]), .5, 7, 2); p[:, 0] *= 1+.45*e; h = (1.25+.75*e)*(1-t)**1.7+.09*noise3(p, 1.3, 8, 2)*(1-t); p[:, 2] = np.where(t >= .999, -.04, h+.02)
    me = bpy.data.meshes.new('bank'); me.from_pydata([tuple(x) for x in p], [], [(i*(m+1)+j, i*(m+1)+j+1, (i+1)*(m+1)+j+1, (i+1)*(m+1)+j) for i in range(n) for j in range(m)]); me.update()
    if me.polygons[0].normal.z < 0: me.flip_normals()
    boxmap(me, .5); white(me); me.materials.append(M['snow']); return add('bank', me)

def curtain(M):
    """Heavy velvet, 11 m wide and 15 m tall, gathered. Hangs from z 15, thickness along X."""
    n, m = 180, 26; vs = []
    for j in range(m+1):
        t = j/m
        for i in range(n+1): u = i/n; a = u*tau*8.5; amp = .34+.28*t; vs.append((amp*(cos(a)+.35*cos(2*a+1.2*t))+.12*sin(u*5+t*2), -5.5+11*u+.20*sin(a)*(.6+t*.4), 15-15.4*t))
    me = bpy.data.meshes.new('curtain'); me.from_pydata(vs, [], [(j*(n+1)+i, (j+1)*(n+1)+i, (j+1)*(n+1)+i+1, j*(n+1)+i+1) for j in range(m) for i in range(n)]); me.update(); uv = me.uv_layers.new(name='UVMap').data
    for p in me.polygons:
        p.use_smooth = True
        for li in p.loop_indices: v = me.loops[li].vertex_index; uv[li].uv = ((v % (n+1))/n*9, (v//(n+1))/m*6)
    white(me); me.materials.append(M['velvet']); return add('curtain', me)

def bauble(M, key):
    s = Shape(); s.lathe((0, 0, 0), [(sin(pi*i/28), 1-cos(pi*i/28)) for i in range(29)], M[key], 48, u=4, vscale=.7, sharp=80); s.lathe((0, 0, 1.97), [(.24, -.03), (.25, .02), (.20, .05), (.20, .20), (.16, .24), (0, .25)], M['gold'], 24, u=2, vscale=2)
    s.tube([(cos(t)*.13, 0, 2.30+sin(t)*.14) for t in [tau*i/18 for i in range(19)]], [.022]*19, M['gold'], 7)
    for z, r in ((.70, .955), (1.30, .955)): s.tube([radial(tau*i/48)*(r+.0)+UP*z for i in range(49)], [.022]*49, M['gold'], 6)
    for i in range(16): a = i*tau/16; s.tube([radial(a)*.957+UP*.70, radial(a+tau/32)*1.0+UP*1.0, radial(a+tau/16)*.957+UP*1.30], [.013]*3, M['gold'], 5)
    c = Shape(); return s

def pot(M):
    s = Shape(); s.lathe((0, 0, 0), [(0, 0), (1.42, 0), (1.50, .06), (1.80, 1.95), (1.86, 1.98), (2.02, 2.0), (2.06, 2.06), (2.06, 2.50), (2.0, 2.56), (1.84, 2.54), (1.80, 2.2), (0, 2.2)], M['clay'], 48, u=6, vscale=.5)
    for k in range(9):         # bare winter stems
        a = k*2.4; q = radial(a)*.9*(k/9)**.5; e = q*1.7+UP*R.uniform(3.6, 5.2); mid = (q+e)/2+radial(a+1)*.25+UP*.5; s.tube([q+UP*2.2, mid, e], [.075, .05, .012], M['bark'], 7, u=1, vscale=1, bump=.2, seed=k)
        for j in range(3): b = mid.lerp(e, j/3); d = radial(a+j*2.1); s.tube([b, b+d*.4+UP*.35, b+d*.6+UP*.8], [.032, .02, .006], M['bark'], 5, vscale=1)
    return s

def lantern_shrine(M):
    """The old lantern at the end of the sill: a brass house for one flame, 3.9 m tall."""
    s = Shape(); B, C, I = M['brass'], M['copper'], M['iron']; L = lambda p, m=B, k=8, **q: s.lathe((0, 0, 0), p, m, k, u=4, vscale=.8, sharp=5, square=True, phase=pi/8, **q)
    L([(0, 0), (1.45, 0), (1.45, .14), (1.32, .20), (1.32, .30), (1.18, .36), (1.12, .52), (1.0, .56), (0, .56)])
    for k in range(8):
        q = radial(pi/8+k*tau/8); bar(s, q*1.0+UP*.5, q*1.0+UP*2.75, .10, B); ball(s, q*1.0+UP*2.80, .09, B, seg=9); ball(s, q*1.33+UP*.26, .07, B, seg=8)
        b = radial(pi/8+(k+1)*tau/8)
        if k != 1:                                      # the open side faces the player
            for z in (.95, 1.65, 2.35): s.tube([q*.98+UP*z, b*.98+UP*z], [.022]*2, I, 6)
            m = (q+b)/2; s.tube([m*.98+UP*.56, m*.98+UP*2.72], [.022]*2, I, 6)
        s.tube([q*.98+UP*2.45, (q*.8+b*.2)*.99+UP*2.66, (q+b)*.5+UP*2.74, (q*.2+b*.8)*.99+UP*2.66, b*.98+UP*2.45], [.028]*5, B, 6)
    L([(.98, 2.70), (1.28, 2.76), (1.32, 2.86), (1.12, 2.98), (.72, 3.40), (.52, 3.52)], C); L([(.52, 3.52), (.60, 3.55), (.60, 3.76), (.52, 3.80)], I); L([(.72, 3.80), (.66, 3.88), (.28, 4.14), (.10, 4.22)], C)
    s.lathe((0, 0, 0), [(.10, 4.2), (.16, 4.28), (.08, 4.38), (.04, 4.5), (0, 4.7)], B, 16, u=1); s.lathe((0, 0, .56), [(0, 0), (.34, 0), (.36, .06), (.12, .12), (.10, .30), (.30, .40), (.34, .48), (.28, .47), (.08, .40), (0, .40)], B, 24, u=2, vscale=1)
    return s

def star(M):
    """The glass star: five faceted points round a hub, leaded with brass. 2.9 m across, faces +Y and -Y."""
    s = Shape(); G = M['starglass']; pts = []
    for k in range(10): a = pi/2+k*tau/10; r = 1.45 if k % 2 == 0 else .58; pts.append(Vector((cos(a)*r, 0, sin(a)*r)))
    for y in (.34, -.34):
        c = Vector((0, y, 0))
        for k in range(10):
            a, b = pts[k], pts[(k+1) % 10]; q = [c, a, b] if y < 0 else [c, b, a]; n = (q[1]-q[0]).cross(q[2]-q[0]).normalized(); s.face([s.vert(p, 1.0 if k % 2 else .86, n) for p in q], [(.5, .1), (.1, .9), (.9, .9)], G); s.tube([c, a], [.022, .016], M['gold'], 6)
    for k in range(10): s.tube([pts[k], pts[(k+1) % 10]], [.030]*2, M['gold'], 7)
    for k in range(0, 10, 2): ball(s, pts[k], .055, M['gold'], seg=8)
    for y in (.36, -.36): ball(s, (0, y, 0), (.12, .06, .12), M['gold'], seg=10)
    return s

def key(M):
    s = Shape(); G = M['keyglass']; s.tube([(cos(t)*.17, 0, .30+sin(t)*.17) for t in [tau*i/26 for i in range(27)]], [.042]*27, G, 10)
    for i in range(3): a = pi/2+i*tau/3; ball(s, (cos(a)*.17, 0, .30+sin(a)*.17), .062, G, seg=10)
    s.lathe((0, 0, -.42), [(0, 0), (.035, .01), (.042, .05), (.036, .08), (.036, .46), (.062, .49), (.062, .53), (.04, .56)], G, 16)
    for z, w in ((-.36, .19), (-.26, .13)): s.block((w/2+.02, 0, z), (w, .05, .06), G, bevel=.012)
    s.block((.17, 0, -.31), (.045, .048, .15), G, bevel=.01); return s

def gift(M):
    """The box a key sits on: wrapped, ribboned, 0.86 m."""
    s = Shape(); s.block((0, 0, .36), (.80, .80, .72), M['green'], bevel=.02, scale=1); s.block((0, 0, .75), (.88, .88, .16), M['green'], bevel=.02, scale=1, tint=1.1)
    for r in (0, pi/2): s.block((0, 0, .36), (.15, .815, .725), M['gold'], rz(r), .004, 2); s.block((0, 0, .752), (.15, .895, .172), M['gold'], rz(r), .004, 2)
    return s

def round_window(M):
    s = Shape(); t = Shape(); t.lathe((0, 0, 0), [(2.0, 0), (2.0, .10), (2.12, .20), (2.34, .20), (2.42, .12), (2.42, -.05)], M['oak'], 56, u=9, vscale=.6); merge(s, t, at((0, 0, 0), rx(-pi/2)))
    c = [Vector((cos(tau*i/56)*2.02, .03, sin(tau*i/56)*2.02)) for i in range(56)]; s.face([s.vert(p, 1, (0, 1, 0)) for p in c[::-1]], [(.5+p.x/4.1, .5+p.z/4.1) for p in c[::-1]], M['frost'])
    for r in (0, pi/2): s.block((0, .08, 0), (4.05, .16, .15), M['oak'], ry(r), .03, .6)
    s.tube([(cos(tau*i/40)*.75, .10, sin(tau*i/40)*.75) for i in range(41)], [.06]*41, M['oak'], 8); return s

def materials():
    b = T.brass(); M = dict(brass=b, copper=T.brass('Copper', .34, 97), iron=T.iron(), gold=pbr('Gold', tint='d9a441', rough=.24, metal=1.0), pane=T.pane(), flame=T.flame(), deadglass=pbr('DeadGlass', tint='2a2622', rough=.12),
        cloak=T.cloth('Cloak', '2b2438', 200, .8), mantle=T.cloth('Mantle', '3b2620', 210, 1.0), velvet=T.cloth('Velvet', '7a1f30', 220, .25), pole=T.wood('Pole', tint='6b5140'),
        red=T.paintwood('Red', 'b01e26', 11), navy=T.paintwood('Navy', '20305f', 21), ivory=T.paintwood('Ivory', 'efe6cf', 31, .74, .34), skin=T.paintwood('Skin', 'e2ab80', 41, .75, .36), black=T.paintwood('Black', '1b1a1e', 51, .74, .22), green=T.paintwood('Green', '1f6b45', 61), cheek=pbr('Cheek', tint='d2645a', rough=.4), walnut=T.wood('Walnut', tint='94694a'),
        mouth=pbr('Mouth', tint='4a0f14', rough=.5), eye=pbr('NutEye', tint='7ecbff', emit='6fc4ff', strength=1.6, tinted=False), beard=pbr('Beard', scan('knitted_fleece', 'diff', 512, 1.2, .8), scan('knitted_fleece', 'nor'), tint='f4f1ea', rough=.95),
        wax=T.wax(), snow=T.snow(), ice=T.ice(), frost=T.frost(), sash=pbr('Sash', scan('white_planks_clean', 'diff', 1024), scan('white_planks_clean', 'nor', 1024), scan('white_planks_clean', 'rough', 1024), tint='e6ecf4'),
        coal=pbr('Charcoal', scan('rock_04', 'diff', gain=.35, grey=1), scan('rock_04', 'nor'), tint='6a6460', rough=.95), cinder=T.glow('Cinder', 'ff6a1a', 'ff4a0a', 1.6), clay=pbr('Clay', scan('plastered_wall', 'diff'), scan('plastered_wall', 'nor'), scan('plastered_wall', 'rough'), tint='c2673f'), bark=S.mat('Bark', S.bark()),
        card=T.card('Card', 'b98d5c', 300), card2=T.card('Card2', 'a27a50', 310), kraft=T.card('Kraft', 'd0ab7a', 320), tape=pbr('Tape', tint='d8c08c', rough=.25), label=pbr('Label', tint='efe9da', rough=.7), crate=T.wood('Crate', tint='c9a27c'), oak=T.wood('Oak', 'oak_veneer_01', 'a57a54', 1.2),
        starglass=pbr('StarGlass', tint='fff0c4', emit='ffdf9a', strength=1.5, rough=.05), keyglass=pbr('KeyGlass', tint='a9ecff', emit='58c8f0', strength=1.1, rough=.05, tinted=False))
    return M

ROWS = [[-14, 12, 7, 2.2], [-15, 1, 5, 2.8], [-3, 8, 5, 2.4], [4, 1, 6, 2.6], [15, 10, 6, 2.2], [-9, -9, 7, 2.6], [5, -10, 5, 2.2], [16, -8, 4, 2.6], [-1, -17, 6, 2.0], [12, 18, 5, 1.8], [-6, 19, 4, 1.8]]     # as sites.gd attic()

def run():
    begin(); M = materials(); out = []
    def put(name, s, ground=True, reach=.9, depth=.8):
        o = add(name, s.mesh(name)) if isinstance(s, Shape) else s; o.name = o.data.name = name; o.data.name = name; o.data.validate(); shade(o, ground, reach, 24, depth); out.append(o)
    out.append(lamplighter(M))
    w = Shape(); small_lamp(w, (0, 0, 0), 1.25, M); put('Wick', w, False, .3)
    put('Nutcracker', nutcracker(M), True, .5); put('Candle', candle(M), True, .6); put('Brazier', brazier(M), True, .7)
    f = Shape(); flame_shape(f, (0, 0, 0), 1.0, M['flame']); white(f.mesh('t')); o = add('Flame', f.mesh('Flame')); white(o.data); out.append(o)
    for i in range(2): put('Ice%d' % i, ice(M, 40+i*9), True, 1.2, .55)
    for i, (a, b, h) in enumerate(((1.0, .8, .17), (1.0, .62, .13), (1.0, .95, .22))): put('Drift%d' % i, drift(M, a, b, h, 70+i), False, .3, .35)
    put('Bank', snowbank(M), False, .8, .4); put('WindowBay', window(M), False, 1.0, .7); put('Curtain', curtain(M), False, .7, .85)
    for k, n in (('red', 'BaubleRed'), ('green', 'BaubleGreen'), ('gold', 'BaubleGold')): put(n, bauble(M, k), True, .8)
    put('Pot', pot(M), True, 1.2); put('Shrine', lantern_shrine(M), True, .9)
    for i, r in enumerate(ROWS): put('Boxes%d' % i, boxes(M, r[2], r[3], 500+i), True, .7)
    put('Chest', chest(M), True, .6); put('Star', star(M), False, .4, .3); put('Key', key(M), False, .1, .2); put('Gift', gift(M), True, .5); put('RoundWindow', round_window(M), False, .5)
    export(f'{ROOT}/assets/story/snow.glb', out); return {o.name: o for o in out}

from math import atan2
if __name__ == '__main__':
    o = run(); d = next((a.split('=', 1)[1] for a in sys.argv if a.startswith('--photo=')), None)
    if d:
        photo(d+'/s1.jpg', [o['Lamplighter']], 1, 5, (900, 1100), 8.5, 40, 1.9, 2.0)
        o['Nutcracker'].rotation_euler = (0, 0, .35)
        photo(d+'/s2.jpg', [o[k] for k in ('Nutcracker', 'Candle', 'Brazier')], 3, 2.6, (1900, 1000), 7.5, 40, 1.4)
        photo(d+'/s3.jpg', [o[k] for k in ('Shrine', 'Star', 'Chest', 'BaubleRed')], 4, 4.0, (1900, 900), 13, 32, 1.8, 2.5)
