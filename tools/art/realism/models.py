"""The realism pass models. Names, origins and footprints match the meshes the arenas already place."""
from kit import *
import surfaces as S, cards

M = {}
def materials():
    M.update(
        culm=S.mat('Culm', S.culm()), bark=S.mat('Bark', S.bark()),
        spray=pbr('BambooSpray', cards.bamboo(), rough=.5, mask=True), frond=pbr('FernFrond', cards.fern(), rough=.6, mask=True),
        bloom=pbr('SakuraCluster', cards.blossom(), rough=.6, mask=True), leaf=pbr('Broadleaf', cards.broadleaf(), rough=.55, mask=True),
        yellow=S.mat('CranePaint', S.paint('crane', 'e9a11b', chips=.765, seed=1), metal=0),
        navy=S.mat('SteelPaint', S.paint('steel', '2c3f63', chips=.72, seed=2)),
        rust=S.mat('BeamPrimer', S.paint('primer', '7c3b2a', under='3a2a24', chips=.62, seed=3, rough=.6)),
        cable=pbr('Cable', tint='23262b', rough=.45, metal=.8), brass=pbr('AgedBrass', tint='b88a45', rough=.38, metal=.9),
        glass=pbr('CabGlass', tint='28424a', rough=.08), beacon=pbr('Beacon', tint='ff4a2a', emit='ff4a2a', strength=3),
        concrete=pbr('Concrete', scan('plastered_wall', 'diff'), scan('plastered_wall', 'nor'), scan('plastered_wall', 'rough'), tint='a9a9a4'),
        granite=pbr('Granite', scan('rock_04', 'diff', gain=1.55, grey=.75), scan('rock_04', 'nor'), scan('rock_04', 'rough'), tint='c6c9c3'),
        cedar=pbr('Cedar', scan('fine_grained_wood', 'diff', gain=1.9), scan('fine_grained_wood', 'nor'), scan('fine_grained_wood', 'rough'), tint='f2dcc4'),
        darkwood=pbr('SmokedCedar', scan('fine_grained_wood', 'diff', gain=1.9), scan('fine_grained_wood', 'nor'), scan('fine_grained_wood', 'rough'), tint='a08a7c'),
        lacquer=S.mat('Lacquer', S.lacquer()), glaze=S.mat('RoofGlaze', S.glaze(), double=True),
        iron=pbr('BlackIron', tint='1d1f23', rough=.55, metal=.6))
    lit, wa = S.washi(True), S.washi(False)
    M.update(lit=pbr('LanternPaper', lit[0], lit[1], emit=lit[0], strength=1.5, rough=.8, tinted=False),
             washi=pbr('ShojiPaper', wa[0], wa[1], emit=wa[0], strength=.32, rough=.85, tinted=False),
             indigo=pbr('Indigo', *S.cloth('indigo', '27456a')[:2], rough=.9, double=True), madder=pbr('Madder', *S.cloth('madder', '9c3323')[:2], rough=.9, double=True),
             orange=pbr('Mikan', *S.peel('mikan', [(0, 'd9660f'), (.6, 'f08a1c'), (1, 'f2a53a')], .8, 71)[:2], rough=.42),
             apple=pbr('Apple', *S.peel('apple', [(0, '7f0f1a'), (.55, 'b5222b'), (.85, 'cf5a3a'), (1, 'd9b45a')], .1, 73)[:2], rough=.26),
             pear=pbr('Pear', *S.peel('pear', [(0, '7f9434'), (.6, 'a9b552'), (1, 'c9c06a')], .35, 75)[:2], rough=.45))
    return M

def grove():
    s = Shape(); r = random.Random(1682)
    for j in range(5):
        p = radial(j*2.4)*(.31 if j else 0); h = r.uniform(5, 7.1); d = p*1.5+UP*h; n = 12
        lean = radial(j*2.4+1.1)*r.uniform(.05, .22)
        at = lambda t: p+d*t+lean*sin(t*pi*.5)**2
        pts, rad = [], []
        for i in range(n):
            b = .112*(1-.52*(i/n)**1.2)
            pts += [at(i/n), at((i+.035)/n), at((i+.09)/n)]; rad += [b*1.12, b*1.1, b]
        pts.append(at(1)); rad.append(.035)
        tone = r.uniform(.85, 1.12)
        s.tube(pts, rad, M['culm'], 8, u=1, vscale=n/d.length, tint=(tone, tone, tone*.94))
        for i in range(5, n+1):
            q = at(i/n)
            for k in range(3 if i < n else 4):
                a = j+i*2.4+k*2.2+r.uniform(-.3, .3); out = radial(a); size = r.uniform(1.05, 1.5)*(1.08-.35*(i/n))
                up = (out*1.0+UP*r.uniform(.15, .75)); face = (UP*1.0-out*.35+radial(a+pi/2)*r.uniform(-.7, .7))
                nrm = (out*.55+UP*.8).normalized()
                t = r.uniform(.78, 1.12)*(.8+.25*i/n)
                s.card(q, up, face, size*.86, size, M['spray'], normal=nrm, tint=(t, t, t*.9), bend=.10)
    return s

def fern():
    s = Shape(); r = random.Random(7); n = 19
    for i in range(n):
        inner = i >= 12; a = i*2.4+r.uniform(-.15, .15); out = radial(a); side = radial(a+pi/2)
        L = r.uniform(.80, 1.0)*(.72 if inner else 1); lift = (.95 if inner else .52)*r.uniform(.85, 1.1); w = .27*L*1.05
        segs = 6; prev = None; tone = r.uniform(.85, 1.1)
        def spine(t): return out*L*t*(.62 if inner else 1)+UP*(lift*sin(t*2.35)*.92+.03-.12*t*t)
        for k in range(segs+1):
            t = k/segs; c = spine(t); d = (spine(min(t+.02, 1.02))-spine(t-.02)).normalized(); nn = side.cross(d).normalized()
            nn = -nn if nn.z < 0 else nn; nm = (nn+UP*.6).normalized(); tt = tone*(.72+.36*t)
            row = [(s.vert(c+side*q*w+nn*abs(q)*w*.38, (tt, tt, tt*.92), (nm+side*q*.35).normalized()), (.5+q*.5, t)) for q in (-1, 0, 1)]
            if prev:
                for x in (0, 1):
                    f = [row[x], row[x+1], prev[x+1], prev[x]]; s.face([y[0] for y in f], [y[1] for y in f], M['frond'])
            prev = row
    return s

def tree(variant, spec):
    """Branching trunk plus leaf cards on soft ellipsoid clumps."""
    s = Shape(); r = random.Random(40+variant); limbs, clumps, foliage, core = spec
    bark = M['bark']
    def limb(a, b, r0, r1, sides, sag=.0, n=5, tint=1.0):
        a, b = Vector(a), Vector(b); L = (b-a).length; o = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.4, .4)))*L*.09
        pts = [a.lerp(b, i/n)+o*sin(pi*i/n)+UP*sag*L*sin(pi*i/n) for i in range(n+1)]
        s.tube(pts, [r0+(r1-r0)*(i/n)**.8 for i in range(n+1)], bark, sides, u=max(1, round(r0*6)), vscale=.55, bump=.22 if r0 > .1 else 0, seed=variant, tint=tint)
        return pts
    trunk = limbs['trunk']
    s.tube(trunk['p'], trunk['r'], bark, 14, u=3, vscale=.5, bump=.30, seed=variant)
    for i in range(6):     # root flare
        a = i*tau/6+.4+variant; q = radial(a)
        s.tube([UP*.62+q*.12, UP*.22+q*.42, UP*-.03+q*.74, UP*-.22+q*1.0], [.2, .17, .11, .04], bark, 7, u=1, vscale=.5, bump=.2, seed=i)
    centres = []
    for base, mid, end, size in clumps:
        limb(base, mid, limbs['r'][0], limbs['r'][1], 9, .05); pts = limb(mid, end, limbs['r'][1], limbs['r'][2], 7, .06)
        centres.append((Vector(end), Vector(size)))
        for k in range(4):
            a = r.random()*tau; e = Vector(end)+Vector((cos(a)*size[0]*.75, sin(a)*size[1]*.75, r.uniform(-.2, .6)*size[2]))
            limb(pts[3], e, limbs['r'][2]*.8, .012, 5, .04, 3)
    whole = sum((c for c, _ in centres), Vector())/len(centres)
    for c, size in centres:
        for k in range(foliage['n']):
            z = 1-2*(k+.5)/foliage['n']; a = k*2.39996+r.uniform(-.3, .3); q = radial(a)*(1-z*z)**.5+UP*z
            depth = r.uniform(.66, 1.12) if k % 6 else .45
            p = c+Vector([q[i]*size[i]*depth for i in range(3)])
            soft = (Vector([q[i]/size[i] for i in range(3)]).normalized()*.65+(p-whole).normalized()*.45+UP*.25).normalized()
            face = (soft+Vector((r.uniform(-.95, .95), r.uniform(-.95, .95), r.uniform(-.95, .95)))).normalized()
            if face.dot(soft) < .25: face = (face+soft).normalized()
            up = face.orthogonal(); up.rotate(Matrix.Rotation(r.random()*tau, 3, face)); w = foliage['s']*r.uniform(.82, 1.2)
            lit = .74+.20*max(0, soft.z)+.12*(depth-.6); lit *= r.uniform(.94, 1.06); tn = foliage['tint'](lit, q.z)
            s.card(p-up*w*.5, up, face, w, w, foliage['m'], normal=soft, tint=tn, bend=-.0)
    return s

def sakura(v):
    clumps = []
    for i in range(9):          # the same branch plan as the first version, so the canopy covers the same ground
        a = i*2.4+v; d = radial(a); mid = d*1.25+UP*(3.1+i*.16); end = d*(3.25-i*.26)+UP*(4+i*.36)
        clumps.append((Vector((.16, .09, 2.05+.05*i)), mid, end, (1.95, 1.8, 1.22)))
    limbs = dict(trunk=dict(p=[(0, 0, -.55), (0, 0, 0), (.06, -.05, .7), (.02, .08, 1.5), (.18, .1, 2.3), (.22, .1, 2.75)], r=[.52, .43, .34, .30, .30, .2]), r=[.2, .13, .055])
    return tree(v, (limbs, clumps, dict(n=185, s=.98, m=M['bloom'], tint=lambda l, z: (min(1, l*1.06), l*.97, l*.99)), None))

def street_tree(v):
    """Toy City tree at scale 1: 0.3 m trunk, 2.6 m to the first leaves, 1.7 m crown."""
    c = [((0, 0, 2.0), (.1, .05, 2.8), (0, 0, 3.75), (1.35, 1.35, 1.2)), ((0, 0, 1.9), (.4, -.1, 2.4), (.85, -.35, 3.0), (1.05, 1.0, .85)),
         ((0, 0, 1.95), (-.4, .15, 2.45), (-.8, .5, 3.1), (1.0, 1.0, .85)), ((0, 0, 2.05), (-.05, -.4, 2.6), (-.25, -.8, 3.3), (.95, .95, .8))]
    limbs = dict(trunk=dict(p=[(0, 0, -.2), (0, 0, .1), (.03, .02, .8), (-.02, .03, 1.5), (0, 0, 2.2), (0, 0, 2.7)], r=[.32, .27, .21, .19, .17, .1]), r=[.11, .075, .035])
    s = tree(10+v, (limbs, c, dict(n=125, s=.70, m=M['leaf'], tint=lambda l, z: (l*.95, l*.95, l*.78)), None))
    return s

def gantry():
    s = Shape(); Y, D = M['yellow'], M['navy']
    def bar(a, b, w, m=Y, t=1.0):
        a, b = Vector(a), Vector(b); d = b-a; s.block((a+b)/2, (w, w, d.length), m, d.to_track_quat('Z', 'Y').to_matrix(), bevel=w*.12, scale=.6, tint=t)
    for x in (-.8, .8):
        for y in (-.8, .8):
            bar((x, y, 0), (x, y, 18.23), .3)      # wide enough to sleeve the 0.14 m collider posts the arena draws here
            for z in range(0, 20, 2):       # gusset plates and bolts at each joint
                if z in (0, 6, 12, 18): s.block((x, y, z+.0 if z else .1), (.44, .44, .12), D, bevel=.015)
                for dx, dy in ((1, 0), (0, 1)):
                    s.block((x-dx*.16*x/.8, y-dy*.16*y/.8, max(z, .3)), (.26 if dx else .03, .26 if dy else .03, .3), Y, bevel=.005, tint=.92)
    for s1 in (-1, 1):
        for z in range(0, 18, 2):
            f = s1 if (z//2) % 2 else -s1
            bar((s1*.8, -.8*f, z+.1), (s1*.8, .8*f, z+1.95), .085); bar((-.8*f, s1*.8, z+.1), (.8*f, s1*.8, z+1.95), .085)
            bar((s1*.8, -.8, z+2), (s1*.8, .8, z+2), .095); bar((-.8, s1*.8, z+2), (.8, s1*.8, z+2), .095)
    for z in range(1, 74):                  # ladder with hoops inside the mast
        if z % 1 == 0: s.tube([(.32, .55, z*.24), (-.0, .55, z*.24)], [.014]*2, D, 5)
    for x in (0, .32): s.tube([(x, .55, .1), (x, .55, 17.9)], [.022]*2, D, 6)
    s.lathe((0, 0, 17.75), [(0, 0), (1.12, 0), (1.12, .16), (.95, .16), (.95, .34), (0, .34)], D, 28)   # slewing ring
    for i in range(18): s.lathe(radial(tau*i/18)*1.03+UP*17.91, [(.04, 0), (.04, .05), (0, .05)], M['iron'], 6)
    for x in (-.62, .62):                   # jib and counter-jib chords
        bar((x, -5, 18.2), (x, 15, 18.2), .15)
        for y in range(-5, 15):
            bar((x, y, 18.2), (0, y+.5, 19.1), .065); bar((x, y+1, 18.2), (0, y+.5, 19.1), .065)
    for y in range(-5, 16): bar((-.62, y, 18.2), (.62, y, 18.2), .07)
    for y in range(-5, 15):
        k = 1 if y % 2 else -1; bar((-.62*k, y, 18.2), (.62*k, y+1, 18.2), .05)
    bar((0, -5, 19.1), (0, 15, 19.1), .15)
    for x in (-.45, .45): bar((x, 0, 18.3), (0, 0, 21.0), .13); bar((x, -.5, 18.3), (0, 0, 21.0), .09)
    for x in (-.1, .1):
        s.tube([(x, 0, 20.95), (x*2, 6.4, 20.0), (x*3, 12.8, 19.12)], [.032]*3, M['cable'], 6); s.tube([(x, 0, 20.95), (x*4, -4.8, 19.12)], [.032]*2, M['cable'], 6)
    for i in range(5): s.block((0, -4.55+i*.5, 17.1), (1.95, .44, 1.8), M['concrete'], bevel=.05, scale=.5, tint=.92+.04*(i % 3)); s.tube([(-.4, -4.55+i*.5, 17.95), (-.4, -4.55+i*.5, 18.2)], [.03]*2, M['iron'], 6); s.tube([(.4, -4.55+i*.5, 17.95), (.4, -4.55+i*.5, 18.2)], [.03]*2, M['iron'], 6)
    c = Vector((0, 1.72, 16.62))            # operator cab: frame, raked glass, roof, handrail
    s.block(c+UP*-.82, (1.9, 1.72, .32), Y, bevel=.05); s.block(c+UP*1.0, (2.0, 1.86, .14), Y, bevel=.05); s.block(c+UP*-.4, (1.84, 1.62, .56), D, bevel=.04)
    s.block(c+UP*.38, (1.74, 1.54, 1.1), M['glass'], bevel=.03)
    for x in (-.89, .89):
        for y in (-.78, 0, .78): s.block(c+Vector((x, y, .38)), (.09, .09, 1.16), Y, bevel=.015)
    for x in (-.45, .45): s.block(c+Vector((x, .78, .38)), (.06, .06, 1.14), Y, bevel=.01); s.block(c+Vector((x, 1.62-.72, -.86)), (.16, .1, .1), M['beacon'], bevel=.03)
    s.block((0, 10, 18.0), (1.15, 1.0, .22), D, bevel=.03)       # trolley, hook block, slung load
    for x in (-.45, .45):
        for y in (9.62, 10.38): s.tube([(x-.05, y, 18.08), (x+.05, y, 18.08)], [.13]*2, M['iron'], 14, cap=True)
    for x in (-.12, .12): s.tube([(x, 10, 17.9), (x, 10, 11.6)], [.022]*2, M['cable'], 6)
    s.block((0, 10, 11.35), (.42, .26, .62), Y, bevel=.05); s.tube([(-.16, 10, 11.4), (.16, 10, 11.4)], [.24]*2, D, 18, cap=True)
    s.tube([(0, 10, 11.05), (0, 10, 10.85), (.12, 10, 10.72), (.10, 10, 10.55), (-.03, 10, 10.5), (-.13, 10, 10.62)], [.06, .06, .058, .055, .045, .02], M['iron'], 8)
    for x in (-2.1, 2.1):
        for y in (9.72, 10.28): s.tube([(0, 10, 10.53), (x, y, 9.12)], [.022]*2, M['cable'], 6)
        s.block((x, 10, 8.86), (.12, .98, .60), M['madder'], bevel=.02)
    for z in (8.63, 9.08): s.block((0, 10, z), (6, .9, .06), M['rust'], bevel=.012, scale=.7)
    s.block((0, 10, 8.855), (6, .06, .39), M['rust'], bevel=0, scale=.7)
    for x in (-.62, .62): s.lathe((x, 0, 21.0), [(.12, 0), (.12, .06), (.09, .06), (.09, .2), (.05, .27), (0, .28)], M['beacon'], 12)
    bar((-.66, 0, 21.0), (.66, 0, 21.0), .07)
    return s

def chochin(s=None, at=(0, 0, 0)):
    s = s or Shape(); at = Vector(at); prof = []; n = 9
    def rad(t): return .185+.172*sin(pi*t)**.62
    for i in range(n):
        for k in (0, .5): prof.append((rad((i+k)/n)+(0 if k == 0 else .014), -.41+.82*(i+k)/n))
    prof.append((rad(1), .41))
    # UV runs 0..1 from bottom to top so the crest sits in the middle
    s.lathe(at, prof, M['lit'], 18, u=1, vscale=1/sum(((a[0]-b[0])**2+(a[1]-b[1])**2)**.5 for a, b in zip(prof, prof[1:])), sharp=50)
    for z, k in ((-.41, -1), (.41, 1)):
        pr = [(.15, 0), (.208, 0), (.212, .02), (.208, .10), (.19, .115), (.12, .115)]
        s.lathe(at+UP*(z-.02 if k > 0 else z-.095), pr, M['darkwood'], 18)
        s.lathe(at+UP*(z+.02 if k > 0 else z-.062), [(.2145, 0), (.2145, .022)], M['brass'], 18)
    s.tube([at+UP*.49, at+UP*.57+Vector((.03, 0, 0)), at+UP*.49+Vector((.0, .0, .0))+Vector((.06, 0, 0))], [.009]*3, M['iron'], 5)
    s.tube([at+UP*-.5, at+UP*-.6], [.007]*2, M['madder'], 5)
    s.lathe(at+UP*-.78, [(0, 0), (.036, .0), (.026, .12), (.030, .15), (.018, .19), (0, .2)], M['madder'], 10)
    return s

def toro():
    s = Shape(); g = M['granite']; k = dict(u=2, vscale=.9)
    def hexa(z, prof, tint=1.0, sides=6): s.lathe((0, 0, z), prof, g, sides, square=sides == 6, tint=tint, **k)
    hexa(0, [(0, 0), (.50, 0), (.52, .025), (.52, .12), (.49, .15), (.40, .16), (.40, .24), (.36, .28), (0, .28)], .86)
    s.lathe((0, 0, .28), [(.33, 0), (.34, .05), (.25, .13), (.185, .17), (.165, .3), (.16, .52), (.185, .56), (.185, .64), (.16, .68), (.165, .92), (.20, 1.0), (.27, 1.07)], g, 18, **k)
    hexa(1.33, [(.24, 0), (.40, .04), (.46, .08), (.47, .16), (.44, .2), (0, .2)], .95)
    for i in range(6):                      # fire box: six posts, paper behind
        s.block(radial(tau*i/6)*.355+UP*1.80, (.075, .085, .56), g, Matrix.Rotation(tau*i/6, 3, 'Z'), bevel=.012)
    s.lathe((0, 0, 1.52), [(.315, 0), (.315, .56)], M['washi'], 6, square=True)
    for i in range(6): s.block(radial(tau*(i+.5)/6)*.284+UP*1.8, (.02, .022, .54), M['darkwood'], Matrix.Rotation(tau*(i+.5)/6, 3, 'Z'), bevel=0); s.block(radial(tau*(i+.5)/6)*.284+UP*1.8, (.02, .30, .02), M['darkwood'], Matrix.Rotation(tau*(i+.5)/6, 3, 'Z'), bevel=0)
    hexa(2.07, [(0, 0), (.50, 0), (.60, .05), (.62, .10), (.585, .135), (.42, .22), (.28, .33), (.17, .44), (.13, .5), (0, .5)], .9)
    for i in range(6):                      # curled warabi corners
        d = radial(tau*i/6); s.tube([d*.26+UP*2.42, d*.46+UP*2.265, d*.60+UP*2.215, d*.665+UP*2.27, d*.64+UP*2.335], [.035, .042, .048, .042, .02], g, 7)
    s.lathe((0, 0, 2.55), [(.13, 0), (.155, .03), (.10, .06), (.135, .12), (.125, .18), (.06, .235), (0, .265)], g, 14, **k)
    return s

# ------------------------------------------------------------- props for the pieces the arenas build from plain boxes
def stall():
    """Market stall shell: posts at 2 x 2.9 m, two pitched roofs, ridge 4.37 m. Origin at the ground in the middle."""
    s = Shape(); L, C, T = M['lacquer'], M['darkwood'], M['glaze']
    for x in (-2, 2):
        for y in (-2.9, 2.9):
            s.lathe((x, y, 0), [(.21, 0), (.23, .03), (.23, .16), (.19, .2), (.15, .2), (.146, 1.6), (.138, 3.3)], L, 16, u=1, vscale=.6)
            s.lathe((x, y, .0), [(.235, .06), (.235, .11)], M['iron'], 16)
            s.lathe((x, y, 2.9), [(.147, 0), (.152, .01), (.152, .05), (.147, .06)], M['brass'], 16)
        s.block((x, 0, 3.24), (.2, 6.5, .24), C, bevel=.02)
        for y in (-3.27, 3.27): s.block((x, y, 3.24), (.21, .02, .25), M['brass'], bevel=.004)
    for y in (-2.9, 0, 2.9):
        s.block((0, y, 3.42), (4.7, .17, .2), C, bevel=.02); s.block((0, y, 3.75), (.16, .16, .55), C, bevel=.015)
    ang = .32
    for k in (-1, 1):
        R = Matrix.Rotation(k*ang, 3, 'Y'); c = Vector((k*1.45, 0, 3.7)); w, ln = 3.2, 7.8
        P = lambda u, y, z: c+R @ Vector((k*u, y, z))       # u runs from ridge (-1.6) to eave (1.6)
        s.block(c+R @ Vector((0, 0, -.03)), (w, ln, .05), M['cedar'], R, bevel=0, scale=.6)
        for i in range(14): s.block(P(.02, -3.6+i*.554, -.10), (w-.02, .075, .10), C, R, bevel=.008)
        s.block(P(1.58, 0, .0), (.05, ln+.04, .16), L, R, bevel=.01)
        for y in (-3.92, 3.92): s.block(P(0, y, .02), (w+.04, .06, .24), L, R, bevel=.012)
        rows, steps = 22, 7; pitch = ln/rows
        for i in range(rows):               # overlapping barrel tiles
            y0 = -ln/2+pitch*(i+.5)
            for j in range(steps):
                u0, u1 = -1.56+j*(3.18/steps), -1.56+(j+1)*(3.18/steps)+.02; tn = .82+.32*noise.noise(Vector((i*3.1, j*5.7, k)))
                a = []
                for u, lift in ((u0, .0), (u1, .028)):
                    row = []
                    for q in range(7):
                        th = pi*q/6; off = -cos(th)*pitch*.33; z = .015+lift+sin(th)*.075
                        nn = R @ Vector((0, -cos(th), sin(th))); row.append((s.vert(P(u, y0+off, z), tn, nn), (off*1.4+i*.13, (u+j*.3)*.7)))
                    a.append(row)
                for q in range(6):
                    f = [a[0][q], a[1][q], a[1][q+1], a[0][q+1]]; f = f if k > 0 else f[::-1]
                    s.face([x[0] for x in f], [x[1] for x in f], T)
                g = [s.vert(P(u, y, .02+lf), tn*.7, R @ UP) for u, y, lf in ((u0, y0+pitch*.3, 0), (u1, y0+pitch*.3, .02), (u1, y0+pitch*.7, .02), (u0, y0+pitch*.7, 0))]
                f = g if k > 0 else g[::-1]; s.face(f, [(0, 0), (.3, 0), (.3, .1), (0, .1)], T)
            e = P(1.64, y0, .045); d = R @ Vector((k, 0, 0)); a = [s.vert(e+(R @ Vector((0, cos(tau*q/12)*pitch*.33, sin(tau*q/12)*.075+.0))), 1.05, d) for q in range(12)]
            s.face(a if k > 0 else a[::-1], [(.5+.2*cos(tau*q/12), .5+.2*sin(tau*q/12)) for q in range(12)], T)
    for z, w in ((4.17, .30), (4.235, .25), (4.30, .2)): s.block((0, 0, z), (w, 7.95, .06), T, bevel=.012)
    s.tube([(0, -4.0, 4.34), (0, 4.0, 4.34)], [.09, .09], T, 12, u=1, vscale=.6, cap=True)
    for y in (-4.0, 4.0): s.block((0, y, 4.27), (.42, .07, .34), T, bevel=.03); s.lathe((0, y, 4.42), [(.1, 0), (.12, .05), (.05, .13), (0, .15)], T, 10)
    return s

def noren(m):
    """Five split curtain panels on a pole; local x runs along the shop front, hangs from z 3.23 to 2.32."""
    s = Shape(); s.tube([(-1.95, 0, 3.25), (1.95, 0, 3.25)], [.028]*2, M['cedar'], 10, cap=True)
    for i in range(-2, 3):
        c = i*.72; r = random.Random(i)
        rows = []
        for a in range(8):
            v = a/7; row = []
            for b in range(9):
                u = b/8-.5; y = .035*sin(u*9+i*1.7)*v+.05*v*v*sin(i*2.1+.6)
                row.append((s.vert((c+u*.68*(1-.03*v), y, 3.22-.90*v), .9+.1*cos(u*9+i*1.7)), (u*.68, v*.9)))
            rows.append(row)
        for x, y in zip(rows, rows[1:]):
            for b in range(8): f = [x[b], y[b], y[b+1], x[b+1]]; s.face([q[0] for q in f], [q[1] for q in f], M[m])
        for b in (-.24, 0, .24): s.tube([(c+b, .0, 3.19), (c+b, 0, 3.29)], [.036]*2, M[m], 8)
        for k in range(5):      # stitched blossom crest
            q = Vector((c, 0, 2.82))+Vector((cos(tau*k/5+pi/2), 0, sin(tau*k/5+pi/2)))*.082
            v = .45; oy = .035*sin(i*1.7)*v+.05*v*v*sin(i*2.1+.6)
            for side in (-1, 1):
                ids = [s.vert(q+Vector((cos(tau*z/10)*.055, oy+side*.012, sin(tau*z/10)*.055)), 1, (0, side, 0)) for z in range(10)]
                s.face(ids if side < 0 else ids[::-1], [(.5+.05*cos(tau*z/10), .5+.05*sin(tau*z/10)) for z in range(10)], M['washi'])
    return s

def counter():
    """1.66 x 2.96 x 1.05 m plank counter."""
    s = Shape(); C, D = M['cedar'], M['darkwood']
    for x in (-.77, .77):
        for y in (-1.42, 1.42): s.block((x, y, .49), (.12, .12, .98), D, bevel=.015)
    for i in range(6):
        z = .13+i*.15; t = .86+.1*((i*7) % 4)/3
        for x in (-.745, .745): s.block((x, 0, z), (.035, 2.74, .142), C, bevel=.008, scale=.8, tint=t)
        for y in (-1.395, 1.395): s.block((0, y, z), (1.46, .035, .142), C, bevel=.008, scale=.8, tint=t)
    for i in range(5): s.block((-.664+i*.332, 0, 1.015), (.326, 2.96, .07), C, bevel=.01, scale=.7, tint=.92+.05*(i % 3))
    for x in (-.79, .79): s.block((x, 0, .92), (.05, 2.9, .1), D, bevel=.01)
    return s

def tray(kind):
    """1.44 x 0.84 m tray of fruit. Origin on the counter top."""
    s = Shape(); r = random.Random({'orange': 1, 'apple': 2, 'pear': 3}[kind]); W = M['cedar']
    s.block((0, 0, .02), (1.44, .84, .03), W, bevel=.004)
    for x in (-.70, .70): s.block((x, 0, .06), (.03, .84, .11), W, bevel=.006)
    for y in (-.405, .405): s.block((0, y, .06), (1.38, .03, .11), W, bevel=.006)
    R = .105; spots = [(-.56+.226*i+(.113 if j % 2 else 0), -.27+.18*j, .13) for j in range(4) for i in range(6 if j % 2 == 0 else 5)]
    spots += [(-.44+.226*i, -.18+.18*j, .285) for j in range(3) for i in range(4 if j != 1 else 5)]
    for x, y, z in spots:
        q = R*r.uniform(.93, 1.05); n = 5; prof = []
        for i in range(n+1):
            a = -pi/2+pi*i/n; rr = cos(a)*q; zz = sin(a)*q*(.9 if kind != 'pear' else 1.0)
            if kind == 'apple': zz -= .035*q*0+(.30*q*max(0, 1-rr/(q*.45)) if a > 0 else 0)
            prof.append((max(rr, 0), zz))
        t = r.uniform(.88, 1.08); p = Vector((x+r.uniform(-.01, .01), y+r.uniform(-.01, .01), z)); a = r.random()*tau
        s.lathe(p, prof, M[kind], 9, u=1, vscale=1/(pi*q), tint=(t, t*r.uniform(.94, 1.02), t), sharp=80, phase=a)
        top = p+UP*(prof[-1][1])
        if kind == 'orange': s.lathe(top-UP*.004, [(.016, 0), (.012, .007), (0, .009)], M['culm'], 6)
        else: s.tube([top-UP*.01, top+Vector((.008, .004, .045))], [.006, .008], M['bark'], 5)
    return s

def shutter():
    """One 1 m back panel, 3.17 m tall, 0.22 deep: board and batten with a rail."""
    s = Shape()
    for i in range(4): s.block((0, -.375+i*.25, 1.585), (.10, .244, 3.13), M['cedar'], bevel=.008, scale=.6, tint=.84+.07*((i*3) % 4))
    for i in range(3):
        for x in (-.07, .07): s.block((x, -.25+i*.25, 1.585), (.04, .05, 3.1), M['darkwood'], bevel=.006, scale=.6)
    for z in (.12, 1.6, 3.05): s.block((0, 0, z), (.21, .998, .13), M['darkwood'], bevel=.01, scale=.6)
    return s

def crate():
    """Freight crate 2 x 1.8 x 1.1 m."""
    s = Shape(); C, D = M['cedar'], M['darkwood']; W, L, H = 2, 1.8, 1.1
    s.block((0, 0, H/2), (W-.1, L-.1, H-.08), D, bevel=0, tint=.4)
    for i in range(5):
        z = .13+i*.21; t = .8+.09*((i*5) % 4)
        for y in (-1, 1): s.block((0, y*(L/2-.045), z), (W-.08, .035, .196), C, bevel=.008, scale=.7, tint=t)
        for x in (-1, 1): s.block((x*(W/2-.045), 0, z), (.035, L-.08, .196), C, bevel=.008, scale=.7, tint=t*.96)
    for i in range(8): s.block((-W/2+.14+i*.246, 0, H-.03), (.236, L-.04, .04), C, bevel=.008, scale=.7, tint=.82+.08*((i*3) % 4))
    for x in (-1, 1):
        for y in (-1, 1):
            s.block((x*(W/2-.02), y*(L/2-.09), H/2), (.04, .17, H), D, bevel=.01); s.block((x*(W/2-.09), y*(L/2-.02), H/2), (.17, .04, H), D, bevel=.01)
            for z in (.09, H-.09): s.block((x*(W/2-.05), y*(L/2-.05), z), (.115, .115, .13), M['iron'], bevel=.01)
    for y in (-1, 1):
        a = Vector((-.83, y*(L/2-.02), .12)); b = Vector((.83, y*(L/2-.02), .98)); d = b-a
        s.block((a+b)/2, (d.length, .035, .13), D, Matrix.Rotation(-math_atan(d.z, d.x), 3, 'Y'), bevel=.008)
    return s

def math_atan(a, b):
    from math import atan2
    return atan2(a, b)

def locker():
    """Service tunnel box 1.24 x 1.2 x 1.1 m: steel cabinet with louvres and hazard trim."""
    s = Shape(); D = M['navy']; s.block((0, 0, .58), (1.2, 1.16, .96), D, bevel=.03, scale=.8)
    s.block((0, 0, 1.075), (1.24, 1.2, .05), D, bevel=.015); s.block((0, 0, .05), (1.1, 1.06, .1), M['iron'], bevel=.01)
    for x in (-1, 1):
        for y in (-.28, .28):
            s.block((x*.602, y, .58), (.022, .5, .84), D, bevel=.01, tint=1.1)
            for i in range(5): s.block((x*.616, y, .72+i*.045), (.014, .34, .022), M['iron'], Matrix.Rotation(x*.5, 3, 'Y'), bevel=0)
            s.block((x*.622, y*.35, .52), (.03, .03, .16), M['brass'], bevel=.008)
        for y in (-.5, .5): s.block((x*.61, y, .92), (.02, .05, .08), M['iron'], bevel=.004)
    for y in (-1, 1): s.block((0, y*.585, .93), (1.1, .012, .10), M['yellow'], bevel=.002)
    return s

def lamp():
    """Street lamp, 4.2 m post, 0.32 m globe at 4.4 m."""
    s = Shape(); D = M['navy']
    s.lathe((0, 0, 0), [(.24, 0), (.26, .03), (.26, .14), (.20, .19), (.17, .34), (.19, .40), (.13, .46), (.10, .62), (.085, .66), (.075, 2.4), (.068, 3.8), (.10, 3.86), (.10, 3.92), (.065, 3.97), (.065, 4.05), (.15, 4.1), (.19, 4.14), (.19, 4.17), (0, 4.17)], D, 14, u=2, vscale=.8)
    for i in range(8): s.tube([radial(tau*i/8)*.092+UP*.66, radial(tau*i/8)*.078+UP*2.4], [.011]*2, D, 4)
    n = 10; s.lathe((0, 0, 4.4), [(max(0, .29*cos(-1.05+(pi/2+1.05)*i/n)), .29*sin(-1.05+(pi/2+1.05)*i/n)) for i in range(n+1)], M['washi'], 18, sharp=80)
    for i in range(4): a = tau*i/4+.4; s.tube([radial(a+0)*(.31*cos(b))+UP*(4.4+.31*sin(b)) for b in (-1.0, -.5, 0, .5, 1.0, 1.45)], [.010]*6, D, 5)
    s.lathe((0, 0, 4.67), [(.09, 0), (.10, .02), (.05, .06), (.025, .09), (.03, .13), (0, .17)], D, 12)
    return s
