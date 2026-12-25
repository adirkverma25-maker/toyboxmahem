"""The shells' crews, sculpted: python3 tools/art/story/aliens.py [--photo=<jpg>]
Every part has the pivot brood.gd animates it round (hips, shoulders, leg roots). Blender +Y is Godot -Z, the way they face."""
from skit import *

def run():
    begin(); X = bpy.data.materials.new('x')
    red = pbr('GlowRed', tint='ff2642', emit='ff2642', strength=3.0, rough=.2, tinted=False); acid = pbr('GlowAcid', tint='9dff3a', emit='8dff2a', strength=2.0, rough=.15, tinted=False)
    plasma = pbr('GlowPlasma', tint='ff7a2a', emit='ff6a1a', strength=3.2, rough=.2, tinted=False); violet = pbr('GlowViolet', tint='ff3df0', emit='e02aff', strength=2.2, tinted=False)
    dark, mid, high, bruise, flesh, bone, brass, soot = hexes('0e0b14', '2b2340', '8576a3', '43182f', '6d3346', 'b9a78c', '8d622e', '08070a')

    def chitin(bands=0.0, axis=1, depth=.012, warm=0.0, seed=0, f=1.0, spine=0.0):
        """Overlapping plates, pitted and scratched, pale where they rub and dark where they meet."""
        def go(p, n):
            big = noise3(p, 3.2*f, seed); fine = noise3(p, 26*f, seed+3); pit = np.clip(noise3(p, 46*f, seed+5, 2)-.18, 0, 1)
            wob = noise3(p, 5*f, seed+9, 2)
            grain = noise3(p*np.array([1, .35, 1]), 60*f, seed+7, 2); push = .010/f*big+.0030/f*fine+.0012/f*grain-.012/f*pit; lip = np.zeros(len(p)); cut = np.zeros(len(p))
            if bands:
                s = (p[:, axis]*bands+.16*wob+.05*fine) % 1; lip = np.exp(-((s-.90)/.045)**2)*np.clip(.55+fine*1.5, 0, 1); cut = np.exp(-((s-.99)/.03)**2)+np.exp(-((s-.0)/.03)**2)
                push = push+depth*(s**1.6-.5)-depth*.8*cut
            vein = np.exp(-(noise3(p, 8*f, seed+12, 2)/.045)**2)
            push = push+.0035/f*vein
            up = np.clip(n[:, 2]*.5+.5, 0, 1)
            col = mix(np.tile(dark, (len(p), 1)), mid, .55+.5*big+.25*up); col = mix(col, bruise, .35*np.clip(-big*2, 0, 1)+warm*.5)
            col = mix(col, high, .55*lip+.40*np.clip(fine*2.2-.45, 0, 1)*(.4+.6*up)+.10*vein+.18*np.clip(grain, 0, 1)); col = mix(col, soot, .9*np.clip(cut, 0, 1)+.6*np.clip(pit*3, 0, 1))
            if warm: col = mix(col, flesh, warm*np.clip(.5+big, 0, 1))
            return push, col, .36+.35*fine+.18*grain+.5*np.clip(cut+pit*2, 0, 1)-.10*lip, np.full(len(p), .25)
        return go
    def plated(base, seed=0):
        """Beaten armour: dents, scratches, worn edges."""
        def go(p, n):
            big = noise3(p, 4, seed); hit = np.clip(noise3(p, 11, seed+2, 1)-.35, 0, 1); q = p*np.array([1, 1, 7.0]); scr = np.exp(-(noise3(q, 14, seed+4, 1)/.03)**2)
            col = mix(np.tile(base*.55, (len(p), 1)), base, .6+big); col = mix(col, np.array(lin('d9b87a')), .45*scr); col = mix(col, soot, np.clip(hit*2+np.clip(noise3(p, 7, seed+8)-.15, 0, 1)*2, 0, .75))
            return .006*big-.03*hit-.0015*scr, col, .42+.25*big+.3*hit, np.full(len(p), .9)
        return go
    out = []; T = lambda s, pts, r, k=12: s.tube(pts, r, X, k, cap=True)
    def leg(pts, r, spur=()):
        s = Shape(); T(s, pts, r)
        for i in range(1, len(pts)-1): ball(s, pts[i], r[i]*1.35, X, seg=8)
        for a, b, w in spur: T(s, [a, Vector(a).lerp(Vector(b), .5), b], [w, w*.6, w*.12], 8)
        return s

    # ---- hatchling: a tick with a cracked back. Body pivot is the thorax centre, legs reach right (+X) to the floor at z -.47
    s = Shape(); ball(s, (0, -.30, .04), (.42, .55, .36), X, rx(.12)); ball(s, (0, .22, .0), (.27, .28, .22), X); ball(s, (0, .44, -.03), (.19, .17, .15), X)
    for sd in (-1, 1): T(s, [(sd*.09, .54, -.07), (sd*.13, .68, -.12), (sd*.04, .76, -.17)], [.05, .035, .008], 8)
    for i in range(5): T(s, [(0, -.02-i*.17, .34-.02*(i-1)**2), (0, -.07-i*.17, .44-.022*(i-1)**2), (0, -.15-i*.17, .47-.03*(i-1)**2)], [.045, .03, .006], 8)
    e = Shape()
    for x, y, z, r in ((.075, .575, .03, .042), (.145, .52, .045, .032), (.05, .565, .095, .022), (.12, .50, .11, .02)):
        for sd in (-1, 1): ball(e, (sd*x, y, z), r, red, seg=7)
    out.append(sculpt('HatchBody', s, chitin(5.2, 1, .022, .1, 1), .012, 5200, 1024, 4, e))
    out.append(sculpt('HatchLeg', leg([(0, 0, 0), (.20, .01, .17), (.36, .02, .22), (.54, .02, -.04), (.66, .02, -.47)], [.055, .06, .045, .036, .008], [((.33, .02, .23), (.40, .02, .34), .02), ((.52, .02, 0), (.63, .02, .07), .016)]), chitin(9, 0, .007, 0, 2, 1.6), .006, 900, 512, 3))

    # ---- stalker: a flayed hound. Body pivot at z 0 is .62 off the ground
    s = Shape(); T(s, [(0, -.62, .02), (0, -.38, .06), (0, -.05, .02), (0, .30, .08), (0, .52, .13)], [.10, .19, .17, .24, .13], 16)
    ball(s, (0, .30, .10), (.21, .28, .22), X); ball(s, (0, -.38, .06), (.18, .24, .17), X)
    T(s, [(0, .50, .13), (0, .66, .17), (0, .84, .10), (0, .97, .03)], [.12, .125, .085, .045], 14); T(s, [(0, .62, .06), (0, .80, -.01), (0, .92, -.02)], [.06, .05, .03], 10)      # skull and jaw
    for sd in (-1, 1):
        T(s, [(sd*.09, .62, .24), (sd*.15, .50, .36), (sd*.16, .34, .42)], [.04, .028, .006], 8)       # horns
        for k in range(5): T(s, [(sd*.05, .30-k*.13, .20), (sd*.20, .27-k*.13, .08), (sd*.13, .24-k*.13, -.12)], [.016, .024, .014], 7)      # ribs
        for k in range(4): T(s, [(sd*.045, .93-k*.05, .035), (sd*.05, .93-k*.05, -.015)], [.012, .003], 6)         # teeth
    T(s, [(0, -.60, .03), (0, -.86, .10), (0, -1.08, .02), (0, -1.28, .14)], [.09, .055, .032, .006], 10)
    for k in range(9): T(s, [(0, .48-k*.125, .27-.012*k), (0, .42-k*.125, .37-.014*k), (0, .35-k*.125, .40-.016*k)], [.03, .02, .004], 7)
    e = Shape()
    for sd in (-1, 1): ball(e, (sd*.085, .73, .205), (.026, .045, .02), red, rz(sd*.35), 8)
    for k in range(4): e.tube([(0, .24-k*.17, .335-.012*k), (0, .16-k*.17, .335-.013*k)], [.016, .010], violet, 6, cap=True)
    out.append(sculpt('StalkerBody', s, chitin(6.5, 1, .012, .28, 3), .009, 7000, 1024, 3, e))
    out.append(sculpt('StalkerLeg', leg([(0, 0, .02), (.07, .05, -.20), (.09, -.09, -.38), (.10, .02, -.55), (.10, .13, -.60)], [.095, .075, .042, .038, .02], [((.09, -.10, -.37), (.10, -.22, -.30), .025)]+[((.10+x, .05, -.57), (.10+x*1.7, .20, -.61), .022) for x in (-.035, 0, .035)]), chitin(8, 2, .007, .3, 4, 1.4), .006, 1500, 512, 3))

    # ---- spitter: a swollen gland on three stilts. Pivot .95 up
    s = Shape(); ball(s, (0, -.05, .06), (.52, .54, .56), X); ball(s, (0, -.08, .46), (.30, .32, .24), X)
    T(s, [(0, .38, .0), (0, .60, .02), (0, .80, .05), (0, .90, .06)], [.24, .17, .145, .185], 18); ball(s, (0, .93, .06), (.10, .08, .10), X)
    for k in range(9):
        a = k*tau/9; q = radial(a); T(s, [q*.50+UP*.30, q*.60+UP*.0, q*.42-UP*.36], [.03, .055, .02], 8)      # straps of muscle between the sacs
    for k in range(6):
        a = k*tau/6; T(s, [(cos(a)*.15, .88, .06+sin(a)*.15), (cos(a)*.20, .98, .06+sin(a)*.20), (cos(a)*.13, 1.06, .06+sin(a)*.13)], [.035, .026, .005], 7)
    e = Shape()
    for k in range(9):
        a = (k+.5)*tau/9; z = .18+.10*sin(k*2.4)
        if cos(a-pi/2) < .86: ball(e, radial(a)*.47+UP*z, (.115, .115, .15), acid, seg=9)
    ball(e, (0, .90, .06), (.115, .05, .115), acid, seg=9)
    for k in range(4): ball(e, (.10*cos(k*1.6), -.10+.12*sin(k*1.6), .64), .055, acid, seg=7)
    out.append(sculpt('SpitterBody', s, chitin(3.6, 2, .014, .45, 5), .013, 6500, 1024, 4, e))
    out.append(sculpt('SpitterLeg', leg([(.18, 0, -.20), (.52, 0, -.02), (.74, 0, -.34), (.80, 0, -.72), (.86, 0, -.95)], [.13, .10, .062, .045, .02], [((.55, 0, 0), (.68, 0, .16), .035), ((.80, 0, -.70), (.93, 0, -.62), .02)]), chitin(6, 2, .009, .15, 6, 1.2), .008, 1400, 512, 3))

    # ---- trooper: pressure suit grown, not made. Torso pivot at the ground
    s = Shape(); T(s, [(0, 0, .84), (0, .0, .98), (0, -.01, 1.16), (0, .0, 1.38), (0, 0, 1.56)], [.20, .175, .235, .28, .15], 18)
    ball(s, (0, .07, 1.32), (.30, .20, .24), X); ball(s, (0, -.14, 1.30), (.24, .16, .28), X); T(s, [(0, 0, 1.50), (0, .0, 1.70)], [.10, .085], 12)
    for sd in (-1, 1):
        ball(s, (sd*.33, 0, 1.47), (.155, .165, .13), X); T(s, [(sd*.40, -.02, 1.52), (sd*.52, -.06, 1.60), (sd*.56, -.08, 1.70)], [.06, .035, .006], 8)     # pauldrons
        T(s, [(sd*.11, .20, 1.44), (sd*.17, .225, 1.28), (sd*.10, .20, 1.10)], [.03, .04, .025], 8)       # chest straps
        T(s, [(sd*.13, -.26, 1.50), (sd*.15, -.33, 1.30), (sd*.13, -.24, 1.05)], [.045, .06, .04], 10)     # tanks
    # the left arm hangs with its claws half closed
    T(s, [(-.36, 0, 1.42), (-.42, .0, 1.18), (-.41, .10, .96)], [.085, .07, .058], 12); ball(s, (-.42, 0, 1.17), .085, X, seg=8)
    for k in range(3): T(s, [(-.41+(k-1)*.04, .10, .94), (-.42+(k-1)*.06, .16, .84), (-.40+(k-1)*.04, .21, .78)], [.026, .02, .005], 7)
    e = Shape(); turned(e, (0, .245, 1.33), (0, 1, 1.33), [(.07, -.02), (.075, .012), (.055, .02), (.05, .012)], pbr('AlienIron', tint='3a3444', rough=.4, metal=.8), 18); ball(e, (0, .25, 1.33), (.05, .022, .05), red, seg=9)
    for sd in (-1, 1): e.tube([(sd*.145, -.385, 1.36), (sd*.148, -.388, 1.22)], [.012, .012], violet, 6, cap=True)
    out.append(sculpt('TrooperTorso', s, chitin(7, 2, .010, .06, 7), .009, 7500, 1024, 3, e))
    s = Shape(); ball(s, (0, -.02, .04), (.165, .22, .20), X); ball(s, (0, .10, -.06), (.12, .12, .12), X); T(s, [(0, -.08, .18), (0, -.24, .33), (0, -.44, .37)], [.09, .06, .008], 10)
    for sd in (-1, 1): T(s, [(sd*.10, .16, -.09), (sd*.07, .22, -.17), (sd*.02, .22, -.21)], [.035, .024, .006], 7); T(s, [(sd*.15, -.02, .08), (sd*.19, -.16, .16), (sd*.17, -.28, .22)], [.035, .024, .005], 7)
    T(s, [(-.14, .15, .115), (0, .215, .13), (.14, .15, .115)], [.03, .036, .03], 8)
    e = Shape(); e.tube([(-.145, .125, .045), (-.08, .195, .04), (0, .215, .038), (.08, .195, .04), (.145, .125, .045)], [.026, .032, .034, .032, .026], red, 8, cap=True)
    out.append(sculpt('TrooperHead', s, chitin(9, 1, .007, .05, 8, 1.4), .007, 2600, 512, 3, e))
    out.append(sculpt('TrooperLeg', leg([(0, 0, .02), (.01, .03, -.22), (.01, .05, -.42), (.0, -.06, -.62), (0, -.02, -.80)], [.125, .115, .085, .07, .055], [((.0, .10, -.40), (0, .17, -.33), .04), ((0, -.04, -.80), (0, -.15, -.84), .035)]+[((x*.5, .02, -.81), (x*1.3, .22, -.845), .045) for x in (-.06, 0, .06)]), chitin(7, 2, .008, .08, 9, 1.2), .008, 2200, 512, 3))
    s = Shape(); T(s, [(0, 0, .02), (.03, -.02, -.20), (0, .10, -.36)], [.085, .075, .06], 12); ball(s, (.03, -.02, -.21), .088, X, seg=8)
    ball(s, (0, .13, -.38), (.085, .12, .09), X); T(s, [(0, -.02, -.36), (0, .20, -.36), (0, .42, -.38), (0, .56, -.38)], [.07, .10, .065, .05], 12); T(s, [(0, .10, -.28), (0, .30, -.25), (0, .44, -.30)], [.03, .045, .02], 8); T(s, [(0, .22, -.42), (0, .26, -.54), (0, .34, -.58)], [.045, .035, .02], 8)
    e = Shape(); ball(e, (0, .57, -.38), (.042, .03, .042), plasma, seg=9)
    for k in range(3): ball(e, (.075, .16+k*.09, -.355), (.012, .028, .02), plasma, seg=6); ball(e, (-.075, .16+k*.09, -.355), (.012, .028, .02), plasma, seg=6)
    out.append(sculpt('TrooperArm', s, chitin(9, 1, .007, .05, 10, 1.3), .007, 2600, 512, 3, e))

    # ---- brute: a walking siege door
    s = Shape(); ball(s, (0, -.12, 1.55), (1.08, .82, .82), X); ball(s, (0, -.35, 2.02), (.92, .62, .52), X); ball(s, (0, 0, 1.0), (.62, .52, .38), X); T(s, [(0, .05, 2.2), (0, .30, 2.42)], [.40, .30], 14)
    for sd in (-1, 1):
        ball(s, (sd*1.0, .05, 2.08), (.40, .42, .38), X)
        for k in range(3): T(s, [(sd*(.85+.16*k), -.15+.12*k, 2.38-.05*k), (sd*(1.0+.2*k), -.24+.12*k, 2.62-.09*k), (sd*(1.10+.23*k), -.32+.12*k, 2.72-.12*k)], [.10, .065, .01], 8)
        for k in range(4): T(s, [(sd*.35, -.82+.03*k, 2.15-k*.26), (sd*.78, -.62, 2.05-k*.26), (sd*1.02, -.18, 1.92-k*.24)], [.05, .075, .04], 8)
    for k in range(6): T(s, [(0, -.62-.05*sin(k), 2.52-k*.09), (0, -.84-.05*sin(k*.8), 2.64-k*.12), (0, -.98-.04*k, 2.66-k*.17)], [.11, .07, .01], 8)
    for sd in (-1, 1): T(s, [(sd*.26, -.88, 1.92), (sd*.34, -.97, 1.70), (sd*.24, -.92, 1.46)], [.06, .09, .06], 9)       # ridges that frame the hump
    T(s, [(-.24, -.92, 1.94), (0, -.98, 2.04), (.24, -.92, 1.94)], [.06, .07, .06], 9)
    e = Shape(); ball(e, (0, -.90, 1.70), (.25, .16, .25), plasma, seg=12)
    out.append(sculpt('BruteBody', s, chitin(3.0, 2, .022, .12, 11, .7), .021, 9000, 1024, 4, e))
    s = Shape()
    for k in range(3):
        z = 1.25+k*.40; w = 1.42-.22*k; pts = [(-w/2, .60-.05*k, z), (-w/4, .76-.05*k, z+.01), (0, .81-.05*k, z+.02), (w/4, .76-.05*k, z+.01), (w/2, .60-.05*k, z)]
        for a, b in zip(pts, pts[1:]):
            a, b = Vector(a), Vector(b); d = b-a; s.block((a+b)/2, (d.length+.08, .10, .37), X, Matrix.Rotation(atan(d.y, d.x), 3, 'Z') @ rx(.10), bevel=.03)
        for q in (pts[0], pts[1], pts[3], pts[4]): ball(s, Vector(q)+Vector((0, .055, .10)), .045, X, seg=7)
    out.append(sculpt('BrutePlates', s, plated(brass, 12), .012, 4200, 1024, 1, None, True))
    s = Shape(); ball(s, (0, 0, 0), (.30, .33, .29), X); ball(s, (0, .22, -.12), (.23, .17, .14), X)
    for sd in (-1, 1):
        T(s, [(sd*.16, .28, -.16), (sd*.24, .44, -.12), (sd*.20, .52, .06)], [.075, .055, .008], 9); T(s, [(sd*.22, .02, .14), (sd*.42, -.02, .24), (sd*.52, .10, .42)], [.10, .07, .01], 9); T(s, [(sd*.04, .30, .11), (sd*.19, .24, .15)], [.05, .06], 8)
    e = Shape()
    for sd in (-1, 1): ball(e, (sd*.115, .295, .045), (.05, .03, .032), red, seg=8)
    out.append(sculpt('BruteHead', s, chitin(5, 1, .012, .15, 13), .011, 2800, 512, 3, e))
    out.append(sculpt('BruteLeg', leg([(0, 0, .05), (.02, .05, -.30), (.02, -.04, -.58), (0, 0, -.80)], [.32, .29, .22, .25], [((x*.7, .10, -.80), (x*1.25, .38, -.86), .10) for x in (-.18, 0, .18)]), chitin(4.5, 2, .016, .12, 14, .9), .015, 2000, 512, 3))
    s = leg([(0, 0, .02), (.06, -.04, -.45), (.04, .06, -.95), (0, .10, -1.35)], [.30, .24, .27, .24]); ball(s, (0, .12, -1.55), (.36, .38, .34), X)
    for k in range(3): T(s, [((k-1)*.18, .36, -1.50), ((k-1)*.20, .50, -1.66), ((k-1)*.16, .42, -1.88)], [.10, .085, .02], 9)
    T(s, [(.0, -.20, -.50), (.0, -.40, -.42), (0, -.50, -.26)], [.10, .07, .01], 8)
    out.append(sculpt('BruteArm', s, chitin(4, 2, .016, .12, 15, .9), .015, 3000, 512, 3))
    export(f'{ROOT}/assets/story/aliens.glb', out); return out

from math import atan2 as atan
if __name__ == '__main__':
    out = run(); path = next((a.split('=', 1)[1] for a in sys.argv if a.startswith('--photo=')), None)
    if path:
        o = {x.name.split('.')[0]: x for x in out}; groups = []
        def pose(parts):
            root = bpy.data.objects.new('root', None); bpy.context.scene.collection.objects.link(root)
            for n, p, r, m in parts:
                c = bpy.data.objects.new(n, o[n].data); bpy.context.scene.collection.objects.link(c); c.parent = root; c.location = p; c.rotation_euler = r; c.scale = (m, 1, 1)
            groups.append(root)
        pose([('HatchBody', (0, 0, .47), (0, 0, 0), 1)]+[('HatchLeg', (s*.17, .35-j*.21, .43), (0, 0, -s*(1.5-j)*-.37), s) for s in (-1, 1) for j in range(4)])
        pose([('StalkerBody', (0, 0, .62), (0, 0, 0), 1)]+[('StalkerLeg', (s*.17, y, .62), (0, 0, 0), s) for s in (-1, 1) for y in (-.38, .30)])
        pose([('TrooperTorso', (0, 0, 0), (0, 0, 0), 1), ('TrooperHead', (0, 0, 1.86), (0, 0, 0), 1), ('TrooperArm', (.36, 0, 1.42), (.5, 0, 0), 1), ('TrooperLeg', (.13, 0, .86), (.2, 0, 0), 1), ('TrooperLeg', (-.13, 0, .86), (-.2, 0, 0), -1)])
        pose([('SpitterBody', (0, 0, .95), (0, 0, 0), 1)]+[('SpitterLeg', (0, 0, .95), (0, 0, k*tau/3+.5), 1) for k in range(3)])
        pose([('BruteBody', (0, 0, 0), (0, 0, 0), 1), ('BrutePlates', (0, .12, 0), (0, 0, 0), 1), ('BruteHead', (0, .35, 2.5), (0, 0, 0), 1)]+[('BruteLeg', (s*.42, 0, .9), (0, 0, 0), s) for s in (-1, 1)]+[('BruteArm', (s*1.15, .1, 2.0), (0, 0, 0), s) for s in (-1, 1)])
        for g, a in zip(groups, (.7, .7, .5, .6, .45)): g.rotation_euler = (0, 0, a)
        photo(path, groups, 5, 2.5, (1900, 900), 10.5, 32, 1.1)
