"""Explosion and firework flipbooks, computed, not painted.
blast_N.png: a 3D fluid simulation (heat, fuel, soot, buoyancy, curl) seen as black-body fire inside smoke, lit from above.
burst.png: a shell of burning stars with drag and gravity, exposed like a photograph (R = light, G = sparkle, B = smoke).
python3 blast.py [size]   -> assets/fx/*.png, 6 x 6 frames each"""
import sys, os
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter, zoom
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../assets/fx'); os.makedirs(OUT, exist_ok=True)
N = int(sys.argv[1]) if len(sys.argv) > 1 else 112
ROWS, CELL = 6, 256
pool = ThreadPoolExecutor(2)

def noise(shape, cells, seed):
    r = np.random.default_rng(seed); out = np.zeros(shape, np.float32); a = 1
    for c in cells:
        out += a*zoom(r.normal(size=(c,)*3).astype(np.float32), [s/c for s in shape], order=1)[:shape[0], :shape[1], :shape[2]]; a *= .6
    return out/out.std()

def simulate(seed, frames=36, sub=3):
    """x, y (up), z. Yields temperature and soot."""
    g = np.stack(np.meshgrid(*[np.arange(N, dtype=np.float32)]*3, indexing='ij')); c = np.array([N/2, N*.42, N/2]); q = (g-c[:, None, None, None])/N; r = np.sqrt((q**2).sum(0)); lump = noise((N,)*3, (4, 9, 20, 41), seed)
    core = np.clip((.095*(1+.38*lump)-r)/.02, 0, 1).astype(np.float32); T = core*1.0; fuel = core*1.0; soot = core*.25
    v = (q/np.maximum(r, 1e-3)*np.exp(-(r/.12)**2)*N*.085*(1+.80*noise((N,)*3, (6, 13, 27), seed+1))).astype(np.float32)
    k = [np.fft.fftfreq(N)*2*np.pi, np.fft.fftfreq(N)*2*np.pi, np.fft.rfftfreq(N)*2*np.pi]; K = np.meshgrid(*k, indexing='ij'); K = [a.astype(np.float32) for a in K]; k2 = sum(a*a for a in K); k2[0, 0, 0] = 1
    r2 = np.clip((.5-np.abs(q).max(0))/.07, 0, 1)
    for f in range(frames):
        yield T.copy(), soot.copy()
        for s in range(sub):
            dt = 1.0
            # fuel burns: heat and expansion first, soot after
            burn = np.minimum(fuel, .055*(.4+T)); fuel -= burn; T = np.minimum(T+burn*1.5, 1.6); soot += burn*3.4
            V = [np.fft.rfftn(a) for a in v]; div = sum(1j*a*b for a, b in zip(K, V)); src = np.fft.rfftn(burn*1.5); p = (div-src)/k2; V = [b+1j*a*p for a, b in zip(K, V)]; v = np.stack([np.fft.irfftn(b, s=(N,)*3, axes=(0, 1, 2)).astype(np.float32) for b in V])
            # vorticity put back in, so that it billows
            G = [np.gradient(a) for a in v]; w = np.stack([G[2][1]-G[1][2], G[0][2]-G[2][0], G[1][0]-G[0][1]]); m = np.sqrt((w**2).sum(0)); e = np.stack(np.gradient(gaussian_filter(m, 1))); e /= np.sqrt((e**2).sum(0))+1e-4
            v += .75*np.stack([e[1]*w[2]-e[2]*w[1], e[2]*w[0]-e[0]*w[2], e[0]*w[1]-e[1]*w[0]]); v[1] += .040*T*dt-.004*soot; v *= .982*(.6+.4*r2)
            back = g-v*dt; mid = g-np.stack(list(pool.map(lambda a: map_coordinates(a, (g+back)/2, order=1, mode='nearest'), v)))*dt
            fields = list(pool.map(lambda a: map_coordinates(a, mid, order=1, mode='constant'), [*v, T, fuel, soot])); v = np.stack(fields[:3]); T, fuel, soot = fields[3:]
            T *= .966-.022*(T < .35); soot *= .990
            T *= r2**.3; soot *= r2**.3
        print('frame', f, 'T %.2f soot %.2f v %.2f' % (T.max(), soot.max(), abs(v).max()), flush=True)

def blackbody(t):
    x = np.clip(t, 0, 1.6); ks = [0, .18, .36, .55, .78, 1.05, 1.6]
    return np.stack([np.interp(x, ks, a) for a in ([0, .10, .75, 1.6, 2.6, 3.6, 5.0], [0, .008, .13, .52, 1.25, 2.4, 4.2], [0, .001, .010, .05, .26, 1.0, 3.0])], -1).astype(np.float32)

def look(T, soot, axis):
    """Orthographic view down an axis: light in, soot out, front to back."""
    if axis == 0: T, soot = T.transpose(2, 1, 0), soot.transpose(2, 1, 0)
    dens = np.clip(soot, 0, None)*.34; up = np.cumsum(dens[:, ::-1], 1)[:, ::-1]-dens; lit = np.exp(-up*.75); front = np.exp(-(np.cumsum(dens, 2)-dens)*.4)
    tr = np.exp(-(np.cumsum(dens, 2)-dens*.5)); hot = np.clip(T, 0, None); fire = blackbody(hot)*np.array([1.25, .95, .55], np.float32)*(np.clip(hot*1.5-.15, 0, 1)*.07)[..., None]
    glow = gaussian_filter(np.clip(hot-.25, 0, None), 5)[..., None]*np.array([2.6, .70, .10])
    alb = np.array([.052, .045, .041]); amb = np.array([.26, .27, .30]); sun = np.array([1.35, 1.22, 1.05])
    smoke = alb*(sun*(lit*(.35+.65*front))[..., None]+amb+glow*2.2)*dens[..., None]*2.4
    col = ((fire+smoke)*tr[..., None]).sum(2); al = 1-np.exp(-dens.sum(2)); fl = np.clip((fire*tr[..., None]).sum(2).max(-1), 0, 1); al = np.clip(np.maximum(al, fl), 0, 1)
    return col, al

def sheet(frames, name):
    S = np.zeros((ROWS*CELL, ROWS*CELL, 4), np.float32)
    for i, (col, al) in enumerate(frames):
        m = col.shape[0]//9; col, al = col[m:-m, m:-m], al[m:-m, m:-m]; k = CELL/col.shape[0]; im = np.stack([zoom(np.pad(a, 0), k, order=3) for a in (*np.moveaxis(col, -1, 0), al)], -1)[:CELL, :CELL]; im = np.clip(im, 0, None); im = im.transpose(1, 0, 2)[::-1]
        rgb = im[..., :3]/np.maximum(im[..., 3:], .02); rgb = 1-np.exp(-rgb*1.35); rgb = np.clip(rgb, 0, 1)**(1/2.2); y, x = np.mgrid[:CELL, :CELL]/CELL-.5; edge = np.clip((.5-np.maximum(abs(x), abs(y)))/.05, 0, 1)
        fade = 1-np.clip((i-24)/11.5, 0, 1)**1.3; S[i//ROWS*CELL:(i//ROWS+1)*CELL, i % ROWS*CELL:(i % ROWS+1)*CELL] = np.dstack([rgb, np.clip(im[..., 3], 0, 1)*edge*fade])
    Image.fromarray((S*255+.5).astype('uint8')).save(f'{OUT}/{name}.png', optimize=True); print(name, flush=True)

def burst(seed=7, frames=36):
    """Stars leave the shell at one speed, slow in the air, droop, and leave a trail that cools. Two shells: a big willow and a small crackling one."""
    r = np.random.default_rng(seed); n = 190; d = r.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; sp = r.normal(1, .06, n)*np.where(np.arange(n) % 5 == 0, .52, 1); life = r.uniform(.72, 1.0, n)
    P = CELL*2; S = np.zeros((ROWS*CELL, ROWS*CELL, 3), np.float32)
    def at(t):      # drag k, gravity g, closed form
        k = 3.4; e = (1-np.exp(-k*t))/k; p = d*sp[:, None]*e[:, None]*1.52; p[:, 1] -= .20*(t-e)/k*3.0; return p
    smoke = gaussian_filter(r.normal(size=(P, P)), 14); smoke = smoke/smoke.std()
    for i in range(frames):
        t = (i+.6)/frames*1.12; lin = np.zeros((P, P), np.float32); spk = np.zeros((P, P), np.float32); trail = .055+.16*min(t*2.2, 1)
        for j in range(46):
            u = j/45; q = np.maximum(t-trail*u, 0)*np.ones(n); p = at(q); alive = np.clip((life*1.05-t)/.14, 0, 1)*np.clip(t*14, 0, 1); b = alive*(1-u)**1.7*(3.6 if j == 0 else 1.0)*np.exp(-.9*t)*r.uniform(.75, 1.25, n)
            x, y = p[:, 0]*P*.98+P/2, P/2-p[:, 1]*P*.98; xi, yi = x.astype(int), y.astype(int); fx, fy = x-xi, y-yi; ok = (xi > 1) & (yi > 1) & (xi < P-2) & (yi < P-2)
            for ax, wx in ((0, 1-fx), (1, fx)):
                for ay, wy in ((0, 1-fy), (1, fy)): np.add.at(lin, (yi[ok]+ay, xi[ok]+ax), (b*wx*wy)[ok])
        if t > .45:       # crackle: the ends of the stars pop
            m = 260; h = at(np.full(n, min(t, .95))); pk = h[r.integers(0, n, m)]+r.normal(0, .028, (m, 3)); a = np.clip((t-.45)*5, 0, 1)*np.clip((1.12-t)/.25, 0, 1); xi, yi = (pk[:, 0]*P*.98+P/2).astype(int), (P/2-pk[:, 1]*P*.98).astype(int); ok = (xi > 2) & (yi > 2) & (xi < P-3) & (yi < P-3); np.add.at(spk, (yi[ok], xi[ok]), (a*r.exponential(1, m))[ok])
        flash = np.exp(-(t/.055)**2); yy, xx = np.mgrid[:P, :P]/P-.5; rr = np.hypot(xx, yy)
        L = gaussian_filter(lin, .9)*3.2+gaussian_filter(lin, 3.5)*3.6+gaussian_filter(lin, 16)*7+flash*(3*np.exp(-(rr/.07)**2)+.9*np.exp(-rr/.09)); K = gaussian_filter(spk, .9)*7+gaussian_filter(spk, 3)*6
        rad = .06+.34*(1-np.exp(-3.4*t)); sm = np.clip(np.exp(-(rr/rad)**2)*(.55+.35*smoke), 0, 1)*np.clip(t*3, 0, 1)*np.clip((1.12-t)/.6, 0, 1)*.45
        edge = np.clip((.5-np.maximum(abs(xx), abs(yy)))/.04, 0, 1); im = np.dstack([1-np.exp(-L*1.3), 1-np.exp(-K), sm])*edge[..., None]; im = im.reshape(CELL, 2, CELL, 2, 3).mean((1, 3)); S[i//ROWS*CELL:(i//ROWS+1)*CELL, i % ROWS*CELL:(i % ROWS+1)*CELL] = im
    Image.fromarray((S*255+.5).astype('uint8')).save(f'{OUT}/burst.png', optimize=True); print('burst', flush=True)

if __name__ == '__main__':
    burst(); a, b = [], []
    for T, soot in simulate(11): a.append(look(T, soot, 2)); b.append(look(T, soot, 0))
    sheet(a, 'blast_0'); sheet(b, 'blast_1')
