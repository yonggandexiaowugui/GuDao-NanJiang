"""Blender background. Skin the reduced Hi3D mesh and bake in-place clips."""
import bpy, math, sys
from math import sin,cos,pi,radians
from mathutils import Vector,Euler
from pathlib import Path
assert bpy.app.background and not bpy.data.filepath
root=Path(__file__).resolve().parents[1]
role=sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'FangYuan_Youth'
assert role in ('FangYuan_Youth','AcademyElder','ClanLeader')
youth=role=='FangYuan_Youth'
name_out='Academy' if youth else role
bpy.ops.wm.open_mainfile(filepath=str(root/'art'/(role+'.blend')),load_ui=False)
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
sc=bpy.context.scene
sc.render.fps=30
rig=bpy.data.objects.new('Academy',bpy.data.armatures.new('Academy'))
sc.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
def bone(name,a,b,parent=None):
    e=rig.data.edit_bones.new(name)
    e.head=a;e.tail=b
    if parent:e.parent=rig.data.edit_bones[parent]
bone('Hips',(0,0,.96),(0,0,1.1))
bone('Spine',(0,0,1.1),(0,0,1.3),'Hips')
bone('Chest',(0,0,1.3),(0,0,1.51),'Spine')
bone('Neck',(0,0,1.51),(0,0,1.63),'Chest')
bone('Head',(0,0,1.63),(0,0,1.89),'Neck')
bone('Tail',(0,.089,1.82),(0,.156,1.58),'Head')
sides=[(-1,'.R'),(1,'.L')]
for s,t in sides:
    bone('Shoulder'+t,(0,0,1.48),(s*.157,0,1.475),'Chest')
    bone('Arm'+t,(s*.157,0,1.475),(s*.283,.014,1.245),'Shoulder'+t)
    bone('Forearm'+t,(s*.283,.014,1.245),(s*.387,-.018,1.054),'Arm'+t)
    bone('Hand'+t,(s*.387,-.018,1.054),(s*.422,-.032,.969),'Forearm'+t)
    for i,(u,v) in enumerate([(.397,.43),(.412,.409),(.429,.439),(.444,.461),(.457,.484)]):
        bone('Digit'+str(i)+t,(s*u,-.034,1.015 if i==0 else .97),(s*v,-.042,.952 if i==0 else .899),'Hand'+t)
    bone('Thigh'+t,(s*.098,0,.98),(s*.155,-.02,.51),'Hips')
    bone('Shin'+t,(s*.155,-.02,.51),(s*.193,.028,.109),'Thigh'+t)
    bone('Foot'+t,(s*.193,.028,.109),(s*.193,-.115,.05),'Shin'+t)
    bone('Hem'+t,(s*.075,0,1.12),(s*.15,0,.43),'Hips')
bpy.ops.object.mode_set(mode='OBJECT')
groups={b.name:mesh.vertex_groups.new(name=b.name) for b in rig.data.bones}
def ramp(x,a,b):
    t=max(0,min(1,(x-a)/(b-a)))
    return t*t*(3-2*t)
def mix(a,b,t):
    return {n:a.get(n,0)*(1-t)+b.get(n,0)*t for n in a.keys()|b.keys()}
def chain(z,bones,limits):
    d={bones[0]:1}
    for n,(a,b) in zip(bones[1:],limits):
        d=mix(d,{n:1},ramp(z,a,b))
    return d
for v in mesh.data.vertices:
    xx,y,z=v.co
    x=abs(xx); t='.L' if xx>0 else '.R'
    trunk=chain(z,['Hips','Spine','Chest','Neck','Head'],[(1.02,1.19),(1.19,1.4),(1.48,1.56),(1.54,1.64)])
    if z>1.5 and y>.09:
        trunk=mix(trunk,{'Tail':1},ramp(y,.09,.145)*ramp(z,1.89,1.77))
    leg=chain(z,['Foot'+t,'Shin'+t,'Thigh'+t,'Hips'],[(.075,.175),(.425,.595),(.83,1.08)])
    skirt=mix({'Hem.R':1},{'Hem.L':1},ramp(xx,-.138,.138))
    skirt=mix(skirt,{'Hips':1},ramp(z,.64,1.12))
    cloth=ramp(z,.41,.54)*ramp(abs(y),.064,.135)
    if z>.43: cloth=max(cloth,ramp(x,.107,.045))
    weights=mix(mix(leg,skirt,cloth),trunk,ramp(z,.91,1.1))
    if .84<z<1.57:
        arm=chain(z,['Hand'+t,'Forearm'+t,'Arm'+t,'Shoulder'+t],[(1.02,1.09),(1.18,1.30),(1.411,1.53)])
        if z<.98 and x>.35:
            digit=min(range(1,5),key=lambda j:abs(x-[0,.401,.427,.449,.47][j]))
            if x<.384:digit=0
            arm=mix(arm,{'Digit'+str(digit)+t:1},ramp(z,.979,.928))
        edge=(.171 if youth else .184)+(1.30-z)*(.453 if youth else .355)
        w=ramp(x,edge-.018,edge+.018) if z<1.31 else ramp(x,.115,.206)*ramp(z,1.56,1.47)
        weights=mix(weights,arm,w)
    top=sorted(weights.items(),key=lambda pair:-pair[1])[:4]
    total=sum(w for n,w in top)
    for n,w in top:
        if w>0:groups[n].add([v.index],w/total,'REPLACE')
mesh.parent=rig
mesh.modifiers.new('Skin','ARMATURE').object=rig
if youth:
    # Authored in rest space, so changes to head pose cannot affect the clothing.
    mesh.shape_key_add(name='Basis')
    for label in ['Student','MoBei','ChiCheng','ChenBo','Twin']:
        shape=mesh.shape_key_add(name=label,from_mix=False)
        for v in shape.data:
            x,y,z=v.co
            skull=ramp(z,1.53,1.65)
            cheeks=skull*ramp(z,1.785,1.675)
            bun=ramp(z,1.79,1.89)*ramp(y,-.04,.05)
            ponytail=skull*ramp(y,.055,.141)
            coat=ramp(z,1.02,.75)*ramp(z,.38,.48)*ramp(abs(y),.08,.15)
            if label=='Student':
                v.co.x *= 1+.118*cheeks
                v.co.z -= .08*bun+.037*coat
                v.co.y -= .095*ponytail
                v.co.x += .064*ponytail
                v.co.z += .036*skull*ramp(x,.08,-.11)*ramp(z,1.735,1.82)
            elif label=='MoBei':
                v.co.z += .058*ramp(z,1.59,1.76)-.108*bun
                v.co.y -= .04*cheeks+.089*ponytail
                v.co.x *= 1-.097*skull
                v.co.x *= 1+.075*ramp(z,1.1,1.39)*ramp(z,1.58,1.48)
            elif label=='ChiCheng':
                v.co.x *= 1+.21*cheeks
                v.co.y -= .073*ponytail
                v.co.z += .039*bun-.022*skull
                v.co.x -= .043*bun
                v.co.x *= 1+.092*coat
            elif label=='ChenBo':
                v.co.x *= 1-.09*cheeks
                v.co.x -= .047*ponytail
                v.co.z -= .062*bun
            else:
                v.co.z -= .025*bun
                v.co.x *= 1+.042*cheeks
        assert max((a.co-b.co).length for a,b in zip(shape.data,mesh.data.vertices))<.17,label
        shape.value=0
# Face landmarks in local rest coordinates. Second UV follows the original
# surface through every head rotation and through each student's head shape.
eye,lip,span={'FangYuan_Youth':(1.740,1.675,.036),
              'AcademyElder':(1.738,1.671,.034),
              'ClanLeader':(1.750,1.688,.032)}[role]
if not youth:mesh.shape_key_add(name='Basis')
faceuv=mesh.data.uv_layers.new(name='FaceRest')
for loop in mesh.data.loops:
    x,y,z=mesh.data.vertices[loop.vertex_index].co
    faceuv.data[loop.index].uv=(.5+x*2.25,1-(z-1.5)*2.) if y<-.026 and z>1.46 else (0,1)
mesh.data.uv_layers.active_index=0
mesh.data.uv_layers[0].active_render=True
for label in ['BrowLift','Resolve','Voice','Smile']:
    shape=mesh.shape_key_add(name=label,from_mix=False)
    shape.value=0
    for v in shape.data:
        x,y,z=v.co
        a=abs(x)
        skin=ramp(-y,.045,.088)*ramp(a,.082,.052)
        if skin==0 or z<1.55 or z>1.839:continue
        brow=skin*ramp(z,eye+.002,eye+.015)*ramp(z,eye+.067,eye+.029)
        lid=skin*ramp(z,eye-.016,eye)*ramp(z,eye+.019,eye+.005)*ramp(a,.011,.021)
        if label=='BrowLift':
            v.co.z+=brow*.013+lid*(z-eye)*.31
        elif label=='Resolve':
            v.co.z+=brow*(ramp(a,.014,.055)*.016-.011)-lid*(z-eye)*.42
            v.co.y-=brow*.003
        elif label=='Voice':
            jaw=skin*ramp(z,lip+.008,lip-.012)*ramp(z,1.555,1.61)
            v.co.z-=jaw*(.015 if youth else .012)
            v.co.y+=jaw*.004
        else:
            grin=skin*ramp(a,.002,.024)*ramp(a,.056,.024)*ramp(abs(z-lip),.042,.009)
            v.co.z+=grin*.009
            v.co.x+=grin*(.003 if x>0 else -.003)
rig.show_in_front=True
rig.animation_data_create()
rest={b.name:b.matrix_local.to_quaternion() for b in rig.data.bones}
def pose(name,x=0,y=0,z=0,offset=None):
    p=rig.pose.bones[name]
    q=rest[name]
    p.rotation_quaternion=q.inverted() @ Euler(tuple(map(radians,(x,y,z)))).to_quaternion() @ q
    p.keyframe_insert('rotation_quaternion',frame=frame)
    if offset is not None:
        p.location=q.inverted() @ Vector(offset)
        p.keyframe_insert('location',frame=frame)

clips={'Idle':90,'Walk':30,'Run':20,'Wade':36,'Resist':44,'Awakening':52,'Turn':40,
       'Guard':24,'Dodge':12,'Hit':15,'Moon':15,'Jab':10,'Cross':10,'Kick':14,'Listen':45}
if youth: clips['Rescue']=90
for name,duration in clips.items():
    act=bpy.data.actions.new(name)
    act.use_fake_user=True
    rig.animation_data.action=act
    speed={'Walk':26,'Run':42,'Wade':21,'Resist':14}.get(name,0)
    for frame in range(duration+1):
        u=frame/duration
        a=2*pi*u
        wave=cos(a); breath=sin(a)
        pulse=sin(pi*u)**2
        punch=sin(pi*min(1,u*1.36))**2
        strain=name=='Resist'
        rush=name=='Run'
        cast=name=='Moon'
        listen=name=='Listen'
        guard=name=='Guard'
        awake=name=='Awakening'
        impact=name=='Hit'
        dodge=name=='Dodge'
        shift=.024*breath if speed else 0
        lift=(.018 if rush else -.038)*breath**2 if speed else .005*breath
        reach=ramp(u,.09,.38)*(1-ramp(u,.73,.98)) if name=='Rescue' else 0
        stoop=reach*(1-ramp(u,.45,.82))
        lift-=.095*stoop
        if dodge:lift-=.26*pulse
        if listen:lift-=.24*pulse
        if guard:lift-=.04
        turn=32*punch if name in ['Jab','Moon'] else -31*punch if name=='Cross' else 0
        lean=14 if rush else 19 if strain else 4 if speed else 0
        if reach:lean=32*stoop
        if awake:lean=-14*sin(a)*pulse
        if guard:lean=9
        if impact:lean=-21*punch
        if listen:lean=45*pulse
        if dodge:lean=36*pulse
        pose('Hips',0,0,turn*.24,(shift,0,lift))
        pose('Spine',lean*.55,3*breath if speed else 0,turn*.38)
        pose('Chest',lean*.45+1.25*breath,0,turn*.38+(-7*wave if speed else 0))
        pose('Neck',-lean*.32)
        pose('Head',-3+breath+12*pulse*awake,0,36*pulse if name=='Turn' else -turn*.58)
        pose('Tail',-3+6*breath+lean*.23,5*wave if speed else 0)
        for s,t in sides:
            swing=s*wave
            raised=max(0,s*breath)
            thigh=speed*swing
            knee=(11+raised*(48 if rush else 28))*bool(speed)
            if name=='Wade':knee+=raised*23
            thigh-=knee*.47
            if name=='Kick' and s==1:thigh=-75*pulse;knee=25*max(0,sin(a))
            if listen or dodge:
                thigh=-54*pulse
                knee=93*pulse
            if reach:thigh=-27*stoop;knee=48*stoop
            if guard:thigh=-16;knee=30
            pose('Thigh'+t,thigh,s*3)
            pose('Shin'+t,knee)
            pose('Foot'+t,-(thigh+knee)*.85)
            pose('Hem'+t,thigh*.71+2*breath,-3*s)
            upper=-3-speed*.62*swing
            outward=18 if youth else 12
            elbow=-13 if not rush else -54
            if strain:elbow=-41
            if awake:outward-=47*pulse;elbow-=24*pulse
            if guard:upper=-39;elbow=-82;outward=12
            if listen:upper=-42*pulse;elbow=-85*pulse
            if dodge:upper=-36*pulse;elbow-=68*pulse
            if reach:
                if s==1:
                    upper=-3-83*reach+38*stoop
                    elbow=-13+8*stoop
                    outward=18+9*reach
                else:upper+=30*stoop
            if impact:outward-=35*punch
            if name in ['Jab','Cross','Moon']:
                if s==(-1 if name in ['Jab','Moon'] else 1):
                    upper=-10-78*punch
                    elbow=-8-49*max(0,1-3*u)
                    outward=18-10*punch
                else:elbow=-54
            pose('Shoulder'+t,0,0,s*turn*.12)
            pose('Arm'+t,upper,s*outward,0)
            pose('Forearm'+t,elbow)
            pose('Hand'+t,0,-s*6,s*(0 if cast else -76))
            for j in range(5):
                pose('Digit'+str(j)+t,-68 if name in ['Jab','Cross','Guard'] else -15-39*reach*(s==1))
    rig.animation_data.action=None
rig.animation_data.action=bpy.data.actions['Idle']
sc.frame_set(0)
sc.frame_start=0;sc.frame_end=90
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art'/(name_out+'Rig.blend')) if not youth else str(root/'art/Academy.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'assets'/(name_out+'.glb')),export_format='GLB',
    export_animation_mode='ACTIONS',export_force_sampling=True,export_frame_range=False,
    export_anim_slide_to_zero=True,export_image_format='AUTO')

if not youth:
    sys.exit(0)
mesh.shape_key_clear()
mesh.data.uv_layers.remove(mesh.data.uv_layers["FaceRest"])
# Bake the idle pose to one shared low-poly surface for background crowds.
sc.frame_set(0)
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active=mesh
mesh.select_set(True)
bpy.ops.object.modifier_apply(modifier='Skin')
mesh.parent=None
mesh.vertex_groups.clear()
mod=mesh.modifiers.new('Background','DECIMATE')
mod.ratio=1600/len(mesh.data.polygons)
mod.use_collapse_triangulate=True
bpy.ops.object.modifier_apply(modifier=mod.name)
mesh.data.validate()
mesh.data.update()
for m in mesh.data.materials:
    for n in m.node_tree.nodes:
        if n.type=='TEX_IMAGE' and n.image and n.image.size[0]>512:
            n.image.scale(512,512)
            n.image.pack()
mesh.name='Classmate'
bpy.ops.export_scene.gltf(filepath=str(root/'assets/Classmate.glb'),use_selection=True,
    export_animations=False,export_format='GLB',export_image_format='AUTO')

