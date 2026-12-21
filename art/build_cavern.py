"""Limestone shell around the underground river. Blender Z up, Godot forward -Z."""
from pathlib import Path
from math import cos, sin, tau
from random import Random
import bpy

assert bpy.app.background and not bpy.data.filepath
bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
rng = Random(5407)
rand = rng.uniform
vertices, faces, colors = [], [], []

# Stacked, fluted rings. Deep clefts stay dark, outcrops catch reflected blue.
def limestone(x, y, base, height, width, depth, profile, sides=9, value=1):
    start = len(vertices)
    tilt = rand(-.18,.18) * min(abs(height),width*3)
    grooves = [rand(.68,1.28) for _ in range(sides)]
    rot = rand(0,tau)
    for k,(f,r) in enumerate(profile):
        for j in range(sides):
            a = rot+tau*j/sides+rand(-.09,.09)
            d = r*grooves[j]*rand(.88,1.13)
            px = x+cos(a)*width*d+tilt*f
            py = y+sin(a)*depth*d
            z = base+height*(f+rand(-.026,.026))
            vertices.append((px,py,z))
            river = max(0,1-abs(py-6)/7)
            bounce = max(0,1-abs(z-1.4)/6)
            gleam = value*rand(.86,1.1)*(.3+.62*grooves[j])*(.45+.52*r)
            b = bounce*(.38+.9*river)
            colors.append((gleam*(.009+.013*b),gleam*(.019+.094*b),gleam*(.052+.131*b),1))
            if k:
                n = start+k*sides+j
                m = start+k*sides+(j+1)%sides
                quad = (n-sides,m-sides,m,n)
                faces.append(quad if height>0 else quad[::-1])

wall = [(0,1),(.24,.89),(.41,.72),(.53,.83),(.74,.76),(1,1.25)]
point = [(0,1),(.17,.82),(.48,.46),(.73,.32),(.94,.105),(1,.008)]
rock = [(0,1),(.46,.95),(.88,.56),(1,.01)]
for side in (-1,1):
    for i in range(34):
        y = i*1.55-8
        x = side*rand(10.4,11.6)
        limestone(x,y,-1,12,3.25,2.6,wall,12,.65)
        # Leave lateral openings for the river.
        if 1.4<y<10.6:
            continue
        for j in range(3):
            u = side*rand(7.3,9.4)
            limestone(u,y+rand(-1,1),-.42,rand(1,7.9),rand(.52,1.38),1.1,point,8,rand(.65,1.5))
            limestone(u,y+rand(-1,1),-.25,rand(.52,1.48),1.04,1.2,rock,7,1.4)
for end in (-9,42):
    for i in range(-8,9):
        limestone(i*1.5,end,-1,12,2.85,2.75,wall,10,.75)
        for j in range(4):
            x,y = i*1.5+rand(-.8,.8),end+rand(-4,-2)
            limestone(x,y,-.34,rand(1.2,7.8),rand(.45,1.3),1,point,8,rand(.6,1.55))
            limestone(x,y-.92,-.2,rand(.39,1.4),1,.94,rock,8,1.5)
for i in range(67):
    x,y = rand(-10,10),rand(-6,42)
    h = rand(1.3,4.4)+max(0,abs(x)-5)*.43
    limestone(x,y,10.3,-h,2.6,2.2,point,9,.67)
    for j in range(3):
        limestone(x+rand(-1.3,1.3),y+rand(-1.3,1.3),9.8,-h*rand(.8,1.19),rand(.21,.76),.62,point,7,1.12)

mesh = bpy.data.meshes.new("RiverGrotto")
mesh.from_pydata(vertices,[],faces)
attr = mesh.color_attributes.new(name="Color",type="FLOAT_COLOR",domain="POINT")
for v,c in zip(attr.data,colors):
    v.color = c
obj = bpy.data.objects.new("RiverGrotto",mesh)
bpy.context.collection.objects.link(obj)
mat = bpy.data.materials.new("Limestone")
mat.use_nodes = True
nodes = mat.node_tree
color = nodes.nodes.new("ShaderNodeVertexColor")
color.layer_name = "Color"
nodes.links.new(color.outputs[0],nodes.nodes.get("Principled BSDF").inputs["Base Color"])
mesh.materials.append(mat)
mesh.calc_loop_triangles()
print("TRIANGLES",len(mesh.loop_triangles))
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root/"art/RiverGrotto.blend"))
bpy.ops.export_scene.gltf(filepath=str(root/"assets/RiverGrotto.glb"),export_format="GLB",export_vertex_color="MATERIAL",export_normals=False)
