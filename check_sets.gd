extends "res://check_chapter.gd"

func preview_at(id: int) -> void:
	game.queue_free()
	await process_frame
	game = load("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	await select_option("preview",id)

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	slot = file_base+"sets-%s.json"%Time.get_ticks_usec()
	await start()
	await select_option("create",0)
	for i in range(2,12):
		while game.film.index<i:
			game.film.next()
		game.film.age = 1.31 if i==9 else minf(2.62,game.film.beat[1]-.18)
		game.film.shot_time = 2.8
		game.film.frame()
		if i in [5,6,7,8,10]:
			var river = game.ceremony
			check(is_equal_approx(river.scenery.pupil.position.z,-river.BANK-{5:3,6:36,7:36,8:27,10:43}[i]*river.STRIDE),"Wrong aptitude")
		await process_frame
		await shoot("sets-river"+str(i))
		if i in [8,10]:
			game.film.age = 3.79
			game.film.frame()
			await process_frame
			await shoot("portrait-"+str(i))
	key(KEY_ESCAPE)
	await physics_frame
	check(not game.ceremony.scenery.pupil.visible and game.ceremony.steps==0,"Ceremony reset")
	game.hero.position = game.ceremony.position+Vector3.FORWARD*6
	for i in 12:
		await physics_frame
	check(not game.torso.visible and game.ceremony.scenery.student.visible,"Duplicate student")
	check(game.ceremony.scenery.ripples[0].visible,"Missing river ripples")
	await shoot("sets-wade")
	game.hero.position = game.ceremony.position+Vector3.FORWARD*19
	for i in 12:
		await physics_frame
	check(game.ceremony.motes[0].visible and not game.ceremony.scenery.ripples[0].visible,"Flower effects")
	await shoot("sets-walk")
	await preview_at(1)
	await select_option("preview_gear",1)
	game.journey.go("trial",true)
	for i in 12:
		await physics_frame
	check(not game.journey.zone.scenery.targets[0].visible,"Duplicate target")
	await shoot("sets-school")
	await preview_at(9)
	await select_option("cave_intro",0)
	var cave = game.cave
	for point in [cave.Point.DOOR,cave.Point.LISTEN,cave.Point.PROBE]:
		cave.advance(point)
		cave.avatar.position = cave.mark+Vector3.BACK*0.8
		if point!=cave.Point.DOOR:
			cave.use()
		for i in 30:
			await physics_frame
		check(cave.scenery.swarm.visible==(point==cave.Point.PROBE),"Early swarm")
		await shoot("sets-door"+str(point))
		cave.listening = 0
	cave.advance(cave.Point.KING)
	cave.begin_boss(false)
	await select_option("boss_start",0)
	for i in 12:
		await physics_frame
	await shoot("sets-king")
	cave.end_fight(false)
	cave.advance(cave.Point.FOREST)
	cave.begin_fight(false)
	await select_option("stone_start",0)
	for i in 12:
		await physics_frame
	await shoot("sets-forest")
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(slot+suffix)
	print("PASS four chapter sets")
	quit(1 if failed else 0)
