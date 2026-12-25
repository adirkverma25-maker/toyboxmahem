"""Surfaces shared by the story props: worn paint, aged brass, wax, ice, frost, card and painted canvas."""
from skit import *

def rgb(h): return np.array([k/255 for k in bytes.fromhex(h)])
def blend(a, b, t): t = np.clip(t, 0, 1)[..., None]; return a*(1-t)+b*t
def surf(name, c, h, k, rough, metal=None, tint='ffffff', **kw):
    m = [save_map(f'sf_{name}.jpg', c), save_map(f'sf_{name}_n.jpg', normal_from(h, k)), S.orm(f'sf_{name}_orm.jpg', np.clip(rough, .04, 1), metal)]
    return pbr('Sf'+name, *m, tint=tint, metal=1.0 if metal is not None else 0.0, **kw)

def paintwood(name, base, seed, chips=.70, gloss=.30, n=512):
    """Enamel over turned wood: crackle, chips down to bare timber, grime in the low spots."""
    g = fbm(n, n, (3, 48), 4, seed); a = fbm(n, n, (6, 6), 6, seed+1); big = fbm(n, n, (2, 2), 5, seed+2)
    r = np.random.default_rng(seed); pts = r.random((90, 2)); y, x = np.mgrid[:n, :n]/n; d1 = np.full((n, n), 9.); d2 = d1.copy()
    for px, py in pts:
        d = np.hypot((x-px+.5) % 1-.5, (y-py+.5) % 1-.5); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d, d1)
    crack = np.exp(-((d2-d1)/.0035)**2)*np.clip((big-.42)*5, 0, 1); chip = np.clip((a-chips)*24, 0, 1); rim = np.clip((a-chips+.025)*24, 0, 1)-chip
    wood = ramp(.3+.6*g, [(0, '4a3220'), (.6, '9c7448'), (1, 'c39b69')])
    c = rgb(base)*(.72+.42*big[..., None])*(1-.10*g[..., None]); c = c*(1-.55*crack[..., None])*(1-.3*rim[..., None]); c = blend(c, wood, chip); c = c*(1-.35*np.clip(.45-big, 0, 1)[..., None])
    return surf(name, c, -.8*chip-.5*crack+.12*g, 1.6, gloss+.22*big+.4*chip+.2*crack)

def brass(name='Brass', dark=0.0, seed=90, n=512):
    a = fbm(n, n, (5, 5), 6, seed); s = fbm(n, n, (40, 40), 4, seed+1); v = np.clip((fbm(n, n, (4, 4), 6, seed+2)-.60)*6, 0, 1); scr = np.exp(-((fbm(n, n, (40, 2), 3, seed+4)-.5)/.004)**2)*(a > .5); f = fbm(n, n, (50, 50), 3, seed+3)
    c = ramp(.28+.45*a+.10*(s-.5)+.15*scr-dark, [(0, '3a2814'), (.35, '7c5826'), (.7, 'b98b45'), (1, 'e3bd77')]); c = blend(c, rgb('4f6f5c')*(.7+.6*f[..., None]), v*.75)
    return surf(name, c, .3*a+.10*s-.3*v-.15*scr, 1.0, .20+.30*a+.4*v+.12*s, np.clip(1-.8*v, 0, 1))

def iron(name='Iron', seed=110, n=512):
    a = fbm(n, n, (6, 6), 6, seed); f = fbm(n, n, (60, 60), 3, seed+1); r = np.clip((fbm(n, n, (5, 5), 6, seed+2)-.57)*6, 0, 1)
    c = ramp(.2+.6*a+.2*f, [(0, '15161a'), (.6, '2f3138'), (1, '575a62')]); c = blend(c, ramp(f, [(0, '4a2212'), (1, '9a5227')]), r*.8)
    return surf(name, c, .5*a+.3*f+.3*r, 2.0, .42+.2*a+.4*r, np.clip(.9-.9*r, 0, 1))

def snow(n=512):
    a = fbm(n, n, (3, 3), 6, 130); f = fbm(n, n, (90, 90), 2, 131); s = np.random.default_rng(3).random((n, n)) > .9965
    c = ramp(.3+.6*a+.1*f, [(0, 'c3d3ea'), (.5, 'e6eefa'), (1, 'ffffff')]); c[s] = 1
    return surf('Snow', c, .7*a+.35*f, 2.2, np.where(s, .15, .72+.2*f))

def ice(n=1024):
    a = fbm(n, n, (3, 3), 6, 140); r = np.random.default_rng(141); y, x = np.mgrid[:n, :n]/n; cr = np.zeros((n, n)); wob = .05*(fbm(n, n, (5, 5), 4, 142)-.5)
    for i in range(13):
        t = r.random()*pi; o = r.random(); d = np.abs(((x*cos(t)+y*sin(t)+wob*2-o+.5) % 1)-.5); cr = np.maximum(cr, np.exp(-(d/.0022)**2)+.35*np.exp(-(d/.02)**2)*r.random())
    bub = np.clip((fbm(n, n, (70, 70), 2, 143)-.72)*8, 0, 1)
    c = ramp(.2+.75*a, [(0, '4d86b5'), (.45, '86b9da'), (.8, 'bfe0f0'), (1, 'e9f7fc')]); c = blend(c, rgb('f4fbff'), .75*cr+.6*bub)
    return surf('Ice', c, .4*a+.5*cr, 1.2, .07+.12*a+.35*np.clip(cr, 0, 1))

def frost(n=1024):
    """Night glass with ferns of frost growing in from the frame."""
    from PIL import Image, ImageDraw, ImageFilter
    im = Image.new('L', (n, n)); d = ImageDraw.Draw(im); r = random.Random(150)
    def fern(x, y, a, L, dep):
        k = 9; px, py = x, y
        for i in range(k):
            a += r.uniform(-.09, .09); qx, qy = px+cos(a)*L/k, py+sin(a)*L/k; d.line((px, py, qx, qy), fill=min(255, 120+45*dep), width=max(1, dep)); px, py = qx, qy
            if dep > 0:
                for s in (-1, 1): fern(px, py, a+s*r.uniform(.75, 1.05), L*(1-i/k)*.42, dep-1)
    for i in range(44):
        e = r.random(); side = i % 4; p = [(e*n, 0, pi/2), (e*n, n, -pi/2), (0, e*n, 0), (n, e*n, pi)][side]; fern(p[0], p[1], p[2]+r.uniform(-.5, .5), n*r.uniform(.12, .40), 3)
    f = np.asarray(im.filter(ImageFilter.GaussianBlur(.7))).astype(float)/255; y, x = np.mgrid[:n, :n]/n; edge = np.clip(1-np.minimum(np.minimum(x, 1-x), np.minimum(y, 1-y))*5, 0, 1)**1.6
    a = fbm(n, n, (4, 4), 6, 151); mist = np.clip(edge*(.55+.9*a), 0, 1); w = np.clip(f*1.1+mist*.8, 0, 1)
    sky = ramp(y*.9+.1*a, [(0, '0b1636'), (.55, '1b3266'), (1, '35538f')]); c = blend(sky, rgb('dcebfb'), w)
    st = np.random.default_rng(9).random((n, n)) > .9996; c[st & (w < .2)] = 1
    p = save_map('sf_frost.jpg', c); q = save_map('sf_frost_n.jpg', normal_from(f+.3*mist, 1.5)); o = S.orm('sf_frost_orm.jpg', np.clip(.08+.75*w, 0, 1))
    return pbr('SfFrost', p, q, o, emit=p, strength=.30, tinted=False)

def wax(n=512):
    a = fbm(n, n, (6, 4), 5, 160); v = (np.arange(n)[::-1]/n)[:, None]; c = ramp(.25+.35*a+.45*v, [(0, 'c99f5e'), (.5, 'ecd29a'), (1, 'ffeec2')])
    return surf('Wax', c, .5*a, .9, .30+.25*a)

def card(name, base, seed, n=512):
    y, x = np.mgrid[:n, :n]; a = fbm(n, n, (3, 3), 6, seed); f = fbm(n, n, (70, 70), 3, seed+1); rib = .5+.5*np.sin(x*tau/16); st = np.exp(-((fbm(n, n, (2, 2), 4, seed+2)-.6)/.018)**2)
    c = rgb(base)*(.70+.42*a[..., None]+.16*(f[..., None]-.5))*(1-.045*rib[..., None]); c = c*(1-.10*st[..., None])
    scuff = np.clip((fbm(n, n, (12, 12), 5, seed+4)-.68)*8, 0, 1); c = blend(c, rgb('d9bd92'), scuff*.6)
    return surf(name, c, .18*rib+.35*f+.3*scuff, .9, .82+.15*f)

def cloth(name, base, seed, worn=.5, n=1024, **k):
    y, x = np.mgrid[:n, :n]; wv = .5+.25*np.sin(x*tau/6)*np.sign(np.sin(y*tau/12))+.25*np.sin(y*tau/6); a = fbm(n, n, (3, 3), 6, seed); th = fbm(n, n, (120, 6), 3, seed+1)
    c = rgb(base)*(.55+.75*a[..., None])*(.86+.26*wv[..., None])*(.9+.2*th[..., None]); dust = np.clip((fbm(n, n, (4, 4), 6, seed+2)-.52)*3, 0, 1)*worn; c = blend(c, rgb('8a7a66')*(.6+.5*th[..., None]), dust*.45)
    return surf(name, c, .5*wv+.35*th+.3*a, 1.5, .86+.12*a, double=True, **k)

def wood(name, base='fine_grained_wood', tint='c9a27c', gain=1.7, size=1024, **k): return pbr('Wd'+name, scan(base, 'diff', size, gain), scan(base, 'nor', size), scan(base, 'rough', size), tint=tint, **k)

def glow(name, c, e, k): return pbr('Glow'+name, tint=c, emit=e, strength=k, rough=.3, tinted=False)

def pane(n=256):
    """A lantern's glass: bright at the wick, sooty towards the top."""
    y, x = np.mgrid[:n, :n]/n; f = np.exp(-(((x-.5)/.30)**2+((y-.60)/.36)**2)); a = fbm(n, n, (4, 4), 5, 170); s = np.clip(1.15-y*2.4+a*.5, 0, 1)
    c = ramp(.12+1.0*f, [(0, 'a83c0c'), (.4, 'f58a24'), (.75, 'ffcf6e'), (1, 'fff6d8')])*(1-.8*s[..., None]); p = save_map('sf_pane.jpg', c)
    return pbr('SfPane', p, None, None, emit=p, strength=2.6, rough=.15, tinted=False)

def flame(n=128):
    y = (np.arange(n)/n)[:, None]*np.ones((1, 8)); p = save_map('sf_flame.jpg', ramp(y, [(0, 'ff6a14'), (.35, 'ffa53a'), (.75, 'ffe49a'), (.92, 'fff7dc'), (1, '6a8cff')]))
    return pbr('SfFlame', p, None, None, emit=p, strength=3.2, rough=1, tinted=False)
