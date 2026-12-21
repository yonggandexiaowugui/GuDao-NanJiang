extends "res://check_chapter.gd"

var arena

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func tap(name: String) -> void:
	check(ui.action_buttons().has(name),"Missing action "+name)
	if not failed:
		touch(ui.action_buttons()[name][0])

func approach(goal: Vector3) -> void:
	for i in 260:
		var d: Vector3 = goal-arena.unit.position
		if d.length()<1.35:
			break
		ui.stick = Vector2(d.x,d.z).normalized()
		await physics_frame
	ui.stick = Vector2.ZERO

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	game = load("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	await select_option("preview",8)
	await select_option("cave_intro",2)
	arena = game.cave.fight
	await shoot("pack-intro")
	await select_option("stone_start",0)
	await frames(30)
	key(KEY_J)
	await frames(11)
	await shoot("stone-moon")
	await frames(22)
	check(arena.longest>=2 and arena.mana==34,"Piercing shot")
	key(KEY_B)
	var saved: float = arena.clock
	await frames(15)
	check(arena.clock==saved,"Pause clock")
	await select_option("stone_pause",0)
	for i in 240:
		if arena.foes.any(func(foe): return foe.stage==1):
			break
		await physics_frame
	await frames(32)
	await shoot("headbutt")
	tap("guard")
	await frames(37)
	check(arena.hp==100 and arena.mana<32,"White jade guard hp %d sea %.1f" % [arena.hp,arena.mana])
	ui.stick = Vector2.RIGHT
	tap("dodge")
	await frames(19)
	ui.stick = Vector2.ZERO
	check(arena.unit.position.x>2,"Dodge")
	for i in 1500:
		if ui.page!="":
			break
		if arena.attack_cd<=0:
			key(KEY_Q)
		await physics_frame
	check(ui.page=="stone_start" and arena.round_id==1,"Melee pack clear "+ui.page)
	if failed: return
	await select_option("stone_start",0)
	for i in 600:
		if arena.rush==3 or ui.page!="":
			break
		if arena.state_time>1.95 and arena.guard==0:
			if arena.rush==0:
				await shoot("pursuit")
			tap("guard")
		elif arena.state_time<1.5 and arena.attack_cd<=0 and arena.closest():
			key(KEY_J if arena.mana>24 else KEY_Q)
		await physics_frame
	check(arena.hp>0 and arena.rush==3,"Pursuit survival")
	if failed: return
	await approach(arena.GATE)
	tap("use")
	await select_option("stone_start",0)
	await frames(120)
	await select_option("stone_down",0)
	check(arena.round_id==2 and arena.mana==11,"Retry only current round")
	await frames(81)
	await shoot("ambush")
	tap("guard")
	await frames(40)
	check(arena.mode==arena.Mode.COVER and arena.mana==6,"Guard timing")
	tap("use")
	await frames(25)
	await shoot("cloak")
	tap("attack")
	await frames(32)
	check(arena.mode==arena.Mode.FALLBACK and arena.mana==1,"Counter window")
	await approach(arena.GATE)
	tap("use")
	await select_option("stone_start",0)
	for i in 720:
		if arena.mode!=arena.Mode.RECLAIM or ui.page!="":
			break
		if arena.attack_cd<=0 and arena.mana>=10:
			key(KEY_J)
		elif arena.attack_cd<=0:
			key(KEY_Q)
		await physics_frame
	check(arena.mode==arena.Mode.CLAIM,"Clear path")
	await frames(34)
	await shoot("new-king")
	key(KEY_J)
	await frames(32)
	check(arena.mode==arena.Mode.PICKUP,"Drove new king off")
	await approach(arena.CORPSE)
	key(KEY_E)
	await select_option("stone_end",0)
	check(game.cave==null and ui.page=="preview" and game.saved.is_empty() and game.inventory.is_empty(),"Scene return")
	await select_option("preview",8)
	await select_option("cave_intro",0)
	game.cave.advance(4)
	game.cave.avatar.position = game.cave.mark
	key(KEY_E)
	await select_option("cave_note",0)
	await select_option("stone_start",0)
	arena = game.cave.fight
	var foe = arena.foes[0]
	foe.stage = 2
	foe.from = arena.unit.position+Vector3.FORWARD*1.6
	foe.aim = arena.unit.position
	foe.body.position = foe.from
	foe.timer = .16
	arena.tick_foe(foe,.06)
	check(arena.hp==100,"Damaged by airborne headbutt")
	arena.tick_foe(foe,.11)
	check(arena.hp==82 and arena.push.length()>7.9,"No impact impulse on direct hit")
	var count: int = arena.foes.size()
	arena.action("alternate")
	check(arena.foes.size()<count,"No melee hit at zero distance")
	check(not arena.crumbling.is_empty(),"No petrification")
	var killed = arena.crumbling[0].actor
	arena.stone_fall(.17)
	check(not killed.skin.visible and arena.crumbling[0].shards.instance_count==9,"Stone remains")
	arena.stone_fall(.45)
	check(arena.crumbling.is_empty() and killed.is_queued_for_deletion(),"Stale remains")
	key(KEY_B)
	await select_option("stone_pause",1)
	check(game.cave.fight==null and game.cave.point==4 and ui.page=="","Forest exit")
	key(KEY_B)
	await select_option("cave_pause",1)
	game.show_summary()
	await select_option("end",2)
	await select_option("stone_start",1)
	check(ui.page=="end" and game.cave==null,"Return from summary")
	ui.menu("wine_note","第 121 节","演练",["继续","战斗"])
	await select_option("wine_note",1)
	await select_option("stone_start",1)
	check(ui.page=="wine_note" and game.cave==null,"Return from wine recap")
	game.queue_free()
	await process_frame
	if shots:
		var until := Time.get_ticks_msec()+230
		while Time.get_ticks_msec()<until:
			await process_frame
	print("PASS pierce, guard, pursuit, dodge, fists, retry, cloak counter, reclaim, save isolation")
	quit(1 if failed else 0)
