extends "res://check_cave.gd"

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func preview() -> void:
	if is_instance_valid(game):
		game.queue_free()
	game = preload("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	ui = game.controls
	ui.touch = true

func run() -> void:
	shots = DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().has("--reel")
	preview()
	game.main = "moon"
	game.route = 1
	game.tutorial = true
	game.fists_first = true
	game.enter(game.Step.LONE,true)
	var w = game.wolves[0]
	for stage in 3:
		for i in 200:
			if w.warning.visible and w.lane.get_shader_parameter("stage")==stage:
				break
			await physics_frame
		check(w.warning.visible and w.lane.get_shader_parameter("stage")==stage,"Missing warning stage "+str(stage))
		if failed: return
		if stage==0:
			await frames(14)
			await shoot("track")
		if stage==1:
			await shoot("lock")
	check(w.parry_cue() and w.cue_played and w.last_clip=="Attack","Action and parry tell are out of sync")
	var lens: Camera3D = game.camera
	var a := lens.unproject_position(game.hero.position+Vector3.UP)
	var b := lens.unproject_position(w.position+Vector3.UP*.64)
	check(absf(b.x-a.x)>.12*ui.size.y and absf(ui.yaw)<.001,"Duel subjects overlap or camera stole aim")
	check(game.fill.visible and game.boom<5.,"Duel camera or light inactive")
	check(is_equal_approx(w.lane.get_shader_parameter("path_length"),w.travel),"Lane length mismatch")
	await frames(4)
	touch(ui.action_buttons().guard[0])
	await frames(21)
	check(game.parries==1 and game.contact.push>0,"Parry impulse missing")
	await shoot("duel-impact")
	await frames(22)
	check(game.contact.push==0.,"Camera push persisted")
	game.attack_gap = 9.
	for i in 3:
		touch(ui.action_buttons().attack[0])
		await frames(23)
	check(game.wolves.is_empty() and not game.contact.bursts.is_empty() and game.contact.bursts.back().kind=="finish","Last strike lost before stage transition")
	await frames(15)
	check(game.stage==game.Step.TRACK and game.contact.bursts.is_empty(),"Last strike delayed progression")
	if not OS.get_cmdline_user_args().has("--reel"):
		game.enter(game.Step.PACK,true)
		game.attack_gap = 9.
		await frames(40)
		check(game.boom>5.5 and game.duel_blend==0.,"Group framing stayed tight")
		for enemy in game.wolves:
			check(lens.is_position_in_frustum(enemy.position+Vector3.UP*.6),"Enemy outside group frame")
		await shoot("group-view")
		key(KEY_B)
		var at := lens.transform
		touch(ui.motion_rect().get_center())
		touch(ui.detail_rect().get_center())
		check(game.contact.reduce_motion and game.contact.simple_fx,"Independent settings failed")
		await frames(8)
		check(at.is_equal_approx(lens.transform),"Camera drift during pause")
		await select_option("preview_bag",0)
		game.contact.emit_at(game.hero.position,"finish")
		await frames(3)
		check(game.contact.push==0. and lens.h_offset==0. and lens.v_offset==0.,"Reduced motion leaked")
		var arc = game.crescent()
		check(arc.get_child_count()==0,"Extra trail in simple mode")
		arc.queue_free()
		game.clear_fight()
		await frames(45)
		check(not game.fill.visible and game.framing.length()<.05,"Lighting or focus stuck after battle")
	preview()
	game.choose(8)
	game.choose(2)
	game.choose(0)
	var arena = game.cave.fight
	await frames(32)
	key(KEY_J)
	await frames(34)
	check(arena.longest>=2,"Piercing trail changed damage")
	await frames(53)
	arena.start(2)
	game.choose(0)
	await frames(86)
	check(arena.cue_button()=="guard","Missing white jade cue")
	key(KEY_K)
	await frames(35)
	check(arena.mode==arena.Mode.COVER and arena.closeup>.9 and arena.facing.x<-.99,"Ambush framing failed")
	await shoot("king-guard")
	touch(ui.action_buttons().use[0])
	await frames(44)
	check(arena.coat.mesh==arena.unit.body.mesh,"Coat no longer shares the character mesh")
	key(KEY_J)
	await frames(33)
	preview()
	game.choose(9)
	game.choose(2)
	game.choose(0)
	var boss = game.cave.fight
	await wait_stage(boss.Stage.LURE)
	key(KEY_J)
	ui.stick = Vector2.UP
	await frames(49)
	ui.stick = Vector2.ZERO
	key(KEY_J)
	await frames(29)
	check(boss.cue_button()=="guard" and boss.phase==boss.Stage.WINDUP,"Missing canopy cue")
	check(boss.bug_light.position.distance_to(boss.body[0].position)<2.,"Light lost the head")
	key(KEY_K)
	await frames(14)
	check(boss.covered and boss.cue_button()=="","Stale canopy cue")
	await wait_stage(boss.Stage.COIL)
	await frames(41)
	touch(ui.action_buttons().use[0])
	await frames(34)
	check(boss.phase==boss.Stage.HOLD and game.saved.is_empty(),"Grapple or preview isolation failed")
	game.queue_free()
	await process_frame
	if not failed:
		print("PASS duel, group, camera pause, windup stages, impact decay, shared coat, cavern cues")
	quit(1 if failed else 0)
