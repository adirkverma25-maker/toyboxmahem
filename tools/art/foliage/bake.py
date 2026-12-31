"""Bakes the foliage cards, painted skies and the used-plastic maps in assets/foliage. Run: python3 tools/art/foliage/bake.py"""
import numpy as np, math, random, os
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, zoom
OUT = os.path.join(os.path.dirname(__file__), '../../../assets/foliage')
R = random.Random(7); rng = np.random.default_rng(7)

def bleed(im):
    # spread leaf colour under the cut-out so the mip levels do not fringe
    a = np.asarray(im).astype(float); al = a[..., 3:]/255; rgb = a[..., :3]*al; w = al.copy()
    for s in (2, 6, 18):
        b = np.stack([gaussian_filter(rgb[..., i], s) for i in range(3)], -1); bw = gaussian_filter(w[..., 0], s)[..., None]
        fill = b/np.maximum(bw, 1e-4); m = (w < .02) & (bw > 1e-3)
        rgb = np.where(m, fill, rgb); w = np.where(m, 1, w)
    c = np.where(al > .02, a[..., :3], rgb)
    return Image.fromarray(np.concatenate([np.clip(c, 0, 255), a[..., 3:]], -1).astype('uint8'))

def needles(name, base, tip, twig, spread, length, count, width):
    S = 1024; im = Image.new('RGBA', (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    def branch(x, y, ang, ln, depth):
        n = int(ln/ (9 if depth else 7)); pts = []
        for i in range(n+1):
            t = i/n; a = ang + math.sin(t*2.2)*.10*(1 if depth else .3)
            pts.append((x, y)); 
            if depth < 1 and i > 3 and i % 6 in (0, 3) and t < .93:
                side = 1 if i % 12 < 6 else -1
                branch(x, y, a + side*spread*(1-.25*t), ln*(.56*(1-t)+.10), depth+1)
            for k in range(count):
                s = R.choice((-1, 1)); na = a + s*R.uniform(.45, 1.05); nl = length*R.uniform(.7, 1.15)*(1-.35*t)
                g = R.random(); c = tuple(int(base[q]*(1-g)+tip[q]*g*(.8+.4*t)) for q in range(3))
                d.line((x, y, x+math.sin(na)*nl, y-math.cos(na)*nl), fill=c+(255,), width=width)
            x += math.sin(a)*ln/n; y -= math.cos(a)*ln/n
        d.line(pts, fill=twig+(255,), width=5 if depth == 0 else 3)
    branch(S/2, S-8, 0, S*.93, 0)
    bleed(im.resize((512, 512), Image.LANCZOS)).save(f'{OUT}/{name}.png')
needles('spruce', (22, 44, 26), (74, 104, 52), (70, 50, 34), .95, 34, 5, 4)
needles('cypress', (26, 48, 24), (82, 104, 48), (74, 56, 38), .42, 26, 7, 6)
needles('pine', (36, 62, 28), (120, 140, 66), (96, 68, 44), .70, 74, 5, 4)

def fbm(h, w, px, py, octs=6, gain=.55):
    out = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(octs):
        gy, gx = py*2**o, px*2**o
        g = rng.random((gy+1, gx)); g = np.concatenate([g, g[:, :1]], 1)
        yy = np.linspace(0, gy, h, endpoint=False); xx = np.linspace(0, gx, w, endpoint=False)
        y0 = yy.astype(int); x0 = xx.astype(int); fy = yy-y0; fx = xx-x0; fy = (fy*fy*(3-2*fy))[:, None]; fx = (fx*fx*(3-2*fx))[None]
        a = g[y0][:, x0]*(1-fx)+g[y0][:, x0+1]*fx; b = g[y0+1][:, x0]*(1-fx)+g[y0+1][:, x0+1]*fx
        out += amp*(a*(1-fy)+b*fy); tot += amp; amp *= gain
    return out/tot
def ss(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)

def sky(name, W, H, horizon, top, low, sunny, ranges):
    y = np.linspace(0, 1, H)[:, None]; v = np.clip(y/horizon, 0, 1)
    img = np.array(top)[None, None]*(1-v[..., None]**1.3) + np.array(low)[None, None]*v[..., None]**1.3
    img = np.repeat(img, W, 1)
    n = fbm(H, W, 6, 5, 7); n2 = fbm(H, W, 14, 11, 6)
    c = n*.72+n2*.28; cov = ss(.50, .66, c + .05*(1-np.abs(v-.55)*2)); 
    lit = np.clip(.5+(c-np.roll(np.roll(c, 5, 0), -7, 1))*9, 0, 1)   # light from up and to the left
    dense = ss(.55, .80, c)
    col = np.array([.70, .75, .82])*(1-lit[..., None]) + np.array([1., .985, .95])*lit[..., None]
    col = col*(1-.16*dense[..., None]*(1-lit[..., None]))
    fade = (cov*(1-ss(.80, 1., v)*.7))[..., None]
    img = img*(1-fade)+col*fade
    haze = np.array(low)
    for i, (base, amp, colr, px, hz) in enumerate(ranges):
        r = fbm(1, W, px, 1, 7, .5)[0]; r = 1-np.abs(r-.5)*2 if i < 2 else r
        line = base-amp*(r-.35)
        yy = np.arange(H)[:, None]/H; m = ss(0, 1.6/H, yy-line[None])
        tex = fbm(H, W, 40, 22, 5); depth = np.clip((yy-line[None])/.16, 0, 1)
        shade = .72+.56*tex; c2 = np.array(colr)[None, None]*shade[..., None]
        k = np.clip(hz+(1-hz)*depth*.75, 0, 1)[..., None]
        c2 = c2*(1-k)+haze*k
        img = img*(1-m[..., None])+c2*m[..., None]
    Image.fromarray((np.clip(img, 0, 1)*255).astype('uint8')).save(f'{OUT}/{name}.jpg', quality=93)
sky('sky_valley', 4096, 1024, .72, (.24, .45, .74), (.80, .88, .93), True,
    [(.62, .22, (.40, .47, .56), 9, .52), (.67, .15, (.30, .40, .44), 12, .36), (.735, .11, (.21, .33, .24), 14, .18), (.79, .07, (.17, .28, .13), 20, .05)])
sky('sky_town', 2048, 1024, .86, (.28, .50, .78), (.97, .88, .74), True, [(.86, .14, (.34, .42, .40), 7, .4), (.92, .09, (.25, .36, .19), 11, .1)])

# used plastic: orange peel, hairline scratches, finger grease (roughness in red)
S = 1024; ro = np.full((S, S), .50); peel = fbm(S, S, 64, 64, 2)[:, :S]; ro += (peel-.5)*.10 + (fbm(S, S, 5, 5, 4)-.5)*.22
im = Image.new('L', (S, S), 0); d = ImageDraw.Draw(im)
for i in range(420):
    x, y, a, l = R.random()*S, R.random()*S, R.gauss(.5, .9), R.expovariate(1/60)+8
    for ox in (-S, 0, S):
        for oy in (-S, 0, S): d.line((x+ox, y+oy, x+ox+math.cos(a)*l, y+oy+math.sin(a)*l), fill=R.randint(60, 220), width=1 if i % 9 else 2)
ro += np.asarray(im)/255*.34
yy, xx = np.mgrid[0:S, 0:S]
for i in range(9):   # finger prints: whorls of ridges, pressed on
    cx, cy, a = R.random()*S, R.random()*S, R.random()*6
    dx = (xx-cx+S/2) % S-S/2; dy = (yy-cy+S/2) % S-S/2
    u = dx*math.cos(a)+dy*math.sin(a); w = -dx*math.sin(a)+dy*math.cos(a); rr = np.hypot(u/38, w/54)
    ridge = .5+.5*np.sin(np.hypot(u, (w+14)*.72)*1.25+np.sin(w*.06)*1.6)
    ro -= .20*(1-ss(.65, 1., rr))*(.35+.65*ridge)
Image.fromarray((np.clip(ro, .12, 1)*255).astype('uint8')).save(f'{OUT}/plastic_rough.png')
n = np.clip((fbm(256, 256, 8, 8, 5)-.5)*1.7+.5, 0, 1); Image.fromarray((n*255).astype('uint8')).save(f'{OUT}/noise.png')
