extends StaticBody3D

func _ready() -> void:
	# Enable the GLB's linear COLOR_0 palette on the imported surfaces.
	for item in find_children("*","MeshInstance3D",true,false):
		for i in item.mesh.get_surface_count():
			var mat: StandardMaterial3D = item.mesh.surface_get_material(i)
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = false
			mat.roughness = 0.94
			mat.metallic_specular = 0.12

