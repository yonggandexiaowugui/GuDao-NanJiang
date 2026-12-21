extends "res://check_cave.gd"

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	game = load("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	key(KEY_0)
	await select_option("cave_intro",2)
	await shoot("boss-start")
	await select_option("boss_start",0)
	var boss = game.cave.fight
	check(boss.armor_links.brood.instance_count==10 and boss.armor_links.legs.instance_count==30,"Swarm or leg batching")
	await frames(76)
	var time: float = boss.elapsed
	key(KEY_B)
	await frames(35)
	check(boss.elapsed==time,"Pause leaked elapsed time")
	await select_option("boss_pause",0)
	await wait_stage(boss.Stage.LURE)
	await shoot("boss-fire")
	key(KEY_J)
	key(KEY_J)
	check(boss.phase==boss.Stage.PRESS,"Distant trigger")
	ui.stick = Vector2.UP
	await frames(49)
	ui.stick = Vector2.ZERO
	check(boss.distance()<boss.APPROACH,"Approach")
	key(KEY_J)
	await wait_stage(boss.Stage.WINDUP)
	await frames(25)
	await shoot("boss-rush")
	ui.stick = Vector2.RIGHT
	key(KEY_SPACE)
	await frames(42)
	ui.stick = Vector2.ZERO
	check(boss.phase==boss.Stage.PRESS and boss.attempts==1,"Dodge and retry")
	if not boss.covered:
		key(KEY_K)
	await frames(2000)
	check(ui.page=="boss_failed" and boss.mana<=0,"Shield must consume energy")
	await select_option("boss_failed",0)
	check(boss.mana>41 and boss.hp==100 and not boss.covered,"Reset budget")
	await win_boss()
	await select_option("boss_won",1)
	check(boss.phase==boss.Stage.FIRE and boss.wild==100,"Rechallenge")
	key(KEY_B)
	await select_option("boss_pause",1)
	check(ui.page=="preview" and game.cave==null and game.inventory.is_empty() and game.saved.is_empty(),"Exit and restore")
	game.queue_free()
	await process_frame
	if shots:
		var until := Time.get_ticks_msec()+250
		while Time.get_ticks_msec()<until:
			await process_frame
	print("PASS boss shortcut, pause, range, dodge, shield cost, retry, capture, replay, exit")
	quit(1 if failed else 0)
