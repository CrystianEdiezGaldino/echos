import bpy as b,os
b.ops.wm.read_factory_settings(use_empty=True)
b.context.scene.render.fps=30
b.ops.import_scene.gltf(filepath=os.path.abspath('AriMare/Ari.glb'))
for ac in b.data.actions:print(ac.name,ac.frame_range[:])
a=next(o for o in b.context.scene.objects if o.type=='ARMATURE')
print([(tr.name,tr.strips[0].action.name) for tr in a.animation_data.nla_tracks])
for o in b.context.scene.objects:
 if o.type=='MESH': print(o.name,o.dimensions[:],len(o.data.uv_layers),sum(not v.groups for v in o.data.vertices))
import bpy as b,os
from mathutils import Vector
a=next(o for o in b.context.scene.objects if o.type=='ARMATURE')
s=b.context.scene
s.render.engine='CYCLES';s.cycles.samples=5;s.cycles.use_denoising=False;s.cycles.max_bounces=2
s.render.resolution_x=480;s.render.resolution_y=600;s.render.resolution_percentage=100
s.view_settings.view_transform='Standard'
world=b.data.worlds.new('Warm');s.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.87,.84,.8,1)
b.ops.object.camera_add(location=(1.8,-5,1.25));cam=b.context.object;s.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2.15
cam.rotation_euler=(Vector((0,0,.89))-cam.location).to_track_quat('-Z','Y').to_euler()
b.ops.object.light_add(type='SUN',rotation=(.65,-.4,-.3));b.context.object.data.energy=.6
for mat in b.data.materials:
 if not mat.use_nodes:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF')
 if not bs or not bs.inputs[0].links:continue
 src=bs.inputs[0].links[0].from_socket
 nt.links.new(src,bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=.7
world.node_tree.nodes['Background'].inputs[1].default_value=.14
s.render.film_transparent=True
s.render.image_settings.color_mode='RGBA'
s.render.image_settings.file_format='PNG'
os.makedirs('frames',exist_ok=True)
def render(act,i):
 for tr in a.animation_data.nla_tracks:tr.mute=True
 a.animation_data.action=b.data.actions[act];cam.location={'Idle':(1,-5,1.22),'Walk':(4,-3,1.1),'Run':(5,-1,1.1)}[act];cam.rotation_euler=(Vector((0,0,.89))-cam.location).to_track_quat('-Z','Y').to_euler()
 s.frame_set(i);s.render.filepath=os.path.abspath('frames/'+act+str(i).zfill(3)+'.png');b.ops.render.render(write_still=True)

for act,n in [('Run',22),('Walk',32),('Idle',90)]:
 for i in range(1,n+1):render(act,i)

