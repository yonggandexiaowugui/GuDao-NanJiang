extends "res://check_chapter.gd"

func wait_stage(id: int, limit := 450) -> void:
	for i in limit:
		if game.cave.fight.phase==id or ui.page!="":
			break
		await physics_frame
	check(game.cave.fight.phase==id,"Expected boss phase "+str(id))

func win_boss() -> void:
	var boss = game.cave.fight
	touch(ui.action_buttons().guard[0])
	await wait_stage(boss.Stage.LURE)
	key(KEY_J)
	for frame in 330:
		if boss.distance()<=3.63:
			break
		await physics_frame
	await shoot("boss-lure")
	key(KEY_J)
	await wait_stage(boss.Stage.COIL)
	for i in 36:
		await physics_frame
	await shoot("boss-grab")
	touch(ui.action_buttons().use[0])
	await wait_stage(boss.Stage.HOLD)
	for frame in 14:
		await physics_frame
	await shoot("boss-hold")
	key(KEY_Q)
	await wait_stage(boss.Stage.SUBDUE)
	for i in 60:
		await physics_frame
	await shoot("boss-will")
	key(KEY_J)
	await wait_stage(boss.Stage.WON)
	for i in 72:
		await physics_frame
	check(ui.page=="boss_won" and boss.mana>0 and boss.wild==0,"Boss finish")

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	game = load("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	await shoot("preview")
	await select_option("preview",9)
	await select_option("cave_intro",0)
	check(game.cave.point==6,"Cave shortcut")
	key(KEY_B)
	await select_option("cave_pause",1)
	await select_option("preview",8)
	await select_option("cave_intro",0)
	var trip = game.cave
	for i in trip.PATH.size():
		check(trip.point==i,"Wrong visit")
		for n in 240:
			var d: Vector3 = trip.mark-trip.avatar.position
			if d.length()<1.55:
				break
			ui.stick = Vector2(d.x,d.z).normalized()
			await physics_frame
		ui.stick = Vector2.ZERO
		check(trip.near(),"Marker unreachable %d" % i)
		if failed:
			return
		if i in [4,6,11,12,17]:
			await shoot("cave-%d" % i)
		touch(ui.action_buttons().use[0])
		if i==11:
			await select_option("boss_start",0)
			await win_boss()
			await select_option("boss_won",0)
			continue
		if i in [8,9]:
			for frame in 93:
				await physics_frame
			await shoot("echo-%d" % i)
			for frame in 60:
				await physics_frame
			await select_option("cave_listen",2)
			for frame in 150:
				await physics_frame
			await select_option("cave_listen",0 if i==8 else 1)
			await select_option("cave_retry",0)
			for frame in 150:
				await physics_frame
			await shoot("hear-%d" % i)
			await select_option("cave_listen",1 if i==8 else 0)
		if i==12:
			await select_option("cave_note",1)
			await select_option("cave_retry",0)
		await select_option("cave_note",1 if i==4 else 0)
	await select_option("cave_end",0)
	check(ui.page=="preview" and game.cave==null and game.inventory.is_empty() and game.saved.is_empty(),"Replay isolation")
	await select_option("preview",4)
	await select_option("preview_gear",1)
	var original: Dictionary = game.journey.state.duplicate(true)
	for task in ["orders","bell"]:
		game.journey.go(task,true)
		game.interact = "查看"
		game.journey.action()
		await select_option("journey",2 if task=="orders" else 1)
		check(game.cave.point==(6 if task=="orders" else 11),"Wrong actual timeline")
		await select_option("cave_intro",1)
		check(ui.page=="journey" and game.cave==null and game.journey.state.stones==original.stones,"Return to journey")
	game.queue_free()
	await process_frame
	if shots:
		var until := Time.get_ticks_msec()+240
		while Time.get_ticks_msec()<until:
			await process_frame
	print("PASS 18 markers, hearing, retry, fork, preview and both story entries")
	quit(1 if failed else 0)
