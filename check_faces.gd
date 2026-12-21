extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var view = preload("res://scenes/cast_preview.tscn").instantiate()
	root.add_child(view)
	await process_frame
	view.set_process(false)
	view.canvas.hide()
	view.camera.position = Vector3(0,1.69,3)
	view.camera.rotation = Vector3.ZERO
	view.camera.size = .38
	for i in view.cast.size():
		var actor = view.cast[i]
		actor.visible = i in [0,6,7]
		actor.skeleton.show_rest_only = true
		actor.position = Vector3(([-1,0,1][[0,6,7].find(i)])*.32,0,0)
		actor.scale = Vector3.ONE
		actor.rotation.y = PI
	for mood in ["base","blink","dialogue","reactions"]:
		for i in [0,6,7]:
			var actor = view.cast[i]
			if actor.muscles.has(-1):
				push_error("Missing facial shape keys")
				quit(1)
				return
			match mood:
				"base": actor.express(Vector4.ZERO,0.)
				"blink": actor.express(Vector4.ZERO,1.)
				"dialogue": actor.express(Vector4(.46,0.,.92,0.),0.)
				"reactions": actor.emote(1.6,{0:"smile",6:"startled",7:"resolute"}[i])
		await capture(mood)
	print("PASS expressions on all three base meshes")
	view.queue_free()
	await process_frame
	quit(0)

func capture(tag: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 3:
		await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://").path_join("../.screenshots/rain-face-"+tag+".png")
	if root.get_texture().get_image().save_png(path)!=OK:
		quit(1)
