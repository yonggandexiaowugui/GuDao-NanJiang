"""Build Godot's static, reduced mesh from the uncompressed Hi3D export.
Run in a fresh Blender process with -b --factory-startup -P art/prepare_fangyuan.py.
"""
from pathlib import Path
import bpy, sys
from mathutils import Vector

assert bpy.app.background and not bpy.data.filepath
bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
role = sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'FangYuan_Youth'
assert role in ('FangYuan_Youth','AcademyElder','ClanLeader','GuYue_Hall')
hall = role == 'GuYue_Hall'
src = root / 'art' / (role+'_source.glb')
if hall:
    src = Path(sys.argv[sys.argv.index('--')+2]).resolve(strict=True)
dst = root / 'assets' / (role+'.glb')
bpy.ops.import_scene.gltf(filepath=str(src), merge_vertices=True)
obj, = [o for o in bpy.context.scene.objects if o.type == 'MESH']
bpy.context.view_layer.objects.active = obj
bpy.ops.object.select_all(action='DESELECT')
obj.select_set(True)
world = obj.matrix_world.copy()
obj.parent = None
obj.matrix_world = world
obj.name = obj.data.name = role
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bounds = [Vector(co) for co in obj.bound_box]
floor = min(v.z for v in bounds)
height = max(v.z for v in bounds)-floor
assert height > 0.9 and obj.data.uv_layers and obj.data.materials
if hall:
    # The high-poly hall has thousands of tiny holes in the railings and eaves.
    # Create a sealed, reduced mesh and transfer colour by baking the original.
    high = obj
    high.name = 'High'
    obj = high.copy()
    obj.data = high.data.copy()
    bpy.context.collection.objects.link(obj)
    obj.name = role
    bpy.context.view_layer.objects.active = obj
    high.select_set(False)
    obj.select_set(True)
    obj.data.materials.clear()
    obj.data.remesh_voxel_size = height/165
    obj.data.use_remesh_preserve_volume = False
    bpy.ops.object.voxel_remesh()
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.object.mode_set(mode='OBJECT')
    mod = obj.modifiers.new('Mobile architecture', 'DECIMATE')
    mod.ratio = min(1.0, 13500 / len(obj.data.polygons))
else:
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=0.000001)
    bpy.ops.object.mode_set(mode='OBJECT')
    # Bias simplification towards retaining the silhouette of the face and fingers.
    group = obj.vertex_groups.new(name='Preserve')
    detail = [v.index for v in obj.data.vertices if (v.co.z-floor)/height>.83 or abs(v.co.x)>.19*height]
    group.add(detail,0.18,'REPLACE')
    mod = obj.modifiers.new('Mobile budget','DECIMATE')
    mod.ratio = min(1.0,(24500 if role=='FangYuan_Youth' else 15500)/len(obj.data.polygons))
    mod.vertex_group = group.name
    mod.invert_vertex_group = True
    mod.vertex_group_factor = 0.005
mod.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier=mod.name)
if hall:
    obj.data.validate()
    obj.data.update()
    assert len(obj.data.polygons)<15000,len(obj.data.polygons)
    print('Wrapping',len(obj.data.polygons),flush=True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.13, island_margin=.003, margin_method='ADD')
    bpy.ops.object.mode_set(mode='OBJECT')
    surface = bpy.data.materials.new('HallPaint')
    if not surface.node_tree:
        surface.use_nodes=True
    obj.data.materials.append(surface)
    atlas = bpy.data.images.new('HallPaint',width=1024,height=1024,alpha=False)
    atlas.generated_color=(.12,.07,.05,1.)
    tree = surface.node_tree
    paint = tree.nodes.new('ShaderNodeTexImage')
    paint.image=atlas
    tree.nodes.active=paint
    paint.select=True
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.samples=1
    scene.cycles.use_denoising=False
    high.select_set(True)
    bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, use_selected_to_active=True,
                        cage_extrusion=.008*height, max_ray_distance=.036*height, margin=3,
                        use_clear=False, margin_type='EXTEND')
    bsdf = next(n for n in tree.nodes if n.type=='BSDF_PRINCIPLED')
    tree.links.new(paint.outputs['Color'],bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value=.86
    atlas.pack()
    bpy.data.objects.remove(high,do_unlink=True)
    bpy.ops.outliner.orphans_purge(do_recursive=True)
obj.vertex_groups.clear()
obj.data.validate(verbose=True)
obj.data.update()
bpy.ops.object.shade_smooth()
obj.location.z = -min(v.co.z for v in obj.data.vertices)
if hall:
    obj.location.x = -(min(v.co.x for v in obj.data.vertices)+max(v.co.x for v in obj.data.vertices))*.5
    obj.location.y = -(min(v.co.y for v in obj.data.vertices)+max(v.co.y for v in obj.data.vertices))*.5
obj.scale = ((18. if hall else 1.94)/height,)*3
obj.location.x *= obj.scale.x
obj.location.y *= obj.scale.y
obj.location.z *= obj.scale.z
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
for mat in obj.data.materials:
    for node in mat.node_tree.nodes:
        if node.type=='TEX_IMAGE' and node.image:
            image = node.image
            limit = 2048 if not hall and image.colorspace_settings.name=='sRGB' else 1024
            if max(image.size)>limit:
                image.scale(limit,limit)
                image.file_format = 'PNG'
                image.pack()
            print('Texture', image.name, list(image.size))
obj.data.calc_loop_triangles()
print('TRIANGLES',len(obj.data.loop_triangles))
assert obj.data.uv_layers and 0<len(obj.data.loop_triangles)<30000
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art'/(role+'.blend')))
if hall:
    assert len(obj.material_slots)==1
    # Keep the full bake in the blend, reduce only the GLB payload.
    atlas.scale(832,832)
    atlas.file_format='PNG'
    atlas.pack()
    print('Dimensions',list(obj.dimensions))
    bpy.ops.export_scene.gltf(filepath=str(dst), export_format='GLB',use_selection=True,
                              export_image_format='AUTO')
elif role=='FangYuan_Youth':
    bpy.ops.export_scene.gltf(filepath=str(dst),export_format='GLB',use_selection=True,
                          export_image_format='AUTO')
