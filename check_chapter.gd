extends SceneTree

# Walk the actual collision map. Only this test instance uses the temporary slot.
const SCENE := preload("res://scenes/rain.tscn")
var game
var ui
var slot := ""
var shots := false
var failed := false
var file_base := "user://" if OS.get_cmdline_user_args().has("--test-user-storage") else "res://.godot/"

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, msg: String) -> void:
	if not condition and not failed:
		failed = true
		push_error("%s | stage %d, page %s, player %s" % [msg,game.stage,ui.page,game.hero.position])
		quit(1)

func start() -> void:
	if is_instance_valid(game):
		game.queue_free()
		await process_frame
	game = SCENE.instantiate()
	game.save.path = slot
	root.add_child(game)
	ui = game.controls
	await physics_frame
	await physics_frame

func shoot(tag: String) -> void:
	if not shots:
		return
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://").path_join("../.screenshots/rain-"+("mobile-" if OS.get_cmdline_user_args().has("--mobile-shots") else "")+tag+".png")
	check(root.get_texture().get_image().save_png(path)==OK,"Capture failed")

func touch(pos: Vector2) -> void:
	for pressed in [true,false]:
		var tap := InputEventScreenTouch.new()
		tap.index = 3
		tap.position = pos
		tap.pressed = pressed
		root.push_input(tap,true)

func key(code: Key) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.pressed = true
	root.push_input(k,true)

func select_option(page: String,index: int) -> void:
	check(ui.page==page,"Expected "+page)
	if failed:
		return
	if page=="create" and index==0:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = ui.option_rect(index).get_center()
		click.pressed = true
		root.push_input(click,true)
		click.pressed = false
		root.push_input(click,true)
	else:
		touch(ui.option_rect(index).get_center())
	await physics_frame
	check(game.save_ok, "Write failed")

func walk(x: float,z: float) -> void:
	for frame in 460:
		var pos: Vector3 = game.hero.position
		var d := Vector2(x-pos.x,z-pos.z)
		if d.length() < 0.29:
			break
		ui.stick = d.normalized().rotated(ui.yaw)
		await physics_frame
	ui.stick = Vector2.ZERO
	check(game.hero.position.distance_to(Vector3(x,0,z))<0.4,"Path blocked %s" % Vector2(x,z))

func fight(side: int, single: bool) -> void:
	var expected: int = game.stage
	var seen := false
	var taken := false
	var guarded := false
	for frame in 1400:
		if game.stage!=expected or failed:
			break
		if ui.page!="":
			check(false,"Unexpected menu in combat")
			return
		var nearest
		var distance := INF
		for w in game.wolves:
			var dist: float = game.hero.position.distance_to(w.position)
			if dist<distance:
				nearest = w
				distance = dist
			if w.warning.visible and w.remaining<0.55 and not seen:
				seen = true
				if single:
					await shoot("wolf")
				else:
					await shoot("pair")
			if w.tell()=="弹反！" and w.remaining<0.2 and game.guard_cd==0:
				if not single or side<0 or taken:
					if single and side<0 and not guarded:
						for i in 5:
							await physics_frame
						check(game.coach_delay>0,"First parry not paused")
						await shoot("red")
					key(KEY_K)
					guarded = true
		if single and side>0 and game.hp<100:
			taken = true
		if single and side<0 and game.parries>0 or single and side>0 and taken or not single:
			if distance > 2 and game.fists_first and nearest!=null:
				var v: Vector3 = nearest.position-game.hero.position
				ui.stick = Vector2(v.x,v.z).normalized().rotated(ui.yaw)
			else:
				ui.stick = Vector2.ZERO
			if game.strike_cd<=0 and game.guard_cd<=0.37:
				key(KEY_J)
		await physics_frame
	ui.stick = Vector2.ZERO
	if single and side<0:
		check(guarded and game.parries>=1,"Missed first parry")
	if single and side>0:
		check(taken,"First hit missed")
	check(game.stage==(5 if single else 8), "Encounter timed out")

func refine_turn(id: int) -> void:
	await select_option("refine",id)
	for i in 45:
		await physics_frame

func opening(natural := false, reload := false) -> void:
	check(ui.page=="film" and game.film.clip=="rain","Missing prologue")
	key(KEY_ESCAPE)
	check(game.stage==game.Step.FLOWERS and game.inventory.is_empty(),"Expected empty hands in the cave")
	await shoot("riverbank")
	await walk(-170,-14.0)
	await shoot("petals")
	check(game.ceremony.steps>5 and game.main=="","Entered flowers")
	var before: int = game.ceremony.steps
	await walk(-170,-11.5)
	check(game.ceremony.steps==before,"Retreading flowers counted twice")
	if reload:
		game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await start()
		await select_option("resume",0)
		check(game.ceremony.steps==before,"Flower checkpoint")
	ui.stick = Vector2.UP
	for i in 700:
		await physics_frame
		if ui.page=="opened":
			break
	ui.stick = Vector2.ZERO
	check(game.essence==64 and game.ceremony.steps==32,"Awakening")
	await shoot("opened")
	await select_option("opened",0)
	await walk(-170,-4.9)
	await shoot("shelves")
	key(KEY_E)
	await select_option("select_moon",1)
	key(KEY_E)
	await select_option("select_moon",0)
	check(game.inventory.has("moon") and game.ceremony.stones==5,"Moon selection")
	await refine_turn(0)
	check(game.ceremony.work==64 and game.essence==0,"Infusion")
	if reload:
		await start()
		await select_option("resume",0)
		check(ui.page=="refine" and game.essence==0 and game.ceremony.work==64,"Refinement checkpoint")
	await refine_turn(1 if natural else 2)
	check(game.ceremony.work==(16 if natural else 60),"Resistance")
	await shoot("refining")
	for i in 9:
		await refine_turn(0)
		if game.ceremony.work==game.ceremony.NEED:
			break
		await refine_turn(1 if natural else 2)
	check(game.ceremony.work==160 and game.ceremony.stones==(5 if natural else 3),"Refine completion")
	await shoot("refined")
	await select_option("refine",0)
	check(game.stage==2 and game.main=="moon" and game.ceremony==null,"Opening")
	key(KEY_B)
	await select_option("bag",2)
	await select_option("inspect",0)
	await select_option("bag",0)

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://.godot")
	for combination in [[-1,0],[1,1],[-1,1],[1,0]]:
		var side: int = combination[0]
		var pick: int = combination[1]
		shots = DisplayServer.get_name()!="headless" and side==-1 and pick==0
		slot = file_base + "rain-test-%d-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec(),side]
		await start()
		await shoot("start")
		await select_option("create",pick)
		await opening(pick==1,side<0)
		await shoot("school")
		key(KEY_B)
		await select_option("bag",1)
		await walk(0,-10)
		key(KEY_E)
		check(ui.page=="film" and game.film.clip=="wine","Unexpected practice route")
		key(KEY_ESCAPE)
		check(game.route==-1,"Wrong story path")
		if side>0:
			# Emulate a pre-linear save already on the practice route.
			game.route = side
			game.enter(game.Step.TRAIL)
		await start()
		await select_option("resume",0)
		check(game.stage==3 and game.route==side,"Purchase lost after reloading")
		await walk(0,-22)
		await shoot("fork")
		await walk(side*8,-22)
		key(KEY_F)
		ui.yaw = 0.0
		await shoot("path")
		await walk(side*8,-25.35)
		if side>0:
			await select_option("teach",pick)
			await fight(-1 if pick==0 else 1,true)
		else:
			check(game.wolves.is_empty() and game.stage==5,"Wolf in source recap")
		if side>0:
			await walk(9,-32)
		await walk(side*8,-36)
		if side>0:
			await walk(7,-43)
		await walk(side*7.3,-49.32)
		if side>0:
			await fight(side,false)
		else:
			await walk(-7.3,-54)
			await walk(0,-54)
			await walk(0,-67)
			key(KEY_E)
			await shoot("relic")
			check(ui.page=="film" and game.film.clip=="echo","Missing cave film")
			key(KEY_ESCAPE)
		check(game.stage==8 and game.rewards.is_empty() and game.support=="","Cave gave equipment")
		await start()
		await select_option("resume",0)
		if side<0:
			await walk(0,-54)
			await walk(-8,-54)
		else:
			await walk(7,-43)
		await walk(side*8,-36)
		if side>0:
			await walk(9,-32)
		await walk(side*8,-22)
		await walk(0,-22)
		await walk(0,-1)
		key(KEY_E)
		await select_option("feed",0)
		check(game.petals==8 and game.stage==1 and game.stones==(4 if pick==1 else 2),"Feeding")
		await walk(-0.85,-1.7)
		for j in 3:
			touch(ui.action_buttons().attack[0])
			for i in 31:
				await physics_frame
		await select_option("evening",0)
		check(game.stage==10 and game.outings==1 and game.petals==6,"Training and evening meal")
		check(game.last_cost==(0 if pick==0 else 10),"Fist or moon cost")
		await shoot("end")
		var backup: Dictionary = game.save.read(slot+".bak")
		check(backup.get("stage")==1,"Backup mismatch")
		var file := FileAccess.open(slot,FileAccess.WRITE)
		file.store_string("{")
		file.close()
		await start()
		check(game.save.recovered,"Bad primary save not recovered")
		await select_option("resume",0)
		check(game.stage==1 and game.rewards.is_empty() and game.petals==8,"Backup")
		await walk(-0.85,-1.7)
		for j in 3:
			key(KEY_Q)
			for i in 31:
				await physics_frame
		check(game.last_cost==(10 if pick==0 else 0),"Alternate attack")
		await select_option("evening",0)
		check(ui.choices.size()==1,"Early chapter selection")
		game.rewards.append("first_volume")
		game.show_summary()
		await select_option("end",1)
		await select_option("replay",0)
		check(game.stage==2 and game.outings==1,"Repeat outing unavailable")
		var equipped = game.main
		await start()
		await select_option("resume",0)
		check(game.stage==2 and game.main==equipped and game.inventory[equipped].fed,"Lost equipment on repeat")
		print("PASS side=",side," main=",game.main," recap or practice, feeding, both attacks, backup, replay")
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(slot+suffix):
				DirAccess.remove_absolute(slot+suffix)
	game.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		var deadline := Time.get_ticks_msec()+160
		while Time.get_ticks_msec()<deadline:
			await process_frame
	quit(1 if failed else 0)
