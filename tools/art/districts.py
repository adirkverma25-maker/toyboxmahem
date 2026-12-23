"""Regenerate with blender -b --factory-startup -P tools/art/districts.py from repo root."""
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


for key, rgb in [('moss','547434'), ('spring','b5cd60'), ('pine','235342'), ('lime','859e38'), ('taxi','ffaf19')]:
    m=palette['bark'].copy()
    m.name=key
    color=tuple((k/255)**2.2 for k in bytes.fromhex(rgb))+(1,)
    m.diffuse_color=color
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=color
    palette[key]=m

def leaf(start,end,width,mat):
    d=end-start
    side=Vector((-d.y,d.x,0)).normalized()*width
    mid=start+d*.42
    verts=[bm.verts.new(p) for p in [start,mid+side,end,mid-side,mid+Vector((0,0,width*.65))]]
    for i in range(4):
        f=bm.faces.new((verts[(i+1)%4],verts[i],verts[4]))
        f.material_index=list(palette).index(mat)
    palette[mat].use_backface_culling=False

def radial(a):
    return Vector((cos(a),sin(a),0))

up=Vector((0,0,1))
for j in range(5):
    p=radial(j*2.4)*(.31 if j else 0)
    h=rng.uniform(5,9)
    d=p*1.8+up*h
    rod('moss',p,d+p,.112,.056)
    for i in range(1,12):
        q=p+d*(i/12)
        rod('lime',q,q+up*.045,.13-i*.005)
        if i<5: continue
        arm=radial(j+i*2.4)
        tip=q+arm*rng.uniform(.65,1.5)+up*.56
        rod('pine',q,tip,.028,.012,5)
        for k in range(8):
            a=q.lerp(tip,.4+k*.085)
            leaf(a,a+radial(j+i*2.4+(-1)**k*.95)*.62+up*(.32-.07*k),.085,
                 rng.choice(['pine','moss','spring','lime']))
save('Grove',0,0)
for i in range(11):
    d=radial(i*2.4)
    side=radial(i*2.4+pi/2)
    def spine(t):
        return d*t*.89+up*(sin(t*2.4)*.53+.05+i*.013)
    for j in range(8):
        p=spine(j/8)
        rod('moss',p,spine((j+1)/8),.012,n=4)
        for s in [-1,1]:
            leaf(p,p+d*.24+side*s*(.215-.018*j)+up*.065,.05,'pine' if i<4 else 'moss' if i<8 else 'lime')
save('Fern',4,0)
# Riveted gantry with counterweight, cab and slung steel.
for s in [-1,1]:
    for t in [-1,1]:
        x,y=s*.8,t*.8
        rod('taxi',(x,y,0),(x,y,19),.115)
        for z in range(0,18,2):
            rod('taxi',(x,y,z),(-x,y,z+2),.055)
            rod('taxi',(x,y,z),(x,-y,z+2),.055)
            rod('gold',(x,y,z),(-x,y,z),.055)
    box('taxi',(s*.64,5,18),(.18,20,.19))
    rod('ink',(s*.62,0,21),(s*.62,13,18),.056)
    rod('ink',(s*.62,0,21),(s*.62,-5,18),.056)
    rod('taxi',(s*.62,0,18),(s*.62,0,21),.12)
    for y in range(-5,15):
        rod('taxi',(s*.64,y,18),(0,y+.5,19),.076)
        rod('taxi',(s*.64,y+1,18),(0,y+.5,19),.076)
    rod('ink',(s*.45,10,18),(s*.45,10,9),.038)
rod('taxi',(0,-5,19),(0,15,19),.12)
box('tile',(0,-3.6,17),(2,3,1.84))
box('jade',(0,1.65,16.66),(2,1.68,2))
for z in (15.6,17.7): box('taxi',(0,1.65,z),(2.3,1.9,.23))
for z in (8.6,9.1): box('ridge',(0,10,z),(6,.9,.14))
box('tile',(0,10,8.85),(5.9,.18,.46))
for x in (-.62,.62): orb('glow',(x,0,21.1),(.17,.17,.2))
save('Gantry',15,0)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/lantern/districts.glb'),export_format='GLB',export_yup=True)
