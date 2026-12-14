import bpy as b,os
b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.gltf(filepath=os.path.abspath('AriMare/Ari.glb'))
for ac in b.data.actions:print(ac.name,ac.frame_range[:])
a=next(o for o in b.context.scene.objects if o.type=='ARMATURE')
print([(tr.name,tr.strips[0].action.name) for tr in a.animation_data.nla_tracks])
for o in b.context.scene.objects:
 if o.type=='MESH': print(o.name,o.dimensions[:],len(o.data.uv_layers),sum(not v.groups for v in o.data.vertices))

