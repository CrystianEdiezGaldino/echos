import bpy as b,glob,os
b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.fbx(filepath=os.path.abspath(glob.glob('AriMare/source/*.fbx')[0]))
m=next(o for o in b.context.scene.objects if o.type=='MESH')
a=m.find_armature()
from collections import Counter
print(Counter(len(p.vertices) for p in m.data.polygons),m.dimensions,m.matrix_world,len(m.data.uv_layers),len(m.vertex_groups))
print([(p.name,tuple(round(c,3) for c in a.matrix_world@p.head_local)) for p in a.data.bones if 'Head' in p.name or 'Neck' in p.name])
print([(i.name,i.size[:]) for i in b.data.images])
print([(p.name,tuple(round(c,3) for c in a.matrix_world@p.head_local)) for p in a.data.bones if 'Hand' not in p.name and 'Right' not in p.name])
for z in [.84,.85,.86,.88,.9,.92,.94,.96,.98,.99]:
 vs=[v.co for v in m.data.vertices if abs(v.co.z-z)<.008 and abs(v.co.x)<.11]
 if vs: print(z,[(round(min(c),3),round(max(c),3)) for c in zip(*vs)])
print(min(v.co.z for v in m.data.vertices),max(v.co.z for v in m.data.vertices),sum(not v.groups for v in m.data.vertices))

