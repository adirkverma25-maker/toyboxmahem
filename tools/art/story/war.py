"""The endgame: the Recall's uniform, rolling stock, factory and machines.
python3 tools/art/story/war.py [--photo=<folder>] [--only=Name,Name]"""
from skit import *
import mats as T
from PIL import Image, ImageDraw, ImageFont

R = random.Random(4011)
FONT = ROOT+'/assets/fonts'

def ink(name, w, h, draw, base='e9e4d6', seed=800, rough=.45):
    """Something printed or stencilled, then left out in the weather."""
    im = Image.new('RGB', (w, h), '#'+base); draw(im, ImageDraw.Draw(im)); c = np.asarray(im).astype(float)/255
    a = fbm(h, w, (5, 5), 6, seed); wear = np.clip((fbm(h, w, (9, 9), 6, seed+1)-.66)*12, 0, 1); drip = np.clip((fbm(h, w, (2, 40), 3, seed+2)-.58)*3, 0, 1)
    c = c*(.80+.3*a[..., None])*(1-.25*drip[..., None]); c = T.blend(c, T.rgb('8a7a68')*(.7+.5*a[..., None]), wear*.6)
    m = [save_map(f'sf_{name}.jpg', c), save_map(f'sf_{name}_n.jpg', normal_from(.3*a-.4*wear, 1.0)), S.orm(f'sf_{name}_orm.jpg', np.clip(rough+.25*a+.3*wear, 0, 1))]
    return pbr('Ink'+name, *m, tinted=False)

def font(px):
    import glob
    f = [FONT+'/baloo-2-latin-700-normal.woff2']
    return ImageFont.truetype(f[0], px)

def emblem(im, d, cx, cy, r, col='#b8302a', w=None):
    """The mark: a box being sent round and back in again."""
    w = w or int(r*.16); d.arc((cx-r, cy-r, cx+r, cy+r), 40, 330, fill=col, width=w); a = 330*pi/180; p = Vector((cx+(r-w/2)*cos(a), cy+(r-w/2)*sin(a), 0)); t = Vector((-sin(a), cos(a), 0)); n = Vector((cos(a), sin(a), 0))
    d.polygon([tuple((p+n*w*1.5)[:2]), tuple((p-n*w*1.5)[:2]), tuple((p+t*w*2.6)[:2])], fill=col); b = r*.42; d.rectangle((cx-b, cy-b*.8, cx+b, cy+b), outline=col, width=max(2, w//2)); d.line((cx, cy-b*.8, cx, cy+b*.1), fill=col, width=max(2, w//2)); d.line((cx-b, cy-b*.25, cx+b, cy-b*.25), fill=col, width=max(2, w//2))

def quad(s, c, w, h, face, mat, uv=(0, 0, 1, 1), up=UP):
    """A picture on a surface, facing `face`."""
    c, f, up = Vector(c), Vector(face).normalized(), Vector(up); side = up.cross(f).normalized(); q = [c-side*w/2-up*h/2, c+side*w/2-up*h/2, c+side*w/2+up*h/2, c-side*w/2+up*h/2]
    s.face([s.vert(p, 1, f) for p in q], [(uv[0], uv[1]), (uv[2], uv[1]), (uv[2], uv[3]), (uv[0], uv[3])], mat)

def rivets(s, a, b, n, mat, face, r=.03):
    a, b, f = Vector(a), Vector(b), Vector(face)
    for k in range(n): turned(s, a.lerp(b, k/max(1, n-1)), a.lerp(b, k/max(1, n-1))+f, [(r, 0), (r*.8, r*.5), (0, r*.65)], mat, 6)

def rod(s, a, b, r, mat, sides=10): s.tube([a, b], [r, r], mat, sides, cap=True, vscale=1)
def wheel(s, c, r, w, M, spokes=8, hub=True):
    """Axle along X."""
    c = Vector(c); x = Vector((1, 0, 0)); turned(s, c-x*w/2, c+x, [(r*.80, 0), (r*.98, 0), (r*1.06, .0), (r*1.06, w*.25), (r, w*.3), (r*.97, w), (r*.80, w), (r*.80, 0)], M['iron'], 28, u=4)
    for k in range(spokes): a = tau*k/spokes; d = Vector((0, cos(a), sin(a))); bar(s, c+d*r*.18, c+d*r*.84, (w*.45, r*.13), M['red'], 1, .2)
    turned(s, c-x*w*.75, c+x, [(0, 0), (r*.22, .0), (r*.24, w*.2), (r*.24, w*1.3), (r*.18, w*1.5), (0, w*1.5)], M['brass'], 14)

# ------------------------------------------------------------------ small things
def cap(M):
    s = Shape(); s.lathe((0, 0, 0), [(.285, 0), (.30, .012), (.30, .085), (.292, .095)], M['red'], 28, u=3)
    s.lathe((0, -.01, .09), [(.288, 0), (.335, .06), (.352, .085), (.345, .10), (.20, .125), (0, .13)], M['cloth'], 28, u=2, sharp=60); s.lathe((0, -.01, .205), [(.03, 0), (.03, .018), (0, .026)], M['red'], 12)
    n = 12
    for z, sg in ((.012, 1), (-.006, -1)):
        rows = []
        for i in range(n+1):
            a = pi*.14+pi*.72*i/n; q = radial(a); out = .17*max(0, sin((a-pi*.14)/.72))**.6; rows.append([(s.vert(q*(.288)+UP*z, 1, UP*sg), (i/n, 0)), (s.vert(q*(.288+out)+UP*(z-.05*out/.17), 1, UP*sg), (i/n, .2))])
        for a, b in zip(rows, rows[1:]): q = [a[0], a[1], b[1], b[0]]; q = q if sg > 0 else q[::-1]; s.face([k[0] for k in q], [k[1] for k in q], M['black'])
    turned(s, (0, .285, .055), (0, 1, .09), [(.062, 0), (.066, .008), (.052, .016), (0, .016)], M['brass'], 18); quad(s, (0, .3045, .0568), .082, .082, (0, 1, .035), M['mark']); s.tube([(-.27, .13, .03), (0, .31, .018), (.27, .13, .03)], [.008]*3, M['brass'], 8); return s

def shell(M):
    s = Shape(); s.lathe((0, 0, 0), [(0, 0), (.045, .03), (.07, .09), (.07, .13), (.13, .28), (.17, .48), (.165, .66), (.10, .92), (.085, .98), (0, .98)], M['white'], 20, sharp=30, u=2); s.lathe((0, 0, .50), [(.172, 0), (.180, .01), (.180, .09), (.171, .10)], M['red'], 20); s.lathe((0, 0, .0), [(0, -.02), (.03, 0), (.05, .035)], M['brass'], 12)
    for k in range(4): r = rz(k*pi/2); t = Shape(); t.block((.14, 0, 1.0), (.16, .018, .26), M['red'], ry(-.12), .004); merge(s, t, at((0, 0, 0), r))
    s.lathe((0, 0, .98), [(.04, 0), (.04, .12), (.15, .13), (.15, .18), (0, .18)], M['iron'], 14); return s

def plate(M):
    """One of the Stamper's drive plates: a toothed gear glowing in its housing. Same both sides."""
    s = Shape(); s.lathe((0, 0, 0), [(0, 0)]*2, M['iron'], 3) if 0 else None
    for y in (-1, 1):
        a = Vector((0, y*.06, 0)); turned(s, a, a+Vector((0, y, 0)), [(.62, 0), (.66, .02), (.66, .12), (.52, .16), (.50, .10), (.46, .08)], M['iron'], 32, u=4); turned(s, a, a+Vector((0, y, 0)), [(.47, .08), (.20, .10)], M['hot'], 28); turned(s, a, a+Vector((0, y, 0)), [(.21, .08), (.21, .19), (.14, .23), (0, .23)], M['brass'], 18)
        for k in range(8): t = tau*k/8; p = Vector((.59*cos(t), y*.20, .59*sin(t))); ball(s, p, .035, M['brass'], seg=5)
        for k in range(6): t = tau*k/6+.2; d = Vector((cos(t), 0, sin(t))); bar(s, Vector((0, y*.17, 0))+d*.18, Vector((0, y*.16, 0))+d*.50, (.05, .07), M['iron'])
    for k in range(16): t = tau*k/16; s.block((.70*cos(t), 0, .70*sin(t)), (.13, .20, .14), M['iron'], ry(-t), .02)
    turned(s, (0, -.10, 0), (0, 1, 0), [(.64, 0), (.64, .20)], M['iron'], 32); return s

def signal(M):
    """A loading-gauge gantry: anything taller than the bar gets knocked off the train."""
    s = Shape(); W, D = M['white'], M['iron']
    for x in (-4.4, 4.4):
        for y in (-.22, .22): rod(s, (x, y, 0), (x, y, 6.4), .07, W, 10)
        for k in range(8): z = .4+k*.75; rod(s, (x, -.22, z), (x, .22, z+.6), .028, D, 6); rod(s, (x, .22, z), (x, -.22, z+.6), .028, D, 6)
        s.block((x, 0, .16), (.6, .9, .32), M['stone'], bevel=.03); 
        for k in range(3): s.block((x, .30, 1.4+k*1.5), (.30, .03, .75), M['red'], None, .01)
    for z in (6.0, 6.45): s.block((0, 0, z), (9.3, .22, .10), W, bevel=.02)
    for k in range(12): x = -4.4+k*.74; rod(s, (x, 0, 6.02), (x+.74, 0, 6.42), .03, D, 6)
    for x in (-2.1, -.7, .7, 2.1): s.tube([(x, 0, 6.0), (x, 0, 2.95)], [.018]*2, D, 6)
    s.block((0, 0, 2.86), (5.6, .16, .30), W, bevel=.03)
    for k in range(9): s.block((-2.5+k*.625, 0, 2.86), (.30, .172, .306), M['red'], None, .01)
    for x in (-1.6, 1.6):
        s.block((x*2, .0, 6.95), (.55, .34, .85), D, bevel=.04)
        for y in (-1, 1): turned(s, (x*2, y*.17, 7.1), (x*2, y*2, 7.1), [(.16, 0), (.18, .10), (.15, .10), (.13, .03), (0, .06)], M['lampred'], 16)
    return s

def track(M):
    s = Shape()
    for k in range(17): s.block((R.uniform(-.05, .05), -5.65+k*.706, .05), (2.9, .30, .14), M['sleeper'], rz(R.uniform(-.02, .02)), .02, 1.2, R.uniform(.7, 1.1))
    for x in (-1, 1):
        s.block((x, 0, .135), (.16, 12, .03), M['iron'], bevel=.004); s.block((x, 0, .19), (.035, 12, .09), M['iron'], bevel=.003); s.block((x, 0, .245), (.085, 12, .04), M['steel'], bevel=.012)
        for k in range(17): s.block((x, -5.65+k*.706, .155), (.27, .12, .03), M['iron'], bevel=.005)
    return s

def bogies(M):
    s = Shape()
    for y0 in (-4.4, 4.4):
        for y in (-.72, .72):
            for x in (-1, 1): wheel(s, (x, y0+y, .66), .42, .14, M, 6)
            rod(s, (-1.1, y0+y, .66), (1.1, y0+y, .66), .06, M['iron'])
        for x in (-1.28, 1.28):
            s.block((x, y0, .72), (.10, 2.2, .24), M['iron'], bevel=.02); 
            for y in (-.72, .72): s.block((x*1.03, y0+y, .66), (.18, .30, .34), M['iron'], bevel=.03); turned(s, (x*1.09, y0+y, .66), (x*3, y0+y, .66), [(.10, 0), (.10, .05), (0, .06)], M['brass'], 12)
            for k in range(3): s.lathe((x, y0-.22+k*.22, .82), [(.05, 0), (.075, .03), (.05, .06), (.075, .09), (.05, .12), (.075, .15), (.05, .18)], M['steel'], 8)
        s.block((0, y0, .90), (2.7, .50, .16), M['iron'], bevel=.02)
    for x in (-.9, .9): s.block((x, 0, .92), (.16, 13.2, .16), M['iron'], bevel=.02); rod(s, (x, -3, .90), (x, 0, .52), .03, M['iron'], 6); rod(s, (x, 0, .52), (x, 3, .90), .03, M['iron'], 6)
    for y in (-1, 1):
        s.block((0, y*6.62, .92), (3.4, .16, .30), M['red'], bevel=.03)
        for x in (-1.2, 1.2): turned(s, (x, y*6.68, .92), (x, y*20, .92), [(.09, 0), (.09, .30), (.24, .32), (.25, .36), (0, .40)], M['iron'], 16)
    return s

def pole(M):
    s = Shape(); s.tube([(0, 0, 0), (0, .02, 3), (.03, 0, 6.6)], [.14, .12, .095], M['sleeper'], 9, vscale=.5, cap=True)
    for z in (5.4, 6.1):
        s.block((0, .12, z), (2.3, .10, .14), M['sleeper'], bevel=.02)
        for x in (-1.0, -.55, .55, 1.0): s.lathe((x, .12, z+.07), [(.02, 0), (.02, .06), (.06, .07), (.045, .11), (.055, .13), (.03, .18), (0, .19)], M['white'], 9)
        for x in (-1, 1): bar(s, (x*.55, .15, z), (0, .15, z-.5), .04, M['iron'])
    return s

def lamp(M):
    s = Shape(); s.lathe((0, 0, 0), [(.30, 0), (.30, .08), (.22, .14), (.16, .5), (.10, .62), (.085, 4.0), (.075, 4.6)], M['iron'], 16, u=2); s.lathe((0, 0, 1.4), [(.10, 0), (.13, .03), (.13, .09), (.10, .12)], M['brass'], 14)
    s.tube([(0, 0, 4.55), (0, .10, 4.95), (0, .55, 5.10), (0, .85, 4.90)], [.055, .05, .045, .045], M['iron'], 10)
    t = Shape(); t.lathe((0, 0, 0), [(.05, .30), (.12, .22), (.14, .12), (.42, -.02), (.43, -.05), (.39, -.04), (.12, .09)], M['white'], 24, u=2); t.lathe((0, 0, 0), [(.0, -.09), (.10, -.06), (.13, .02), (.11, .09)], M['lamp'], 16); merge(s, t, at((0, .85, 4.66))); s.block((0, -.13, 1.1), (.24, .12, .40), M['red'], bevel=.02); return s

def mortar(M):
    """A stubby parcel mortar behind a ring of sandbags. Fires +Y and up."""
    s = Shape(); s.lathe((0, 0, 0), [(0, 0), (.62, 0), (.62, .08), (.5, .12), (0, .12)], M['iron'], 20, u=3); a = Vector((0, -.28, .16)); d = Vector((0, .52, .86)).normalized(); turned(s, a, a+d, [(0, 0), (.20, .02), (.24, .10), (.24, .30), (.20, .34), (.20, 1.05), (.25, 1.08), (.25, 1.22), (.17, 1.22), (.16, .75), (0, .75)], M['white'], 24, u=3); turned(s, a+d*.5, a+d*2, [(.205, 0), (.222, .01), (.222, .11), (.205, .12)], M['red'], 24)
    for x in (-1, 1): rod(s, a+d*.85+Vector((x*.12, 0, 0)), (x*.46, .50, .10), .035, M['iron'], 8); turned(s, (x*.24, -.05, .55), (x*3, -.05, .55), [(.05, 0), (.05, .12), (.16, .13), (.16, .16), (0, .16)], M['brass'], 14)
    for k in range(13):
        t = pi*.02+pi*1.0*k/12; p = radial(t+pi*0)*1.05
        for j in range(3): q = radial(t+(.12 if j % 2 else 0))*(1.05-.05*j); s.block((q.x*.92, q.y*.95+.15, .13+j*.22), (.24, .46, .22), M['sack'], rz(t), .08, 1.5, R.uniform(.8, 1.1))
    for k in range(4): t = Shape(); merge(t, shell(M)); merge(s, t, at((-.45+k*.28, -.95, .10 if k < 3 else .4), rx(-pi/2+.1), .8))
    return s

def banner(M):
    s = Shape()
    for x in (-.72, .72): rod(s, (x, 0, 0), (x, 0, 4.6), .05, M['iron'], 10); s.lathe((x, 0, 4.6), [(.05, 0), (.10, .06), (.05, .16), (0, .24)], M['brass'], 12); s.block((x, 0, .06), (.42, .62, .12), M['stone'], bevel=.03)
    for z in (4.35, .95): rod(s, (-.80, 0, z), (.80, 0, z), .035, M['iron'], 8)
    n, m = 6, 14
    for side in (1, -1):
        V = [[(s.vert((-.66+1.32*i/n, .06*sin(j*.9+i*.7)*sin(pi*j/m)+side*.004, 1.0+3.3*j/m), 1, (0, side, .05)), ((i/n) if side < 0 else 1-i/n, j/m)) for i in range(n+1)] for j in range(m+1)]
        for j in range(m):
            for i in range(n): q = [V[j][i], V[j][i+1], V[j+1][i+1], V[j+1][i]]; q = q if side < 0 else q[::-1]; s.face([k[0] for k in q], [k[1] for k in q], M['flag'])
    return s

def cage(M):
    """A returns crate: slatted, strapped, labelled."""
    s = Shape(); L = M['crate']; h = 1.2
    s.block((0, 0, .10), (2.4, 2.4, .20), L, bevel=.02); s.block((0, 0, 2.32), (2.4, 2.4, .14), L, bevel=.02)
    for x in (-1.1, 1.1):
        for y in (-1.1, 1.1): s.block((x, y, h), (.20, .20, 2.2), L, bevel=.02)
    for k in range(5):
        v = -.76+k*.38
        for q in (-1, 1): s.block((v, q*1.13, h), (.13, .06, 2.2), L, None, .01, 1, R.uniform(.75, 1.1)); s.block((q*1.13, v, h), (.06, .13, 2.2), L, None, .01, 1, R.uniform(.75, 1.1))
    for z in (.55, 1.9):
        for q in (-1, 1): s.block((0, q*1.17, z), (2.42, .03, .10), M['iron'], bevel=.004); s.block((q*1.17, 0, z), (.03, 2.42, .10), M['iron'], bevel=.004)
    for q in (-1, 1): s.block((0, q*1.19, 1.25), (1.35, .03, .62), M['iron'], bevel=.005); quad(s, (0, q*1.207, 1.25), 1.3, .57, (0, q, 0), M['returns'])
    s.block((.62, 1.21, .95), (.16, .08, .20), M['brass'], bevel=.02); return s

def wire(M):
    s = Shape()
    for x in (-2, 0, 2):
        for q in (-1, 1): bar(s, (x+q*.42, -.35*q, 0), (x-q*.30, .25*q, 1.15), .075, M['sleeper'])
    n = 150; p = []
    for i in range(n+1): t = i/n; a = t*tau*12; r = .40+.05*sin(i*1.7); p.append((-2.2+4.4*t, cos(a)*r, .58+sin(a)*r))
    s.tube(p, [.012]*(n+1), M['steel'], 4)
    for i in range(4, n, 5): q = Vector(p[i]); d = Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1))).normalized()*.07; s.tube([q-d, q+d], [.008]*2, M['steel'], 3)
    return s

def wreck(M):
    """A toy lorry that didn't make it."""
    s = Shape(); W, D = M['red'], M['iron']; r = rx(.10) @ ry(.12); O = Matrix.Translation((0, 0, .18)) @ r.to_4x4(); t = Shape()
    t.block((0, 0, .22), (1.0, 2.5, .14), D, bevel=.02); t.block((0, .82, .52), (1.12, .72, .50), W, bevel=.12, scale=1); t.block((0, .24, .78), (1.10, .58, .08), W, rx(.25), .03); t.block((0, .0, .55), (1.12, .10, .66), W, rx(.3), .03); t.block((.54, .28, .72), (.06, .48, .36), W, rz(.35), .02)
    for x in (-.48, .48): t.block((x, .50, .90), (.05, .06, .46), W, rx(.5), .01)
    for k in range(5): t.block((-.44+k*.22, -.66, .34+.02*(k % 2)), (.20, 1.1, .05), M['crate'], rz(R.uniform(-.2, .2)) @ rx(R.uniform(-.2, .15)), .008, 1, R.uniform(.35, .8))
    t.block((.54, -.6, .55), (.05, 1.15, .34), M['crate'], ry(.5), .01, 1, .5); merge(s, t, O)
    for c, q in (((-.55, .85, .30), 0), ((.58, .80, .34), .15), ((-.60, -.75, .28), .1)): t = Shape(); turned(t, (-.10, 0, 0), (1, 0, 0), [(.16, 0), (.27, 0), (.30, .03), (.30, .17), (.27, .20), (.16, .20), (.13, .15), (0, .15)], M['rubber'], 20, u=3); merge(s, t, at(c, rz(q)))
    t = Shape(); turned(t, (0, 0, 0), (0, 0, 1), [(.16, 0), (.27, 0), (.30, .03), (.30, .17), (.27, .20), (.16, .20), (.13, .15), (0, .15)], M['rubber'], 20, u=3); merge(s, t, at((.95, -1.0, .02), rx(.12)))
    for k in range(9): a = R.uniform(0, tau); ball(s, radial(a)*R.uniform(.7, 1.3), R.uniform(.05, .14), M['stone'], seg=5)
    return s

def raft(M):
    """6 x 12 m, deck at .30: bath-cork pontoons, pencil decking, string."""
    s = Shape()
    for x in (-2.3, 0, 2.3): s.tube([(x, -5.8, -.12), (x, 5.8, -.12)], [.34, .34], M['cork'], 14, u=3, vscale=.6, cap=True)
    n = 33
    for k in range(n): y = -5.82+k*11.64/(n-1); s.block((R.uniform(-.06, .06), y, .24), (5.9, .335, .12), M['crate'], rz(R.uniform(-.008, .008)), .025, .8, R.uniform(.72, 1.1))
    for x in (-2.55, 2.55): s.tube([(x, -5.9, .33), (x+.03, 0, .335), (x, 5.9, .33)], [.05]*3, M['rope'], 8, vscale=3)
    for x in (-2.8, 2.8):
        for y in (-5.4, 5.4): s.lathe((x, y, .28), [(.09, 0), (.09, .55), (.13, .58), (.13, .66), (0, .70)], M['sleeper'], 10); s.lathe((x, y, .48), [(.10, 0), (.14, .04), (.10, .08), (.14, .12), (.10, .16)], M['rope'], 10)
    return s

# ------------------------------------------------------------------ rolling stock
def engine(M):
    """The white train's engine. Smokebox to +Y, footplate at -Y."""
    s = Shape(); W, D, B, K = M['white'], M['iron'], M['brass'], M['red']; y = Vector((0, 1, 0)); c = Vector((0, -4.0, 2.75))
    turned(s, c, c+y, [(0, 0), (1.52, 0), (1.52, 3.2), (1.34, 3.6), (1.34, 9.2), (1.42, 9.22), (1.42, 11.1), (1.36, 11.2), (0, 11.2)], W, 40, u=5, vs=.6)
    for k in (.3, 1.7, 3.1): turned(s, c+y*k, c+y*9, [(1.53, 0), (1.56, .01), (1.56, .10), (1.53, .11)], B, 40)
    for k in (3.9, 5.6, 7.3, 9.1): turned(s, c+y*k, c+y*20, [(1.35, 0), (1.375, .01), (1.375, .10), (1.35, .11)], B if k < 9 else D, 40)
    f = c+y*11.2; turned(s, f, f+y, [(1.18, 0), (1.16, .06), (.9, .16), (.3, .24), (0, .25)], D, 32); turned(s, f+y*.2, f+y*9, [(.42, 0), (.42, .06), (.36, .07), (.36, .03), (0, .03)], B, 24); quad(s, f+y*.262, .66, .66, y, M['mark'])
    for k in range(20): a = tau*k/20; ball(s, f+Vector((cos(a)*1.27, .02, sin(a)*1.27)), .045, D, seg=5)
    for x in (-1, 1): turned(s, f+Vector((x*.95, -.1, 1.3)), f+Vector((x*.95, 9, 1.3)), [(.05, 0), (.27, .02), (.29, .30), (.25, .30), (.22, .08), (0, .12)], M['lamp'], 20); turned(s, f+Vector((x*.95, -.12, 1.3)), f+Vector((x*.95, 9, 1.3)), [(0, 0), (.30, 0), (.32, .05), (.32, .34), (.29, .34)], B, 20)
    s.lathe((0, 6.2, 4.05), [(.46, 0), (.40, .1), (.34, .25), (.33, 1.25), (.44, 1.5), (.52, 1.55), (.52, 1.68), (.42, 1.70), (.30, 1.55), (0, 1.4)], D, 28, u=2); s.lathe((0, 6.2, 5.6), [(.53, 0), (.55, .03), (.55, .10), (.53, .13)], B, 28)
    s.lathe((0, 3.4, 3.98), [(.52, 0), (.46, .10), (.46, .50), (.36, .72), (.15, .82), (0, .83)], B, 28); s.lathe((0, .8, 3.98), [(.60, 0), (.52, .10), (.52, .40), (.42, .62), (.15, .74), (0, .75)], K, 28)
    for x in (-.14, .14): s.lathe((x, -1.6, 4.2), [(.07, 0), (.07, .30), (.10, .32), (.10, .38), (.03, .40), (.03, .55), (0, .56)], B, 12)
    # running boards, cylinders, wheels, rods
    for x in (-1, 1):
        s.block((x*1.62, 1.4, 1.78), (.75, 11.6, .10), D, bevel=.015); s.block((x*1.98, 1.4, 1.68), (.05, 11.6, .28), K, bevel=.01); s.block((x*1.50, 5.6, 1.05), (.90, 1.9, .95), W, bevel=.22, scale=.8); turned(s, (x*1.55, 6.55, 1.05), (x*1.55, 9, 1.05), [(.42, 0), (.42, .05), (.18, .12), (.10, .25), (0, .25)], B, 20)
        for q in (3.0, .55, -1.9): wheel(s, (x*1.22, q, 1.12), 1.05, .20, M, 12)
        for q in (5.0, 6.3): wheel(s, (x*1.05, q, .58), .50, .15, M, 8)
        p = [Vector((x*1.52, q, .86)) for q in (3.0, .55, -1.9)]; bar(s, p[0]+Vector((0, .3, 0)), p[2]-Vector((0, .3, 0)), (.08, .20), M['steel']); bar(s, p[1]+Vector((x*.09, 0, 0)), (x*1.61, 4.7, 1.05), (.07, .16), M['steel'])
        for q in p: turned(s, q, q+Vector((x, 0, 0)), [(.17, -.04), (.17, .12), (.08, .14), (0, .14)], B, 14)
        s.tube([(x*1.50, -3.6, 3.7), (x*1.52, 0, 3.75), (x*1.46, 6.8, 3.72)], [.035]*3, B, 8); s.block((x*1.35, 1.0, 1.02), (.12, 12.0, .42), D, bevel=.02)
        s.block((x*1.78, 6.9, 2.6), (.05, 1.9, 1.7), W, bevel=.02)
        turned(s, (x*.95, 7.95, 1.25), (x*.95, 20, 1.25), [(.11, 0), (.11, .35), (.30, .37), (.31, .42), (0, .47)], D, 18)
    s.block((0, 7.85, 1.25), (3.4, .22, .52), K, bevel=.03)
    for k in range(9): x = -1.5+k*.375; bar(s, (x, 7.95, .95), (x*.80, 8.55, .22), (.10, .07), K)
    # cab
    for x in (-1, 1):
        s.block((x*1.86, -4.85, 2.35), (.08, 1.9, 1.5), W, bevel=.02); s.block((x*1.86, -4.05, 3.65), (.08, .28, 1.2), W, bevel=.02); s.block((x*1.86, -5.68, 3.65), (.08, .22, 1.2), W, bevel=.02); quad(s, (x*1.905, -4.85, 2.45), 1.15, 1.15, (x, 0, 0), M['mark'])
        rod(s, (x*1.9, -5.95, 1.7), (x*1.9, -5.95, 3.2), .03, B, 8)
    s.block((0, -3.95, 3.2), (3.7, .10, 3.1), W, bevel=.02)
    for x in (-1.25, 1.25): turned(s, (x, -3.90, 3.95), (x, 9, 3.95), [(.28, 0), (.30, .04), (.25, .05), (0, .03)], B, 20)
    n = 10
    for k in range(n): a = -.95+1.9*(k+.5)/n; s.block((sin(a)*2.35, -4.95, 2.92+cos(a)*2.35-.55), (.50, 2.7, .08), K, ry(a), .015)
    s.block((0, -6.0, 1.28), (3.9, 4.2, .18), D, bevel=.02); s.block((0, -4.05, 2.2), (1.5, .10, 1.3), D, bevel=.05); s.block((0, -4.12, 2.0), (.62, .08, .50), M['hot'], bevel=.02)
    for x, z in ((-.7, 3.2), (-.25, 3.35), (.25, 3.35), (.7, 3.2)): turned(s, (x, -4.0, z), (x, -9, z), [(.16, 0), (.17, .06), (.14, .07), (0, .05)], B, 16); quad(s, (x, -4.062, z), .22, .22, (0, -1, 0), M['mark'])
    for x in (-.8, .8): rod(s, (x, -4.3, 1.4), (x*1.05, -4.55, 2.6), .03, M['steel'], 8); ball(s, (x*1.05, -4.55, 2.65), .07, K, seg=7)
    return s

# ------------------------------------------------------------------ the Stamper
def treads(s, M, x, y0, y1, r, w):
    """One crawler track round two big wheels, axis along X."""
    L = y1-y0; per = 2*L+tau*r; n = int(per/.30)
    for k in range(n):
        d = per*k/n
        if d < L: p, a = Vector((x, y0+d, 2*r)), 0
        elif d < L+pi*r: q = (d-L)/r; p, a = Vector((x, y1+sin(q)*r, r+cos(q)*r)), -q
        elif d < 2*L+pi*r: p, a = Vector((x, y1-(d-L-pi*r), 0)), pi
        else: q = (d-2*L-pi*r)/r; p, a = Vector((x, y0-sin(q)*r, r-cos(q)*r)), pi-q
        s.block(p+Vector((0, 0, .02)), (w, .25, .10), M['iron'], rx(a), .02, 1.5, R.uniform(.8, 1.1)); s.block(p+rx(a) @ Vector((0, 0, .07)), (w*.92, .07, .08), M['steel'], rx(a), .015)
    for y in (y0, y1): turned(s, (x-w*.40, y, r), (x+9, y, r), [(0, 0), (r*.4, 0), (r*.5, .05), (r*.86, .05), (r*.9, 0), (r*.92, w*.8), (r*.5, w*.78), (r*.4, w*.84), (0, w*.84)], M['red'], 24, u=3)
    for k in range(4): y = y0+L*(k+.5)/4; turned(s, (x-w*.38, y, r*.42), (x+9, y, r*.42), [(0, 0), (r*.34, 0), (r*.36, w*.76), (0, w*.76)], M['steel'], 16)

def stamper(M):
    """A drop press on crawlers, 9 m tall. The hammer (StamperHead) runs in the guides at +Y 2.6."""
    s = Shape(); W, D, B, K, Y = M['white'], M['iron'], M['brass'], M['red'], M['steel']
    for x in (-1.65, 1.65): treads(s, M, x, -2.7, 2.2, .62, .80); s.block((x, -.25, 1.42), (1.0, 6.2, .10), D, bevel=.02); s.block((x*1.31, -.25, 1.30), (.05, 6.2, .22), K, bevel=.01)
    s.block((0, -.4, 1.35), (2.7, 5.6, .9), D, bevel=.06); s.block((0, -1.1, 2.25), (3.3, 3.9, 1.1), W, bevel=.14, scale=.6)
    # boiler, stacks, plates of armour
    c = Vector((0, -3.1, 3.35)); y = Vector((0, 1, 0)); turned(s, c, c+y, [(0, 0), (1.05, .02), (1.12, .12), (1.12, 3.1), (1.0, 3.2), (0, 3.2)], W, 36, u=4, vs=.6)
    for k in (.35, 1.55, 2.75): turned(s, c+y*k, c+y*9, [(1.125, 0), (1.155, .01), (1.155, .11), (1.125, .12)], B, 36)
    for x in (-.72, .72): s.lathe((x, -2.4, 4.1), [(.26, 0), (.24, .2), (.22, 2.1), (.31, 2.35), (.33, 2.55), (.25, 2.56), (.2, 2.3), (0, 2.2)], D, 22, u=2); s.lathe((x, -2.4, 5.0), [(.235, 0), (.26, .02), (.26, .14), (.235, .16)], K, 22)
    s.lathe((0, -1.3, 4.4), [(.42, 0), (.38, .25), (.25, .45), (0, .5)], B, 24)
    for x in (-1, 1):
        s.block((x*1.69, -1.1, 2.3), (.06, 3.6, .8), D, bevel=.02); rivets(s, (x*1.72, -2.8, 2.62), (x*1.72, .6, 2.62), 12, B, (x, 0, 0), .04); rivets(s, (x*1.72, -2.8, 1.98), (x*1.72, .6, 1.98), 12, B, (x, 0, 0), .04); quad(s, (x*1.725, -1.1, 2.3), 2.5, .62, (x, 0, 0), M['returns'])
        s.tube([(x*1.1, -2.6, 3.0), (x*1.65, -2.2, 2.9), (x*1.62, .4, 2.95), (x*1.45, 1.6, 3.6)], [.09, .10, .10, .09], B, 12)
        # portal
        s.block((x*1.62, 2.6, 4.7), (.46, .72, 7.2), W, bevel=.06, scale=.7); s.block((x*1.36, 2.6, 4.7), (.10, .34, 7.0), Y, bevel=.02); rivets(s, (x*1.62, 2.97, 1.6), (x*1.62, 2.97, 8.0), 16, B, (0, 1, 0), .045)
        for k in range(4): s.block((x*1.62, 2.975, 2.0+k*1.7), (.44, .02, .55), K, None, .006)
        bar(s, (x*1.5, 2.3, 7.4), (x*1.2, -2.6, 2.8), (.20, .24), D); bar(s, (x*1.5, 2.3, 5.2), (x*1.3, -.6, 2.8), (.16, .20), D)
        s.block((x*1.62, 2.6, 1.0), (.62, 1.0, .5), D, bevel=.05)
        for k in range(3): turned(s, (x*.55, -3.1+.02, 2.9+k*.42), (x*.55, -9, 2.9+k*.42), [(.10, 0), (.10, .10), (0, .11)], M['hot'], 12)
    s.block((0, 2.6, 8.55), (4.1, 1.0, .75), W, bevel=.10, scale=.7); s.block((0, 3.115, 8.55), (2.6, .03, .60), K, bevel=.01); quad(s, (0, 3.135, 8.55), 2.4, .54, (0, 1, 0), M['returns']); s.block((0, 2.6, 9.0), (4.3, 1.2, .14), D, bevel=.03)
    for x in (-1.2, 1.2): turned(s, (x, 1.95, 8.6), (x, 3.3, 8.6), [(.0, 0), (.42, 0), (.46, .04), (.46, .12), (.38, .16), (.38, .22), (.46, .26), (0, .28)], B, 24); s.tube([(x, 2.0, 8.1), (x*.7, .2, 5.4), (x*.5, -1.0, 4.4)], [.03]*3, Y, 6)
    # cab with nobody in it
    s.block((0, .75, 3.0), (1.9, 1.5, .12), D, bevel=.02); s.block((0, 1.35, 3.55), (1.9, .10, 1.0), W, bevel=.03); s.block((0, .7, 5.3), (2.1, 1.8, .12), K, bevel=.04)
    for x in (-.92, .92):
        for q in (.05, 1.38): s.block((x, q, 4.2), (.09, .09, 2.2), W, bevel=.02)
        s.block((x, .7, 3.5), (.06, 1.3, .9), W, bevel=.02)
    s.block((0, .55, 3.45), (.55, .50, .12), M['rubber'], bevel=.04); s.block((0, .28, 3.75), (.55, .10, .60), M['rubber'], bevel=.04); s.block((0, 1.2, 3.95), (.70, .22, .42), D, bevel=.03)     # the tape player
    for x in (-.17, .17): turned(s, (x, 1.09, 3.99), (x, -9, 3.99), [(.13, 0), (.13, .03), (.10, .035), (.05, .02), (0, .03)], B, 14)
    for x in (-.8, .8): turned(s, (x, 1.42, 4.85), (x, 9, 4.85), [(.05, 0), (.20, .03), (.22, .22), (.18, .22), (0, .12)], M['lampred'], 18)
    return s

def head(M):
    """The hammer: origin sits 1.2 m above the face of the stamp. Travel is in the script."""
    s = Shape(); W, D, B = M['white'], M['iron'], M['brass']; s.block((0, 0, -.25), (2.5, 2.2, 1.0), W, bevel=.10, scale=.7); s.block((0, 0, -.86), (2.75, 2.45, .30), D, bevel=.05); s.block((0, 0, -1.10), (2.6, 2.3, .20), M['rubber'], bevel=.03); quad(s, (0, 0, -1.202), 2.3, 2.1, (0, 0, -1), M['mark'], up=Vector((0, 1, 0)))
    for q in (-1, 1): quad(s, (0, q*1.104, -.25), 2.1, .66, (0, q, 0), M['returns']); rivets(s, (-1.15, q*1.22, -.86), (1.15, q*1.22, -.86), 11, B, (0, q, 0), .05); s.block((q*1.27, 0, -.1), (.12, .60, 1.1), D, bevel=.03)
    s.lathe((0, 0, .25), [(.62, 0), (.62, .16), (.40, .24), (.30, .30), (.30, 3.9), (.0, 3.9)], M['steel'], 28, u=3)
    for k in range(8): a = tau*k/8; ball(s, radial(a)*.52+UP*.43, .06, B, seg=6)
    return s

# ------------------------------------------------------------------ the factory
def belt(M):
    """11.6 m of conveyor let into the floor. Things on it travel towards -Y."""
    s = Shape(); n = 12
    for k in range(n): y0, y1 = -5.8+11.6*k/n, -5.8+11.6*(k+1)/n; q = [(-2.35, y0, .055), (2.35, y0, .055), (2.35, y1, .055), (-2.35, y1, .055)]; s.face([s.vert(p, 1, UP) for p in q], [((p[0]+2.35)/4.7, p[1]/2.9) for p in q], M['beltrubber'])
    for x in (-2.5, 2.5):
        s.block((x, 0, .07), (.28, 11.6, .14), M['steel'], bevel=.02)
        for k in range(12): turned(s, (x, -5.3+k*.965, .14), (x, -5.3+k*.965, 9), [(.07, 0), (.06, .03), (0, .035)], M['iron'], 8)
        for k in range(6): s.block((x*1.055, -4.8+k*1.93, .075), (.012, .9, .10), M['hazard'], None, .002)
    return s

def pressframe(M):
    s = Shape(); W, D, B = M['white'], M['iron'], M['brass']
    for x in (-1, 1):
        s.block((x*2.95, 0, 3.0), (.66, 1.5, 6.0), W, bevel=.07, scale=.6); s.block((x*2.95, 0, .25), (.95, 2.2, .5), D, bevel=.06); s.block((x*2.58, 0, 3.0), (.10, .6, 5.6), M['steel'], bevel=.02)
        for q in (-1, 1): s.block((x*2.95, q*.765, 1.2), (.60, .02, 1.1), M['hazard'], None, .004); rivets(s, (x*2.95, q*.76, 2.2), (x*2.95, q*.76, 5.6), 9, B, (0, q, 0), .045)
        turned(s, (x*3.28, 0, 4.1), (x*9, 0, 4.1), [(0, 0), (.55, 0), (.60, .05), (.60, .18), (.50, .22), (.18, .24), (.18, .34), (0, .36)], M['red'], 26)
        s.tube([(x*2.95, .9, .5), (x*3.0, 1.0, 3.0), (x*2.6, .8, 5.9), (x*1.2, .5, 6.4)], [.07]*4, B, 10)
    s.block((0, 0, 6.35), (6.7, 1.9, .95), W, bevel=.10, scale=.6); s.block((0, 0, 6.95), (4.2, 1.5, .5), D, bevel=.08); s.lathe((0, 0, 7.1), [(.7, 0), (.7, .8), (.55, 1.0), (.2, 1.1), (0, 1.1)], M['steel'], 26, u=3)
    for q in (-1, 1): s.block((0, q*.965, 6.35), (3.4, .02, .62), M['red'], None, .005); quad(s, (0, q*.98, 6.35), 3.2, .56, (0, q, 0), M['returns'])
    for x in (-2.3, 2.3):
        for q in (-1, 1): turned(s, (x, q*.95, 6.35), (x, q*9, 6.35), [(.05, 0), (.16, .02), (.17, .14), (0, .18)], M['lampred'], 14)
    return s

def presshead(M):
    s = Shape(); s.block((0, 0, .16), (4.0, 2.7, .32), M['rubber'], bevel=.04); s.block((0, 0, .62), (4.2, 2.5, .62), M['white'], bevel=.09, scale=.6); s.block((0, 0, 1.05), (2.6, 1.6, .30), M['iron'], bevel=.05); s.lathe((0, 0, 1.15), [(.55, 0), (.55, .12), (.34, .2), (.34, 5.2), (0, 5.2)], M['steel'], 26, u=3)
    for q in (-1, 1): s.block((0, q*1.26, .62), (3.9, .02, .34), M['hazard'], None, .004); s.block((q*2.2, 0, .62), (.5, .50, .9), M['iron'], bevel=.04)
    for x in (-1.5, 1.5):
        for y in (-.9, .9): s.lathe((x, y, .92), [(.14, 0), (.14, .10), (.07, .12), (.07, .24), (0, .25)], M['brass'], 12)
    return s

def furnace(M):
    """Where returned toys go. The mouth is at -Y (Godot +Z)."""
    s = Shape(); D, B, W, K = M['iron'], M['brass'], M['white'], M['red']
    s.lathe((0, 0, 0), [(4.9, 0), (4.9, .5), (4.5, .7), (4.4, 1.0), (4.4, 6.2), (4.55, 6.3), (4.55, 6.8), (4.1, 7.2), (2.6, 9.4), (1.9, 9.8), (1.75, 10.2), (1.75, 14.5), (2.0, 14.8), (2.0, 15.3), (1.6, 15.3), (0, 15.0)], D, 40, u=8, vscale=.35, sharp=30)
    for z, r in ((1.6, 4.4), (3.9, 4.4), (5.9, 4.4), (11.2, 1.75), (13.2, 1.75)): s.lathe((0, 0, z), [(r, 0), (r+.09, .02), (r+.09, .28), (r, .30)], B, 40, u=8)
    for k in range(10):
        a = -pi/2+tau*(k+.5)/10
        if abs(((a+pi/2+pi) % tau)-pi) < .7: continue
        q = radial(a); s.block(q*4.62+UP*3.4, (.7, .55, 5.4), W, rz(a), .08, .6)
        for z in (1.6, 3.4, 5.2): turned(s, q*4.9+UP*z, q*9+UP*z, [(.11, 0), (.09, .06), (0, .07)], B, 8)
    # mouth: arch, doors flung open, fire
    s.block((0, -4.35, 2.7), (4.6, .9, 5.2), W, bevel=.12, scale=.6); s.block((0, -4.82, 2.5), (3.5, .10, 4.1), M['fire'], bevel=.05)
    for k in range(13): a = pi*k/12; q = Vector((cos(a)*1.98, 0, sin(a)*1.0)); s.block((q.x, -4.90, 4.35+q.z), (.46, .34, .50), K, ry(-a+pi/2), .04)
    for x in (-1, 1):
        s.block((x*1.98, -4.90, 2.35), (.46, .34, 4.1), K, bevel=.05); t = Shape(); t.block((1.05, 0, 2.3), (2.0, .20, 4.2), D, bevel=.05)
        for z in (.8, 2.3, 3.8): t.block((1.05, -.13, z), (2.0, .10, .26), B, bevel=.02)
        for z in (1.5, 3.1): turned(t, (1.05, -.10, z), (1.05, -9, z), [(.30, 0), (.32, .05), (.10, .08), (0, .08)], K, 18)
        merge(s, t, Matrix.Translation((x*2.25, -4.95, 0)) @ Matrix.Diagonal((x, 1, 1, 1)) @ rz(-1.05).to_4x4())
        s.tube([(x*4.4, .5, 5.6), (x*5.6, -.4, 6.2), (x*5.5, -1.0, 8.4), (x*3.2, -.6, 9.3), (x*1.7, 0, 10.6)], [.34]*5, B, 14); s.tube([(x*3.4, -3.0, 6.4), (x*3.9, -3.8, 7.6), (x*3.0, -2.6, 8.8), (x*1.6, -.8, 9.6)], [.20]*4, M['steel'], 12)
    for k in range(11): s.block((-1.55+k*.31, -4.98, .62), (.09, .12, .95), D, bevel=.02)
    s.block((0, -5.5, .12), (4.6, 1.8, .24), D, bevel=.04); s.lathe((0, -4.6, 7.0), [(0, 0)]*1+[(.0, .0)], B, 4) if 0 else None
    s.block((0, -4.75, 6.25), (4.4, .18, 1.0), K, bevel=.04); quad(s, (0, -4.86, 6.25), 4.1, .86, (0, -1, 0), M['returns'])
    for x in (-3.1, 3.1): turned(s, (x, -3.35, 4.9), (x*1.6, -9, 4.9), [(.42, 0), (.46, .10), (.38, .12), (0, .08)], B, 24); q = Vector((x*.6, -5.65, 0)).normalized(); 
    return s

def materials():
    M = {}; wd = lambda n, t, g=1.7, src='fine_grained_wood': T.wood(n, src, t, g, 512)
    def mark(im, d): emblem(im, d, 256, 256, 190)
    def returns(im, d):
        emblem(im, d, 120, 128, 84); f = font(118); w = d.textlength('RETURNS', font=f); d.text((236+(1024-236-30-w)/2, 128), 'RETURNS', font=f, fill='#b8302a', anchor='lm'); d.rectangle((8, 8, 1015, 247), outline='#b8302a', width=7)
    def flag(im, d):
        d.rectangle((0, 0, 512, 1024), fill='#a82a26'); d.rectangle((26, 26, 485, 997), outline='#e9e4d6', width=8); d.ellipse((66, 150, 446, 530), fill='#e9e4d6'); emblem(im, d, 256, 340, 140); f = font(62)
        for k, t in enumerate(('GOOD', 'AS', 'NEW')): d.text((256, 650+k*108), t, font=f, fill='#e9e4d6', anchor='mm')
    y, x = np.mgrid[:512, :512]/512; a = fbm(512, 512, (6, 6), 6, 830); chev = ((y*4-np.abs(x-.5)*2.2) % 1); rib = .5+.5*np.sin(y*512*tau/16); c = T.rgb('2b2a2c')*(.6+.7*a[..., None])*(.85+.2*rib[..., None]); c = T.blend(c, T.rgb('d9a92e')*(.55+.5*a[..., None]), (chev < .16)*(np.abs(x-.5) < .42)*np.clip(1.2-1.1*a, 0, 1))
    M['beltrubber'] = pbr('BeltRubber', save_map('sf_belt.jpg', c), save_map('sf_belt_n.jpg', normal_from(.5*rib+.3*a, 1.2)), S.orm('sf_belt_orm.jpg', .7+.2*a), tinted=False)
    hz = ((x*6+y*6) % 1) < .5; c = np.where(hz[..., None], T.rgb('d9a02a'), T.rgb('242426'))*(.65+.5*a[..., None]); M['hazard'] = pbr('Hazard', save_map('sf_haz.jpg', c), None, S.orm('sf_haz_orm.jpg', .4+.3*a), tinted=False)
    fr = fbm(512, 512, (4, 7), 6, 840); c = ramp(np.clip(.25+1.1*(1-y)*.0+.95*(y*.75)+.55*(fr-.5)*1.6, 0, 1), [(0, '4a0c04'), (.35, 'd2420c'), (.65, 'ff9a24'), (.9, 'ffe08a'), (1, 'fff6d4')]); p = save_map('sf_fire.jpg', c); M['fire'] = pbr('Fire', p, None, None, emit=p, strength=3.4, rough=1, tinted=False)
    M.update(white=S.mat('RecallWhite', S.paint('rwhite', 'e2ddcf', under='7d5a44', chips=.735, seed=801, rough=.34)), red=S.mat('RecallRed', S.paint('rred', 'a8261f', under='4a3a34', chips=.725, seed=803, rough=.32)), black=S.mat('PeakBlack', S.paint('rblack', '18191c', under='6a6d72', chips=.80, seed=805, rough=.18)), iron=T.iron('WarIron', 807), steel=surfsteel(), brass=T.brass('WarBrass', .04, 809),
        cloth=T.cloth('CapCloth', 'e6e2d6', 811, .15, 512), sack=T.cloth('WarSack', 'a98e63', 813, .6, 512), rope=T.cloth('WarRope', 'c2a472', 815, .3, 512), sleeper=wd('Sleeper', '6d5442', 1.2), crate=wd('WarCrate', 'c79c6a'), cork=pbr('Cork', scan('rock_04', 'diff', 512, 1.5, 1), scan('rock_04', 'nor'), tint='b98a5c', rough=.9), stone=pbr('WarStone', scan('concrete_pavers', 'diff', 512, 1.1, 1), scan('concrete_pavers', 'nor'), tint='a9a49a', rough=.85),
        rubber=pbr('WarRubber', scan('tarred_gravel', 'diff', 512, .5, 1), scan('tarred_gravel', 'nor'), tint='4a4a4c', rough=.9), lamp=T.glow('WarLamp', 'fff0cc', 'ffd68a', 3.0), lampred=T.glow('WarRed', 'ff6a50', 'ff2a14', 2.4), hot=T.glow('Hot', 'ffb050', 'ff7a1c', 2.6),
        mark=ink('mark', 512, 512, mark, seed=820), returns=ink('returns', 1024, 256, returns, seed=823), flag=ink('flag', 512, 1024, flag, base='a82a26', seed=826, rough=.8))
    return M

def surfsteel():
    n = 512; a = fbm(n, n, (6, 6), 6, 850); s = fbm(n, n, (60, 3), 4, 851); o = np.clip((a-.68)*8, 0, 1); c = ramp(.35+.4*s+.2*a, [(0, '5b6068'), (.6, '9aa0a8'), (1, 'd3d8dc')]); c = T.blend(c, T.rgb('6b4a34'), o*.6)
    return T.surf('WarSteel', c, .3*s+.2*a, 1.0, .26+.25*s+.4*o, np.clip(1-o, 0, 1))

ALL = dict(Cap=(cap, False, .1), Shell=(shell, False, .3), Signal=(signal, True, .5), Plate=(plate, False, .25), Stamper=(stamper, True, 1.0), StamperHead=(head, False, .4), Bogies=(bogies, True, .8), Track=(track, True, .4), Mortar=(mortar, True, .5), Banner=(banner, True, .5), YardLamp=(lamp, True, .5), Cage=(cage, True, .7),
    Pole=(pole, True, .5), Engine=(engine, True, 1.0), Raft=(raft, False, .5), Wire=(wire, True, .3), Wreck=(wreck, True, .5), Belt=(belt, False, .2), PressFrame=(pressframe, True, .9), PressHead=(presshead, False, .4), Furnace=(furnace, True, 1.5))

def run(only=None):
    begin(); M = materials(); out = []
    for name, (fn, ground, reach) in ALL.items():
        if only and name not in only: continue
        o = add(name, fn(M).mesh(name)); o.data.validate(); shade(o, ground, reach, 24, .8); out.append(o); print(name, sum(len(f.vertices)-2 for f in o.data.polygons), len(o.data.materials), flush=True)
    if not only: export(f'{ROOT}/assets/story/war.glb', out)
    return {o.name: o for o in out}

if __name__ == '__main__':
    arg = lambda k: next((a.split('=', 1)[1] for a in sys.argv if a.startswith(k)), None); w = arg('--only='); o = run(w.split(',') if w else None); d = arg('--photo=')
    def pic(f, names, *a):
        q = [o[k] for k in names if k in o]
        if q: photo(f'{d}/{f}.jpg', q, *a)
    if d:
        if 'Furnace' in o: o['Furnace'].rotation_euler = (0, 0, .3)
        for k in ('Engine', 'Stamper', 'Wreck', 'Mortar', 'Cap'): 
            if k in o: o[k].rotation_euler = (0, 0, pi-.6)
        pic('w1', ['Cap', 'Shell', 'Plate'], 3, 1.3, (1500, 600), 4.4, 32, .35, 1.0)
        pic('w2', ['Mortar', 'Cage', 'Wreck', 'Wire', 'Banner'], 5, 3.6, (1900, 760), 11.5, 32, 1.2, 2.2)
        pic('w3', ['Engine', 'Stamper'], 2, 12, (1900, 900), 25, 32, 3.4, 4.5)
        pic('w4', ['PressFrame', 'Furnace', 'Signal'], 3, 12, (1900, 900), 30, 32, 5.5, 5.5)
        pic('w5', ['StamperHead', 'PressHead', 'YardLamp', 'Pole'], 4, 5, (1900, 760), 15, 32, 2.4, 3.0)
        pic('w6', ['Bogies', 'Track', 'Raft', 'Belt'], 4, 7, (1900, 760), 21, 32, .4, 7.0)
