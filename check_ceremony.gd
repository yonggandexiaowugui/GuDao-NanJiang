extends "res://check_chapter.gd"

func run() -> void:
	slot = file_base+"ceremony-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	shots = DisplayServer.get_name()!="headless"
	await start()
	await shoot("create")
	await select_option("create",1)
	await opening(false,true)
	check(game.torso.visible,"Player mesh not restored")
	var kept: int = game.stones
	await start()
	await select_option("resume",0)
	check(game.stage==2 and game.stones==kept and game.capacity==64 and game.essence<=64,"Restored first act")
	var old: Dictionary = game.saved.duplicate(true)
	game.enter(game.Step.HOME)
	game.hero.position = game.get_node("Route/Home").position
	await physics_frame
	key(KEY_E)
	await select_option("feed",0)
	await physics_frame
	touch(ui.action_buttons().use[0])
	await physics_frame
	check(game.manual_aim,"Manual targeting")
	ui.yaw += 1.4
	key(KEY_J)
	for i in 32:
		await physics_frame
	check(game.step_hits==0 and game.essence<game.capacity,"Miss consumed essence")
	key(KEY_F)
	await physics_frame
	await shoot("aim")
	key(KEY_J)
	check(game.step_hits==0 and is_instance_valid(game.blade),"No instant hit")
	var altitude: float = game.blade.position.y
	for i in 9:
		await physics_frame
	check(is_instance_valid(game.blade) and is_equal_approx(game.blade.position.y,altitude),"Crescent tilt changed trajectory")
	await shoot("blade")
	for i in 32:
		await physics_frame
	check(game.step_hits==1 and game.last_cost==10 and not is_instance_valid(game.blade),"Moonblade flight")
	for j in 2:
		key(KEY_J)
		for i in 32:
			await physics_frame
	await shoot("evening")
	await select_option("evening",0)
	await select_option("end",0)
	check(game.journey!=null and game.journey.state.stones==kept-1 and game.journey.state.petals==6 and game.save_ok,"Resources carried forward")
	# Existing v3 saves retain their original practice capacity and skip the ceremony.
	old.version = 3
	for k in ["sea","aptitude","stones"]:
		old.erase(k)
	check(game.save.write(old),"v3 fixture")
	await start()
	await select_option("resume",0)
	check(game.stage==2 and game.main=="moon" and game.capacity==100,"Pre-ceremony v3 save")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(slot+suffix)
	print("PASS ceremony, resistance, reload, v3 compatibility")
	quit(1 if failed else 0)
