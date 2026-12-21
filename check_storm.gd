extends "res://check_chapter.gd"

var arena
var captured := {}

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func capture(tag: String) -> void:
	if not captured.has(tag):
		captured[tag] = true
		await shoot("storm-"+tag)

func win_round(index: int) -> void:
	var combo := 0
	var last_phase := -1
	var fired := false
	var shots_seen := 0
	for i in 2000:
		if ui.page=="storm_pause":
			await select_option("storm_pause",0)
		if failed or ui.page!="":
			break
		if arena.phase!=last_phase:
			fired = false
			last_phase = arena.phase
			ui.stick = Vector2.ZERO
		var left: float = arena.duration-arena.t
		var dist: float = arena.player.position.distance_to(arena.wolf.position)
		match arena.phase:
			arena.Phase.AIM:
				if arena.t>0.43:
					await capture("aim")
			arena.Phase.BALL:
				if not fired and left<0.24:
					shots_seen += 1
					touch(ui.action_buttons().guard[0])
					fired = true
			arena.Phase.RUSH:
				if left<0.72 and not fired:
					await capture("rush")
					var side := Vector2(arena.heading.z,-arena.heading.x)
					var pos := Vector2(arena.player.position.x,arena.player.position.z)
					ui.stick = -side if pos.dot(side)>0 else side
					touch(ui.action_buttons().dodge[0])
					fired = true
			arena.Phase.RISE:
				if arena.t>0.71 and not fired:
					var health: int = arena.health
					key(KEY_J)
					check(health==arena.health,"Hit an airborne wolf")
					fired = true
					await capture("wings")
			arena.Phase.DIVE:
				if arena.t>0.14 and not fired:
					await capture("dive")
					ui.stick = Vector2.LEFT if arena.player.position.x>0 else Vector2.RIGHT
					key(KEY_SPACE)
					fired = true
			arena.Phase.WAVE:
				var gap: float = dist-arena.t*arena.WAVE_SPEED
				if gap<1.92 and not fired:
					await capture("wave")
					if arena.serial==0:
						key(KEY_K)
					else:
						key(KEY_SPACE)
					fired = true
			arena.Phase.OPEN:
				if dist>8:
					var d: Vector3 = arena.wolf.position-arena.player.position
					ui.stick = Vector2(d.x,d.z).normalized()
				else:
					ui.stick = Vector2.ZERO
				if arena.attack_cd<=0 and dist<arena.REACH:
					var before: int = arena.health
					var first: bool = arena.assist
					touch(ui.action_buttons().attack[0])
					check(arena.health==maxi(0,before-(58 if first else 10)),"Incorrect team hit")
					if first:
						combo += 1
						await capture("assist")
		await physics_frame
	ui.stick = Vector2.ZERO
	check(ui.page==("storm_win" if index==2 else "storm_next"),"Battle %d failed with %d HP" % [index,arena.hp])
	check(arena.hp==100 and combo>=2,"Damage or skipped opening in round %d, hp %d" % [index,arena.hp])
	if index==0:
		check(shots_seen>=4 and shots_seen%2==0,"Expected paired shots")

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	game = load("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	key(KEY_6)
	await capture("menu")
	key(KEY_3)
	arena = game.cave.fight
	await capture("intro")
	await select_option("storm_intro",0)
	await frames(82)
	var frozen: float = arena.clock
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(20)
	check(arena.clock==frozen,"Focus pause leaked")
	await select_option("storm_pause",0)
	await frames(72)
	check(arena.hp==72,"First explosion damage")
	for i in 820:
		if ui.page!="":
			break
		await physics_frame
	await select_option("storm_failed",0)
	for index in 3:
		if index>0:
			await select_option("storm_next",0)
		if index==1:
			for i in 1100:
				if ui.page!="":
					break
				await physics_frame
			await select_option("storm_failed",0)
		check(arena.battle==index and arena.hp==100,"Wrong retry checkpoint")
		await win_round(index)
		if failed:
			return
	await capture("win")
	await select_option("storm_win",1)
	check(arena.battle==0 and arena.hp==100,"Rematch")
	key(KEY_B)
	await select_option("storm_pause",1)
	check(ui.page=="preview_gear" and game.cave==null and game.inventory.is_empty(),"Preview exit")
	await select_option("preview_gear",0)
	game.journey.go("bell",true)
	game.hero.position = game.journey.point("Recap")
	await frames(3)
	key(KEY_E)
	var record: Dictionary = game.journey.state.duplicate(true)
	var inventory: Dictionary = game.inventory.duplicate(true)
	var env: Environment = game.camera.environment
	await capture("chapter")
	await select_option("journey",2)
	await select_option("storm_intro",1)
	check(ui.page=="journey" and game.cave==null,"Cancel from story")
	await select_option("journey",2)
	arena = game.cave.fight
	await select_option("storm_intro",0)
	for index in 3:
		if index>0:
			await select_option("storm_next",0)
		await win_round(index)
		if failed:
			return
	await select_option("storm_win",0)
	check(ui.page=="journey" and game.cave==null and env==game.camera.environment,"Story return")
	check(game.saved.is_empty() and record==game.journey.state and inventory==game.inventory,"Story state modified")
	game.queue_free()
	await process_frame
	if shots:
		var until := Time.get_ticks_msec()+260
		while Time.get_ticks_msec()<until:
			await process_frame
	print("PASS storm pause, paired shots, rush, aerial immunity, landing, pulses, assist, retry, rematch, fifth-act exit")
	quit(1 if failed else 0)

