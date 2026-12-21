extends "res://check_chapter.gd"

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	game = preload("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	await select_option("preview",1)
	await select_option("preview_gear",2)
	await select_option("drill_start",0)
	check(game.defense_only() and ui.action_buttons().size()==2,"Offensive controls still enabled")
	for attempt in 5:
		for i in 280:
			if game.rest<=0 and game.wolves[0].tell()=="弹反！":
				break
			await physics_frame
		check(game.wolves[0].tell()=="弹反！","Missing cue")
		if attempt==0:
			key(KEY_J)
			check(game.strike_cd==0,"Offensive key still enabled")
			key(KEY_B)
			var clock = game.elapsed
			for i in 22:
				await physics_frame
			check(clock==game.elapsed,"Drill clock advanced during pause")
			await select_option("preview_bag",0)
			await shoot("training-cue")
		if attempt==1:
			ui.stick = Vector2.RIGHT
			touch(ui.action_buttons().dodge[0])
		elif attempt!=3:
			touch(ui.action_buttons().guard[0])
		for i in 44:
			if game.rest>0:
				break
			await physics_frame
		ui.stick = Vector2.ZERO
		check(game.attempts==attempt+1,"Duplicate or missing result")
		if attempt==0:
			await shoot("training-timing")
	for i in 74:
		await physics_frame
	check(game.parries==3 and game.dodged==1 and game.best_streak==3,"Unexpected timing stats "+str([game.parries,game.dodged,game.best_streak]))
	await shoot("training-result")
	await select_option("drill_end",0)
	check(game.attempts==0 and game.parries==0 and game.saved.is_empty() and game.inventory.is_empty(),"Retry or isolation failed")
	game.queue_free()
	await process_frame
	if not failed:
		print("PASS touch, pause, five impacts, streak, reset, no saves")
	quit(1 if failed else 0)
