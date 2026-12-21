extends "res://check_chapter.gd"

var alpha

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func wait_shot() -> void:
	for i in 800:
		if alpha.blast>0:
			return
		await physics_frame
	check(false,"Electric attack timeout")

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	game = load("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	key(KEY_6)
	await shoot("pack-intro")
	await select_option("preview_gear",0)
	alpha = game.wolves[0]
	check(alpha.chief and game.wolves.size()==3,"Pack setup")
	await frames(3)
	check(game.journey.marked!=alpha,"Side wolves should start closer")
	touch(ui.action_buttons().use[0])
	check(game.journey.marked==alpha and game.aiming_at(2.8)==null,"Lock ignored reach")
	key(KEY_Q)
	check(alpha.hp==456,"Locked blade chose a flanker")
	key(KEY_E)
	check(not game.journey.lock_chief,"Unlock")
	await wait_shot()
	await frames(20)
	for line in alpha.stripe.get_children():
		var local: Vector3 = alpha.to_local(line.global_position)
		check(absf(absf(local.x)-alpha.HALF_WIDTH)<0.0001 and is_equal_approx(line.global_basis.z.length(),alpha.RANGE),"Strike boundary mismatch")
	await shoot("pack-charge")
	var frozen: float = alpha.blast
	touch(ui.bag_rect().get_center())
	await frames(24)
	check(alpha.blast==frozen,"Pause changed aim timer")
	await select_option("preview_bag",0)
	await frames(66)
	check(game.hp==68 and alpha.arcs.visible,"Stationary player must take one hit")
	await shoot("pack-arc")
	for i in 1500:
		if ui.page=="down":
			break
		await physics_frame
	await select_option("down",0)
	alpha = game.wolves[0]
	check(game.hp==100 and alpha.hp==510 and game.wolves.size()==3,"Reset pack")
	await wait_shot()
	var aim: Vector3 = alpha.heading
	ui.stick = Vector2.RIGHT
	await frames(29)
	ui.stick = Vector2.ZERO
	check(alpha.heading==aim,"Telegraph tracked player")
	await frames(58)
	check(game.hp==100,"Lateral movement failed")
	var initial: int = game.parries
	var flanker := false
	var charge := false
	for i in 490:
		for foe in game.wolves:
			if foe.tell()=="弹反！" and game.guard_cd<=0:
				if foe.chief:
					charge = true
					await shoot("pack-parry")
				else:
					flanker = true
					await shoot("pack-flank")
				touch(ui.action_buttons().guard[0])
		await physics_frame
		if game.parries>=initial+2:
			break
	check(flanker and charge and game.parries>=initial+2 and game.hp==100,"Flank / leader parries")
	if failed:
		return
	# Isolate phase two while keeping both escorts alive.
	alpha.damage(alpha.hp-250)
	for i in 2:
		for j in 520:
			if alpha.blast>0:
				break
			for foe in game.wolves:
				if foe.tell()=="弹反！" and game.guard_cd<=0:
					key(KEY_K)
			await physics_frame
		check(alpha.rapid and alpha.volley_left==2-i,"Missing second warning")
		if i==0:
			await shoot("pack-double")
		await frames(45)
		touch(ui.action_buttons().dodge[0])
		await frames(16)
		check(game.hp==100,"Dodge failed during double discharge")
	check(game.wolves.size()==3,"Expected two surviving flankers")
	alpha.damage(alpha.hp)
	await frames(3)
	check(game.journey.task=="bell" and game.wolves.is_empty(),"Leader defeat did not disperse pack")
	check(game.saved.is_empty() and game.journey.state.merit==0,"Unintended rewards")
	game.queue_free()
	await process_frame
	if shots:
		var until := Time.get_ticks_msec()+250
		while Time.get_ticks_msec()<until:
			await process_frame
	print("PASS pack lock, stripe bounds, pause, electric hit, retry, locked aim, two parries, double shot, scatter and no rewards")
	quit(1 if failed else 0)

