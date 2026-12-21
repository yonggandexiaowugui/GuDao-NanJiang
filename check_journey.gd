extends "res://check_cave.gd"

var trip
var pick := 0

func visit(mark: String, trigger := true) -> void:
	var p: Vector3 = trip.point(mark)
	await walk(p.x,p.z)
	if trigger:
		check(game.interact!="","Missing action at "+mark+" during "+trip.task)
		key(KEY_E)
		await physics_frame
	check(game.save_ok,"Checkpoint at "+mark)

func reload_at(expected: String) -> void:
	check(trip.task==expected,"Expected "+expected+" got "+trip.task)
	check(game.save_ok,"Failed to save "+expected)
	await start()
	await select_option("resume",0)
	trip = game.journey
	check(trip!=null and trip.task==expected,"Failed to load "+expected)

func scene(expected: String) -> void:
	await reload_at(expected)
	check(ui.page=="story" and ui.choices.size()==1,"Not a single story action at "+expected)
	check(game.saved.entry.contains(trip.STORY[expected][0]),"Missing checkpoint title")
	await shoot("story-"+expected)
	await select_option("story",0)

func explore(expected: String, first: int, last: int) -> void:
	await scene(expected)
	if pick==0:
		key(KEY_B)
		await select_option("cave_pause",1)
		check(game.cave==null and trip.task==expected and ui.page=="story","Exit skipped "+expected)
		await select_option("story",0)
	for i in range(first,last+1):
		var cave = game.cave
		check(cave!=null and cave.point==i,"Wrong cave point in "+expected)
		for n in 240:
			var d: Vector3 = cave.mark-cave.avatar.position
			if d.length()<1.5:
				break
			ui.stick = Vector2(d.x,d.z).normalized()
			await physics_frame
		ui.stick = Vector2.ZERO
		key(KEY_E)
		if i==11:
			await select_option("boss_start",0)
			await win_boss()
			await select_option("boss_won",0)
			continue
		if i in [8,9]:
			for frame in 153:
				await physics_frame
			await select_option("cave_listen",1 if i==8 else 0)
		if i==last:
			check(ui.choices.size()==1 and not ui.choices[0].contains("节"),"Jump ahead at "+expected)
		await select_option("cave_note",0)
	check(game.cave==null and trip.task==trip.STORY[expected][3],"Wrong return from "+expected)

# Combat mechanics run separately in check_boar, check_stone, check_storm and check_crown.
# Exercise the real cancel and victory handlers with main-story checkpoints.
func battle(intro: String, victory: String) -> void:
	var task: String = trip.task
	var entry: String = "journey" if task=="collect" else "story"
	await select_option(intro,1)
	check(trip.task==task and ui.page==entry and game.cave==null,"Cancel advanced "+task)
	await select_option(entry,0)
	check(ui.page==intro,"Wrong fight for "+task)
	game.cave.choose(victory,0)
	await physics_frame
	check(game.cave==null and game.save_ok,"Battle did not return "+task)

func wave(expected: String) -> void:
	var observed := false
	check(trip.task==expected,"No fight "+expected)
	for frame in 1800:
		if trip.task!=expected:
			break
		check(ui.page=="","Unexpected fight menu")
		if failed:
			return
		var mob
		var dist := INF
		for w in game.wolves:
			var d: float = w.position.distance_to(game.hero.position)
			if d<dist:
				mob = w
				dist = d
			if w.tell()=="弹反！" and game.guard_cd<=0:
				key(KEY_K)
			if w.blast>0:
				if not observed:
					observed = true
					await shoot("chief")
				if w.blast<0.23:
					key(KEY_SPACE)
		if dist>2.1 and game.fists_first:
			var diff: Vector3 = mob.position-game.hero.position
			ui.stick = Vector2(diff.x,diff.z).normalized().rotated(ui.yaw)
		else:
			ui.stick = Vector2.ZERO
		if game.strike_cd==0 and (expected!="chief" or observed):
			key(KEY_J)
		await physics_frame
	ui.stick = Vector2.ZERO
	check(trip.task!=expected,expected+" timeout")
	if expected=="chief":
		check(observed,"No chief attack")

# Recreate a previous version's first-act completion to test save migration.
func seed_old_slot() -> void:
	var chosen: String = ["tiger","moon"][pick]
	var item: String = ["ember","dew"][pick]
	var record := {"version":1,"stage":10,"name":"白盒试走","route":-1 if pick==0 else 1,"hp":100,
		"main":chosen,"support":item,"herb":false,"parries":1,"tutorial":true,"elapsed":50.0,
		"outings":1,"entry":"结算","rewards":["cave"],"inventory":{}}
	for id in [chosen,"ember","dew"]:
		record.inventory[id] = {"level":1,"fed":true}
	var file := FileAccess.open(slot,FileAccess.WRITE)
	file.store_string(JSON.stringify(record))
	file.close()

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://.godot")
	for choice in [0,1]:
		pick = choice
		shots = DisplayServer.get_name()!="headless" and pick==0
		slot = file_base+"journey-test-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
		seed_old_slot()
		await start()
		await select_option("resume",0)
		await select_option("end",0)
		trip = game.journey
		await shoot("academy")
		check(FileAccess.file_exists(slot+".legacy"),"Missing v1 snapshot")
		check(game.main=="moon" and game.support=="" and game.inventory.keys()==["moon"],"Legacy item carried over")
		await visit("Tutor")
		await select_option("journey",0)
		await visit("Ring")
		await select_option("journey",0)
		for id in trip.TARGETS:
			await visit(id,false)
			var prior_hits: int = game.step_hits
			key(KEY_J)
			# A kick reaches the puppet after the wind-up, not on button press.
			for frame in 13:
				await physics_frame
				if trip.task=="market" or game.step_hits>prior_hits:
					break
			check(trip.task=="market" or game.step_hits==prior_hits+1,"Missed practice target "+id)
		check(trip.task=="market","Wrong trial "+trip.task)
		await reload_at("market")
		await visit("Trade")
		await select_option("journey",pick)
		await explore("wall",0,0)
		await visit("Exit")
		await shoot("second-gu")
		await select_option("journey",pick)
		check(game.support==["little_light","copper_skin"][pick],"Second Gu")
		check(game.power(game.support)==[36,18][pick],"Light bonus")
		print("PASS II practice, trade, second Gu, v1 migration")
		await explore("flower",1,2)
		await visit("Paw")
		await reload_at("trail")
		check(trip.state.found==["Paw"],"Track lost")
		await visit("Fur")
		await visit("Blood")
		await wave("hunt")
		check(trip.state.fangs==4,"No tusks")
		var before = trip.state.stones
		await visit("Spring")
		await select_option("journey",0)
		await explore("jade",2,3)
		await scene("finals")
		for i in 420:
			if trip.task!="cultivate":
				break
			if absf(trip.pulse()-0.5)<0.09 and trip.timing==0:
				if trip.rhythm==0:
					await shoot("focus")
				key(KEY_E)
			await physics_frame
		check(trip.state.level==2 and trip.task=="team" and trip.state.stones==before+40 and trip.state.fangs==0,"Tusk exchange or cultivation")
		print("PASS III tracks, fight, cultivation")
		await visit("Team")
		await select_option("journey",0)
		for id in ["MountainPath","BoarKing","Wolves"]:
			await visit(id)
			check(ui.choices.size()==1,"Unexpected skip: "+id)
			await select_option("journey",0)
			if id=="BoarKing":
				await battle("boar_intro","boar_win")
			if id=="MountainPath":
				await reload_at("collect")
		await wave("protect")
		await visit("Recipes")
		await shoot("recipe")
		await select_option("journey",pick)
		await scene("stone")
		await battle("stone_start","stone_end")
		await scene("wine")
		check(game.power(game.support)==[54,18][pick] and game.GU[game.moon_id()].reach==[10,20][pick],"Section 106 ratios")
		check(not game.inventory.has(game.moon_id()),"Simulated recipe granted items")
		print("PASS IV beast tide, recipe strength and range")
		await visit("Orders")
		check(ui.choices.size()==1,"Skip cave")
		await select_option("journey",0)
		await explore("listen",6,10)
		await visit("LeftField")
		await wave("skirmish")
		check(trip.state.eyes==6,"Wolf eyes")
		await visit("Gate")
		await select_option("journey",0)
		await reload_at("chief")
		check(trip.state.merit==60 and trip.state.eyes==0,"Section 127")
		await wave("chief")
		await visit("Recap")
		await scene("storm")
		await battle("storm_intro","storm_win")
		await explore("king",11,17)
		await scene("crown")
		await battle("crown_intro","crown_win")
		check(trip.task=="review","Skipped aftermath")
		print("PASS V merit and electric wolf")
		await visit("Lake")
		await select_option("journey",0)
		await reload_at("review")
		await visit("Crane")
		await select_option("journey",0)
		await shoot("veil")
		var old_hp: int = game.hp
		ui.stick = Vector2.UP
		for i in 240:
			await physics_frame
		ui.stick = Vector2.ZERO
		check(game.hp==old_hp and game.hero.position.z>=-40.41,"Veil is not a barrier")
		await visit("Veil")
		await select_option("journey",0)
		await scene("rebirth")
		await shoot("ice")
		await visit("Ice")
		await shoot("epilogue")
		await reload_at("ending")
		check(game.rewards.count("first_volume")==1,"First volume ending")
		await select_option("journey",1)
		await select_option("river_intro",0)
		check(trip.task=="river","No raft")
		for i in 1000:
			if trip.task=="river_end":
				break
			if pick==0:
				var advance: float = -game.hero.position.z
				var desired := -5.5 if advance<13 else (-2.5 if advance<21 else (3.0 if advance<30 else (-4.0 if advance<41 else 3.0)))
				ui.stick = Vector2(clampf(desired-(game.hero.position.x-trip.BASE.x),-1,1),0)
			if i==200:
				await shoot("raft")
			await physics_frame
		ui.stick = Vector2.ZERO
		check(trip.state.bumps==(0 if pick==0 else 2),"River bumps "+str(trip.state.bumps))
		await reload_at("river_end")
		check(game.rewards.count("first_volume")==1,"Repeated completion")
		await select_option("journey",0)
		await select_option("journey",0)
		check(game.journey==null and game.stage==10,"Return to village")
		print("PASS VI barrier, ending, independent river, return. Variant ",pick)
		for suffix in ["",".bak",".tmp",".legacy"]:
			if FileAccess.file_exists(slot+suffix):
				DirAccess.remove_absolute(slot+suffix)
	game.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		var end := Time.get_ticks_msec()+180
		while Time.get_ticks_msec()<end:
			await process_frame
	quit(1 if failed else 0)
