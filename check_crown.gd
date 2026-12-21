extends "res://check_chapter.gd"

var arena
var captured := {}

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func capture(tag: String) -> void:
	if not captured.has(tag):
		captured[tag] = true
		await shoot("crown-"+tag)

func move_to(p: Vector3) -> void:
	var d: Vector3 = p-arena.player.position
	ui.stick = Vector2(d.x,d.z).normalized() if d.length()>0.3 else Vector2.ZERO

func siege() -> void:
	await select_option("crown_intro",0)
	key(KEY_J)
	check(arena.phase==arena.Stage.GATHER,"Early attack")
	await frames(92)
	touch(ui.action_buttons().attack[0])
	await frames(24)
	await capture("moon")
	var old_clock: float = arena.clock
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(17)
	check(arena.clock==old_clock,"Time advanced while paused")
	await select_option("crown_pause",0)
	var rushes := 0
	var early := false
	var prev := -1
	for i in 2400:
		if failed or ui.page=="crown_bridge":
			break
		if ui.page=="crown_pause":
			await select_option("crown_pause",0)
		if ui.page!="":
			break
		var entered: bool = arena.phase!=prev
		prev = arena.phase
		match arena.phase:
			arena.Stage.AIM:
				if entered:
					rushes += 1
					await capture("rush")
				if arena.duration-arena.t<0.47 and arena.dodge<=0:
					touch(ui.action_buttons().dodge[0])
			arena.Stage.PLASMA:
				if entered:
					await capture("plasma")
				if arena.duration-arena.t<0.35 and arena.guard<=0:
					key(KEY_K)
			arena.Stage.BREAK:
				if entered:
					await capture("arcs")
				if arena.player.position.distance_to(arena.wolf.position)>9.8:
					move_to(arena.wolf.position)
				else:
					ui.stick = Vector2.ZERO
				if arena.attack_cd<=0:
					key(KEY_J)
			arena.Stage.RAGE,arena.Stage.NET:
				ui.stick = Vector2.ZERO
				if entered:
					key(KEY_SPACE)
				if arena.t>0.68:
					await capture("rage" if arena.phase==arena.Stage.RAGE else "net")
			arena.Stage.BIND:
				if arena.t>0.6:
					await capture("bind")
				if not early:
					key(KEY_E)
					check(arena.phase==arena.Stage.BIND,"Premature bind")
					early = true
				if arena.t>1.05:
					touch(ui.action_buttons().use[0])
			arena.Stage.BACK:
				await capture("chain")
				move_to(arena.HOME)
			arena.Stage.CLOUD:
				ui.stick = Vector2.ZERO
				if arena.t>0.6:
					await capture("cloud")
		await physics_frame
	check(ui.page=="crown_bridge" and early and rushes>=2,"Siege did not reach bridge: phase %d, HP %d" % [arena.phase,arena.hp])

func escape() -> void:
	await select_option("crown_bridge",0)
	key(KEY_E)
	check(ui.page=="","Skipped observation")
	await frames(91)
	await capture("sight")
	key(KEY_E)
	await capture("reveal")
	await select_option("crown_reveal",0)
	await frames(157)
	await select_option("crown_failed",0)
	check(arena.phase==arena.Stage.SIGHT and arena.hp==100,"Wrong retry point")
	await frames(87)
	touch(ui.action_buttons().use[0])
	await select_option("crown_reveal",0)
	await frames(56)
	key(KEY_K)
	await frames(64)
	await capture("bolt")
	await frames(66)
	check(arena.phase==arena.Stage.SEARCH,"Landing")
	key(KEY_E)
	await frames(25)
	await capture("hear")
	for i in 210:
		if ui.page!="":
			break
		move_to(arena.BAI)
		if arena.hunter and arena.player.position.distance_to(arena.hunter.position)<3.4:
			key(KEY_J)
		await physics_frame
	ui.stick = Vector2.ZERO
	await select_option("crown_pair",0)
	key(KEY_E)
	await frames(419)
	check(arena.phase==arena.Stage.LISTEN,"Missed gap did not reopen listening")
	touch(ui.action_buttons().use[0])
	await frames(19)
	await capture("escape")
	for i in 300:
		if arena.phase==arena.Stage.SAFE or ui.page!="":
			break
		move_to(arena.GAP)
		if arena.dodge<=0:
			key(KEY_SPACE)
		await physics_frame
	ui.stick = Vector2.ZERO
	await frames(97)
	check(ui.page=="crown_win","Escape failed")
	await capture("end")

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	game = load("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	key(KEY_6)
	await capture("menu")
	key(KEY_4)
	arena = game.cave.fight
	await capture("intro")
	await siege()
	if failed:
		return
	await escape()
	if failed:
		return
	await select_option("crown_win",1)
	check(arena.phase==arena.Stage.GATHER and arena.hp==100,"Rematch")
	key(KEY_B)
	await select_option("crown_pause",1)
	check(ui.page=="preview_gear" and game.cave==null and game.inventory.is_empty(),"Preview exit")
	await select_option("preview_gear",0)
	game.journey.go("bell",true)
	game.hero.position = game.journey.point("Recap")
	await frames(3)
	key(KEY_E)
	await capture("chapter")
	var state: Dictionary = game.journey.state.duplicate(true)
	var env: Environment = game.camera.environment
	var inventory: Dictionary = game.inventory.duplicate(true)
	await select_option("journey",3)
	await select_option("crown_intro",1)
	check(ui.page=="journey" and game.cave==null,"Cancel from story")
	await select_option("journey",3)
	arena = game.cave.fight
	await siege()
	if failed:
		return
	await escape()
	if failed:
		return
	await select_option("crown_win",0)
	check(ui.page=="journey" and game.cave==null and env==game.camera.environment,"Story return")
	check(game.saved.is_empty() and state==game.journey.state and inventory==game.inventory,"Story state modified")
	game.queue_free()
	await process_frame
	if shots:
		var until := Time.get_ticks_msec()+260
		while Time.get_ticks_msec()<until:
			await process_frame
	print("PASS crown pause, volley, rush, plasma, rage, bind, retreat, reveal, retry, defense, tracking, escape, restore")
	quit(1 if failed else 0)

