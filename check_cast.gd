extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func capture(tag: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 3:
		await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://").path_join("../.screenshots/")
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("rain-cast-"+tag+".png")
	if root.get_texture().get_image().save_png(path)!=OK:
		quit(1)

func run() -> void:
	var view = preload("res://scenes/cast_preview.tscn").instantiate()
	root.add_child(view)
	await process_frame
	view.paused = true
	await capture("lineup")
	for i in view.cast.size():
		var actor = view.cast[i]
		if not actor.body.skin or actor.animator.get_animation_list().size()<15:
			push_error("Missing rig or animation on "+str(actor.identity))
			quit(1)
			return
		view.index = i
		view.layout()
		for k in view.CLIPS.size():
			view.action = k
			view.time = actor.animator.get_animation(view.CLIPS[k]).length*.42
			view._process(0)
			if actor.current!=view.CLIPS[k]:
				quit(1)
				return
		if i<6:
			if actor.body.get_blend_shape_count()!=9:
				push_error("Missing classmate shapes")
				quit(1)
				return
			for j in 5:
				var wanted: bool = actor.SHAPES.get(actor.identity,"")==actor.body.mesh.get_blend_shape_name(j)
				if not is_equal_approx(actor.body.get_blend_shape_value(j),1.0 if wanted else 0.0):
					push_error("Wrong shape for "+str(actor.identity))
					quit(1)
					return
		elif actor.body.mesh==view.cast[0].body.mesh or (i==7 and actor.body.mesh==view.cast[6].body.mesh):
			push_error("Adult placeholder left in cast")
			quit(1)
			return
		if i in [0,3,4,6,7]:
			view.action = 0
			view.time = .6
			view.layout()
			await capture(actor.identity)
	view.index = 0
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	view._input(tab)
	if view.expression!=0:
		quit(1)
		return
	for j in view.MOODS.size():
		view.expression = j
		view.time = .57
		view.layout()
		view._process(0)
		if j==3:
			await capture("smile")
		if j==7 and view.cast[0].feeling.z<=0:
			push_error("Dialogue did not drive the jaw")
			quit(1)
			return
	view.queue_free()
	await process_frame
	print("PASS cast, skins and 120 clip selections")
	quit(0)

