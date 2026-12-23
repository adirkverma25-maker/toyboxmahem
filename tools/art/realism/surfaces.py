"""Tiling surface maps. Each returns (colour, normal, roughness/metal) paths."""
from kit import *

def orm(name, rough, metal=None):
    z = np.zeros_like(rough); return save_map(name, np.stack([np.ones_like(rough), rough, z if metal is None else metal], -1))

def culm():
    h, w = 512, 256; v = (np.arange(h)[::-1]/h)[:, None]; n = fbm(h, w, (2, 32), 4, 1); big = fbm(h, w, (3, 3), 4, 2)
    c = ramp(.25+.5*big+.25*(n-.5), [(0, '5f7a35'), (.45, '7f984a'), (.75, '9aab59'), (1, 'b5b36a')])
    node = np.exp(-((np.minimum(v, 1-v))/.012)**2); wax = np.exp(-(((1-v)-.045)/.028)**2)
    c = c*(1-.62*node[..., None])+np.array([.25, .19, .09])*.5*node[..., None]
    c = c*(1-.42*wax[..., None])+np.array([.78, .82, .67])*.42*wax[..., None]
    spot = (fbm(h, w, (24, 12), 3, 7) > .70)[..., None]; c = np.where(spot, c*.72, c)
    return save_map('culm.jpg', c), save_map('culm_n.jpg', normal_from(n*.5+node*1.2, 1.6)), orm('culm_orm.jpg', np.clip(.34+.25*big+.3*node, 0, 1))

def bark():
    h, w = 512, 512; n = fbm(h, w, (40, 5), 4, 3); g = fbm(h, w, (4, 4), 5, 5)
    y = np.arange(h)[:, None]/h; lent = np.clip((fbm(h, w, (64, 7), 2, 11)-.62)*7, 0, 1)
    ht = .55*n+.35*g+.3*lent
    c = ramp(.15+.8*(.6*n+.4*g), [(0, '3f302b'), (.5, '725b50'), (.8, '958074'), (1, 'b5a294')])
    c = c*(1-.35*lent[..., None])+np.array([.62, .47, .38])*.35*lent[..., None]
    moss = np.clip((fbm(h, w, (3, 3), 5, 8)-.6)*4, 0, 1)[..., None]*.5; c = c*(1-moss)+np.array([.33, .37, .19])*moss
    return save_map('bark.jpg', c), save_map('bark_n.jpg', normal_from(ht, 5)), orm('bark_orm.jpg', np.clip(.95-.2*lent, 0, 1))

def paint(name, base, under='5a4636', chips=.71, seed=0, rough=.38):
    """Painted steel: chips to primer and rust, streaks and grime."""
    h = w = 512; a = fbm(h, w, (6, 6), 6, seed+20); s = fbm(h, w, (3, 40), 4, seed+21); g = fbm(h, w, (2, 2), 5, seed+22)
    b = np.array([k/255 for k in bytes.fromhex(base)]); u = np.array([k/255 for k in bytes.fromhex(under)])
    c = b*(.80+.27*g[..., None])*(1-.16*np.clip(s-.45, 0, 1)[..., None]*2)
    m = np.clip((a-chips)*22, 0, 1); edge = np.clip((a-chips+.03)*22, 0, 1)-m
    c = c*(1-edge[..., None]*.35); c = c*(1-m[..., None])+u*(.6+.8*fbm(h, w, (32, 32), 3, seed+5)[..., None])*m[..., None]
    return save_map(name+'.jpg', c), save_map(name+'_n.jpg', normal_from(-m*.8+.25*a+.1*fbm(h, w, (64, 64), 2, 4), 1.4)), orm(name+'_orm.jpg', np.clip(rough+.25*g*.6+.45*m, 0, 1))

def glaze():
    """Smoked roof tile: grey with silver bloom and soot."""
    h = w = 512; a = fbm(h, w, (4, 4), 6, 31); f = fbm(h, w, (48, 48), 3, 32)
    c = ramp(.7*a+.3*f, [(0, '23272d'), (.45, '3d444d'), (.7, '59626b'), (1, '838b90')])
    return save_map('glaze.jpg', c), save_map('glaze_n.jpg', normal_from(.6*a+.3*f, 1.6)), orm('glaze_orm.jpg', .36+.4*a)

def lacquer():
    h = w = 512; g = fbm(h, w, (3, 64), 4, 41); a = fbm(h, w, (4, 4), 6, 42); wear = np.clip((a-.66)*9, 0, 1)
    c = ramp(.3+.5*a+.25*(g-.5), [(0, '6e1a10'), (.5, 'a82c1a'), (1, 'c74429')])
    c = c*(1-wear[..., None]*.8)+np.array([.36, .2, .13])*wear[..., None]*.8*(.7+.6*g[..., None])
    return save_map('lacquer.jpg', c), save_map('lacquer_n.jpg', normal_from(g*.6-wear*.5, 1.5)), orm('lacquer_orm.jpg', np.clip(.3+.22*a+.35*wear, 0, 1))

def washi(lit):
    h, w = 512, 512; f = np.clip((fbm(h, w, (90, 9), 2, 51)-.6)*3, 0, 1)+np.clip((fbm(h, w, (9, 90), 2, 52)-.62)*3, 0, 1); g = fbm(h, w, (3, 3), 5, 53)
    v = (np.arange(h)[::-1]/h)[:, None]; b = np.exp(-((v-.45)/.34)**2) if lit else np.ones((h, 1))
    c = ramp(.35+.5*g+.1*f, [(0, 'e0c79a'), (.5, 'f1dfb8'), (1, 'fbf0d6')])-.06*f[..., None]
    if lit:
        c = c*np.stack([.86+.14*b, .62+.33*b, .40+.38*b], -1)
        from PIL import Image, ImageDraw   # brush-stroke blossom crest, twice round
        im = Image.new('L', (w, h)); d = ImageDraw.Draw(im)
        for cx in (w//4, 3*w//4):
            for i in range(5):
                a = tau*i/5-pi/2; x, y = cx+30*cos(a), h*.5+58*sin(a); d.ellipse((x-19, y-36, x+19, y+36), fill=255)
            d.ellipse((cx-9, h*.5-17, cx+9, h*.5+17), fill=0)
        k = np.asarray(im)[..., None]/255.*(.8+.2*g[..., None]); c = c*(1-k)+np.array([.55, .08, .05])*k
    n = 'lit' if lit else 'washi'
    return save_map(n+'.jpg', c), save_map(n+'_n.jpg', normal_from(f*.3+g*.2, 1)), None

def cloth(name, hexcode):
    h = w = 512; y, x = np.mgrid[:h, :w]; wv = .5+.25*np.sin(x*tau/4)*np.sign(np.sin(y*tau/8))+.25*np.sin(y*tau/4); g = fbm(h, w, (4, 4), 5, 61)
    c = np.array([k/255 for k in bytes.fromhex(hexcode)])*(.75+.4*g[..., None])*(.9+.18*wv[..., None])
    return save_map(name+'.jpg', c), save_map('weave_n.jpg', normal_from(wv*.4, .7)), None

def peel(name, stops, pit, seed):
    h = w = 256; g = fbm(h, w, (3, 3), 5, seed); p = fbm(h, w, (42, 42), 2, seed+1); v = (np.arange(h)[::-1]/h)[:, None]
    t = .25+.35*g+.45*v**3
    return save_map(name+'.jpg', ramp(t+.12*(p-.5), stops)), save_map(name+'_n.jpg', normal_from(p*pit, 1.5)), None

def mat(name, maps, **k): return pbr(name, maps[0], maps[1], maps[2], **k)
