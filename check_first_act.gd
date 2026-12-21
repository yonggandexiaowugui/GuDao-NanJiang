extends "res://check_chapter.gd"

func screen(clip: String) -> void:
	check(game.film!=null and game.film.clip==clip and ui.page=="film","Expected "+clip)
	if failed:
		return
	var lens: Camera3D = game.film.lens
	var before: String = FileAccess.get_file_as_string(slot)
	var hero: Vector3 = game.hero.position
	check(lens.current,"Movie camera inactive")
	var index := -1
	var captured := false
	for frame in 4100:
		if game.film==null:
			break
		if game.film.lane:
			ui.stick = Vector2.UP
			if game.film.lane.ready_at_hall():
				key(KEY_E)
			await physics_frame
			continue
		if index!=game.film.index:
			index = game.film.index
			captured = false
		if game.film.age>1.62 and not captured:
			captured = true
			await shoot("take-"+clip+str(index))
		if frame==21:
			game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			var old: float = game.film.age
			for i in 18:
				await physics_frame
			check(game.film.paused and old==game.film.age,"Focus loss failed to pause")
			touch(game.film.pause_rect().get_center())
			check(not game.film.paused,"Pause button")
		if frame==64:
			key(KEY_J)
			key(KEY_Q)
			check(game.hero.position==hero and before==FileAccess.get_file_as_string(slot),"Gameplay leaked through film")
		await physics_frame
	check(game.film==null and game.camera.current and ui.page=="","Bad movie transition "+clip)
	print("PASS ",clip," playback, focus, input, camera and checkpoint")

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	slot = file_base+"first-act-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	await start()
	await select_option("create",0)
	await screen("rain")
	check(game.stage==game.Step.FLOWERS and game.ceremony.steps==0,"Prologue skipped ceremony")
	await start()
	await select_option("resume",0)
	check(game.film==null and game.ceremony.steps==0,"Replayed prologue on resume")
	# The ceremony and route itself are walked in check_chapter.
	game.main = "moon"
	game.essence = 64
	game.end_ceremony()
	game.hero.position = Vector3(0,0,-10)
	game.interact = "查看"
	game.action("use")
	await screen("wine")
	check(game.guide.position.distance_to(game.hero.position)<5.0,"Wine guide too far")
	check(game.moonlit,"Missing moonlight after wine")
	await shoot("take-guide")
	check(game.route==-1 and game.stage==game.Step.TRAIL and game.stones==5,"Wrong route or double charge")
	await start()
	await select_option("resume",0)
	check(game.stage==game.Step.TRAIL and game.film==null and game.moonlit,"Wrong wine checkpoint")
	game.enter(game.Step.CAVE)
	game.interact = "查看"
	game.action("use")
	await screen("echo")
	check(game.stage==game.Step.HOME and not game.moonlit and game.inventory.keys()==["moon"],"Cave item leaked")
	await start()
	await select_option("resume",0)
	check(game.stage==game.Step.HOME and game.film==null,"Wrong cave checkpoint")
	game.enter(game.Step.CAVE)
	game.interact = "查看"
	game.action("use")
	for i in 21:
		await physics_frame
	touch(ui.size/2)
	check(game.film.index==1,"Tap to advance")
	touch(game.film.skip_rect().get_center())
	check(game.film==null and game.stage==game.Step.HOME,"Touch skip")
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(slot+suffix)
	print("PASS resume and touch controls")
	quit(1 if failed else 0)

