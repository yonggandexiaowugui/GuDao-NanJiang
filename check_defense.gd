extends "res://check_chapter.gd"

func approach(cue: String) -> void:
	game.hp = 100
	game.enter(game.Step.LONE,true)
	var wolf = game.wolves[0]
	for i in 240:
		if wolf.warning.visible:
			if cue=="early" and wolf.remaining<=0.44:
				return
			if cue=="red" and wolf.tell()=="弹反！":
				return
		await physics_frame
	check(false,"No attack cue")

func wait_impact() -> void:
	for i in 55:
		await physics_frame

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://.godot")
	slot = file_base+"defense-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	await start()
	await select_option("create",0)
	await opening()
	game.route = 1
	game.tutorial = true
	await approach("early")
	touch(ui.action_buttons().guard[0])
	await wait_impact()
	check(game.hp==94 and game.parries==0,"Early block")
	await approach("red")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var remaining = game.wolves[0].remaining
	await wait_impact()
	check(ui.page=="bag" and game.wolves[0].remaining==remaining,"Background did not pause encounter")
	await select_option("bag",0)
	touch(ui.action_buttons().guard[0])
	await wait_impact()
	check(game.hp==100 and game.parries==1,"Parry on first red frame")
	await approach("red")
	var stick_event := InputEventScreenTouch.new()
	stick_event.index = 1
	stick_event.position = ui.center()+Vector2.RIGHT*60
	stick_event.pressed = true
	root.push_input(stick_event,true)
	touch(ui.action_buttons().dodge[0])
	for i in 18:
		await physics_frame
	stick_event.pressed = false
	root.push_input(stick_event,true)
	await wait_impact()
	check(game.hp==100 and game.hero.position.x > 9.5 and ui.stick.is_zero_approx(),"Two-finger dodge")
	check(game.feedback=="闪避","Dodge through locked path missed its feedback")
	await approach("red")
	game.hp = 10
	await wait_impact()
	check(game.hp==0 and ui.page=="down","Player death")
	await select_option("down",0)
	check(game.stage==game.Step.LONE and game.hp==100 and game.wolves.size()==1,"Retry")
	check(game.save_ok,"Retry save")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(slot+suffix)
	if not failed:
		print("PASS early block, focus pause, first red parry, two-finger dodge, down, retry")
	quit(1 if failed else 0)

