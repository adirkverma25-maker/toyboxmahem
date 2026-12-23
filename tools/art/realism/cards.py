"""Leaf, frond and blossom textures, photographed from modelled geometry."""
from kit import *

def flat(name, hexcode, rough=.6): return pbr(name, tint=hexcode, rough=rough, double=True)

def blade(s, a, d, length, width, mat, z=0.0, curl=.0, seg=7, tint=1.0, fold=.12, shape=.8):
    """One leaf blade in the XY plane with a midrib fold."""
    d = Vector(d).normalized(); side = Vector((-d.y, d.x, 0)); prev = None
    for i in range(seg+1):
        t = i/seg
        w = width*(sin(pi*min(t*1.02, 1)**shape)**.8 if 0 < t < 1 else 0.02)
        c = Vector(a)+d*length*t+side*curl*length*t*t+UP*(z+.05*length*sin(pi*t))
        tn = tint*(1.0-.18*t)
        row = [s.vert(c-side*w+UP*fold*w, tn*1.04), s.vert(c, tn*.86), s.vert(c+side*w+UP*fold*w, tn*.95)]
        if prev:
            for k in (0, 1): s.face([prev[k], prev[k+1], row[k+1], row[k]], [(0, 0)]*4, mat)
        prev = row

def bamboo():
    r = random.Random(4); s = Shape()
    greens = [flat('b%d' % i, c) for i, c in enumerate(['6c9a3e', '86b04a', '5b8a38', 'a2bf5c', 'c0bf6a'])]
    twig = flat('btwig', '7c8a42')
    def twigline(a, b, w): s.tube([a, (Vector(a)+Vector(b))/2+Vector((r.uniform(-.03, .03), 0, 0)), b], [w, w*.8, w*.4], twig, 5)
    main = [Vector((0, 0, 0)), Vector((.03, .45, 0)), Vector((-.03, .95, 0)), Vector((.02, 1.4, 0))]
    s.tube(main, [.013, .010, .007, .004], twig, 5)
    def fan(p, ang, n, L):
        for i in range(n):
            a = ang+(i-(n-1)/2)*.42+r.uniform(-.1, .1); ln = L*r.uniform(.75, 1.1)
            blade(s, p, (cos(a), sin(a), 0), ln, ln*.075, r.choice(greens[:4]) if r.random() < .94 else greens[4], z=r.uniform(0, .25), curl=r.uniform(-.2, .2), tint=r.uniform(.78, 1.12))
    for i in range(9):
        t = .16+i*.095; p = main[0].lerp(main[3], t); sd = 1 if i % 2 else -1
        a = pi/2-sd*r.uniform(.75, 1.15); L = .46*(1-.45*t)
        q = p+Vector((cos(a), sin(a), 0))*L
        twigline(p, q, .006)
        fan(q, a-.12*sd, r.choice([4, 5, 5]), r.uniform(.36, .47))
        fan(p.lerp(q, .5), a+sd*.55, 2, .33)
    fan(main[3], pi/2, 5, .42)
    return bake_card('bamboo_spray', [add('spray', s.mesh('spray'))], 1.6, 1.9, 1024)

def fern():
    r = random.Random(9); s = Shape()
    gs = [flat('f%d' % i, c) for i, c in enumerate(['6f9f42', '86b34c', '5f9340'])]; stem = flat('fstem', '7a6a35')
    s.tube([(0, 0, 0), (.01, 1, 0), (0, 1.98, 0)], [.014, .010, .003], stem, 6)
    n = 25
    for i in range(n):
        t = i/(n-1); y = .16+1.8*t
        L = .40*sin(pi*(.16+.84*(1-t)**.85)/1.18)**.9*(1-t)**.38+.015
        for sd in (-1, 1):
            a = .28+.32*t; d = Vector((sd*cos(a), sin(a), 0)); p0 = Vector((0, y, .01*(i % 2)))
            s.tube([p0, p0+d*L], [.004, .0015], gs[1], 4)
            m = max(4, int(L/.021)); tn = .84+.3*t+r.uniform(-.08, .08)
            for j in range(m):          # each pinna carries its own little leaflets
                u = (j+.4)/m; q = p0+d*L*u; ll = .036*(1-u)**.6+.008
                for k in (-1, 1):
                    dd = (Vector((-d.y, d.x, 0))*k+d*.75)
                    blade(s, q, dd, ll, .0125, gs[(i+j) % 3], z=.012*k, seg=3, tint=tn*(.86+.3*u), shape=.6)
    return bake_card('fern_frond', [add('frond', s.mesh('frond'))], 1.0, 2.0, 1024)

def blossom():
    r = random.Random(21); s = Shape()
    petal = [flat('p%d' % i, c, .5) for i, c in enumerate(['fff3f6', 'fbdfe8', 'fdeaf0', 'f6c6d6'])]
    core = flat('core', 'c25a78'); anther = flat('anther', 'e8bd55'); twig = flat('ctwig', '59382f', .9); young = flat('young', '8a5a3a'); green = flat('cgreen', '7d8f45')
    def flower(c, R, tilt, yaw, tone):
        M = Matrix.Rotation(yaw, 3, 'Z') @ Matrix.Rotation(tilt, 3, 'X')
        for i in range(5):
            a = tau*i/5; e = Vector((cos(a), sin(a), 0)); f = Vector((-sin(a), cos(a), 0)); rows = []
            for t, w in ((.08, .05), (.35, .27), (.65, .36), (.88, .29), (1, .16)):
                cup = .22*t*t
                row = []
                for k in (-1, -.5, 0, .5, 1):
                    notch = .10*max(0, 1-abs(k)*1.8) if t == 1 else 0
                    p = e*(t-notch)+f*w*k+UP*(cup+.05*k*k)
                    col = Vector((1, 1, 1)).lerp(Vector((.86, .52, .64)), max(0, .55-t)*1.25)*(.97+.03*abs(k))
                    row.append(s.vert(c+M @ (p*R), col))
                rows.append(row)
            for x, y in zip(rows, rows[1:]):
                for k in range(4): s.face([x[k], x[k+1], y[k+1], y[k]], [(0, 0)]*4, petal[tone])
        s.lathe(c+M @ Vector((0, 0, .06*R)), [(.13*R, 0), (.07*R, .06*R), (0, .07*R)], core, 7)
        for i in range(9):
            a = i*2.4; e = M @ (radial(a)*.27*R*(.7+.3*(i % 3)/2)+UP*.3*R)
            s.tube([c, c+e], [.008*R, .008*R], petal[3], 3); s.block(c+e, (.055*R,)*3, anther, bevel=0)
    for i in range(7):
        a = tau*i/7+.3; e = Vector((cos(a)*.8, .95+sin(a)*.8, -.25))
        s.tube([(0, .95, -.3), Vector((0, .95, -.3)).lerp(e, .5)+Vector((.05, .04, 0)), e], [.022, .015, .007], twig, 6)
    pts = []
    for tries in range(6000):
        a = r.random()*tau; rad = .86*r.random()**.52
        if rad > .60+.42*noise.noise(Vector((cos(a)*rad*5, sin(a)*rad*5, 3.3))): continue
        p = Vector((cos(a)*rad, .95+sin(a)*rad, 0))
        if all((p-q).length > .098 for q in pts): pts.append(p)
    for p in pts:
        z = .32*(1-((p.x**2+(p.y-.95)**2)/.8))+r.uniform(-.09, .11)
        flower(Vector((p.x, p.y, z)), r.uniform(.092, .122), r.uniform(-.75, .75), r.random()*tau, r.choice([0, 0, 2, 2, 1, 3]))
    for i in range(16):
        a = r.random()*tau; p = Vector((cos(a)*r.uniform(.6, .82), .95+sin(a)*r.uniform(.6, .82), r.uniform(-.1, .1)))
        blade(s, p, radial(a+r.uniform(-.6, .6)), r.uniform(.13, .2), .034, r.choice([young, young, green]))
    return bake_card('sakura_cluster', [add('cluster', s.mesh('cluster'))], 1.9, 1.9, 1024)

def broadleaf():
    r = random.Random(33); s = Shape()
    gs = [flat('l%d' % i, c) for i, c in enumerate(['669639', '7dab45', '56883a', '98bd58'])]; twig = flat('ltwig', '5d4a34', .9)
    for i in range(19):
        ring = i < 11; a = tau*i/(11 if ring else 8)+r.uniform(-.2, .2); L0 = r.uniform(.62, .84) if ring else r.uniform(.3, .5)
        e = Vector((cos(a)*L0, .95+sin(a)*L0, 0 if ring else .25)); c = Vector((0, .95, -.15))
        s.tube([c, c.lerp(e, .55)+Vector((.04, -.03, 0)), e], [.014, .010, .004], twig, 5)
        for j in range(15 if ring else 11):
            t = .2+j*.06; p = c.lerp(e, t); b = a+(1 if j % 2 else -1)*r.uniform(.4, 1.3); L = r.uniform(.12, .19)
            blade(s, p, radial(b), L, L*.30, r.choice(gs), z=r.uniform(0, .3), tint=r.uniform(.78, 1.12), shape=.75)
    return bake_card('broadleaf_cluster', [add('leaves', s.mesh('leaves'))], 1.9, 1.9, 1024)

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for f in (bamboo, fern, blossom, broadleaf): print(f())
