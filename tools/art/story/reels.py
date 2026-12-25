"""The False City: a film studio's backlot and soundstage. python3 tools/art/story/reels.py [--photo=<folder>]"""
from skit import *
import mats as T
import snow as N

R = random.Random(1896)
STYLES = ['brick', 'timber', 'plaster', 'brick', 'plaster', 'timber', 'brick', 'plaster']
TINT = ['c9674c', 'd9ad5a', '7fa9a2', 'b98fb4', 'a9b56f', 'cf8f5a', '9a6a58', 'c8b795']
WIDE = [5, 5, 4, 5, 4, 4, 5, 5]          # as sites.gd backlot()

def painted(kind, n=1024):
    """Scenic paint: a bricklayer's, carpenter's or plasterer's work done with a wide brush on canvas."""
    y, x = np.mgrid[:n, :n]/n; a = fbm(n, n, (4, 4), 6, 700+len(kind)); br = fbm(n, n, (10, 60), 4, 702); wob = .004*(fbm(n, n, (12, 12), 3, 703)-.5); yy = np.arange(n)[:, None]; wv = .5+.25*np.sin(x*n*tau/6)*np.sign(np.sin(y*n*tau/12))+.25*np.sin(y*n*tau/6)
    if kind == 'brick':
        rw = 20; v = (y+wob)*rw; row = np.floor(v); u = (x+wob)*8+.5*(row % 2); i = np.floor(u); fx, fy = u-i, v-row; m = np.minimum(np.minimum(fx, 1-fx)*2.5, np.minimum(fy, 1-fy)); mort = np.clip(1-m*13, 0, 1); id_ = np.modf(np.abs(np.sin(row*12.9898+i*78.233)*43758.5))[0]
        c = rgb_('ffffff')*(.60+.34*id_+.24*(a-.5)+.14*(br-.5))[..., None]; c = T.blend(c, T.rgb('efe6d6')*.95, mort); hi = np.exp(-((fy-.14)/.05)**2)*(1-mort); lo = np.exp(-((fy-.88)/.06)**2)*(1-mort); c = c*(1-.35*lo[..., None]); c = T.blend(c, np.ones_like(c), .30*hi)
    elif kind == 'timber':
        k = 9; v = (y+wob)*k; row = np.floor(v); f = v-row; id_ = np.modf(np.abs(np.sin(row*91.7)*4358.5))[0]; g = fbm(n, n, (70, 5), 5, 705); c = np.ones((n, n, 3))*(.66+.22*id_+.30*(g-.5)+.15*(a-.5))[..., None]; c *= (1-.65*np.exp(-((f-.97)/.03)**2)-.25*np.exp(-((f-.86)/.08)**2))[..., None]; c = T.blend(c, np.ones_like(c), .25*np.exp(-((f-.06)/.035)**2))
    else: c = np.ones((n, n, 3))*(.74+.42*(a-.5)+.22*(br-.5))[..., None]; pat = np.clip((fbm(n, n, (3, 3), 5, 707)-.62)*10, 0, 1); c = T.blend(c, T.rgb('b8876a')*(.7+.5*br[..., None]), pat*.8)
    wear = np.clip((fbm(n, n, (7, 7), 6, 709)-.70)*14, 0, 1); c = T.blend(c, T.rgb('c9b48e')*(.75+.35*wv[..., None]), wear); drip = np.clip((fbm(n, n, (2, 50), 3, 711)-.62)*4, 0, 1)*np.clip(y*1.4-.2, 0, 1); c = c*(1-.28*drip[..., None])*(.94+.10*wv[..., None])
    return save_map(f'sf_pt_{kind}.jpg', c), save_map(f'sf_pt_{kind}_n.jpg', normal_from(.35*wv+.35*br+.5*a-.3*wear, 1.1)), S.orm(f'sf_pt_{kind}_orm.jpg', .72+.2*a)
def rgb_(h): return T.rgb(h)

def facade(M, i):
    """One shop front, w x 4 m, 25 cm deep: painted canvas on a timber frame, braced and weighted at the back. +Y... the street is -Y."""
    s = Shape(); w = WIDE[i]; P, W, L = M['p_'+STYLES[i]], M['ply'], M['lumber']; tn = tuple(1.35*c for c in lin(TINT[i])); tr = tuple(1.2*c for c in lin(['f0e4cc', '5e3a26', 'efe7d6', 'f3e8d2', '4d6a5a', 'e9dcc0', 'ece0c8', '6a4a3a'][i])); f = -.125
    s.block((0, 0, 2), (w, .10, 4), W, bevel=.01, scale=.5); q = [(-w/2, -.056, 0), (w/2, -.056, 0), (w/2, -.056, 4), (-w/2, -.056, 4)]; s.face([s.vert(p, tn, (0, -1, 0)) for p in q], [(p[0]/3.2+.5, p[2]/3.2) for p in q], P)
    B = lambda p, z, m=M['trim'], t=tr, r=None, b=.012: s.block(p, z, m, r, bevel=b, scale=.8, tint=t)
    B((0, -.09, .16), (w+.02, .09, .32)); B((0, -.10, 3.60), (w+.06, .12, .10)); B((0, -.10, 3.95), (w+.10, .14, .12))
    for x in (-1, 1):
        B((x*(w/2-.13), -.09, 2), (.26, .08, 4))
        # windows: lit from behind, deep frames, sills with flower boxes
        cx = x*w*.28; s.block((cx, -.062, 2.45), (.94, .02, 1.10), M['lit'], bevel=.001); B((cx, -.10, 3.06), (1.22, .11, .14)); B((cx, -.12, 1.85), (1.24, .19, .09))
        for y in (-.51, .51): B((cx+y, -.10, 2.45), (.10, .09, 1.14))
        B((cx, -.09, 2.45), (.05, .06, 1.10)); B((cx, -.09, 2.62), (.94, .06, .05))
        s.face([s.vert(p, 1, (0, -1, 0)) for p in [(cx-.46, -.078, 2.62), (cx-.16, -.078, 2.98), (cx-.46, -.078, 2.98)]], [(0, 0), (1, 1), (0, 1)], M['curtain']); s.face([s.vert(p, 1, (0, -1, 0)) for p in [(cx+.46, -.078, 2.62), (cx+.46, -.078, 2.98), (cx+.16, -.078, 2.98)]], [(0, 0), (1, 1), (0, 1)], M['curtain'])
        if i % 2 == 0:
            B((cx, -.24, 1.76), (1.05, .20, .17), M['lumber'], (.8, .7, .6)); 
            for k in range(9): c = R.choice([M['leafg'], M['leafg'], M['petal']]); ball(s, (cx-.44+k*.11, -.24+R.uniform(-.04, .04), 1.88+R.uniform(0, .07)), R.uniform(.05, .085), c, seg=6)
        else:
            for y in (-1, 1):
                for k in range(8): B((cx+y*.70, -.085, 1.98+k*.135), (.26, .035, .115), M['trim'], tuple(c*.75 for c in tn), rx(.25), .004)
    # door with panels, step, hood on brackets, a lamp
    B((0, -.075, 1.02), (.92, .05, 2.04), M['trim'], tuple(c*.55 for c in tn)); B((0, -.11, 2.12), (1.22, .12, .13)); B((0, -.20, .05), (1.25, .30, .10), M['lumber'], .8)
    for x in (-1, 1):
        B((x*.53, -.10, 1.05), (.13, .10, 2.10))
        for z, h in ((.52, .62), (1.32, .72)): B((x*.21, -.105, z), (.30, .02, h), M['trim'], tuple(c*.68 for c in tn))
    ball(s, (.34, -.14, 1.02), .035, M['brass'], seg=9); B((0, -.32, 2.42), (1.30, .50, .06), M['trim'], tr, rx(.22))
    for x in (-1, 1): s.tube([(x*.52, -.07, 2.12), (x*.52, -.20, 2.22), (x*.52, -.42, 2.36)], [.018]*3, M['iron'], 6)
    s.block((0, -.105, 3.30), (min(w-.5, 3.0), .05, .44), M['trim'], bevel=.012, tint=tuple(c*.42 for c in tn)); B((0, -.09, 3.30), (min(w-.5, 3.0)+.10, .05, .54), M['gold'], 1)
    # a scrap of roof on top, tiles and all, only 60 cm deep
    for r in range(3):
        for k in range(int((w+.4)/.25)): s.block((-(w+.4)/2+.125+k*.25+(r % 2)*.06, -.18+r*.15, 4.10+r*.12), (.235, .24, .035), M['tile'], rx(.62) @ rz(R.uniform(-.03, .03)), .01, 1, R.uniform(.75, 1.15))
    s.block((0, .02, 4.17), (w+.36, .12, .36), L, bevel=.01)
    # the truth behind it: studs, raking braces, stage weights
    for x in np.linspace(-w/2+.08, w/2-.08, 4): bar(s, (x, .10, 0), (x, .10, 4), (.09, .09), L)
    for z in (.1, 1.4, 2.7, 3.9): bar(s, (-w/2, .11, z), (w/2, .11, z), (.09, .07), L)
    for x in (-w*.30, w*.30):
        bar(s, (x, .12, 3.0), (x, 1.75, .06), (.10, .07), L); bar(s, (x, .12, .06), (x, 1.80, .06), (.10, .07), L); bar(s, (x, .14, 1.35), (x, 1.0, .9), (.08, .06), L)
        for k in range(3): s.block((x+R.uniform(-.04, .04), 1.42+R.uniform(-.05, .05), .17+k*.13), (.52, .30, .15), M['sack'], rz(R.uniform(-.25, .25)), .06, 1.2, R.uniform(.8, 1.1))
    return s

def tower(M):
    """Nine metres of lighting scaffold with a ladder and platform. The lamp head is separate so it can follow the light."""
    s = Shape(); Y, D = M['steel'], M['iron']
    for x in (-.42, .42):
        for y in (-.42, .42):
            s.tube([(x, y, .05), (x, y, 8.2)], [.045]*2, Y, 9); s.lathe((x, y, 0), [(0, 0), (.17, 0), (.17, .03), (.06, .05), (.055, .20)], D, 12)
            for z in range(1, 9): s.lathe((x, y, z-.05), [(.046, 0), (.066, .01), (.066, .09), (.046, .10)], D, 9)
    for z in range(0, 8):
        for a, b in (((-.42, -.42), (.42, -.42)), ((.42, -.42), (.42, .42)), ((.42, .42), (-.42, .42)), ((-.42, .42), (-.42, -.42))):
            a, b = Vector((*a, 0)), Vector((*b, 0)); s.tube([a+UP*(z+1), b+UP*(z+1)], [.026]*2, Y, 7); p, q = (a, b) if z % 2 else (b, a); s.tube([p+UP*(z+.04), q+UP*(z+.96)], [.020]*2, Y, 6)
    for z in range(0, 32): s.tube([(-.16, .50, .25+z*.25), (.16, .50, .25+z*.25)], [.014]*2, D, 6)
    for x in (-.16, .16): s.tube([(x, .50, .05), (x, .50, 8.9)], [.02]*2, D, 7)
    for k in range(7): s.block((-.66+k*.22, 0, 8.24), (.205, 1.5, .05), M['ply'], bevel=.008, scale=.8, tint=R.uniform(.8, 1.1))
    for x in (-.74, .74):
        for y in (-.70, .70): s.tube([(x, y, 8.2), (x, y, 8.95)], [.022]*2, Y, 7)
    for z in (8.58, 8.93):
        for a, b in (((-.74, -.70), (-.74, .70)), ((.74, -.70), (.74, .70)), ((-.74, .70), (.74, .70)), ((-.74, -.70), (.74, -.70))): s.tube([(*a, z), (*b, z)], [.020]*2, Y, 7)
    c = [(.45, -.45, 8.2), (.53, -.50, 6.5), (.47, -.55, 4.0), (.58, -.50, 1.5), (.75, -.65, .05), (1.4, -.9, .04)]; s.tube(c, [.022]*6, M['rubber'], 8)
    for x, y in ((-.42, -.42), (.42, .42)): s.block((x*1.15, y*1.15, .14), (.46, .30, .16), M['sack'], rz(.4), .06, 1.2)
    return s

def lamphead(M, big=True):
    """A studio fresnel: finned housing, stepped glass, barn doors. Shines along +Y, pivot in its yoke."""
    s = Shape(); K, G = M['black'], M['iron']; a, b = Vector((0, -.42, 0)), Vector((0, 1, 0)); TT = lambda p, m, n=28, **q: turned(s, a, a+b, p, m, n, u=3, **q)
    TT([(0, 0), (.22, .02), (.31, .10), (.34, .22), (.34, .72), (.37, .74), (.37, .80), (.31, .80)], K); TT([(.31, .78), (.29, .74), (.24, .765), (.235, .735), (.18, .765), (.175, .735), (.12, .77), (.115, .75), (0, .79)], M['lens'], 28)
    for k in range(5): z = .28+k*.085; TT([(.34, z), (.375, z+.006), (.375, z+.020), (.34, z+.026)], K)
    for k in range(4):
        r = ry(k*pi/2); t = Shape(); t.block((0, .17, 0), (.50, .34, .012), K, bevel=.004); merge(s, t, at(r @ Vector((0, .39, .37)), r @ rx(.42)))
    for sd in (-1, 1): s.tube([(sd*.43, 0, 0), (sd*.43, .0, -.34), (sd*.28, 0, -.50), (0, 0, -.53)], [.026]*4, G, 9); turned(s, (sd*.34, 0, 0), (sd*1, 0, 0), [(.05, 0), (.05, .06), (.085, .07), (.085, .13), (.03, .15), (0, .15)], G, 14)
    s.lathe((0, 0, -.74), [(.0, 0), (.05, 0), (.05, .18), (.075, .19), (.075, .22), (0, .22)], G, 14); s.block((0, -.10, .385), (.13, .34, .05), K, bevel=.012); return s

def projector(M):
    """A carbon-arc projector on its pedestal, throwing along +X. 2.4 m tall with the reels up."""
    s = Shape(); K, B, E = M['enamel'], M['brass'], M['iron']
    s.lathe((0, 0, 0), [(0, 0), (.72, 0), (.74, .05), (.70, .10), (.42, .18), (.26, .30), (.21, .55), (.22, .86), (.30, .96), (.30, 1.0), (0, 1.0)], K, 32, u=4, vscale=1); s.lathe((0, 0, 0), [(.735, .055), (.755, .07), (.735, .09)], B, 32)
    for k in range(6): ball(s, radial(k*tau/6)*.60+UP*.13, .035, B, seg=7)
    s.block((-.05, 0, 1.05), (1.70, .62, .10), E, bevel=.02); s.block((-.55, 0, 1.52), (.92, .66, .84), K, bevel=.09, scale=.8)          # lamp house
    for k in range(6): s.block((-.55, .335, 1.28+k*.09), (.56, .02, .035), E, rx(.35), .004); s.block((-.55, -.335, 1.28+k*.09), (.56, .02, .035), E, rx(-.35), .004)
    s.lathe((-.55, 0, 1.93), [(.16, 0), (.15, .30), (.20, .33), (.20, .37), (.05, .46), (0, .47)], E, 20, u=2); turned(s, (-1.01, 0, 1.5), (-2, 0, 1.5), [(.15, 0), (.15, .03), (.10, .05), (0, .05)], B, 20); ball(s, (-.55, .345, 1.68), (.09, .02, .09), M['lens'], seg=12)
    s.block((.30, 0, 1.50), (.66, .40, .74), K, bevel=.05, scale=.8); s.block((.30, .215, 1.50), (.50, .03, .58), E, bevel=.02); s.block((.30, .235, 1.50), (.40, .012, .48), M['darkglass'], bevel=.004)       # film gate
    for x, z in ((.18, 1.62), (.42, 1.62), (.18, 1.38), (.42, 1.38)): turned(s, (x, .24, z), (x, 1, z), [(.05, 0), (.05, .05), (.035, .06), (0, .06)], B, 14)
    turned(s, (.62, 0, 1.53), (2, 0, 1.53), [(.16, 0), (.16, .06), (.125, .07), (.125, .22), (.145, .23), (.145, .36), (.17, .38), (.17, .46), (.14, .46), (.13, .42)], B, 28, u=3); turned(s, (1.03, 0, 1.53), (2, 0, 1.53), [(.135, 0), (.08, .03), (0, .04)], M['lens'], 24)
    def reel(c, r):
        c = Vector(c); d = Vector((0, 1, 0)); turned(s, c+d*-.055, c+d, [(0, 0), (r*.83, 0), (r*.83, .11), (0, .11)], M['film'], 40)
        for y in (-.07, .07):
            t = Shape(); n = 30
            for k in range(n+1): pass
            t.tube([radial(tau*k/40)*r for k in range(41)], [.018]*41, E, 7); t.lathe((0, 0, -.012), [(0, 0), (r*.24, 0), (r*.24, .024), (0, .024)], E, 24)
            for k in range(5): a = k*tau/5; t.block(radial(a)*r*.60, (r*.82, .10, .014), E, rz(a), .004)
            merge(s, t, at(c+d*y, rx(pi/2)))
        turned(s, c+d*-.10, c+d, [(0, 0), (.05, 0), (.05, .22), (.03, .24), (0, .24)], B, 14)
    reel((.62, .02, 2.36), .42); reel((-.02, .02, .62) if False else (.98, .02, .92), .30)
    bar(s, (.30, 0, 1.85), (.62, 0, 2.36), (.09, .05), K); bar(s, (.50, 0, 1.15), (.98, 0, .92), (.09, .05), K)
    s.tube([(.26, .02, 2.18), (.20, .02, 2.0), (.20, .02, 1.86)], [.012]*3, M['film'], 5)
    turned(s, (.30, -.20, 1.42), (.30, -1, 1.42), [(.05, 0), (.05, .10), (.19, .11), (.19, .14), (.05, .15), (0, .15)], E, 24); s.tube([(.45, -.34, 1.42), (.45, -.46, 1.42)], [.022]*2, M['walnut'], 9, cap=True)
    s.tube([(-.95, -.2, 1.1), (-1.15, -.3, .7), (-1.0, -.5, .1), (-1.6, -.9, .035)], [.028]*4, M['rubber'], 8); return s

def mirrorstand(M):
    s = Shape(); B, E = M['brass'], M['iron']; s.lathe((0, 0, 0), [(0, .06), (.60, .06), (.66, .10), (.66, .15), (.52, .19), (.22, .24), (.12, .36), (.075, .60), (.075, .74), (.11, .76), (.11, .82), (.06, .84), (.055, .92), (0, .92)], E, 32, u=4, vscale=1.5)
    for k in range(4): a = k*pi/2+pi/4; q = radial(a); s.tube([q*.60+UP*.10, q*.70+UP*.07, q*.76+UP*.07], [.04, .05, .03], E, 9); t = Shape(); t.lathe((0, 0, -.025), [(0, 0), (.075, 0), (.08, .01), (.08, .04), (.075, .05), (0, .05)], M['rubber'], 16); merge(s, t, at(q*.72+UP*.08, rz(a) @ rx(pi/2)))
    s.lathe((0, 0, 0), [(.665, .11), (.675, .125), (.665, .14)], B, 32)
    for k in range(8): a = k*tau/8; s.block(radial(a)*.45+UP*.215, (.10, .018, .008), B, rz(a), .002)      # a compass rose to line it up by
    return s

def mirrorhead(M):
    """The glass and its yoke; faces +Y. Pivot is the middle of the glass."""
    s = Shape(); B, E = M['brass'], M['iron']; y = Vector((0, 1, 0)); turned(s, y*-.05, y, [(0, 0), (.60, 0), (.66, .02), (.70, .06), (.70, .10), (.66, .13), (.62, .12), (.60, .09)], B, 48, u=8, vs=2); turned(s, y*-.0, y, [(.605, .045), (.57, .058), (0, .06)], M['mirror'], 48)
    for k in range(12): q = Vector((cos(k*tau/12), 0, sin(k*tau/12))); ball(s, q*.68+y*.055, .024, B, seg=7)
    s.tube([(cos(t)*.78, -.0, sin(t)*.78) for t in [-pi+pi*i/18 for i in range(19)]], [.032]*19, E, 9)
    for sd in (-1, 1): turned(s, (sd*.68, 0, 0), (sd*2, 0, 0), [(.04, 0), (.04, .12), (.075, .13), (.075, .18), (.03, .20), (0, .20)], B, 14)
    # the pointer on top shows where the light will go
    s.tube([(0, .02, .72), (0, .06, .84), (0, .30, .86)], [.018]*3, B, 8); t = Shape(); t.lathe((0, 0, 0), [(0, 0), (.085, 0), (0, .24)], M['arrow'], 12); merge(s, t, at((0, .28, .86), rx(-pi/2))); return s

def screen(M):
    """The big screen's frame, 24 x 14 m, on a scaffold. The picture hangs at y = +.10 (towards the audience is +Y)."""
    s = Shape(); W, L = M['darkwood'], M['steel']
    for z in (.55, 13.05): s.block((0, 0, z), (24.6, .7, .9), W, bevel=.10, scale=.4); s.block((0, .30, z), (23.6, .3, .45), M['gold'], bevel=.12, scale=.5)
    for x in (-12, 12):
        s.block((x, 0, 6.8), (.9, .7, 13.4), W, bevel=.10, scale=.4); s.block((x*.965, .30, 6.8), (.45, .3, 12.2), M['gold'], bevel=.12, scale=.5)
        for z in (.55, 13.05): s.block((x, .06, z), (1.25, .85, 1.25), W, bevel=.14, scale=.4); t = Shape(); t.lathe((0, 0, 0), [(.42, 0), (.46, .05), (.36, .10), (.20, .10), (.14, .17), (0, .19)], M['gold'], 24, u=3); merge(s, t, at((x, .47, z), rx(-pi/2)))
    for x in range(-10, 11, 4):
        bar(s, (x, -.45, 0), (x, -.45, 13), .12, L); bar(s, (x, -.45, 9.5), (x, -4.2, 0), .11, L); bar(s, (x, -.45, 5), (x, -2.4, 0), .09, L)
    for z in (2, 5, 8, 11): bar(s, (-12, -.52, z), (12, -.52, z), .10, L)
    c = [Vector((-11.4+22.8*i/60, .46, 12.55)) for i in range(61)]       # swagged velvet along the top
    for a, b in zip(c[::6], c[6::6]):
        for k in range(5): s.tube([a.lerp(b, t)+UP*(-(1.35-.2*k)*sin(pi*t)*(1-.02*k)+.05)+Vector((0, .03*k, 0)) for t in [i/12 for i in range(13)]], [.10]*13, M['velvet'], 8, u=1, vscale=1)
        s.lathe(a+UP*-.75, [(0, 0), (.09, .04), (.12, .30), (.07, .36), (.11, .42), (.07, .50), (.05, .85)], M['gold'], 12)
    return s

def crate(M, w=2.2, d=1.6, h=1.5):
    s = Shape(); L = M['crate']; s.block((0, 0, h/2), (w-.08, d-.08, h-.03), M['ply'], bevel=.01, scale=.7, tint=.5); n = 5
    for k in range(n):
        z = h*(k+.5)/n
        for q in (-1, 1): s.block((0, q*(d/2-.02), z), (w, .045, h/n-.018), L, bevel=.010, scale=.7, tint=R.uniform(.75, 1.12)); s.block((q*(w/2-.02), 0, z), (.045, d-.05, h/n-.018), L, bevel=.010, scale=.7, tint=R.uniform(.75, 1.12))
    m = max(3, round(d/.25))
    for k in range(m): s.block((0, -d/2+d*(k+.5)/m, h-.01), (w, d/m-.014, .05), L, bevel=.010, scale=.7, tint=R.uniform(.75, 1.12))
    for x in (-1, 1):
        for q in (-1, 1):
            s.block((x*(w/2-.07), q*(d/2+.015), h/2), (.15, .035, h), L, bevel=.010, scale=.7, tint=.95); s.block((x*(w/2+.015), q*(d/2-.07), h/2), (.035, .15, h), L, bevel=.010, scale=.7, tint=.95)
            for z in (.04, h-.03): s.block((x*(w/2-.05), q*(d/2-.05), z), (.24, .24, .11), M['iron'], bevel=.012, scale=2); [ball(s, (x*(w/2-.12), q*(d/2+.068), z+e), .016, M['iron'], seg=5) for e in (-.02, .02)]
    for q in (-1, 1): a, b = Vector((-w/2+.13, q*(d/2+.012), .06)), Vector((w/2-.13, q*(d/2+.012), h-.06)); e = b-a; s.block((a+b)/2, (e.length, .03, .13), L, ry(-math.atan2(e.z, e.x)), .008, .7, .9)
    for x in (-1, 1): s.tube([(x*(w/2+.03), -.16, h*.62), (x*(w/2+.10), -.10, h*.56), (x*(w/2+.10), .10, h*.56), (x*(w/2+.03), .16, h*.62)], [.022]*4, M['rope'], 9)
    return s

def column(M):
    """A fluted plaster column, 5.3 m, one that a studio has moved a hundred times."""
    s = Shape(); X = M['marble']; n = 20; o = Shape()
    s.block((0, 0, .11), (2.0, 2.0, .22), X, bevel=.03, scale=.4); s.lathe((0, 0, .22), [(.96, 0), (1.0, .06), (1.0, .14), (.94, .20), (.86, .23), (.86, .28), (.93, .33), (.93, .39), (.84, .43)], X, 48, u=4, vscale=.6)
    rows = [(.80, .62)]+[(.80-.10*(t*1.0)**1.6, .75+3.85*t) for t in [i/12 for i in range(13)]]+[(.72, 4.72)]; prev = None; per = n*6
    for r, z in rows:
        k = 0 if z < .70 or z > 4.68 else 1; ring = []
        for i in range(per+1): a = tau*i/per; g = abs(sin(a*n/2)); rr = r*(1-.075*k*(1-(2*abs((a*n/tau) % 1-.5))**2.2 if True else 0)); ring.append((radial(a)*rr+UP*z, (i/per*4, z*.6)))
        if prev:
            for i in range(per):
                q = [prev[i], prev[i+1], ring[i+1], ring[i]]; m = (q[1][0]-q[0][0]).cross(q[3][0]-q[0][0]).normalized(); s.face([s.vert(p[0], 1, m) for p in q], [p[1] for p in q], X)
        prev = ring
    s.lathe((0, 0, 4.72), [(.72, 0), (.77, .02), (.77, .06), (.73, .08), (.76, .14), (.92, .24), (.98, .30)], X, 48, u=4, vscale=.6); s.block((0, 0, 5.12), (2.1, 2.1, .22), X, bevel=.03, scale=.4)
    for k in range(16):         # acanthus leaves, simply cut
        a = k*tau/16; q = radial(a); s.tube([q*.74+UP*4.70, q*.80+UP*4.86, q*.98+UP*4.98, q*1.02+UP*4.93], [.075, .085, .05, .015], X, 8, u=1, vscale=1)
    return s

def plinth(M, w=2.6, d=1.1, h=1.2):
    s = Shape(); X = M['marble']; s.block((0, 0, .09), (w, d, .18), X, bevel=.03, scale=.4); s.block((0, 0, h/2), (w-.16, d-.16, h-.2), X, bevel=.012, scale=.4); s.block((0, 0, h-.08), (w, d, .16), X, bevel=.035, scale=.4); s.block((0, 0, h-.20), (w-.08, d-.08, .08), X, bevel=.03, scale=.4)
    for q in (-1, 1):
        s.block((0, q*(d/2-.075), h/2), (w-.5, .03, h-.62), X, bevel=.012, scale=.4, tint=.9)
        for k in range(5): x = (k-2)*(w-.7)/5; t = Shape(); t.lathe((0, 0, 0), [(.12, 0), (.14, .015), (.10, .03), (.05, .02), (.03, .045), (0, .05)], X, 16, u=1); merge(s, t, at((x, q*(d/2-.06), h/2), rx(-pi/2*q)))
    return s

def crane(M):
    """The camera on its crane, pointing at the set (+Y)."""
    s = Shape(); Y, E, K = M['yellow'], M['iron'], M['black']; s.block((0, 0, .42), (1.5, 2.3, .26), Y, bevel=.05, scale=.6)
    for x in (-1, 1):
        for y in (-.85, .85): turned(s, (x*.72, y, .30), (x*2, y, .30), [(0, 0), (.24, 0), (.30, .03), (.30, .17), (.24, .20), (.12, .20), (.10, .24), (0, .24)], M['rubber'], 26, u=3); turned(s, (x*.92, y, .30), (x*3, y, .30), [(.15, 0), (.15, .02), (.05, .05), (0, .05)], Y, 18)
    s.lathe((0, -.2, .55), [(.42, 0), (.40, .08), (.22, .16), (.17, .30), (.16, 1.75), (.24, 1.80), (.24, 1.92), (0, 1.92)], Y, 28, u=3)
    a, b = Vector((0, -2.1, 1.75)), Vector((0, 4.0, 4.85)); d = (b-a).normalized(); up = d.cross(Vector((1, 0, 0))).normalized(); up = up if up.z > 0 else -up
    for x in (-.16, .16):
        for h in (0, .30): p, q = a+Vector((x, 0, 0))+up*h, b+Vector((x, 0, 0))+up*h; s.tube([p, q], [.036]*2, Y, 9, cap=True)
        n = 15
        for k in range(n): p, q = a.lerp(b, k/n)+Vector((x, 0, 0)), a.lerp(b, (k+1)/n)+Vector((x, 0, 0)); s.tube([p+up*(0 if k % 2 else .30), q+up*(.30 if k % 2 else 0)], [.016]*2, Y, 6)
    for k in range(4): s.block(a+d*(.1+k*.17)+up*.05, (.62, .15, .62), E, d.to_track_quat('Y', 'Z').to_matrix(), .03, 1)       # counterweights
    p = b+Vector((0, .15, -.15)); s.lathe(p+UP*-.45, [(.0, 0), (.16, .0), (.16, .08), (.07, .12), (.07, .50)], E, 18)
    c = p+UP*-.95; s.block(c, (.42, .95, .58), K, bevel=.05, scale=1); s.block(c+Vector((.225, .0, .02)), (.03, .7, .40), E, bevel=.012)
    for y in (-.26, .26): turned(s, c+Vector((-.13, y, .50)), c+Vector((2, y, .50)), [(0, 0), (.25, 0), (.27, .02), (.27, .24), (.25, .26), (0, .26)], K, 32, u=2)
    turned(s, c+Vector((0, .47, .03)), c+Vector((0, 3, .03)), [(.16, 0), (.16, .10), (.13, .11), (.13, .26), (.15, .27), (.15, .34), (.13, .34)], E, 24); turned(s, c+Vector((0, .74, .03)), c+Vector((0, 3, .03)), [(.13, 0), (.06, .04), (0, .05)], M['lens'], 20)
    t = Shape(); t.lathe((0, 0, 0), [(.17, 0), (.31, .26), (.32, .26), (.18, 0)], K, 4, square=True, phase=pi/4, sharp=5); merge(s, t, at(c+Vector((0, .80, .03)), rx(-pi/2))); s.tube([c+Vector((-.2, -.3, .1)), c+Vector((-.36, -.42, .12)), c+Vector((-.36, -.62, .12))], [.045, .045, .06], K, 12)
    s.block((0, -.95, .95), (.60, .55, .09), M['leather'], bevel=.035); s.block((0, -1.22, 1.32), (.58, .09, .60), M['leather'], rx(-.15), .035); s.tube([(0, -.95, .5), (0, -.95, .92)], [.05]*2, E, 10); return s

def chair(M):
    s = Shape(); L = M['oak']
    for x in (-.52, .52):
        bar(s, (x, .42, 0), (x, -.42, 1.02), (.075, .05), L); bar(s, (x, -.42, 0), (x, .42, 1.02), (.075, .05), L); s.block((x, 0, 1.42), (.10, .98, .06), L, bevel=.02); bar(s, (x, .38, 1.0), (x, .38, 1.40), .055, L); bar(s, (x, -.40, 1.0), (x, -.44, 2.12), .055, L); ball(s, (x, -.44, 2.14), .045, L, seg=8); s.block((x, 0, .04), (.09, 1.0, .06), L, bevel=.015)
    for y in (-.40, .40): bar(s, (-.52, y, 1.03), (.52, y, 1.03), .055, L)
    n = 10
    for (p0, p1, sag, up) in (((-.52, 1.05), (.52, 1.05), .09, None),):
        rows = []
        for i in range(n+1): t = i/n; rows.append([(s.vert((-.52+1.04*t, y, 1.06-sag*sin(pi*t)), 1, (0, 0, 1)), (t*2, (y+.4)*2)) for y in (-.40, .40)])
        for a, b in zip(rows, rows[1:]): q = [a[0], b[0], b[1], a[1]]; s.face([k[0] for k in q], [k[1] for k in q], M['canvas'])
    rows = []
    for i in range(n+1): t = i/n; rows.append([(s.vert((-.54+1.08*t, -.43-.07*sin(pi*t), z), 1, (0, 1, 0)), (t*2, z)) for z in (1.66, 2.10)])
    for a, b in zip(rows, rows[1:]): q = [a[0], a[1], b[1], b[0]]; s.face([k[0] for k in q], [k[1] for k in q], M['canvas'])
    s.block((.70, .20, .70), (.05, .30, .40), M['leather'], bevel=.02); return s

def clapper(M):
    s = Shape(); s.block((0, 0, .95), (2.0, .07, 1.5), M['slate'], bevel=.015, scale=.5)
    for z, r in ((1.78, 0.0), (1.98, .22)):
        t = Shape(); t.block((1.0, 0, 0), (2.05, .09, .17), M['oak'], bevel=.012)
        for k in range(6): t.block((.17+k*.34, .048, 0), (.17, .006, .168), M['white'] if k % 2 else M['black'], ry(.0), .001); t.block((.17+k*.34, -.048, 0), (.17, .006, .168), M['white'] if k % 2 else M['black'], None, .001)
        merge(s, t, at((-1.0, 0, z), ry(-r)))
    for z in (1.42, 1.05, .68): s.block((0, .038, z), (1.86, .006, .018), M['white'], bevel=.001)
    for x in (-.3, .35): s.block((x, .038, 1.24), (.018, .006, .36), M['white'], bevel=.001)
    s.tube([(-.93, -.07, 1.86), (-.93, .07, 1.86)], [.045]*2, M['brass'], 12, cap=True)
    for x in (-.7, .7): bar(s, (x, -.03, .35), (x, -.75, .03), .06, M['oak'])
    return s

def cases(M):
    """The suitcases of forty lost toys."""
    s = Shape(); z = 0
    for k, (w, d, h, m) in enumerate(((1.0, .60, .30, 'leather'), (.86, .55, .26, 'canvas'), (.72, .48, .24, 'leather2'), (.52, .40, .20, 'leather'))):
        r = rz(R.uniform(-.3, .3)); c = Vector((R.uniform(-.06, .06), R.uniform(-.05, .05), z+h/2)); s.block(c, (w, d, h), M[m], r, .035, 1.2)
        for x in (-.3, .3): s.block(c+r @ Vector((x*w, 0, 0)), (.055, d+.012, h+.012), M['leather'], r, .006, 2, .6); s.block(c+r @ Vector((x*w, d/2+.012, .02)), (.075, .012, .06), M['brass'], r, .004)
        s.tube([c+r @ Vector((-.10, d/2+.01, .03)), c+r @ Vector((-.08, d/2+.06, .03)), c+r @ Vector((.08, d/2+.06, .03)), c+r @ Vector((.10, d/2+.01, .03))], [.014]*4, M['leather'], 8)
        for x in (-1, 1):
            for y in (-1, 1): ball(s, c+r @ Vector((x*(w/2-.03), y*(d/2-.03), h/2-.03)), .045, M['brass'], seg=6)
        z += h
    return s

def materials():
    b = T.brass(); wd = lambda n, t, g=1.7, src='fine_grained_wood': T.wood(n, src, t, g); M = {}
    for k in ('brick', 'timber', 'plaster'): M['p_'+k] = S.mat('Canvas_'+k, painted(k))
    y, x = np.mgrid[:256, :256]/256; e = np.maximum(np.abs(x-.5), np.abs(y-.5))*2; lit = save_map('sf_lit.jpg', ramp(1.05-.55*e**2-.12*fbm(256, 256, (4, 4), 4, 720), [(0, 'c26a1c'), (.6, 'f7bd58'), (1, 'ffe9b0')]))
    M.update(brass=b, copper=T.brass('Copper', .34, 97), iron=T.iron(), gold=pbr('Gilt', scan('plastered_wall', 'diff', 512, 1.5, 1), scan('plastered_wall', 'nor'), tint='c9963c', rough=.32, metal=.85), ply=wd('Ply', 'd8b888', 1.3, 'oak_veneer_01'), lumber=wd('Lumber', 'e2c08e', 2.0), crate=wd('Crate', 'c79c6a'), oak=wd('Oak', 'a57a54', 1.2, 'oak_veneer_01'), darkwood=wd('Darkwood', '6b4a38', 1.4), walnut=wd('Walnut', '94694a'),
        trim=pbr('TrimPaint', scan('white_planks_clean', 'diff', 512, 1.15, 1), scan('white_planks_clean', 'nor'), scan('white_planks_clean', 'rough')), lit=pbr('Lit', lit, emit=lit, strength=.9, rough=.5, tinted=False), curtain=T.cloth('Net', 'd9cbb2', 730, .2, 512), leafg=pbr('BoxLeaf', tint='4d6b33', rough=.7), petal=pbr('BoxPetal', tint='d2503c', rough=.6), tile=pbr('Tile', scan('clay_roof_tiles_02', 'diff', 512, 1.2), scan('rock_04', 'nor'), tint='c9826a', rough=.8), sack=T.cloth('Sack', 'a98e63', 740, .6, 512),
        steel=S.mat('Scaffold', S.paint('scaff', '6d7780', chips=.70, seed=741, rough=.42)), yellow=S.mat('CraneYellow', S.paint('crane2', 'd99a1f', chips=.735, seed=742)), enamel=S.mat('Enamel', S.paint('enamel', '35574f', under='c9b487', chips=.72, seed=743, rough=.26)), black=S.mat('BlackPaint', S.paint('blackp', '1d1e21', under='8a8d90', chips=.73, seed=744, rough=.34)),
        rubber=pbr('Rubber', scan('tarred_gravel', 'diff', 512, .5, 1), scan('tarred_gravel', 'nor'), tint='4a4a4c', rough=.9), lens=pbr('Lens', tint='fff3cf', emit='ffe6a6', strength=2.4, rough=.05, tinted=False), darkglass=pbr('DarkGlass', tint='1a211f', rough=.06), film=pbr('Film', tint='241b17', rough=.2), mirror=pbr('Mirror', tint='eef4fa', rough=.03, metal=1.0, tinted=False), arrow=T.glow('Arrow', 'ffb03a', 'ff9a1f', 1.8),
        velvet=T.cloth('Velvet', '7a1f30', 220, .25), rope=T.cloth('Rope', 'b89a66', 750, .4, 512), marble=pbr('Marble', scan('marble_01', 'diff', 1024), scan('marble_01', 'nor', 1024), scan('marble_01', 'rough', 1024), tint='f4ead8'), leather=pbr('Hide', scan('fine_grained_wood', 'diff', 512, 1.5, .5), scan('polar_fleece', 'nor'), tint='7a4a2c', rough=.55), leather2=pbr('Hide2', scan('fine_grained_wood', 'diff', 512, 1.5, .5), scan('polar_fleece', 'nor'), tint='5a6a58', rough=.55), canvas=T.cloth('Duck', '4c5b46', 760, .4, 512), slate=pbr('Slate', scan('rock_04', 'diff', 512, .5, 1), scan('plastered_wall', 'nor'), tint='5a5f62', rough=.8), white=pbr('White', tint='efeade', rough=.6))
    return M

def run():
    begin(); M = materials(); out = []
    def put(name, s, ground=True, reach=.8, depth=.8):
        o = add(name, s.mesh(name)); o.data.validate(); shade(o, ground, reach, 24, depth); out.append(o)
    for i in range(8): put('Flat%d' % i, facade(M, i), True, .8)
    put('Tower', tower(M), True, .5, .6); put('Lamphead', lamphead(M), False, .3); put('Projector', projector(M), True, .6); put('MirrorStand', mirrorstand(M), True, .4); put('MirrorHead', mirrorhead(M), False, .25)
    put('Screen', screen(M), True, 1.5); put('CrateBig', crate(M), True, .7); put('CrateProp', crate(M, 2.2, 1.6, 1.4), True, .7); put('CrateTop', crate(M, 1.9, 1.4, 1.2), True, .7); put('Column', column(M), True, .8); put('Plinth', plinth(M), True, .6); put('PlinthLow', plinth(M, 2.6, 1.1, 1.2), True, .6)
    put('Crane', crane(M), True, .8); put('Chair', chair(M), True, .5); put('Clapper', clapper(M), True, .5); put('Cases', cases(M), True, .4)
    out = [o for o in out if o.name != 'PlinthLow']; export(f'{ROOT}/assets/story/reels.glb', out); return {o.name: o for o in out}

import math
if __name__ == '__main__':
    o = run(); d = next((a.split('=', 1)[1] for a in sys.argv if a.startswith('--photo=')), None)
    if d:
        for k in range(8): o['Flat%d' % k].rotation_euler = (0, 0, pi+.25)
        o['Projector'].rotation_euler = (0, 0, 1.0); o['Lamphead'].location.z = 1
        photo(d+'/r1.jpg', [o['Flat%d' % k] for k in (0, 1, 2, 5)], 4, 6.2, (1900, 760), 15, 32, 2.2, 2.0)
        photo(d+'/r2.jpg', [o[k] for k in ('Projector', 'MirrorHead', 'CrateBig', 'Chair', 'Cases')], 5, 2.9, (1900, 760), 8.5, 32, 1.1, 1.8)
        photo(d+'/r3.jpg', [o[k] for k in ('Tower', 'Crane', 'Column', 'Clapper', 'Plinth')], 5, 4.6, (1900, 900), 19, 32, 3.2, 2.5)
