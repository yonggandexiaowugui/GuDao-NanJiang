extends "res://check_chapter.gd"

func shoot(tag: String) -> void:
	await super.shoot(tag)
	if shots:
		print(tag," draws=",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			" primitives=",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))

func joystick(pressed: bool) -> void:
	var tap := InputEventScreenTouch.new()
	tap.index = 6
	tap.position = ui.center()+Vector2.UP*61.
	tap.pressed = pressed
	root.push_input(tap,true)

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	slot = file_base+"village-%s.json"%Time.get_ticks_usec()
	await start()
	await select_option("create",0)
	for i in 2:
		for tick in 16:
			await physics_frame
		key(KEY_SPACE)
	var lane = game.film.lane
	check(is_instance_valid(lane),"Missing playable street")
	if failed:
		return
	var original: Vector3 = game.hero.position
	key(KEY_E)
	check(game.film.lane==lane,"Joined from bedroom")
	await shoot("lane-room")
	joystick(true)
	var passed := [49,42,35,30,22,15]
	for i in 920:
		await physics_frame
		if i==34:
			game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			var p: Vector3 = lane.pupil.position
			for j in 10:
				await physics_frame
			check(game.film.paused and lane.pupil.position==p and ui.move_id<0,"Pause / stick")
			touch(game.film.pause_rect().get_center())
			joystick(true)
		if not passed.is_empty() and lane.pupil.position.z<=passed.front():
			await shoot("lane-"+str(passed.pop_front()))
		if lane.pupil.position.z<27.:
			break
	joystick(false)
	check(lane.last_stop==2 and game.hero.position==original and ui.stick==Vector2.ZERO,"Street progress")
	await start()
	await select_option("resume",0)
	check(game.film and game.film.lane and game.film.lane.last_stop==2,"Resume at market")
	if failed:
		return
	lane = game.film.lane
	joystick(true)
	for i in 280:
		await physics_frame
		if not passed.is_empty() and lane.pupil.position.z<=passed.front():
			await shoot("lane-"+str(passed.pop_front()))
		if lane.pupil.position.z<=13.:
			break
	check(lane.ready_at_hall() and passed.is_empty(),"Could not reach plaza")
	joystick(false)
	await start()
	await select_option("resume",0)
	check(game.film and game.film.lane and game.film.lane.ready_at_hall(),"Resume at plaza")
	if failed:
		return
	lane = game.film.lane
	joystick(true)
	touch(lane.join_rect(ui).get_center())
	check(game.film.index==2 and game.film.lane==null and ui.move_id<0,"Arrival")
	joystick(false)
	for i in 59:
		await physics_frame
	await shoot("lane-hall")
	for i in 133:
		await physics_frame
	await shoot("lane-elder")
	for i in 181:
		await physics_frame
	check(game.film.index==3,"Steps transition")
	await shoot("lane-steps")
	key(KEY_ESCAPE)
	check(game.film==null and game.ceremony.steps==0 and ui.page.is_empty(),"River handoff")
	await start()
	await select_option("resume",0)
	check(game.film==null and game.ceremony.steps==0,"Walk replayed after arrival")
	await start()
	await select_option("resume",1)
	await select_option("confirm",1)
	await select_option("create",0)
	await start()
	await select_option("resume",0)
	check(game.film and game.film.lane and game.film.lane.last_stop==0,"Resume from night")
	if failed:
		return
	joystick(true)
	touch(game.film.pause_rect().get_center())
	touch(game.film.skip_rect().get_center())
	joystick(false)
	check(game.film and game.film.index==2 and not game.film.paused and not game.film.lane,"Skip only the walk")
	key(KEY_ESCAPE)
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(slot+suffix)
	print("PASS village, touch, pause, checkpoints and river handoff")
	quit(1 if failed else 0)

