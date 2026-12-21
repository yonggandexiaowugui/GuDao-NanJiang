"""Blender background import. One skinned grey stone monkey base for both variants."""
from pathlib import Path
import bpy
from mathutils import Vector

assert bpy.app.background and not bpy.data.filepath
bpy.ops.wm.read_factory_settings(use_empty=True)
art = Path(__file__).resolve().parent
bpy.ops.import_scene.gltf(filepath=str(art/'cc0/monkey.glb'),merge_vertices=True)
mesh, = [o for o in bpy.context.scene.objects if o.type=='MESH']
bpy.context.view_layer.objects.active = mesh
mesh.select_set(True)
mesh.name = 'Macaque'
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=.00002)
bpy.ops.object.mode_set(mode='OBJECT')
mod=mesh.modifiers.new('Mobile','DECIMATE')
mod.ratio=3800/len(mesh.data.polygons)
mod.use_collapse_triangulate=True
bpy.ops.object.modifier_apply(modifier=mod.name)
mesh.data.validate()
mesh.data.calc_loop_triangles()
print('Triangles',len(mesh.data.loop_triangles))
assert len(mesh.data.loop_triangles)<5200
bpy.ops.object.shade_smooth()
old=mesh.data.materials[0]
bsdf=next(n for n in old.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
img=bsdf.inputs['Base Color'].links[0].from_node.image
img.scale(512,512)
img.file_format='PNG'
img.name='MacaqueCoat'
img.pack()
mat=bpy.data.materials.new('StoneCoat')
if not mat.node_tree:
    mat.use_nodes=True
nodes=mat.node_tree.nodes
tex=nodes.new('ShaderNodeTexImage')
tex.image=img
bsdf=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
mat.node_tree.links.new(tex.outputs['Color'],bsdf.inputs['Base Color'])
mesh.data.materials[0]=mat
# Coordinates in the source GLB: front +Z, Y up. Recenter on the hips.
def place(x,y,z):
    return Vector((x*.62,(.34-z)*.58,(y+.948)*.58))
rig=bpy.data.armatures.new('StoneRig')
arm=bpy.data.objects.new('MacaqueRig',rig)
bpy.context.collection.objects.link(arm)
mesh.parent=arm
bpy.context.view_layer.objects.active=arm
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
def bone(name,xyz,parent=None):
    b=rig.edit_bones.new(name)
    b.head=place(*xyz)
    b.tail=b.head+Vector((0,0,.09))
    if parent: b.parent=rig.edit_bones[parent]
bone('Pelvis',(0,-.58,.19))
bone('Back',(0,-.42,.24),'Pelvis')
bone('Skull',(0,.33,.44),'Back')
bone('TailBase',(0,-.63,-.06),'Pelvis')
bone('TailEnd',(0,-.25,-.76),'TailBase')
for d,s in ((-1,'L'),(1,'R')):
    bone('Shoulder'+s,(.29*d,.28,.37),'Back')
    bone('Wrist'+s,(.36*d,-.21,.56),'Shoulder'+s)
    bone('Haunch'+s,(.2*d,-.54,.22),'Pelvis')
    bone('Paw'+s,(.23*d,-.76,.43),'Haunch'+s)
bpy.ops.object.mode_set(mode='OBJECT')
groups={b.name:mesh.vertex_groups.new(name=b.name) for b in rig.bones}
def ramp(a,b,x):
    t=min(1.,max(0.,(x-a)/(b-a)))
    return t*t*(3.-2.*t)
# Preserve face coordinates in UV2 so eye highlights follow the skull.
coords=[]
weights_by_vertex=[]
for v in mesh.data.vertices:
    x,z,y=v.co
    z=-z
    coords.append((.5+x, min(1.,max(0.,y))))
    v.co=place(x,y,z)
    side='R' if x>0 else 'L'
    ax=abs(x)
    weights={}
    left=1.
    def assign(name,w):
        global left
        weights[name]=w*left
        left-=weights[name]
    tail=ramp(.015,-.19,z)*ramp(-.18,-.48,y)
    tail=max(tail,ramp(-.23,-.34,z))
    assign('TailEnd',tail*ramp(-.5,-.04,y))
    assign('TailBase',tail)
    assign('Skull',ramp(.21,.45,y)*max(ramp(.38,.6,z),ramp(.39,.56,y)))
    fore=max(ramp(.235,.36,ax)*ramp(.22,.4,z),ramp(.54,.71,z)*ramp(.065,.15,ax))
    fore*=ramp(.45,.19,y)*ramp(-.91,-.72,y)
    if z>.64 and y<-.62: fore=max(fore,ramp(.08,.2,ax))
    assign('Wrist'+side,fore*ramp(-.11,-.38,y))
    assign('Shoulder'+side,fore)
    leg=ramp(-.24,-.54,y)*ramp(-.1,.25,z)
    assign('Paw'+side,leg*ramp(-.65,-.84,y))
    assign('Haunch'+side,leg)
    assign('Back',ramp(-.65,.0,y))
    assign('Pelvis',1.)
    weights_by_vertex.append([weights.get(name,0.) for name in groups])
# The source is one connected surface, including where the hands meet the knees.
# Diffuse influence along edges before restricting to four skin weights per vertex.
links=[set() for _ in coords]
for e in mesh.data.edges:
    a,b=e.vertices
    links[a].add(b)
    links[b].add(a)
for _ in range(10):
    out=[]
    for idx,neighbors in enumerate(links):
        old=weights_by_vertex[idx]
        if neighbors:
            values=zip(*(weights_by_vertex[i] for i in neighbors))
            out.append([.32*own+.68*sum(seq)/len(neighbors) for own,seq in zip(old,values)])
        else:
            out.append(old)
    weights_by_vertex=out
names=list(groups)
for idx,values in enumerate(weights_by_vertex):
    top=sorted(zip(names,values),key=lambda pair:-pair[1])[:4]
    total=sum(w for _,w in top)
    for name,w in top:
        if w>0: groups[name].add([idx],w/total,'REPLACE')
uv=mesh.data.uv_layers.new(name='Landmarks')
for face in mesh.data.polygons:
    front=face.center.y<-.19 and face.center.z>.68
    for i in face.loop_indices:
        uv.data[i].uv=coords[mesh.data.loops[i].vertex_index] if front else (0.,0.)
mesh.data.uv_layers.active_index=0
mesh.data.uv_layers[0].active_render=True
mod=mesh.modifiers.new('Skeleton','ARMATURE')
mod.object=arm
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(art/'StoneMacaque.blend'))
bpy.ops.export_scene.gltf(filepath=str(art.parent/'assets/StoneMacaque.glb'),
    export_format='GLB',export_image_format='AUTO',export_animations=False)

