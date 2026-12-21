"""From the repository root run blender -b -t 2 --factory-startup -P tools/art/lantern.py
Set LANTERN_BLEND to save an editable model sheet outside the imported assets.
"""
import bpy, bmesh, random, os
from math import pi, cos, sin, tau
from mathutils import Vector, Matrix

bpy.ops.wm.read_factory_settings(use_empty=True)
rng = random.Random(1682)
palette = {}
for name, hexcode in dict(ink='1a202e', tile='354655', ridge='536375', cedar='642a22',
                          lacquer='c5361f', gold='e6ae49', bark='492d39', brass='b47638',
                          paper='ffe4ac', glow='ff7831', snow='fff6ed', shadow='c35884',
                          peach='ffb1bd', pink='f987ae', blush='ffd3de', jade='44776e').items():
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    rgb=tuple((k/255)**2.2 for k in bytes.fromhex(hexcode))+(1,)
    m.diffuse_color=rgb
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=rgb
    p.inputs['Roughness'].default_value=.38 if name in ('gold','tile','lacquer') else .73
    if name in ('brass','gold'): p.inputs['Metallic'].default_value=.56
    if name in ('glow','paper'):
        p.inputs['Emission Color'].default_value=rgb
        p.inputs['Emission Strength'].default_value=2.2 if name=='glow' else .32
    palette[name]=m

bm=bmesh.new()
def part(mesh,mat,pos,scale=(1,1,1),rot=Matrix.Identity(3)):
    vs=mesh['verts']
    for v in vs:
        v.co=rot @ Vector([a*b for a,b in zip(v.co,scale)])+Vector(pos)
        for f in v.link_faces: f.material_index=list(palette).index(mat)

def box(mat,pos,size):
    part(bmesh.ops.create_cube(bm,size=1),mat,pos,size)

def rod(mat,a,b,r,s=None,n=8):
    d=Vector(b)-Vector(a)
    if d.length<.001: return
    part(bmesh.ops.create_cone(bm,cap_ends=True,segments=n,radius1=r,radius2=r if s is None else s,depth=d.length),
         mat,(Vector(a)+Vector(b))*.5,rot=d.to_track_quat('Z','Y').to_matrix())

def orb(mat,pos,scale,sub=1):
    part(bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1),mat,pos,scale)

def save(name,x,y):
    global bm
    me=bpy.data.meshes.new(name)
    for m in palette.values(): me.materials.append(m)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    bm=bmesh.new()
    obj=bpy.data.objects.new(name,me)
    bpy.context.collection.objects.link(obj)
    obj.location=(x,y,0)

def roof(w,h,y,span=0):
    # Swept eaves with a raised corner, a dark fascia and gold-capped hips.
    def point(side,u,v):
        a=side*pi/2
        r=w*(1-v)
        z=y+h*(.67*v*v+.33*v+.22*u**4*(1-v)**2)
        return Vector((r*(cos(a)-u*sin(a))+span*(cos(a)-u*sin(a)),r*(sin(a)+u*cos(a)),z))
    for side in range(4):
        prior=None
        for i in range(17):
            row=[point(side,i/8-1,j/6) for j in range(7)]
            if prior:
                for j in range(6):
                    pts=[prior[j],row[j],row[j+1],prior[j+1]]
                    if (pts[2]-pts[3]).length<.001: pts.pop()
                    f=bm.faces.new([bm.verts.new(p) for p in pts])
                    f.material_index=list(palette).index('tile')
                rod('ink',prior[0],row[0],.145,n=6)
                rod('gold',prior[0]-Vector((0,0,.125)),row[0]-Vector((0,0,.125)),.04)
            for k in range(6):
                if i<16: rod('ridge' if not i else 'tile',row[k],row[k+1],.115 if not i else .045,n=5)
            if not i: orb('gold',row[0],(.18,.18,.2),2)
            prior=row
    if span: rod('ridge',(-span,0,y+h),(span,0,y+h),.17)

def lantern(x,y,z):
    for i in range(10):
        def r(k): return .18+.185*sin(pi*k/10)**.75
        rod('glow',(x,y,z-.43+.086*i),(x,y,z-.43+.086*(i+1)),r(i),r(i+1),16)
        if i%2==0: rod('cedar',(x,y,z-.43+.086*i),(x,y,z-.415+.086*i),r(i)+.009,n=16)
    for s in [-1,1]:
        rod('ink',(x,y,z+s*.42),(x,y,z+s*.53),.205,n=12)
    rod('gold',(x,y,z-.53),(x,y,z-.78),.025,.065)

lantern(0,0,0)
save('Chochin',-7,-11)
for x in (-2.65,2.65):
    rod('lacquer',(x,0,0),(x*.94,0,5.7),.24,.2,12)
    for z in (0,.7,5.37): rod('ink',(x,0,z),(x,0,z+.18),.31)
    rod('gold',(x,0,.84),(x,0,.91),.3)
    lantern(x*.72,0,3.7)
box('lacquer',(0,0,4.48),(7.1,.35,.32))
box('lacquer',(0,0,5.32),(7.6,.55,.35))
for i in range(-8,8):
    rod('ink',(i*.54,0,5.55+.44*(i/8)**4),((i+1)*.54,0,5.55+.44*((i+1)/8)**4),.29,n=6)
box('gold',(0,0,4.96),(.76,.44,1.25))
box('ink',(0,0,4.96),(.6,.49,1.09))
for z in (4.72,4.98,5.24): orb('gold',(0,-.25,z),(.11,.07,.11))
save('Torii',0,-12)

def frame(y,w):
    for x in (-w,w):
        for d in (-w,w):
            rod('lacquer',(x,d,y),(x,d,y+3.6),.24,n=12)
            for t in (.12,2.8,3.27):
                box('gold' if t<3 else 'cedar',(x,d,y+t),(.64,.16,.64))
            for j in range(3):
                box('lacquer',(x,d,y+3.05+j*.19),(.8+.25*j,.75+.25*j,.14))
        for z in (2.88,3.46):
            box('cedar',(x,0,y+z),(.34,w*2+.72,.2))
            box('lacquer',(0,x,y+z),(w*2+.72,.34,.2))
        lantern(x,-w-.45,y+2.23)

frame(0,2.7)
roof(4.36,2.48,3.64,.85)
for s in [-1,1]:
    box('lacquer',(s*2.8,0,.65),(.14,5.5,.15))
    for i in range(-4,5): box('cedar',(s*2.8,i*.63,.32),(.1,.1,.64))
    for i in range(3):
        box('gold',(s*(1+i*.47),-2.81,2.63),(.22,.2,.15))
for i in range(-9,10):
    box('cedar',(i*.28,2.7,1.5),(.09,.14,2.95))
box('paper',(0,2.77,1.5),(5.4,.08,2.93))
for i in range(7):
    x=(i-3)*.55
    rod('gold',(x,-2.72,2.96),(x,-2.72,2.69+.025*(i-3)**2),.036)
    box('snow',(x,-2.72,2.56+.025*(i-3)**2),(.13,.032,.27))
save('Sanctuary',-12,0)

frame(0,2.32)
for i in range(5):
    w=2.35-i*.305
    y=3.56+i*3.16
    if i:
        box('paper',(0,0,y-1.55),(w*2,w*2,3.08))
        for s in [-1,1]:
            for k in range(-3,4):
                box('cedar',(k*w/3,s*w,y-1.47),(.115,.16,2.96))
                box('cedar',(s*w,k*w/3,y-1.47),(.16,.115,2.96))
            for z in (-.23,-1.43):
                box('lacquer',(0,s*w,y+z),(2*w+.61,.28,.23))
                box('lacquer',(s*w,0,y+z),(.28,2*w+.61,.23))
    roof(w+1.82,1.96,y)
rod('brass',(0,0,18),(0,0,22),.15,.04)
for i in range(9): rod('gold',(0,0,18.52+i*.3),(0,0,18.66+i*.3),.57-i*.043,.3-i*.025,12)
orb('gold',(0,0,21.65),(.24,.24,.38),2)
save('Pagoda',0,0)

for variant in range(2):
    rod('bark',(0,0,-.55),(.18,.1,2.65),.5,.32,10)
    for i in range(9):
        a=i*2.4+variant
        d=Vector((cos(a),sin(a),0))
        base=Vector((.18,.1,2.25))
        mid=d*1.25+Vector((0,0,3.1+i*.16))
        end=d*(3.25-i*.26)+Vector((0,0,4+i*.36))
        rod('bark',base,mid,.24,.16)
        rod('bark',mid,end,.16,.06)
        rod('bark',(0,0,.6),d*.95,.19,.08)
        orb('shadow',end,(1.75,1.54,1.01),2)
        for k in range(10):
            b=tau*k/10
            p=end+Vector((cos(b)*1.25,sin(b)*1.2,rng.uniform(-.5,.55)))
            orb(rng.choice(['pink','peach','blush']),p,(1.04,.94,.79),2 if k%3==0 else 1)
            for j in range(3):
                q=p+Vector((cos(b)*.85,sin(b)*.85,rng.uniform(-.51,.7)))
                orb(rng.choice(['blush','snow','peach']),q,(.22,.24,.19))
        orb('blush',end+Vector((0,0,.77)),(1.65,1.5,.81),2)
    save('Sakura'+str(variant),12,variant*12)

for z,r,h in [(0,.49,.26),(.26,.32,.22),(.48,.19,.9),(1.38,.46,.16),(2.07,.56,.17)]:
    rod('ridge',(0,0,z),(0,0,z+h),r,n=6)
rod('paper',(0,0,1.54),(0,0,2.07),.34,n=6)
for i in range(6):
    a=i*pi/3
    x,y=.34*cos(a),.34*sin(a)
    rod('ink',(x,y,1.54),(x,y,2.07),.046)
rod('tile',(0,0,2.24),(0,0,2.59),.62,.12,6)
orb('gold',(0,0,2.65),(.12,.12,.16),2)
save('Toro',-12,-10)

# Keep the asset sheet spread out in Blender. The runtime places each mesh by its origin.
if os.getenv('LANTERN_BLEND'):
    bpy.ops.wm.save_as_mainfile(filepath=os.environ['LANTERN_BLEND'],compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/lantern/festival.glb'),export_format='GLB',export_yup=True)
