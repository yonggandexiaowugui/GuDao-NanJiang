extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	for side in [-1,1]:
		var level = load("res://scenes/whitebox.tscn").instantiate()
		root.add_child(level)
		await physics_frame
		await physics_frame
		var ui = level.controls
		if level.boom >= ui.distance:
			print('Camera failed to retract at school')
			quit(1)
			return
		var path = [Vector2(0,-10),Vector2(0,-22),Vector2(side*8,-22),Vector2(side*8,-36),Vector2(side*8,-54),Vector2(0,-54),Vector2(0,-67)]
		if side==1:
			path.insert(3,Vector2(9,-32))
			path.insert(5,Vector2(7,-43))
		var back = path.duplicate()
		back.reverse()
		back.append(Vector2.ZERO)
		for target in path+back:
			for frame in 300:
				var pos = level.hero.position
				var diff = target-Vector2(pos.x,pos.z)
				if diff.length()<0.28: break
				ui.stick = diff.limit_length()
				await physics_frame
			var here = level.hero.position
			if target.distance_to(Vector2(here.x,here.z))>0.35:
				print("Blocked ",target,here)
				quit(1)
				return
			if DisplayServer.get_name()!="headless" and target==Vector2(0,-10) and level.stage==1:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://whitebox.png")
		print(level.path_name, " stage ",level.stage," time ",level.elapsed)
		if level.stage!=4:
			quit(1)
			return
		level.queue_free()
		await process_frame
	quit()

