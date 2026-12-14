"""Execute com o Ari_Motion.blend ativo a partir da raiz. As rotações globais
relativas ao repouso independem dos eixos locais escolhidos pelo importador."""
import bpy, os
from mathutils import Vector, Quaternion, Matrix
r=bpy.context.object
sc=bpy.context.scene
sc.render.fps=60
bones=r.pose.bones
def bone(n):return bones['mixamorig:'+n]
def v(x,y,z):return Vector((x,-z,y))
def update():bpy.context.view_layer.update()
def turn(n,q):
    b=bone(n)
    b.matrix=Matrix.LocRotScale(b.head,q@b.matrix.to_quaternion(),Vector((1,1,1)))
    update()
def aim(n,end,d):
    turn(n,(bone(end).head-bone(n).head).rotation_difference(d))
# braço e antebraço em coordenadas do personagem, espelhados por lado
poses={
 'guarda':(.43,-.78,.68,-.56,.95,.39),
 'alto':(.4,-.45,.86,-.38,1,.12),
 'fecha':(.25,-.42,.91,-.70,1,.03),
 'puxa':(.62,-.85,-.45,-.25,.72,.84),
 'direto':(.02,.03,1,-.23,.12,1),
 'baixo':(.22,-.95,.15,-.23,.3,1),
 'gancho':(.92,-.13,.62,-.64,.46,.86),
 'cruza':(.22,.12,.95,-.92,.04,.54),
 'abre':(1,.28,-.35,.92,-.06,-.18),
 'varre':(.7,.09,.83,.16,.12,1),
 'solta':(.58,-.91,-.37,.28,-.82,.62),
 'magia':(.38,-.05,1,-.2,.15,1),
 'vento':(.32,-.49,-1,.14,-.64,-1),
}
# quadro, torção, inclinação, braço direito, esquerdo
g=(.08,.10,'guarda','alto')
clips={
 'Direto':[(0,*g),(3,.47,.02,'puxa','alto'),(7,-.53,.26,'direto','guarda'),(9,-.56,.22,'direto','guarda'),(13,-.19,.13,'guarda','puxa'),(17,*g)],
 'Gancho':[(0,*g),(4,-.52,.25,'alto','baixo'),(7,.37,.18,'guarda','gancho'),(10,.68,.10,'alto','cruza'),(14,.31,.13,'guarda','alto'),(17,*g)],
 'Giro':[(0,*g),(3,-.58,.24,'puxa','fecha'),(7,-.28,.17,'abre','guarda'),(10,.29,.13,'varre','puxa'),(13,.52,.21,'cruza','baixo'),(17,*g)],
 'Guarda':[(0,*g),(18,.11,.13,'alto','guarda'),(36,*g)],
 'Bloqueio':[(0,*g),(2,-.04,.19,'fecha','fecha'),(5,-.21,-.05,'fecha','alto'),(11,*g)],
 'Impacto':[(0,*g),(3,.29,-.31,'solta','abre'),(7,.38,-.16,'baixo','solta'),(11,.18,.16,'baixo','guarda'),(15,*g)],
 'Conjurar':[(0,*g),(6,-.16,-.18,'abre','abre'),(11,.02,.23,'magia','magia'),(15,.02,.17,'magia','magia'),(23,*g)],
 'Avanco':[(0,.19,.04,'vento','guarda'),(4,.26,.07,'vento','alto'),(9,.19,.04,'vento','guarda')]
}
tracks=['Spine','Spine1','Spine2','Neck','RightArm','RightForeArm','RightHand','LeftArm','LeftForeArm','LeftHand']
r.animation_data_clear()
r.animation_data_create()
for b in bones:b.matrix_basis=Matrix.Identity(4)
def quat(q):return 'Quaternion('+','.join('%.7f'%f for f in [q.x,q.z,-q.y,q.w])+').normalized()'
fingers=[side+'Hand'+finger+str(i) for side in ['Right','Left'] for finger in ['Index','Middle','Ring','Pinky','Thumb'] for i in range(1,4)]
tracks+=fingers
out=['# Gerado por Producao/scripts/ari_combate.py.','const BONES = '+repr(tracks),'static func criar() -> Dictionary:','\treturn {']
for name,keys in clips.items():
    act=bpy.data.actions.new('Ari_'+name)
    act.use_fake_user=True
    r.animation_data.action=act
    prev={}
    out.append('\t\t"'+name+'": [')
    for f,yaw,lean,right,left in keys:
        for b in bones:b.matrix_basis=Matrix.Identity(4)
        update()
        for n,k in [('Spine',.28),('Spine1',.36),('Spine2',.36),('Neck',-.8)]:
            turn(n,Quaternion((0,0,1),yaw*k)@Quaternion((1,0,0),lean*k))
        for s,l,p in [(-1,'Right',right),(1,'Left',left)]:
            x,y,z,a,b,c=poses[p]
            aim(l+'Arm',l+'ForeArm',v(s*x,y,z))
            aim(l+'ForeArm',l+'Hand',v(s*a,b,c))
            if name not in ['Conjurar','Impacto']:
                wrist=bone(l+'Hand')
                axis=(wrist.matrix.to_quaternion()@wrist.bone.matrix_local.to_quaternion().inverted())@Vector((0,s,0))
                for finger in ['Index','Middle','Ring','Pinky','Thumb']:
                    for i,angle in enumerate([1.18,1.39,.87],1):
                        turn(l+'Hand'+finger+str(i),Quaternion(axis,angle*(.34 if finger=='Thumb' else 1)))
        values=[]
        for n in tracks:
            b=bone(n)
            q=b.rotation_quaternion.copy()
            if n in prev and prev[n].dot(q)<0:q.negate()
            prev[n]=q
            b.rotation_quaternion=q
            b.keyframe_insert('rotation_quaternion',frame=f,group=n)
            values.append(quat(b.matrix.to_quaternion()@b.bone.matrix_local.to_quaternion().inverted()))
        out.append('\t\t\t['+str(f/keys[-1][0])+','+','.join(values)+'],')
    out.append('\t\t],')
out.append('\t}')
with open('game/client/player/ari_acoes.gd','w',encoding='utf8') as file:file.write('\n'.join(out)+'\n')
r.animation_data.action=bpy.data.actions['Ari_Direto']
sc.frame_start=0
sc.frame_end=17
sc.frame_set(7)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Previa_Echoes/Ari_Combate.blend'))
