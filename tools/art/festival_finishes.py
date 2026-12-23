"""Run from the project root with blender -b --factory-startup -P tools/art/festival_finishes.py."""
import bpy, bmesh, json, pathlib
from math import sin, cos, tau, pi
from mathutils import Matrix, Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
out = pathlib.Path('build/skin-bake')
out.mkdir(exist_ok=True, parents=True)
colors = ['ffbc43','56f8e6','ff4158','fff1bb','322454']
mats = []
for c in colors:
    m = bpy.data.materials.new(c)
    m.diffuse_color = [pow(k/255,2.2) for k in bytes.fromhex(c)]+[1]
    mats.append(m)

def finish(gun, title, pos, axis, turns, lift, radius, count, style):
    mesh = bmesh.new()
    def shape(op, center, scale, angle, paint):
        for v in op['verts']:
            v.co = Matrix.Rotation(angle,3,'Z') @ Vector([a*b for a,b in zip(v.co,scale)]) + Vector(center)
            for face in v.link_faces: face.material_index=paint
    def block(p,size,a,c):
        shape(bmesh.ops.create_cube(mesh,size=1),p,size,a,c)
    for i in range(48):
        a=tau*i/48
        block((radius*cos(a),radius*sin(a),0),(.009,radius*.14,.012),a,0 if i%4==0 else 4)
    for i in range(count):
        a=tau*i/count
        def at(r,z): return (r*cos(a),r*sin(a),z)
        if style=='gear':
            block(at(radius+.007,0),(.018,.018,.019),a,0)
            block(at(radius,.009),(.01,.008,.004),a,1)
        elif style=='flame':
            shape(bmesh.ops.create_cone(mesh,segments=6,radius1=.002,radius2=.011,depth=.10),at(radius,-.043),(1,1,1),a,2 if i%2 else 0)
        elif style=='moon':
            shape(bmesh.ops.create_icosphere(mesh,subdivisions=2,radius=.011),at(radius,.006),(1,1,1),a,3 if i==0 else 1)
            block(at(radius,-.032),(.009,.012,.068),a,0)
        else:
            shape(bmesh.ops.create_icosphere(mesh,subdivisions=2,radius=1),at(radius*.62,0),(.029,.011,.005),a+.34,2 if i%2 else 3)
    bmesh.ops.triangulate(mesh, faces=list(mesh.faces))
    me=bpy.data.meshes.new(title)
    mesh.to_mesh(me)
    mesh.free()
    obj=bpy.data.objects.new(title,me)
    bpy.context.collection.objects.link(obj)
    for m in mats: me.materials.append(m)
    frames=[]
    for i in range(49):
        t=i/48
        obj.location=Vector(pos)+Vector((0,0,lift*sin(pi*t)**2))
        obj.rotation_mode='QUATERNION'
        obj.rotation_quaternion=(Matrix.Rotation(axis,3,'Y') @ Matrix.Rotation(tau*turns*t,3,'Z')).to_quaternion()
        for key in ('location','rotation_quaternion'): obj.keyframe_insert(data_path=key,frame=i+1)
        bpy.context.view_layer.update()
        frames.append([v for col in obj.matrix_world.col for v in col[:3]])
    data={'frames':frames,'colors':[],'v':[],'f':[]}
    for f in me.polygons:
        data['colors'].append([3,list(mats[f.material_index].diffuse_color[:3])])
        for ix in f.vertices:
            data['f'].append(len(data['f']))
            data['v'].extend(me.vertices[ix].co)
    return {title:data}

for gun,title,pos,axis,turns,lift,r,n,style in [
    ('clockwork','Escapement',(0,-.02,-.26),0,1,0,.109,18,'gear'),
    ('mortar','Moonrise',(0,.03,-.44),0,-1,.094,.096,12,'moon'),
    ('roaster','SolarFlare',(0,.02,-.43),0,2,-.06,.034,10,'flame'),
    ('yoyo','Camellia',(-.065,0,0),pi/2,2,0,.076,10,'flower')]:
    groups=finish(gun,title,pos,axis,turns,lift,r,n,style)
    if gun=='yoyo': groups.update(finish(gun,'Reverse',(.065,0,0),axis,-2,0,r,n,style))
    (out/(gun+'.json')).write_text(json.dumps(groups))
