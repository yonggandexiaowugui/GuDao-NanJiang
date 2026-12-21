"""Run in a fresh Blender background process with --factory-startup."""
from pathlib import Path
import bpy, math, random
from mathutils import Vector as V
from math import sin, cos, pi

assert bpy.app.background and not bpy.data.filepath
bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
random.seed(72)
verts, faces, colors, lights = [], [], [], []
wood, dark, trim, leaf, gold = '75412b','38272b','b9723b','346757','e6af59'
def part(v,f,c,lit=False):
    k=len(verts)
    verts.extend(v)
    faces.extend([tuple(k+i for i in face) for face in f])
    colors.extend([tuple(bytes.fromhex(c))]*len(f))
    lights.extend([int(lit)]*len(f))

def beam(a,b,r,c=wood,n=4,d=None,lit=False):
    a,b=V(a),V(b)
    u=(b-a).normalized()
    x=u.cross(V((0,0,1)) if abs(u.z)<.95 else V((0,1,0))).normalized()
    y=u.cross(x)
    ring=[]
    for i in range(n):
        q=(i+0.5)*2*pi/n
        factor=math.sqrt(2) if n==4 else 1
        ring.append(factor*(x*cos(q)*r+y*sin(q)*(r if d is None else d)))
    part([p+t for p in (a,b) for t in ring],
         [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]+[tuple(reversed(range(n))),tuple(range(n,n*2))],c,lit)

def box(x,y,z,w,l,h,c,lit=False):
    beam((x,y,z-h/2),(x,y,z+h/2),w/2,c,d=l/2,lit=lit)
def post(x,y,z,h,r,c=wood,n=8):
    beam((x,y,z),(x,y,z+h),r,c,n)

# Floor datum is at ground level. Front faces -Y in Blender.
for x in (-3,-1,1,3):
    for y in (-2.25,-1.28,1.75):
        post(x,y,0,.32,.235,'67635a')
        post(x,y,.28,1.46,.141,dark)
        for z in (.42,1.42):
            post(x,y,z,.082,.158,trim)
        if abs(x)==3:
            for s in [-1,1]:
                beam((x,y,.6),(x-.63*s,y,1.53),.064,wood)
for z,c in [(1.51,dark),(1.69,trim)]:
    box(0,-.23,z,6.67,4.76,.16,c)
for i in range(24):
    box(-3.22+i*.28,-1.95,1.79,.267,1.36,.056,random.choice([wood,trim,'945537']))
# Bamboo cladding with irregular nodes.
for face in range(4):
    side=face%2
    count=18 if side else 36
    for i in range(count):
        p=(i-(count-1)/2)*.167
        x,y=[(p,-1.26),(2.94,p+.22),(p,1.75),(-2.94,p+.22)][face]
        post(x,y,1.76,2.84,.101,random.choice([leaf,'427b5e','517d55','56855f']),6)
        if i%2==0:
            post(x,y,random.uniform(2,4.3), .041,.109,'83a263',6)
for x in (-3,-1,1,3):
    for y in (-2.34,-1.35,1.8):
        post(x,y,1.77,2.86,.106,dark)
        for z in (1.83,3.96,4.34):
            post(x,y,z,.091,.126,trim)
    for s in [-1,1]:
        beam((x,-2.34,3.72),(x+s*.65,-2.34,4.42),.065,wood)
for y in (-2.34,1.86):
    box(0,y,4.47,6.92,.22,.22,dark)
    box(0,y,4.32,6.84,.145,.065,gold)
for x in (-3,3):
    box(x,-.26,4.41,.19,5.26,.24,wood)
    box(x,-.26,1.66,.19,5.03,.18,dark)

def window(x,y,side=False):
    def bar(u,z,w,h,c,depth=0,lit=False):
        if side:
            box(x+math.copysign(depth,x),y+u,z,.06,w,h,c,lit)
        else:
            box(x+u,y-depth,z,w,.06,h,c,lit)
    bar(0,3.18,1.52,1.49,dark)
    bar(0,3.18,1.34,1.29,'ffad46',.044,True)
    for i in range(-3,4):
        bar(.219*i,3.18,.042,1.34,wood,.092)
    for z in (2.5,2.76,3.6,3.86):
        bar(0,z,1.49,.066,trim,.102)
    bar(0,2.39,1.72,.115,dark,.144)
for s in (-1,1):
    window(s*2,-1.37)
    window(s*3.06,.2,True)
    box(s*.39,-1.4,2.95,.77,.12,2.36,wood)
    for i in range(4):
        box(s*(.1+i*.18),-1.48,2.96,.023,.04,2.29,dark)
    for z in (2.04,3.34,3.98):
        box(s*.39,-1.51,z,.77,.052,.095,trim)
    box(s*.1,-1.55,2.91,.055,.07,.21,gold)
    for z in (2.03,2.64):
        box(s*2,-2.37,z,2,.11,.095,wood)
        box(s*3,-1.85,z,.11,1.02,.095,wood)
    for j in range(8):
        post(s*(1.15+j*.24),-2.37,2,.66,.034,trim,6)
    for y in (-2.08,-1.82,-1.56):
        post(s*3,y,2,.66,.035,trim,6)
    for x in [s*2.64]:
        post(x,-2.5,3.96,.56,.023,dark)
        beam((x,-2.5,3.45),(x,-2.5,3.94),.208,'ff6827',10,lit=True)
        for z in (3.4,3.94):
            post(x,-2.5,z,.065,.173,gold)
        post(x,-2.5,3.13,.27,.038,'b23118')
    beam((s*.84,-4.88,.07),(s*.84,-2.5,1.66),.09,dark)
    beam((s*.87,-4.83,.96),(s*.87,-2.48,2.61),.06,trim,8)
    for i in [0,4,8]:
        post(s*.87,-4.83+i*.29,.16+i*.2,.86,.055,wood)
for i in range(9):
    box(0,-4.88+i*.274,.14+i*.203,1.89,.32,.12,trim if i%2 else '995c34')

# Swept gables, layered tile courses and carved ridge caps.
def roof(x,t,s):
    return V((x,-.22+s*t*3.03,6.52-3.24*t+1.05*t*t+(.22+.44*t)*(abs(x)/4)**5))
for s in [-1,1]:
    for j in range(9):
        for i in range(8):
            a,b=i-4,i-3
            u,v=j/9,(j+1)/9+.018
            p=[roof(a,u,s),roof(b,u,s),roof(b,v,s),roof(a,v,s)]
            if s<0:p.reverse()
            part(p+[q-V((0,0,.11)) for q in p],[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],random.choice(['224848','244e50','315954','26494b']))
    for x in range(-12,13):
        for j in range(4):
            beam(roof(x/3,j/4,s),roof(x/3,(j+1)/4,s),.038,'417269',4)
    for i in range(16):
        beam(roof(i*.5-4,1,s),roof(i*.5-3.5,1,s),.108,dark)
        if s>0:beam(roof(i*.5-4,0,s),roof(i*.5-3.5,0,s),.125,leaf,8)
    for j in range(9):
        for k in [-1,1]:
            beam(roof(s*4,j/9,k),roof(s*4,(j+1)/9,k),.098,trim)
    for i in range(-11,12):
        y=i*.198
        h=roof(s*3,abs(y)/3.03,1).z-4.5
        box(s*3,y-.22,4.47+h/2,.16,.199,h,wood if i%2 else dark)
    beam((s*3.79,-.22,6.64),(s*4.27,-.22,7.05),.117,gold,8)

mesh=bpy.data.meshes.new("GuYue_Bamboo")
mesh.from_pydata(verts,[],faces)
mesh.update()
obj=bpy.data.objects.new("GuYue_Bamboo",mesh)
bpy.context.collection.objects.link(obj)
attr=mesh.color_attributes.new(name='Color',type='BYTE_COLOR',domain='POINT')
for i,c in enumerate(colors):
    for idx in faces[i]:
        attr.data[idx].color_srgb=tuple(x/255 for x in c)+(1.,)
for i in (0,1):
    mat=bpy.data.materials.new(['Bamboo','Lamp'][i])
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    bsdf=nodes.get('Principled BSDF')
    vc=nodes.new('ShaderNodeVertexColor')
    vc.layer_name='Color'
    mat.node_tree.links.new(vc.outputs['Color'],bsdf.inputs['Base Color'])
    if i:
        bsdf.inputs['Emission Color'].default_value=(1,.28,.034,1)
        bsdf.inputs['Emission Strength'].default_value=.84
    mesh.materials.append(mat)
for p,m in zip(mesh.polygons,lights):p.material_index=m
mesh.calc_loop_triangles()
print('TRIANGLES',len(mesh.loop_triangles))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/GuYue_Bamboo.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'assets/GuYue_Bamboo.glb'),export_format='GLB',export_vertex_color='MATERIAL')

