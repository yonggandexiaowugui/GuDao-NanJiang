extends "res://check_chapter.gd"

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	game = preload("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	game.main = "moon"
	game.route = 1
	game.tutorial = true
	game.fists_first = true
	game.enter(game.Step.LONE,true)
	var wolf = game.wolves[0]
	wolf.position = game.hero.position + Vector3.FORWARD*2.1
	game.attack_gap = 9.
	await frames(23)
	touch(ui.action_buttons().attack[0])
	check(game.melee_wait>0 and wolf.hp==90,"Punch hurt before contact")
	await frames(2)
	key(KEY_B)
	touch(ui.motion_rect().get_center())
	check(game.contact.reduce_motion and ui.page=="preview_bag","Cannot disable shake by touch")
	touch(ui.motion_rect().get_center())
	check(not game.contact.reduce_motion,"Cannot restore shake")
	var saved: float = game.melee_wait
	await frames(10)
	check(game.melee_wait==saved and wolf.hp==90,"Contact advanced during pause")
	await select_option("preview_bag",0)
	key(KEY_K)
	await frames(11)
	check(game.melee_wait==0 and wolf.hp==90,"Cancelled punch landed")
	game.guard_cd = 0
	key(KEY_J)
	wolf.position.z -= 3.
	await frames(9)
	check(wolf.hp==90 and game.contact.bursts.is_empty(),"Out of range punch hit")
	wolf.position = game.hero.position+Vector3.FORWARD*1.8
	game.combo_time = 0.
	await frames(15)
	for i in 3:
		touch(ui.action_buttons().attack[0])
		check(game.combo==i+1,"Combo did not advance")
		await frames(11 if i==2 else 8)
		check(wolf.hp==[69,48,15][i] and wolf.recoil>0,"No synchronized damage and recoil")
		check(game.contact.bursts.size()==1 and game.contact.bursts[0].kind==("finish" if i==2 else "fist"),"Impact type mismatch")
		check(wolf.chest.material_overlay!=null,"Contact rim missing")
		if i==2:
			await shoot("kick")
		await frames(14)
		check(wolf.chest.material_overlay==null,"Rim survived recovery")
	key(KEY_M)
	game.contact.emit_at(wolf.global_position+Vector3.UP,"parry",1.,0.,wolf.chest)
	await frames(2)
	check(wolf.chest.material_overlay==null,"Rim visible in reduced mode")
	check(game.camera.h_offset==0. and game.camera.v_offset==0.,"Shake persisted")
	game.clear_fight()
	check(game.contact.bursts.is_empty(),"Impact survived stage transition")
	game.queue_free()
	await process_frame
	if not failed:
		print("PASS melee timing, pause, cancel, miss, triple, recoil, reduced motion")
	quit(1 if failed else 0)
