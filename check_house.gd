extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://scenes/HousePreview.tscn").instantiate()
	root.add_child(scene)
	await physics_frame
	await physics_frame
	var mesh = scene.get_node("House").find_children("*","MeshInstance3D",true,false)[0]
	print(mesh.get_aabb(), " surfaces ",mesh.mesh.get_surface_count())
	if not mesh.mesh.surface_get_material(0).vertex_color_use_as_albedo or mesh.mesh.get_surface_count()!=2:
		push_error("Missing house palette")
		quit(1)
		return
	var world = scene.get_world_3d().direct_space_state
	for z in [5.0,4.0,3.0,2.15]:
		var hit = world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,4,z),Vector3(0,-1,z)))
		if hit.is_empty() or absf(hit.position.y-minf(1.8,0.96+(3.9-z)*0.687))>0.08:
			push_error("Stairs collision at "+str(z))
			quit(1)
			return
	if DisplayServer.get_name()!="headless":
		for tag in ["day","night"]:
			await RenderingServer.frame_post_draw
			var path := ProjectSettings.globalize_path("res://").path_join("../.screenshots/house-"+tag+".png")
			root.get_texture().get_image().save_png(path)
			scene.dusk = true
			scene.yaw = -0.36
			scene.light()
			scene.orbit()
	print("PASS bamboo house")
	quit()

