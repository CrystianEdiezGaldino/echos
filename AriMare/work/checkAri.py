import bpy as b,glob,os
b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.fbx(filepath=os.path.abspath(glob.glob('AriMare/source/*.fbx')[0]))
m=next(o for o in b.context.scene.objects if o.type=='MESH')
a=m.find_armature()
from collections import Counter
print(Counter(len(p.vertices) for p in m.data.polygons),m.dimensions,m.matrix_world,len(m.data.uv_layers),len(m.vertex_groups))
print([(p.name,tuple(round(c,3) for c in a.matrix_world@p.head_local)) for p in a.data.bones if 'Head' in p.name or 'Neck' in p.name])
print([(i.name,i.size[:]) for i in b.data.images])
import bmesh
from math import *
from mathutils import Vector,Quaternion
root=os.path.abspath('AriMare')+'/'
m.name='Ari_Body'
h=m.copy();h.data=m.data.copy();b.context.collection.objects.link(h);h.name='Ari_Head'
for o in [m,h]:
 bm=bmesh.new();bm.from_mesh(o.data)
 bmesh.ops.delete(bm,geom=[f for f in bm.faces if (f.calc_center_median().z>.851)==(o==m)],context='FACES')
 bm.to_mesh(o.data);bm.free()
b.context.view_layer.objects.active=a;a.select_set(True)
b.ops.object.mode_set(mode='EDIT')
e=a.data.edit_bones.new('mixamorig:Ponytail');e.parent=a.data.edit_bones['mixamorig:Head']
e.head=a.matrix_world.inverted()@Vector((0,.087,.993));e.tail=a.matrix_world.inverted()@Vector((0,.146,.9))
b.ops.object.mode_set(mode='OBJECT')
V=[];F=[];C=[];P=[]
def vertex(v,t,k,weight=0):
 V.append(v);P.append(weight)
 c=(.63+.32*sin(t*pi*.85)+.05*cos(k*3.4))
 C.append((c,c*.91,c*.86+.04,1))
def band(i,n):
 for k in range(n):F.append((i+k,i+(k+1)%n,i+n+(k+1)%n,i+n+k))
for j,(r,d,z) in enumerate([(.052,.066,.922),(.059,.072,.958),(.054,.063,.986),(.039,.047,1.005),(.013,.02,1.014)]):
 for k in range(16):
  u=tau*k/16;v=cos(u)
  vertex((r*sin(u),.028-d*v,z+(.046*v if j==0 else .016*v if j==1 else 0)),j/5,k)
 if j:band(16*(j-1),16)
F.append(tuple(range(64,80)))
def strand(points,radii,tail=False,n=5):
 pts=[Vector(p)*.001 for p in points];start=len(V);normal=Vector((1,0,0))
 for j,(p,r) in enumerate(zip(pts,radii)):
  t=(pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]).normalized()
  normal=(normal-t*normal.dot(t)).normalized();other=t.cross(normal)
  for k in range(n):
   u=tau*k/n
   vertex(p+.001*r*(normal*cos(u)+other*sin(u)*.74),1-j/len(pts),k,min(1,j*.65) if tail else 0)
  if j:band(start+(j-1)*n,n)
 F.append(tuple(reversed(range(start,start+n))));F.append(tuple(range(len(V)-n,len(V))))
for k in [-1,1]:
 def lock(q,r):strand([(k*x,y,z) for x,y,z in q],r)
 lock([(4,23,1004),(12,-12,1005),(22,-37,977),(41,-37,951),(49,-22,934),(43,-26,914)],[11,19,16,10,6,.3])
 lock([(10,55,1000),(36,17,995),(51,-12,966),(55,-7,945),(68,3,930),(64,9,917)],[12,20,15,10,6,.4])
 lock([(18,57,1001),(49,50,977),(56,42,940),(51,41,905),(62,48,888)],[9,16,13,8,.3])
 lock([(29,58,985),(49,70,951),(41,79,923),(48,79,899)],[12,15,12,.5])
strand([(0,64,983),(0,85,994),(0,102,998)],[15,19,15],False,8)
for i in range(6):
 u=tau*i/6;x=cos(u);y=sin(u)
 strand([(0,92,994),(x*19,117+y*14,1024),(x*37,152+y*22,1001),(x*36+7,157+y*24,953),(x*28-5,145+y*18,906),(x*26+6,163+y*16,866+11*y),(x*29+15,176+y*14,875+22*y)],[12,20,24,21,17,10,.3],True)
mesh=b.data.meshes.new('IvoryWaves');mesh.from_pydata(V,[],F);mesh.update()
hair=b.data.objects.new('Ari_Hair',mesh);b.context.collection.objects.link(hair)
hair.parent=m.parent;hair.matrix_world=m.matrix_world.copy()
for n,weights in [('Head',[1-x for x in P]),('Ponytail',P)]:
 g=hair.vertex_groups.new(name='mixamorig:'+n)
 for i,x in enumerate(weights):
  if x:g.add([i],x,'REPLACE')
hair.modifiers.new('Rig','ARMATURE').object=a
for p in mesh.polygons:p.use_smooth=True
color=mesh.color_attributes.new(name='Pearl',type='FLOAT_COLOR',domain='POINT')
for v,c in zip(color.data,C):v.color=c
mat=b.data.materials.new('Pearl');mat.use_nodes=True
nt=mat.node_tree;attr=nt.nodes.new('ShaderNodeVertexColor');attr.layer_name='Pearl'
nt.links.new(attr.outputs[0],nt.nodes.get('Principled BSDF').inputs[0]);mesh.materials.append(mat)
b.ops.object.select_all(action='DESELECT');hair.select_set(True);b.context.view_layer.objects.active=hair
b.ops.object.mode_set(mode='EDIT');b.ops.mesh.select_all(action='SELECT');b.ops.uv.smart_project(island_margin=.02);b.ops.object.mode_set(mode='OBJECT')
for o in b.context.scene.objects:
 if not o.parent:o.scale*=1.75/.99951171875
b.context.view_layer.update()
print('faces',sum(len(o.data.polygons) for o in [m,h,hair]))
from mathutils import Quaternion,Vector,Matrix
from math import *
scene=b.context.scene
scene.render.fps=30
a.animation_data_clear()
a.animation_data_create()
bones=a.pose.bones
def bone(n):return bones.get('mixamorig:'+n) or bones[n]
def rot(n,x=0,y=0,z=0):
 if any(n.endswith(x) for x in ['UpLeg','Leg','Foot','Arm','Hand','Spine','Spine2','Head']):x=-x
 p=bone(n);q=(a.matrix_world@p.bone.matrix_local).to_quaternion()
 p.rotation_mode='QUATERNION'
 p.rotation_quaternion=q.inverted()@Quaternion((0,0,1),radians(z))@Quaternion((1,0,0),radians(x))@Quaternion((0,1,0),radians(y))@q
 if n.endswith('ForeArm'):
  ang=(1 if n.startswith('Left') else -1)*(72 if run else 76 if move else 73+1.5*s)
  r=Quaternion((0,1,0),radians(ang))
  p.rotation_quaternion=q.inverted()@r.inverted()@Quaternion((1,0,0),radians(x))@r@q
 if p.rotation_quaternion.w<0:p.rotation_quaternion.negate()
 p.keyframe_insert('rotation_quaternion',frame=f)
def offset(x,y,z):
 p=bone('Hips');p.location=(a.matrix_world@p.bone.matrix_local).to_3x3().inverted()@Vector((x,y,z));p.keyframe_insert('location',frame=f)
for name,N in [('Idle',90),('Walk',32),('Run',22)]:
 action=b.data.actions.new(name);action.use_fake_user=True;a.animation_data.action=action
 run=name=='Run';move=name!='Idle'
 for f in range(1,N+2):
  u=tau*(f-1)/N;c=cos(u);s=sin(u)
  offset(.024*s if move else .008*s,0,(-.025 if not run else -.015)-(.025 if not run else .058)*cos(2*u+.65) if move else .005*s)
  rot('Hips',0,2*s if move else 0,-5*c if move else 0)
  rot('Spine',-10 if run else -2 if move else 1.4*s,0,7*c if move else 1.5*c)
  rot('Spine2',-3 if run else -1,0,6*c if move else 0)
  rot('Head',7 if run else 1,0,-6*c if move else -2*c)
  for side,k in [('Left',1),('Right',-1)]:
   C=c*k;S=s*k
   lift=max(0,-S)
   knee=(13+69*lift+12*max(S,0)) if run else (5+44*lift+7*max(S,0)) if move else 0
   thigh=(32*C+12+22*lift) if run else (21*C+4+18*lift) if move else 0
   rot(side+'UpLeg',thigh,k*(6 if move else 1))
   rot(side+'Leg',-knee)
   rot(side+'Foot',knee-thigh-((32 if run else 18)*max(0,-C)+15*lift) if move else 0)
   swing=(-36*C-22 if run else -22*C-6) if move else 2*s-5
   rot(side+'Arm',swing,k*(72 if run else 76 if move else 73+1.5*s))
   rot(side+'ForeArm',69 if run else 16-8*C if move else 10)
   rot(side+'Hand',-5)
  rot('Ponytail',9*sin(2*u-.6) if move else 3*s,4*s)
 for f in range(1,N+2):
  scene.frame_set(f)
  ev=m.evaluated_get(b.context.evaluated_depsgraph_get())
  low=min((ev.matrix_world@v.co).z for v in ev.data.vertices)
  p=bone('Hips');p.location+=(a.matrix_world@p.bone.matrix_local).to_3x3().inverted()@Vector((0,0,-low+(.04*max(0,cos(tau*(f-1)/N*2)) if run else 0)))
  p.keyframe_insert('location',frame=f)
 a.animation_data.action=None
 track=a.animation_data.nla_tracks.new();track.name=name;track.strips.new(name,1,action);track.mute=True
scene.frame_start=1;scene.frame_end=91
b.ops.file.pack_all()
for tr in a.animation_data.nla_tracks:tr.mute=False
b.ops.export_scene.gltf(filepath=root+'Ari.glb',export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_frame_range=False)
for tr in a.animation_data.nla_tracks:tr.mute=tr.name!='Idle'
scene.frame_set(1)
b.ops.wm.save_as_mainfile(filepath=root+'Ari.blend')
import bpy as b,os
from mathutils import Vector
a=next(o for o in b.context.scene.objects if o.type=='ARMATURE')
s=b.context.scene
s.render.engine='CYCLES';s.cycles.samples=4;s.cycles.use_denoising=False;s.cycles.max_bounces=2
s.render.resolution_x=420;s.render.resolution_y=500;s.render.resolution_percentage=100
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
 a.animation_data.action=b.data.actions[act]
 s.frame_set(i);s.render.filepath=os.path.abspath('frames/'+act+str(i).zfill(3)+'.png');b.ops.render.render(write_still=True)
render('Idle',1);render('Run',1);render('Run',7);render('Walk',8)
