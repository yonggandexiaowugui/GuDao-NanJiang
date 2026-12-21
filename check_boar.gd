extends "res://check_chapter.gd"

var arena

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func reach(stage: int) -> void:
	for i in 330:
		if arena.phase==stage or failed:
			return
		await physics_frame
	check(false,"Missed stage %d, current %d" % [stage,arena.phase])

func grip_sequence(protect: bool) -> void:
	await select_option("boar_intro",0)
	key(KEY_E)
	check(arena.phase==arena.Stage.WEB,"Remote grip")
	ui.stick = Vector2.UP
	await frames(52)
	ui.stick = Vector2.ZERO
	touch(ui.action_buttons().use[0])
	check(arena.phase==arena.Stage.BRACE,"Grip")
	key(KEY_E)
	check(arena.phase==arena.Stage.BRACE,"Early release")
	await frames(134)
	if protect:
		await shoot("boar-brace")
	key(KEY_E)
	await frames(28)
	if protect:
		touch(ui.action_buttons().guard[0])
		await shoot("boar-launch")
	await reach(arena.Stage.WARN)
	check(arena.hp==(100 if protect else 75),"Jade landing")
	await select_option("boar_return",0)

func finish_encounter() -> void:
	await grip_sequence(true)
	for wave in 2:
		for i in 2:
			await reach(arena.Stage.WARN)
			await frames(11)
			if wave==0 and i==0:
				await shoot("boar-warn")
			if wave==1 and i==0:
				await shoot("boar-edge")
			ui.stick = [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN][wave*2+i]
			touch(ui.action_buttons().dodge[0])
			check(arena.dodge>0,"Dodge input")
			await reach(arena.Stage.STOMP if i==0 else arena.Stage.SWEEP)
			await frames(17)
			if wave==0 and i==0:
				await shoot("boar-stomp")
			await reach(arena.Stage.REST)
			ui.stick = Vector2.ZERO
		if wave==0:
			await reach(arena.Stage.NET)
			key(KEY_J)
			check(arena.shots.is_empty(),"Net in flight")
			await frames(23)
			for frame in 220:
				var d: Vector3 = arena.boar.position-arena.player.position
				if d.length()<6:
					break
				ui.stick = Vector2(d.x,d.z).normalized()
				await physics_frame
			ui.stick = Vector2.ZERO
			touch(ui.action_buttons().attack[0])
			key(KEY_J)
			check(arena.shots.size()==1,"Moon cooldown")
			await frames(9)
			await shoot("boar-net")
			await frames(22)
			key(KEY_J)
			await frames(32)
			key(KEY_J)
			await reach(arena.Stage.WARN)
			check(arena.post_net and arena.cuts==3,"Net broken")
	await reach(arena.Stage.ESCAPE)
	await reach(arena.Stage.CLOUD)
	await frames(84)
	await shoot("boar-cloud")
	await reach(arena.Stage.END)
	await frames(75)
	check(arena.hp==100 and ui.page=="boar_win","Clean victory, HP %d" % arena.hp)

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	game = load("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	key(KEY_4)
	key(KEY_3)
	check(ui.page=="boar_intro","Keyboard shortcut")
	arena = game.cave.fight
	await shoot("boar-intro")
	await grip_sequence(false)
	var paused: float = arena.clock
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(24)
	check(arena.clock==paused,"Pause clock")
	await select_option("boar_pause",0)
	key(KEY_K)
	check(arena.guard>0,"Guard input")
	for i in 600:
		if not ui.page.is_empty():
			break
		ui.stick = Vector2.UP if arena.player.position.z>2 else Vector2.ZERO
		await physics_frame
	await select_option("boar_failed",0)
	check(arena.hp==100 and arena.cuts==0 and arena.phase==arena.Stage.WEB,"Restart")
	key(KEY_B)
	await select_option("boar_pause",1)
	check(ui.page=="preview_gear" and game.cave==null and game.inventory.is_empty() and game.saved.is_empty(),"Preview restoration")
	await select_option("preview_gear",2)
	arena = game.cave.fight
	await finish_encounter()
	if failed:
		return
	await select_option("boar_win",1)
	check(arena.phase==arena.Stage.WEB and not arena.post_net and arena.cuts==0,"Rematch")
	key(KEY_B)
	await select_option("boar_pause",1)
	await select_option("preview_gear",0)
	game.journey.go("collect",true)
	game.journey.next_point()
	game.hero.position = game.journey.point("BoarKing")
	await physics_frame
	key(KEY_E)
	await select_option("journey",0)
	await select_option("boar_intro",1)
	check(game.journey.state.found==["MountainPath"],"Exit must not advance")
	var inventory: Dictionary = game.inventory.duplicate(true)
	await select_option("journey",0)
	arena = game.cave.fight
	shots = false
	await finish_encounter()
	if failed:
		return
	await select_option("boar_win",0)
	check(game.cave==null and game.journey.state.found==["MountainPath","BoarKing"] and game.goal==game.journey.point("Wolves"),"Return to wolves")
	check(game.inventory==inventory and game.saved.is_empty(),"Inventory isolation")
	game.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		var until := Time.get_ticks_msec()+250
		while Time.get_ticks_msec()<until:
			await process_frame
	print("PASS boar grip, release, landing, pause, defeat, dodge, net, cloud, rematch and story return")
	quit(1 if failed else 0)

