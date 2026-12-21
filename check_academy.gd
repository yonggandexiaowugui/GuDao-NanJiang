extends "res://check_chapter.gd"

const ACTOR := preload("res://scripts/academy_actor.gd")
const CLIPS := ["Idle","Walk","Run","Wade","Resist","Awakening","Turn","Listen","Guard","Dodge","Jab","Cross","Kick","Hit","Moon"]

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	slot = file_base+"academy-%s.json"%Time.get_ticks_usec()
	await start()
	await select_option("create",0)
	var student = game.ceremony.scenery.student
	var bones = student.find_children("*","Skeleton3D",true,false)[0]
	check(bones.get_bone_count()==32,"Unexpected rig")
	for clip in CLIPS:
		check(student.animator.has_animation(clip),"Missing "+clip)
		var length: float = student.animator.get_animation(clip).length
		student.sample(clip,length*.38)
		for i in bones.get_bone_count():
			check(bones.get_bone_global_pose(i).is_finite(),clip+" non-finite pose")
	student.sample("Idle",0)
	for i in 12:
		if i>0:
			game.film.next()
		game.film.age = 1.18 if i!=9 else 2.25
		game.film.shot_time = game.film.age
		game.film.frame()
		await process_frame
		if i==2 or i==3 or i==9 or i==0:
			await shoot("opening-"+str(i))
		if i==9:
			var pair = game.ceremony.scenery
			check(pair.rescuer.visible and pair.rescuer.current=="Rescue","Rescue")
			var palm: Vector3 = pair.rescuer.joint("Hand.L")
			check(palm.distance_to(pair.pupil.joint("Neck"))<.38,"Rescue hand disconnected")
		if i==10:
			check(not game.ceremony.scenery.rescuer.visible,"Previous actor still on stage")
	check(game.ceremony.scenery.leader.current=="Turn","Clan leader missing")
	key(KEY_ESCAPE)
	check(student.visible and game.ceremony.steps==0,"Player not restored")
	game.main = "moon"
	game.end_ceremony()
	game.route = 1
	game.tutorial = true
	game.enter(game.Step.LONE,true)
	var wolf = game.wolves[0]
	for i in 240:
		if wolf.tell()=="弹反！":
			break
		await physics_frame
	check(wolf.tell()=="弹反！","No parry cue")
	await shoot("defense-ready")
	touch(ui.action_buttons().guard[0])
	for i in 38:
		await physics_frame
		if game.parries>0:
			break
	check(game.feedback=="弹反" and game.hp==100,"No parry feedback")
	await shoot("defense-response")
	game.dodge_cd = .098
	game.action("dodge")
	check(game.pending=="dodge","Last tenth was not buffered")
	for i in 8:
		await physics_frame
	check(game.pending=="" and game.dodge_cd>.7 and game.academy.current=="Dodge","Queued dodge lost")
	game.action("dodge")
	check(game.pending.is_empty(),"Too early input was queued")
	game.guard_cd = .09
	game.dodge_cd = 0
	game.action("guard")
	game.clear_fight()
	check(game.pending.is_empty() and game.feedback_left==0,"Fight state leaked")
	game.hero.position = game.spawn_point()
	game.spawn_wolf(game.hero.position+Vector3.FORWARD*3,0)
	game.wolves[0].hp = 999
	game.fists_first = false
	game.essence = game.capacity
	game.action("attack")
	for i in 23:
		await physics_frame
	check(game.academy.current=="Moon","Moon motion not playing")
	game.action("attack")
	check(game.pending=="attack","Failed to buffer moon blade")
	for i in 7:
		await physics_frame
	check(game.pending.is_empty() and game.strike_cd>.32 and game.academy.animator.current_animation_position<.12,"Buffered moon blade did not restart")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(slot+suffix)
	game.queue_free()
	await process_frame
	if not failed:
		print("PASS skeleton, 15 actions, rescue, control return, timing buffer and parry")
	quit(1 if failed else 0)
