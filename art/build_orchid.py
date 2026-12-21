"""Run with blender -b --factory-startup -P art/build_orchid.py."""
from pathlib import Path
from math import cos, sin, tau
import bpy

assert bpy.app.background and not bpy.data.filepath
bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
verts, faces, colors = [], [], []

def point(a, r, w, z, rgb):
    verts.append((r*cos(a)-w*sin(a), r*sin(a)+w*cos(a), z))
    colors.append((*rgb,1))
    return len(verts)-1

def ribbon(angle, rows):
    prev = None
    for r,w,z,d,c in rows:
        k = point(angle,r,w-d,z,c)
        point(angle,r,w+d,z,c)
        if prev is not None:
            faces.append((prev,k,k+1,prev+1))
        prev = k

for j in range(3):
    a = tau*j/3
    ribbon(a,[(0,0,.035,.005,(.01,.06,.08)),(.06,0,.19,.042,(.02,.27,.28)),
              (.14,.02,.26,.028,(.06,.5,.42)),(.22,.035,.29,0,(.14,.64,.6))])
    ribbon(a+.6,[(0,0,.43,.009,(.12,.29,.72)),(.05,.035,.447,.038,(.32,.58,1)),
                 (.115,.052,.49,.052,(.66,.77,1)),(.178,.031,.54,.027,(1,.69,.92)),
                 (.19,-.048,.586,0,(1,.9,1))])
for j in range(3):
    a = tau*j/3
    ribbon(a,[(0,0,0,.009,(.02,.19,.2)),(0,0,.45,.009,(.33,.93,.74))])
top = point(0,0,0,.528,(1,1,.94))
bottom = point(0,0,0,.424,(1,.56,.19))
for j in range(6):
    k = point(j*tau/6,.047,0,.479,(1,.92,.59))
    n = bottom+1+(j+1)%6
    faces.extend([(top,k,n),(bottom,n,k)])
mesh = bpy.data.meshes.new("MoonOrchid")
mesh.from_pydata(verts,[],faces)
attr = mesh.color_attributes.new(name="Color",type="FLOAT_COLOR",domain="POINT")
for v,c in zip(attr.data,colors):
    v.color = c
obj = bpy.data.objects.new("MoonOrchid",mesh)
bpy.context.collection.objects.link(obj)
mat = bpy.data.materials.new("Jade")
mat.use_nodes = True
nodes = mat.node_tree
color = nodes.nodes.new("ShaderNodeVertexColor")
color.layer_name = "Color"
nodes.links.new(color.outputs[0],nodes.nodes.get("Principled BSDF").inputs["Base Color"])
mesh.materials.append(mat)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root/"art/MoonOrchid.blend"))
bpy.ops.export_scene.gltf(filepath=str(root/"assets/MoonOrchid.glb"),export_format="GLB",export_vertex_color="MATERIAL")
