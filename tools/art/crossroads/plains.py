"""Crossroads: the plains, the farm, the railway and the station.
python3 tools/art/crossroads/plains.py [--photo=<folder>] [--only=Name,Name]"""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'story'))
from skit import *
import mats as T, war as W, cards as C

R = random.Random(1869)
flat, blade = C.flat, C.blade
rod, quad, rivets = W.rod, W.quad, W.rivets

# ------------------------------------------------------------------ plants, photographed onto cards
def drygrass():
    r = random.Random(3); s = Shape(); g = [flat('g%d' % i, c, .8) for i, c in enumerate(['c79a45', 'dcb65c', 'a8742f', 'e6c877', '8f6a34'])]
    for i in range(110):
        x = r.gauss(0, .17); a = pi/2-x*1.5+r.uniform(-.28, .28); L = r.uniform(.35, .98)*(1-abs(x)*.7)
        blade(s, (x, 0, r.uniform(-.1, .1)), (cos(a), sin(a), 0), L, .010+.007*r.random(), r.choice(g), z=r.uniform(-.1, .2), curl=r.uniform(-.28, .28), seg=6, tint=r.uniform(.72, 1.12), shape=.55)
    for i in range(12):      # seed heads
        x = r.uniform(-.3, .3); y = r.uniform(.6, .92)
        for k in range(9): blade(s, (x+.012*sin(k*2), y+k*.012, .15), (.5*(1 if k % 2 else -1), 1, 0), .05, .007, g[3], seg=3)
    return C.bake_card('drygrass', [add('dg', s.mesh('dg'))], 1.0, 1.0, 512)

def wheat():
    r = random.Random(5); s = Shape(); g = [flat('w%d' % i, c, .7) for i, c in enumerate(['d9a53c', 'e9bf5b', 'c58a2c', 'f0d383'])]
    for i in range(26):
        x = (i-12.5)*.034+r.uniform(-.02, .02); h = r.uniform(.70, .90); lean = r.uniform(-.09, .09); z = r.uniform(-.1, .1); pts = [Vector((x, 0, z)), Vector((x+lean*.3, h*.5, z)), Vector((x+lean, h, z))]
        s.tube(pts, [.0055, .005, .004], g[i % 2], 4)
        for k in range(11):    # the ear
            for q in (-1, 1): blade(s, pts[2]+Vector((q*.006, k*.0145-.03, .01*(k % 2))), (q*.42, 1, 0), .042, .0085, g[(i+k) % 4], seg=3, tint=r.uniform(.85, 1.1), shape=.7); blade(s, pts[2]+Vector((q*.01, k*.0145, 0)), (q*.30, 1, 0), .13, .0016, g[3], seg=2)
        for k in range(2): blade(s, pts[0].lerp(pts[2], r.uniform(.15, .6)), (r.choice((-1, 1))*.8, 1, 0), r.uniform(.2, .34), .011, g[2], curl=r.uniform(-.5, .5), seg=6)
    return C.bake_card('wheat', [add('wh', s.mesh('wh'))], 1.0, 1.1, 512)

def leaves(name, tones, seed, L=(.12, .19), w=.33, n=19):
    r = random.Random(seed); s = Shape(); gs = [flat(f'{name}{i}', c) for i, c in enumerate(tones)]; twig = flat(name+'tw', '5a3a24', .9)
    for i in range(n):
        ring = i < n*.58; a = tau*i/(n*.58 if ring else n*.42)+r.uniform(-.2, .2); L0 = r.uniform(.62, .84) if ring else r.uniform(.3, .5); e = Vector((cos(a)*L0, .95+sin(a)*L0, 0 if ring else .25)); c = Vector((0, .95, -.15))
        s.tube([c, c.lerp(e, .55)+Vector((.04, -.03, 0)), e], [.014, .010, .004], twig, 5)
        for j in range(15 if ring else 11): t = .2+j*.06; p = c.lerp(e, t); b = a+(1 if j % 2 else -1)*r.uniform(.4, 1.3); l = r.uniform(*L); blade(s, p, radial(b), l, l*w, r.choice(gs), z=r.uniform(0, .3), tint=r.uniform(.74, 1.12), shape=.75)
    return C.bake_card(name, [add(name, s.mesh(name))], 1.9, 1.9, 1024)

def tuft(mat, w, h, n, seed, spread=.16):
    r = random.Random(seed); s = Shape()
    for k in range(n):
        a = pi*k/n+r.uniform(-.2, .2); q = radial(r.random()*tau)*spread*r.random()**.5; t = r.uniform(.8, 1.1); hh = h*r.uniform(.8, 1.12)
        s.card(q, UP+radial(a+pi/2)*r.uniform(-.14, .14), radial(a), w*r.uniform(.85, 1.1), hh, mat, normal=(UP*.9+radial(a)*.25).normalized(), tint=(t, t, t), bend=r.uniform(-.10, .10))
    return s

def bush(M, leaf, size, n, card, seed, core='bushcore', berries=0):
    """Dense cover: a dark opaque heart so you can't see through it, leaf cards all round."""
    r = random.Random(seed); s = Shape(); size = Vector(size); c0 = UP*size.z*.92
    ball(s, c0, size*.80, M[core], seg=8)
    for i in range(5): a = i*tau/5+seed; s.tube([radial(a)*.10-UP*.1, radial(a)*.25+UP*size.z*.5, radial(a)*size.x*.7+UP*size.z*1.1], [.05, .035, .015], M['bark'], 6)
    for k in range(n):
        z = 1-1.72*(k+.5)/n; a = k*2.39996+r.uniform(-.3, .3); q = radial(a)*(1-z*z)**.5+UP*z; lump = 1+.16*sin(a*3+seed)+.10*sin(a*5+z*4); p = c0+Vector([q[i]*size[i]*lump*r.uniform(.86, 1.04) for i in range(3)]); p.z = max(p.z, card*.22)
        soft = (q+UP*.35).normalized(); face = (soft+Vector((r.uniform(-.8, .8), r.uniform(-.8, .8), r.uniform(-.8, .8)))).normalized(); up = face.orthogonal(); up.rotate(Matrix.Rotation(r.random()*tau, 3, face)); w = card*r.uniform(.8, 1.2); t = (.62+.34*max(0, q.z*.7+.3))*r.uniform(.9, 1.1)
        s.card(p-up*w*.5, up, face, w, w, M[leaf], normal=soft, tint=(t, t, t))
        if k < berries: ball(s, c0+Vector([q[i]*size[i]*lump*1.02 for i in range(3)]), .062, M['berry'], seg=3)
    return s

def cottonwood(M, v):
    K = 1.25; k = lambda *p: tuple(x*K for x in p)
    c = [(k(0, 0, 2.0), k(.1, .05, 2.9), k(0, 0, 4.2), k(1.5, 1.5, 1.35)), (k(0, 0, 1.9), k(.5, -.1, 2.5), k(1.15, -.4, 3.2), k(1.15, 1.1, .95)), (k(0, 0, 1.95), k(-.5, .2, 2.5), k(-1.05, .6, 3.4), k(1.1, 1.1, .95)), (k(0, 0, 2.05), k(-.05, -.5, 2.7), k(-.3, -1.05, 3.6), k(1.05, 1.05, .9)), (k(0, 0, 2.05), k(.05, .5, 2.6), k(.35, 1.1, 3.0), k(1.0, 1.0, .85))]
    import models as MO
    MO.M.update(bark=M['bark']); limbs = dict(trunk=dict(p=[(0, 0, -.2), (0, 0, .1), (.05, .02, 1.0), (-.03, .05, 1.9), (0, 0, 2.8), (0, 0, 3.4)], r=[.46, .38, .28, .25, .22, .12]), r=[.14, .09, .04])
    return MO.tree(30+v, (limbs, c, dict(n=105, s=.98, m=M['gold' if v else 'rust_leaf'], tint=lambda l, z: (l, l, l*.95)), None))

def deadtree(M):
    s = Shape(); r = random.Random(8)
    def grow(p, d, L, w, dep):
        pts = [p]; q = Vector(p)
        for i in range(4): d = (d+Vector((r.uniform(-.3, .3), r.uniform(-.3, .3), r.uniform(-.12, .2)))).normalized(); q = q+d*L/4; pts.append(q)
        s.tube(pts, [w, w*.86, w*.72, w*.58, w*.42], M['bark'], max(4, 11-dep*2), u=max(1, 3-dep), vscale=.6, bump=.25 if dep < 2 else 0, seed=dep)
        if dep < 4:
            for i in range(3 if dep else 4): a = r.random()*tau; grow(pts[r.choice((2, 3, 4))], (d*.65+radial(a)*.85+UP*.15).normalized(), L*r.uniform(.5, .72), w*.42, dep+1)
    grow(Vector((0, 0, -.2)), Vector((.08, 0, 1)), 2.6, .30, 0); return s

# ------------------------------------------------------------------ stone, sculpted then baked
def strata(p, seed):
    z = p[:, 2]+.10*noise3(p, .7, seed+9, 2); band = noise3(np.stack([z*0, z*0+3.3, z*2.6], 1), 1.0, seed+4, 4); fine = noise3(np.stack([p[:, 0]*.12, p[:, 1]*.12, z*7], 1), 1.0, seed+5, 3); return band, fine

def rockskin(seed, k=1.0):
    def detail(p, n):
        big = noise3(p, 1.0/k, seed, 4); mid = noise3(p, 3.2/k, seed+1, 4); fin = noise3(p, 11/k, seed+2, 3); band, fine = strata(p/k, seed); crack = np.exp(-(noise3(p, 1.7/k, seed+3, 3)/.03)**2)
        push = k*(.10*big+.045*mid+.012*fin+.035*np.round(band*4)/4+.015*fine-.05*crack)
        a, b, c, d = hexes('7a341a', 'b4572a', 'd98a4a', 'e8b878'); col = mix(mix(a, b, .5+1.3*band), c, .35+1.1*fine+.5*mid); col = mix(col, d, np.clip(n[:, 2]*1.4-.75, 0, 1)*(.6+.5*big)); col = mix(col, a*.45, .75*crack+.5*np.clip(-n[:, 2], 0, 1)); col = col*(.85+.25*fin[:, None])
        return push, col, .82+.12*mid, np.zeros(len(p))
    return detail

def rock(M, name, balls, seed, tris=1400, k=1.0, vox=.05):
    s = Shape()
    for c, r, yaw in balls: t = Shape(); t.block((0, 0, 0), (r[0]*2, r[1]*2, r[2]*2), M['stone'], bevel=min(r)*.42); merge(s, t, at(c, rz(yaw) @ rx(.08*sin(yaw*7)))); ball(s, c, Vector(r)*.98, M['stone'], rz(yaw), 10)
    return sculpt(name, s, rockskin(seed, k), voxel=vox, tris=tris, res=1024, smooth=5)

# ------------------------------------------------------------------ the farm
def bale(M):
    s = Shape(); s.block((0, 0, .40), (1.5, .78, .80), M['straw'], bevel=.07, scale=1.1)
    for x in (-.42, .42): s.block((x, 0, .40), (.022, .80, .82), M['rope'], bevel=.008)
    for i in range(70): f = R.choice((0, 1, 2)); p = Vector((R.uniform(-.72, .72), R.uniform(-.36, .36), .82)) if f == 0 else Vector((R.uniform(-.72, .72), R.choice((-1, 1))*.41, R.uniform(.05, .78))); d = Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-.3, .8)))*.10; s.tube([p, p+d], [.004, .002], M['straw'], 3)
    return s

def roundbale(M):
    s = Shape(); x = Vector((1, 0, 0)); turned(s, (-.65, 0, .85), (1, 0, .85), [(0, .02), (.35, 0), (.80, .03), (.85, .10), (.85, 1.20), (.80, 1.27), (.35, 1.30), (0, 1.28)], M['strawroll'], 30, u=4, vs=1)
    for k in range(6): turned(s, (-.5+k*.2, 0, .85), (1, 0, .85), [(.852, 0), (.862, .01), (.852, .02)], M['rope'], 24)
    return s

def pumpkin(M):
    s = Shape(); n = 40; m = 12; V = []
    for j in range(m+1):
        t = pi*j/m; row = []
        for i in range(n+1): a = tau*i/n; rib = .90+.10*abs(cos(a*5))**.6; rr = sin(t)*.36*rib; z = .25-cos(t)*.25*(1-.18*(1-sin(t))); row.append((s.vert(radial(a)*rr+UP*z, .8+.2*rib*sin(t)), (i/n*4, j/m)))
        V.append(row)
    for a, b in zip(V, V[1:]):
        for i in range(n): q = [a[i], a[i+1], b[i+1], b[i]]; s.face([k[0] for k in q], [k[1] for k in q], M['pumpkin'])
    s.tube([(0, 0, .45), (.02, .01, .53), (.08, .03, .60)], [.05, .034, .036], M['bark'], 7, cap=True); return s

def scarecrow(M):
    s = Shape(); rod(s, (0, 0, 0), (0, 0, 2.0), .05, M['post']); rod(s, (-.95, 0, 1.42), (.95, 0, 1.42), .04, M['post']); s.lathe((0, 0, .72), [(.27, 0), (.30, .1), (.23, .45), (.30, .74), (.13, .88)], M['shirt'], 18, u=2)
    for q in (-1, 1): s.tube([(q*.2, 0, 1.48), (q*.55, .02, 1.45), (q*.88, 0, 1.40)], [.13, .10, .12], M['shirt'], 10, u=1, vscale=2); [s.tube([(q*.86, 0, 1.40), (q*(1.02+.05*sin(k)), .06*cos(k*2), 1.40+.07*sin(k*2.4))], [.008, .003], M['straw'], 3) for k in range(9)]; s.tube([(q*.13, 0, .80), (q*.16, .03, .45), (q*.17, 0, .15)], [.13, .12, .13], M['denim'], 10, u=1, vscale=2)
    ball(s, (0, 0, 1.80), (.20, .19, .23), M['sack'], seg=10); s.lathe((0, 0, 1.92), [(.44, -.03), (.40, .0), (.21, .03), (.19, .17), (.12, .24), (0, .26)], M['strawroll'], 24, u=3)
    for x in (-.075, .075): ball(s, (x, .175, 1.84), .025, M['iron'], seg=5)
    s.tube([(-.09, .17, 1.73), (0, .195, 1.71), (.09, .17, 1.73)], [.007]*3, M['iron'], 4); return s

def tractor(M):
    s = Shape(); A, D, Y = M['red'], M['iron'], M['yellow']; s.block((0, .75, 1.02), (.78, 1.75, .62), A, bevel=.12, scale=.8); s.block((0, 1.62, 1.0), (.70, .06, .56), D, bevel=.02); [s.block((-.27+k*.09, 1.66, 1.0), (.03, .03, .50), Y, bevel=.005) for k in range(7)]; s.block((0, .6, .62), (.46, 2.2, .30), D, bevel=.05); s.block((0, -.72, .80), (.85, .95, .34), D, bevel=.08)
    for q in (-1, 1):
        turned(s, (q*.55, -.75, .82), (q*9, -.75, .82), [(.42, .02), (.78, 0), (.83, .05), (.83, .36), (.78, .42), (.42, .40)], M['rubber'], 34, u=8); turned(s, (q*.60, -.75, .82), (q*9, -.75, .82), [(.43, .02), (.41, .05), (.16, .12), (.16, .24), (0, .26)], Y, 24)
        for k in range(20): a = tau*k/20; p = Vector((q*.76, -.75+cos(a)*.835, .82+sin(a)*.835)); s.block(p, (.36, .07, .06), M['rubber'], rx(a+pi/2) @ rz(q*.45), .015)
        turned(s, (q*.42, 1.35, .42), (q*9, 1.35, .42), [(.22, .02), (.40, 0), (.42, .03), (.42, .17), (.40, .20), (.22, .18)], M['rubber'], 26, u=5); turned(s, (q*.46, 1.35, .42), (q*9, 1.35, .42), [(.23, .01), (.10, .06), (0, .12)], Y, 18); s.tube([(q*.95, -1.45, 1.15), (q*.95, -1.1, 1.72), (q*.95, -.5, 1.80), (q*.95, -.02, 1.45)], [.03]*4, A, 6); s.block((q*.93, -.75, 1.76), (.42, 1.15, .05), A, None, .02); turned(s, (q*.27, 1.60, 1.42), (q*.27, 9, 1.42), [(0, 0), (.09, .02), (.11, .14), (.09, .15), (0, .12)], M['lamp'], 14)
    rod(s, (.2, 1.0, 1.3), (.2, 1.0, 2.05), .045, D); s.block((0, -.72, 1.16), (.55, .5, .08), D, bevel=.03); s.block((0, -.98, 1.42), (.55, .06, .42), D, rx(-.15), .03); rod(s, (0, -.05, 1.28), (0, -.32, 1.62), .025, D); turned(s, (0, -.32, 1.62), (0, -.50, 1.85), [(.19, 0), (.215, .012), (.19, .024), (.17, .012), (.19, 0)], D, 22); return s

def fence(M):
    """2.4 m of split rail."""
    s = Shape()
    for x in (-1.2, 1.2): s.tube([(x, 0, -.1), (x+.01, 0, .6), (x, .01, 1.22)], [.085, .078, .072], M['post'], 7, vscale=.8, cap=True, bump=.12, seed=x)
    for k, z in enumerate((.34, .68, 1.02)): s.tube([(-1.28, .05*(1 if k % 2 else -1), z+.02), (0, .02, z+R.uniform(-.03, .03)), (1.28, .05*(1 if k % 2 else -1), z-.01)], [.05, .058, .047], M['post'], 6, vscale=.8, cap=True, bump=.2, seed=k)
    return s

def windmill(M):
    s = Shape(); top = 8.6; P = lambda q, z: Vector((q[0]*(1.25-.95*z/top), q[1]*(1.25-.95*z/top), z)); Q = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for q in Q: bar(s, P(q, -.1), P(q, top), .15, M['post'])
    for k in range(6):
        z0, z1 = k*top/6, (k+1)*top/6
        for a, b in zip(Q, Q[1:]+Q[:1]): bar(s, P(a, z1), P(b, z1), .09, M['post']); rod(s, P(a, z0), P(b, z1), .02, M['iron'], 5); rod(s, P(b, z0), P(a, z1), .02, M['iron'], 5)
    s.block((0, 0, top+.05), (1.1, 1.1, .10), M['post'], bevel=.02); turned(s, (0, -.45, top+.55), (0, 9, top+.55), [(0, 0), (.20, .02), (.24, .12), (.24, .70), (.16, .85), (0, .88)], M['iron'], 18); rod(s, (0, 0, .1), (0, 0, top), .03, M['iron'], 6)
    bar(s, (0, -.4, top+.55), (0, -2.1, top+.65), (.05, .08), M['iron']); s.block((0, -2.45, top+.68), (.04, 1.1, .95), M['red'], bevel=.01)
    for k in range(18): z = .5+k*.45; a, b = P((-1, 1), z), P((1, 1), z); c = (a+b)/2; rod(s, c+Vector((-.22, .05, 0)), c+Vector((.22, .05, 0)), .018, M['iron'], 5)
    return s

def rotor(M):
    s = Shape(); y = Vector((0, 1, 0)); turned(s, (0, -.1, 0), y, [(0, 0), (.16, .02), (.18, .16), (.10, .26), (0, .28)], M['iron'], 16); n = 18
    for k in range(n):
        a = tau*k/n; d = Vector((cos(a), 0, sin(a))); t = Vector((-sin(a), 0, cos(a))); c = d*1.38; X = Matrix((t, y, d)).transposed(); s.block(c, (.40, .025, 1.25), M['zinc'] if k % 6 else M['red'], X @ rz(.42), .006, tint=R.uniform(.85, 1.08)); rod(s, d*.12, d*2.0, .012, M['iron'], 4)
    for r in (.85, 1.85): s.tube([(cos(tau*k/36)*r, .05, sin(tau*k/36)*r) for k in range(37)], [.018]*37, M['iron'], 5)
    return s

def silo(M):
    s = Shape(); s.lathe((0, 0, 0), [(2.3, 0), (2.3, .35), (2.1, .36)], M['stone'], 40, u=6); prof = [(2.1, .36)]
    for k in range(48): prof.append((2.1+(.035 if k % 2 else 0), .36+(k+1)*.158))
    s.lathe((0, 0, 0), prof, M['zinc'], 44, u=6, vscale=.5, sharp=70); z = prof[-1][1]; s.lathe((0, 0, z), [(2.22, -.05), (2.22, .10), (1.9, .62), (1.25, 1.12), (.45, 1.42), (.42, 1.6), (0, 1.66)], M['red'], 40, u=6)
    for k in range(5): s.lathe((0, 0, 1.0+k*1.5), [(2.13, 0), (2.17, .01), (2.17, .09), (2.13, .10)], M['iron'], 40, u=6)
    for q in (-.24, .24): rod(s, (q, 2.24, .3), (q, 2.24, z), .025, M['iron'], 6)
    for k in range(24): rod(s, (-.24, 2.24, .5+k*.31), (.24, 2.24, .5+k*.31), .016, M['iron'], 5)
    s.block((0, 2.14, .95), (.95, .10, 1.3), M['red'], bevel=.03); return s

def trough(M):
    s = Shape()
    for q in (-1, 1): s.block((0, q*.42, .34), (2.3, .08, .55), M['post'], rx(q*-.10), .02); s.block((q*1.12, 0, .34), (.08, .80, .55), M['post'], bevel=.02); s.block((q*.8, 0, .06), (.16, .95, .14), M['post'], bevel=.02)
    s.block((0, 0, .50), (2.16, .74, .02), M['water'], bevel=0); return s

# ------------------------------------------------------------------ station and line
def watertower(M):
    """Deck 5.6 m up, tank above it. Legs at +-1.9."""
    s = Shape(); Q = [(-1.9, -1.9), (1.9, -1.9), (1.9, 1.9), (-1.9, 1.9)]
    for x, y in Q: s.block((x, y, 2.75), (.32, .32, 5.5), M['post'], bevel=.04, scale=.8); s.block((x, y, .12), (.6, .6, .26), M['stone'], bevel=.04)
    for a, b in zip(Q, Q[1:]+Q[:1]):
        for z0, z1 in ((.6, 2.8), (2.9, 5.2)): bar(s, (*a, z0), (*b, z1), .11, M['post']); bar(s, (*b, z0), (*a, z1), .11, M['post'])
        bar(s, (*a, 2.85), (*b, 2.85), .16, M['post'])
    s.lathe((0, 0, 5.38), [(0, 0), (3.35, 0), (3.35, .20), (0, .20)], M['plank'], 28, u=6, vscale=.4); prof = [(2.0, 0), (2.06, 3.0)]; s.lathe((0, 0, 5.60), prof, M['barrel'], 40, u=8, vscale=.33)
    for z in (.2, .9, 1.6, 2.3, 2.85): s.lathe((0, 0, 5.60+z), [(2.07, 0), (2.10, .01), (2.10, .09), (2.07, .10)], M['iron'], 40, u=8)
    s.lathe((0, 0, 8.6), [(2.35, -.05), (2.35, .05), (.25, 1.15), (.22, 1.4), (0, 1.5)], M['red'], 32, u=6); a0 = tau/28
    for k in range(28):
        if k in (6, 7, 8): continue
        a = a0*k; rod(s, radial(a)*3.22+UP*5.58, radial(a)*3.22+UP*6.45, .035, M['post'], 6); rod(s, radial(a)*3.22+UP*6.45, radial(a+a0)*3.22+UP*6.45, .04, M['post'], 6)
    s.tube([(2.05, 0, 6.1), (2.7, 0, 5.9), (3.3, 0, 5.2), (3.55, 0, 4.2)], [.13, .13, .13, .15], M['iron'], 12); quad(s, (0, 2.115, 7.2), 2.6, .82, (0, 1, .02), M['sign']); quad(s, (0, -2.115, 7.2), 2.6, .82, (0, -1, .02), M['sign']); return s

def crossbuck(M):
    s = Shape(); rod(s, (0, 0, 0), (0, 0, 3.5), .07, M['cream'], 12); s.block((0, 0, .08), (.5, .5, .16), M['stone'], bevel=.03)
    for q in (-1, 1): s.block((0, .09, 3.05), (1.7, .04, .24), M['cream'], ry(q*.70), .01); s.block((0, .115, 3.05), (1.5, .012, .05), M['red'], ry(q*.70), .002)
    s.block((0, .02, 2.2), (1.15, .10, .12), M['iron'], bevel=.02)
    for x in (-.45, .45): turned(s, (x, .02, 2.2), (x, 9, 2.2), [(0, 0), (.24, 0), (.24, .03), (.12, .06), (.12, .10), (.14, .24), (.12, .24), (.10, .12), (0, .11)], M['iron'], 20)
    return s

def crosslamp(M):
    s = Shape(); turned(s, (0, 0, 0), (0, 9, 0), [(.105, 0), (.09, .035), (.05, .055), (0, .06)], M['lampred'], 18); return s

def gate(M):
    """Barrier arm along +X from its pivot; counterweight behind."""
    s = Shape(); s.block((2.7, 0, 0), (6.2, .07, .14), M['cream'], bevel=.015)
    for k in range(6): s.block((.55+k*1.0, 0, 0), (.45, .076, .146), M['red'], bevel=.01)
    s.block((-.75, 0, 0), (.55, .22, .45), M['iron'], bevel=.04)
    for k in range(3): turned(s, (1.2+k*1.9, 0, .10), (1.2+k*1.9, 0, 9), [(.06, 0), (.07, .05), (.04, .11), (0, .12)], M['lampred'], 10)
    return s

def semaphore(M):
    s = Shape(); s.lathe((0, 0, 0), [(.22, 0), (.22, .12), (.10, .2), (.075, 5.6), (.12, 5.65), (0, 5.9)], M['iron'], 14, u=2); s.block((.72, .06, 5.1), (1.3, .05, .26), M['red'], ry(.5), .015); s.block((1.1, .09, 4.88), (.14, .012, .27), M['cream'], ry(.5), .002)
    turned(s, (.02, .08, 5.1), (.02, 9, 5.1), [(.14, 0), (.15, .08), (.10, .10), (0, .08)], M['lampred'], 14); turned(s, (.02, .08, 4.75), (.02, 9, 4.75), [(.11, 0), (.12, .08), (0, .06)], M['lamp'], 14)
    for k in range(14): rod(s, (-.16, -.12, .5+k*.33), (.16, -.12, .5+k*.33), .013, M['iron'], 5)
    for q in (-.16, .16): rod(s, (q, -.12, .2), (q, -.12, 5.0), .017, M['iron'], 5)
    return s

def bench(M):
    s = Shape()
    for k in range(4): s.block((0, -.18+k*.13, .47), (1.8, .11, .045), M['plank'], bevel=.012)
    for k in range(3): s.block((0, -.30-.03*k, .62+k*.15), (1.8, .035, .12), M['plank'], rx(.18), .012)
    for x in (-.75, .75): s.tube([(x, .24, 0), (x, .22, .42), (x, -.26, .44), (x, -.40, 1.0)], [.028]*4, M['iron'], 7); s.tube([(x, -.32, 0), (x, -.24, .42)], [.028]*2, M['iron'], 7)
    return s

def cart(M):
    s = Shape(); s.block((0, 0, .62), (1.25, 2.3, .10), M['plank'], bevel=.02); [bar(s, (x, -1.1, .55), (x, 1.1, .55), .09, M['post']) for x in (-.45, .45)]
    for y in (-.68, .68):
        for x in (-1, 1): W.wheel(s, (x*.62, y, .34), .30, .08, M, 8)
    for k in range(5): bar(s, (-.55+k*.275, -1.12, .65), (-.55+k*.275, -1.16, 1.45), .05, M['post'])
    bar(s, (-.62, -1.15, 1.42), (.62, -1.15, 1.42), .07, M['post'])
    for p, z, m in (((-.2, .2), (.80, .5, .52), 'leather'), ((.28, -.45), (.55, .8, .40), 'red'), ((-.25, -.55), (.45, .62, .65), 'yellow'), ((-.1, .2), (.55, .36, .26), 'denim')): h = .67 if m != 'denim' else 1.19; s.block((*p, h+z[2]/2), z, M[m], rz(R.uniform(-.15, .15)), .05, .8); [s.block((p[0]+q*z[0]*.28, p[1], h+z[2]/2), (.05, z[1]*1.01, z[2]*1.01), M['iron'], rz(0), .01) for q in (-1, 1)]
    return s

def clock(M):
    s = Shape(); s.lathe((0, 0, 0), [(.26, 0), (.26, .10), (.14, .22), (.075, .5), (.065, 3.2), (.12, 3.25), (.05, 3.35)], M['iron'], 16, u=2); s.lathe((0, 0, 1.2), [(.08, 0), (.12, .04), (.12, .10), (.08, .14)], M['brass'], 14)
    for q in (-1, 1): turned(s, (0, 0, 3.72), (0, q, 3.72), [(.44, 0), (.46, .10), (.42, .16), (.38, .13)], M['iron'], 30); turned(s, (0, q*.10, 3.72), (0, q*9, 3.72), [(.40, 0), (0, .012)], M['dial'], 30); s.block((.0, q*.125, 3.82), (.028, .01, .24), M['iron'], None, .002); s.block((q*-.09, q*.125, 3.69), (.21, .01, .03), M['iron'], ry(q*.3), .002)
    s.lathe((0, 0, 4.16), [(.10, 0), (.05, .06), (.07, .12), (0, .2)], M['brass'], 12); return s

def barrel(M):
    s = Shape(); s.lathe((0, 0, 0), [(0, .02), (.29, .02), (.30, 0), (.36, .25), (.385, .5), (.36, .75), (.30, 1.0), (.28, .97), (0, .97)], M['barrel'], 22, u=3, vscale=.8); [s.lathe((0, 0, z), [(r, 0), (r+.012, .01), (r+.012, .06), (r, .07)], M['iron'], 22, u=3) for z, r in ((.10, .328), (.30, .368), (.63, .372), (.84, .334))]; return s

def wagon(M):
    """A covered wagon: canvas the sun shines through."""
    s = Shape(); s.block((0, 0, 1.0), (1.5, 3.6, .12), M['plank'], bevel=.02); n = 12
    for q in (-1, 1): [s.block((q*.80, 0, 1.18+k*.22), (.06, 3.7, .20), M['redwood'], ry(q*.12), .015) for k in range(3)]; s.block((0, q*1.82, 1.38), (1.55, .06, .66), M['redwood'], bevel=.02)
    for y in (-1.15, 1.2):
        r = .72 if y < 0 else .58
        for q in (-1, 1): W.wheel(s, (q*.98, y, r), r-.05, .10, M, 12)
        rod(s, (-1, y, r), (1, y, r), .05, M['post'])
    bar(s, (0, 1.6, .75), (0, 3.6, .35), .10, M['post']); rows = []
    for j in range(17):
        y = -2.0+4.0*j/16; fl = .10*abs(sin(j*pi/4)); lean = .16*((y/2)**2)*(1 if y > 0 else 1); row = []
        for i in range(n+1): a = pi*i/n; rr = 1.0-fl*sin(a)*.6; row.append((s.vert((cos(a)*.88*rr, y+(.22*sin(a) if y > 0 else -.22*sin(a))*(y/2)**2, 1.72+sin(a)*1.35*rr+lean*sin(a)), 1), (i/n*2, j/8)))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(n): q = [a[i], a[i+1], b[i+1], b[i]]; s.face([k[0] for k in q], [k[1] for k in q], M['canvas'])
    return s

def tumbleweed(M):
    s = Shape(); r = random.Random(4)
    for k in range(46):
        d = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized(); e = d.orthogonal(); e.rotate(Matrix.Rotation(r.random()*tau, 3, d)); R0 = r.uniform(.30, .42); L = r.uniform(1.2, 3.4); pts = [(d*cos(L*i/7)+e*sin(L*i/7))*R0*(1+.12*sin(i*2.1+k)) for i in range(8)]; s.tube(pts, [.011]*7+[.004], M['twig'], 4)
    return s

def materials():
    M = {}; wd = lambda n, t, g=1.7, src='fine_grained_wood': T.wood(n, src, t, g, 512)
    def dial(im, d):
        d.ellipse((6, 6, 249, 249), fill='#f4e6bf'); [d.line((128+cos(a)*(88 if k % 3 else 78), 128+sin(a)*(88 if k % 3 else 78), 128+cos(a)*106, 128+sin(a)*106), fill='#3a2418', width=5 if k % 3 else 10) for k in range(12) for a in (k*pi/6,)]
    def sign(im, d): f = W.font(150); d.rectangle((14, 14, 1009, 309), outline='#f1c25a', width=10); d.text((512, 160), 'CROSSROADS', font=f, fill='#f6d98c', anchor='mm')
    def mark(im, d): d.ellipse((20, 20, 491, 491), fill='#f1c25a'); d.ellipse((52, 52, 459, 459), fill='#7c2a17'); [d.line(p, fill='#f6d98c', width=52) for p in ((150, 150, 362, 362), (362, 150, 150, 362))]
    n = 512; y, x = np.mgrid[:n, :n]/n; f = fbm(n, n, (90, 14), 3, 900); g = fbm(n, n, (14, 90), 3, 901); a = fbm(n, n, (5, 5), 6, 902); st = np.maximum(f, g)
    straw = T.surf('Straw', ramp(.1+.75*st+.35*(a-.5), [(0, '6e4716'), (.45, 'c08a35'), (.75, 'e2b758'), (1, 'f7e0a0')]), st, 2.6, .85+.1*a)
    sp = np.hypot(x-.5, y-.5); roll = T.surf('StrawRoll', ramp(.12+.75*f+.3*(a-.5), [(0, '6e4716'), (.45, 'b98232'), (.75, 'dcae4e'), (1, 'f3d991')]), f, 2.6, .85+.1*a)
    stv = np.exp(-(((x*8) % 1-.5)/.03)**2*0)-np.exp(-((((x*8+.5) % 1)-.5)/.035)**2); gr = fbm(n, n, (3, 60), 4, 905); barrelm = T.surf('Staves', ramp(.25+.55*gr+.2*(a-.5), [(0, '3c2010'), (.5, '7d4a26'), (1, 'b67a45')])*(.55+.45*np.clip(stv, 0, 1)[..., None]), .5*stv+.25*gr, 2.0, .62+.2*gr)
    z = fbm(n, n, (6, 6), 6, 907); ru = np.clip((fbm(n, n, (5, 7), 6, 908)-.55)*5, 0, 1); zinc = T.surf('Zinc', T.blend(ramp(.35+.5*z, [(0, '7c7a74'), (.6, 'b3aea2'), (1, 'd8d2c2')]), ramp(z, [(0, '6b3014'), (1, 'b5632b')]), ru*.8), .3*z+.2*ru, 1.0, .35+.25*z+.35*ru, np.clip(.85-.8*ru, 0, 1))
    pk = T.surf('PumpkinSkin', ramp(.3+.5*a+.2*fbm(n, n, (40, 40), 3, 909), [(0, 'a8420c'), (.5, 'e0741c'), (1, 'f7a53a')]), a, 1.2, .38+.25*a)
    M.update(straw=straw, strawroll=roll, barrel=barrelm, zinc=zinc, pumpkin=pk, bark=S.mat('PlainsBark', S.bark()), post=wd('PostWood', 'a97c55'), plank=wd('PlankWood', 'c4884f'), redwood=wd('RedWood', 'a5442a', 1.8), sleeper=wd('CrossTie', '7a5237', 1.2), redbase=None,
        red=S.mat('BarnRed', S.paint('barnred', '9a2f1c', under='5c3a26', chips=.70, seed=911, rough=.42)), yellow=S.mat('PlainsYellow', S.paint('plyellow', 'dd9c2e', under='6a4024', chips=.72, seed=913, rough=.38)), cream=S.mat('PlainsCream', S.paint('plcream', 'ecd9ab', under='7a5534', chips=.72, seed=915, rough=.45)), white=S.mat('EngineOrange', S.paint('enorange', 'b04a1c', under='3a2a22', chips=.76, seed=917, rough=.28)),
        iron=T.iron('PlainsIron', 919), steel=W.surfsteel(), brass=T.brass('PlainsBrass', .02, 921), rope=T.cloth('PlainsRope', 'b48a52', 923, .3, 512), sack=T.cloth('PlainsSack', 'c39c62', 925, .4, 512), shirt=T.cloth('PlainsShirt', 'b5472a', 927, .5, 512), denim=T.cloth('PlainsDenim', '4a5a78', 929, .5, 512), canvas=T.cloth('PlainsCanvas', 'e6cf9c', 931, .5, 512), leather=pbr('Leather', scan('cotton_jersey', 'diff', 512, 1, 1), scan('cotton_jersey', 'nor'), tint='8a4f2a', rough=.5),
        stone=pbr('PlainsStone', scan('large_sandstone_blocks_01', 'diff', 512, 1.2), scan('large_sandstone_blocks_01', 'nor'), tint='d9a878', rough=.85), rubber=pbr('PlainsRubber', scan('tarred_gravel', 'diff', 512, .5, 1), scan('tarred_gravel', 'nor'), tint='4a4644', rough=.9), water=pbr('TroughWater', tint='4d6a66', rough=.06), berry=pbr('Berry', tint='c8231a', rough=.25), twig=pbr('Twig', tint='9a6a38', rough=.9), bushcore=pbr('BushHeart', tint='4a2210', rough=1), sagecore=pbr('SageHeart', tint='4c3c1c', rough=1),
        lamp=T.glow('PlainsLamp', 'fff0cc', 'ffc860', 3.0), lampred=T.glow('PlainsRed', 'ff6a50', 'ff2a14', 2.6), hot=T.glow('PlainsHot', 'ffb050', 'ff7a1c', 2.6), mark=W.ink('xmark', 512, 512, mark, base='7c2a17', seed=933), sign=W.ink('xsign', 1024, 324, sign, base='7c2a17', seed=935), dial=W.ink('xdial', 256, 256, dial, base='f4e6bf', seed=937))
    M['drygrass'] = pbr('PlainsGrass', drygrass(), rough=.85, mask=True); M['wheat'] = pbr('PlainsWheat', wheat(), rough=.75, mask=True); M['rust_leaf'] = pbr('PlainsLeafRust', leaves('leaf_rust', ['b8431a', 'd9662a', '8f2f16', 'e58c34'], 41), rough=.6, mask=True)
    M['gold'] = pbr('PlainsLeafGold', leaves('leaf_gold', ['e0a02c', 'f0bd48', 'c97a22', 'd98a2a'], 43), rough=.6, mask=True); M['berryleaf'] = pbr('PlainsLeafBerry', leaves('leaf_berry', ['8a7a2c', 'a8862e', 'b8602a', '6f6a2a'], 45, (.14, .21), .42), rough=.6, mask=True); M['sage'] = pbr('PlainsLeafSage', leaves('leaf_sage', ['b39a55', 'c9ab5e', '9a8348', 'b87f3c'], 47, (.08, .13), .22, 25), rough=.8, mask=True)
    return M

ALL = dict(Grass0=lambda M: tuft(M['drygrass'], .80, .62, 5, 1), Grass1=lambda M: tuft(M['drygrass'], .62, .42, 4, 2), Wheat=lambda M: tuft(M['wheat'], .85, .82, 5, 3, .22),
    Bush0=lambda M: bush(M, 'rust_leaf', (.98, .92, .66), 100, .78, 1), Bush1=lambda M: bush(M, 'gold', (.92, 1.0, .62), 100, .74, 2), BerryBush=lambda M: bush(M, 'berryleaf', (1.02, .80, .68), 96, .70, 3, berries=26), Sage=lambda M: bush(M, 'sage', (.52, .50, .30), 44, .42, 4, 'sagecore'),
    Cottonwood0=lambda M: cottonwood(M, 0), Cottonwood1=lambda M: cottonwood(M, 1), DeadTree=deadtree, Bale=bale, RoundBale=roundbale, Pumpkin=pumpkin, Scarecrow=scarecrow, Tractor=tractor, Fence=fence, Windmill=windmill, Rotor=rotor, Silo=silo, Trough=trough,
    WaterTower=watertower, Crossbuck=crossbuck, CrossLamp=crosslamp, Gate=gate, Semaphore=semaphore, Bench=bench, Cart=cart, Clock=clock, Barrel=barrel, Wagon=wagon, Tumbleweed=tumbleweed, Track=W.track, Bogies=W.bogies, Pole=W.pole, Engine=W.engine, Lamp=W.lamp)
NOSHADE = {'CrossLamp', 'Tumbleweed', 'Rotor', 'Gate', 'Grass0', 'Grass1', 'Wheat'}
ROCKS = dict(Rock0=([((0, 0, .55), (1.25, .95, .72), .2), ((.7, .5, .35), (.8, .7, .5), .9), ((-.8, -.3, .3), (.7, .65, .45), 2.0)], 951, 1300, 1.0, .05),
    Rock1=([((0, 0, .9), (.95, .85, 1.15), .5), ((.75, -.35, .5), (.75, .7, .7), 1.4), ((-.55, .6, .4), (.7, .6, .55), .1)], 961, 1300, 1.0, .05),
    Rock2=([((0, 0, .30), (.62, .5, .38), .4), ((.35, .2, .2), (.4, .35, .28), 1.2)], 971, 500, .6, .03),
    Spire=([((0, 0, 1.4), (1.5, 1.3, 1.9), .3), ((.2, .1, 3.8), (1.05, .95, 1.5), .8), ((-.1, .0, 5.9), (1.25, 1.1, .85), .2), ((1.5, .6, .6), (1.1, .9, .8), 1.0), ((-1.4, -.5, .5), (1.0, .9, .7), 2.2)], 981, 3000, 2.0, .09),
    Mesa0=([((0, 0, 5), (17, 11, 9), .1), ((3, 1, 14), (13, 8, 6), .25), ((-14, 3, 2), (8, 9, 6), .7), ((13, -4, 2), (10, 8, 5), 1.9)], 991, 3000, 12.0, .55),
    Mesa1=([((0, 0, 6), (9, 8, 12), .4), ((1, 0, 18), (6, 5.5, 7), .9), ((-8, 2, 1), (7, 6, 5), .2), ((8, 3, 1), (6, 7, 4), 1.3)], 995, 2600, 12.0, .45))

def run(only=None):
    begin(); M = materials(); out = []
    for name, fn in ALL.items():
        if only and name not in only: continue
        o = add(name, fn(M).mesh(name)); o.data.validate()
        if name not in NOSHADE: shade(o, True, .9, 20, .75)
        out.append(o); print(name, sum(len(f.vertices)-2 for f in o.data.polygons), len(o.data.materials), flush=True)
    for name, a in ROCKS.items():
        if only and name not in only: continue
        out.append(rock(M, name, *a))
    if not only: export(f'{ROOT}/assets/crossroads/plains.glb', out)
    return {o.name: o for o in out}

if __name__ == '__main__':
    arg = lambda k: next((a.split('=', 1)[1] for a in sys.argv if a.startswith(k)), None); w = arg('--only='); o = run(w.split(',') if w else None); d = arg('--photo=')
    def pic(f, names, *a):
        q = [o[k] for k in names if k in o]
        if q: photo(f'{d}/{f}.jpg', q, *a)
    if d:
        for k in ('Engine', 'Tractor', 'Wagon', 'Cart', 'Scarecrow'):
            if k in o: o[k].rotation_euler = (0, 0, pi-.7)
        pic('p1', ['Grass0', 'Grass1', 'Wheat', 'Sage', 'Bush0', 'Bush1', 'BerryBush', 'Tumbleweed'], 8, 2.1, (1900, 520), 11, 32, .5, 1.5)
        pic('p2', ['Bale', 'RoundBale', 'Pumpkin', 'Barrel', 'Scarecrow', 'Fence', 'Trough', 'Bench'], 8, 2.6, (1900, 520), 13.5, 32, .7, 1.8)
        pic('p3', ['Tractor', 'Wagon', 'Cart', 'Clock', 'Crossbuck', 'Semaphore'], 6, 4.2, (1900, 700), 16, 32, 1.9, 2.4)
        pic('p4', ['Cottonwood0', 'Cottonwood1', 'DeadTree', 'WaterTower', 'Silo', 'Windmill'], 6, 7.5, (1900, 760), 28, 32, 4.2, 4)
        pic('p5', ['Rock0', 'Rock1', 'Rock2', 'Spire'], 4, 4.6, (1900, 760), 13.5, 32, 2.0, 2.6)
        pic('p6', ['Engine'], 1, 12, (1500, 800), 14, 32, 2.6, 3.2)
        pic('p7', ['Mesa0', 'Mesa1'], 2, 46, (1500, 700), 78, 24, 9, 12)
