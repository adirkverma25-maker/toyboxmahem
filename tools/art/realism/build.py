"""Realism pass. Run after districts.py and lantern.py, from anywhere:
    blender -b --factory-startup -P tools/art/realism/build.py
or  python3 tools/art/realism/build.py   (with pip's bpy)
It opens the two GLBs those scripts export, rebuilds the plants, crane and lanterns under the same names and
origins, gives the torii, sanctuary and pagoda real surfaces, and writes both files back plus the prop sheet.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import models as K
import bmesh

KIND = dict(tile='glaze', ridge='glaze', lacquer='lacquer', cedar='darkwood', ink='iron', gold='brass', brass='brass', paper='washi', snow='washi', glow='lit', shadow='madder')

def finish(me):
    """Keep the modelled shape: weld it, smooth round parts, box-map it and swap flat colours for real surfaces."""
    names = [m.name.split('.')[0] for m in me.materials]
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0004)
    out = bpy.data.meshes.new(me.name+'_f'); bm.to_mesh(out); bm.free()
    for c in list(out.color_attributes): out.color_attributes.remove(c)
    while out.uv_layers: out.uv_layers.remove(out.uv_layers[0])
    col = out.color_attributes.new('Tint', 'FLOAT_COLOR', 'POINT'); col.data.foreach_set('color', [1.0]*(4*len(out.vertices)))
    out.color_attributes.active_color = col; uv = out.uv_layers.new(name='UVMap').data
    for p in out.polygons:
        n = p.normal; ax = max(range(3), key=lambda i: abs(n[i])); a, b = [i for i in range(3) if i != ax]
        lit = p.material_index < len(names) and names[p.material_index] in ('glow', 'LanternPaper')
        for li in p.loop_indices:
            q = out.vertices[out.loops[li].vertex_index].co
            uv[li].uv = (.02+q[a]*.02, .47+.02*q[b]) if lit else (q[a]*.7, q[b]*.7)
    slots = [p.material_index for p in out.polygons]     # clearing materials resets these
    out.materials.clear()
    for n in names: out.materials.append(K.M[KIND[n]] if n in KIND else next(m for m in K.M.values() if m.name.split('.')[0] == n))
    out.polygons.foreach_set('material_index', slots)
    out.polygons.foreach_set('use_smooth', [True]*len(out.polygons)); out.set_sharp_from_angle(angle=.7)
    return out

def export(path, objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True, use_selection=True, export_image_format='AUTO', export_vertex_color='MATERIAL', export_animations=False)

def run():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    A = f'{ROOT}/assets/lantern'; sheets = {}
    for f in ('districts', 'festival'):
        old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{A}/{f}.glb'); sheets[f] = [o for o in bpy.data.objects if o not in old]
        for o in sheets[f]: o.hide_render = True
    K.materials(); done = set()
    new = dict(Grove=K.grove, Fern=K.fern, Gantry=K.gantry, Chochin=K.chochin, Toro=K.toro, Sakura0=lambda: K.sakura(0), Sakura1=lambda: K.sakura(1))
    for f, objs in sheets.items():
        for o in objs:
            if o.name in new: o.data = new[o.name]().mesh(o.name); done.add(o.name)
            elif o.name in ('Torii', 'Sanctuary', 'Pagoda'): o.data = finish(o.data); done.add(o.name)
            o.hide_render = False
        export(f'{A}/{f}.glb', objs)
    assert len(done) == 10, done
    props = dict(StreetTree0=lambda: K.street_tree(0), StreetTree1=lambda: K.street_tree(1), Stall=K.stall, NorenIndigo=lambda: K.noren('indigo'), NorenMadder=lambda: K.noren('madder'),
                 Counter=K.counter, TrayOrange=lambda: K.tray('orange'), TrayApple=lambda: K.tray('apple'), TrayPear=lambda: K.tray('pear'), Shutter=K.shutter, Crate=K.crate, Locker=K.locker, Lamp=K.lamp)
    objs = [add(n, f().mesh(n), (i*8, 30, 0)) for i, (n, f) in enumerate(props.items())]
    export(f'{A}/props.glb', objs)

if __name__ == '__main__': run()
