extends Node3D

# The walk stores named route stops separately from the player's river progress.
const SET := preload("res://scripts/first_act_set.gd")
# Set, seconds, scene heading, speaker, subtitle. Quoted lines follow the supplied text.
const CUTS := {
	"rain":[
		["window",3.3,"第一节   ·   青茅山","方源","古月山寨，这是五百年前？！"],
		["window",3.1,"第一节   ·   青茅山","方源","春秋蝉果真起作用了……"],
		["hall",3.8,"第四节   ·   家主阁前","学堂家老","今天是开窍大典，是你们人生的重大转折点。"],
		["steps",3.6,"第四节   ·   地下溶洞","学堂家老","随我来吧。"],
		["bank",3.2,"第四节   ·   地下河","学堂家老","古月陈博。"],
		["bank",2.8,"第四节   ·   古月陈博","学堂家老","古月陈博，三步，没有蛊师资质。","chen",3],
		["bank",3.1,"第四节   ·   古月漠北","学堂家老","好，古月漠北，乙等资质，来这里，让我看看你的元海。","mo",36],
		["bank",2.8,"第四节   ·   古月赤城","学堂家老","又一个乙等！","chi",36],
		["bank",4.4,"第六节   ·   古月方源","族人","什么？方源走了二十七步？原来他只有丙等资质？！","yuan",27],
		["bank",3.8,"第六节   ·   失足落水","方源","去吧，未来的路，会很精彩呢。","rescue"],
		["bank",4.5,"第六节   ·   古月方正","学堂家老","天呐，甲等资质！！！","zheng",43],
		["bank",3.4,"第六节   ·   族长","古月博","谁都别争了。这个孩子谁栽培，都没有本族长亲自栽培的好。","leader"],
	],
	"wine":[
		["inn",2.7,"第十二节   ·   客栈","方源","小二，给我上坛青竹酒。"],
		["inn",2.3,"第十二节   ·   客栈","店小二","蛊师大人，您的酒！"],
		["bamboo",3.8,"第十三节   ·   青矛竹林","方源的记忆","前世，有人凭酒香引来酒虫，循着它找到了花酒行者的遗骸。"],
		["bamboo",2.4,"第十三节   ·   青矛竹林","方源心想","是酒虫！"],
		["bamboo",3.3,"第十四节   ·   青矛竹林","酒虫引路","方源没有伸手去捉。他在等酒虫喝醉，带他回巢。"]
	],
	"echo":[
		["roots",3.0,"第十四节   ·   石缝秘洞","枯藤之下","方源收起熟睡的酒虫，拨开了纠缠的枯藤。"],
		["roots",2.6,"第十四节   ·   石缝秘洞","方源","终于找到你了，花酒行者。"],
		["roots",2.0,"第十四节   ·   石缝秘洞","身后的声音","你动一下试试？"],
		["wall",2.8,"第十五节   ·   石壁留影","方源","你是想要酒虫？我可以给你。"],
		["wall",3.7,"第十六节   ·   石壁留影","留影存声蛊","身后空无一人。石壁上，四代族长正跪在花酒行者脚下。"],
		["sea",3.4,"第十九节   ·   方源的空窍","酒虫反噬","回去炼化酒虫时，方源遭到反噬。元海翻腾，一道蝉影浮现。"],
		["sea",3.8,"第十九节   ·   方源的空窍","方源","没有想到春秋蝉竟然跟随着我一起重生了！"]
	]
}
var game
var clip := ""
var index := -1
var age := 0.0
var shot_time := 0.0
var paused := false
var stage_set
var lane
var lens := Camera3D.new()
var beat: Array
var shot_total := 0.0
var ambience := AudioStreamPlayer.new()
var accent := AudioStreamPlayer.new()
var rain_sound: AudioStreamWAV
var pluck: AudioStreamWAV

# Generate one short pluck and a seamless rain bed. Playback speed supplies the variations.
func prepare_audio() -> void:
	add_child(ambience)
	add_child(accent)
	if DisplayServer.get_name()=="headless":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5201
	var n := 18000
	var wash := PackedByteArray()
	var note := PackedByteArray()
	wash.resize(n*2)
	note.resize(n*2)
	var bass := 0.0
	var drop := 0.0
	var pitch := 0.0
	for i in n:
		var t := float(i)/16000
		var white := rng.randf_range(-1,1)
		bass = 0.93*bass+0.07*white
		if rng.randf()<0.0014:
			drop = rng.randf_range(0.13,0.45)
			pitch = rng.randf_range(1120,2200)
		drop *= 0.989
		wash.encode_s16(i*2,int((bass+white*0.13+drop*sin(t*TAU*pitch))*12800))
		var phase := TAU*293.66*t
		var envelope := minf(t*260,1)*exp(-4.8*t)*(1-t/1.125)
		note.encode_s16(i*2,int((sin(phase)+0.32*sin(phase*2.01)+0.15*sin(phase*3.03))*envelope*18500))
	rain_sound = AudioStreamWAV.new()
	rain_sound.mix_rate = 16000
	rain_sound.format = AudioStreamWAV.FORMAT_16_BITS
	rain_sound.data = wash
	rain_sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	rain_sound.loop_end = n
	pluck = AudioStreamWAV.new()
	pluck.format = AudioStreamWAV.FORMAT_16_BITS
	pluck.mix_rate = 16000
	pluck.data = note
	accent.stream = pluck
	ambience.stream = rain_sound

func sound_cut() -> void:
	if not pluck:
		return
	var wet: bool = beat[0] in ["window","bank","wall","roots"]
	if wet:
		ambience.pitch_scale = 1.0 if beat[0]=="window" else 0.62
		ambience.volume_db = -11.0 if beat[0]=="window" else -16.0
		if not ambience.playing:
			ambience.play()
	else:
		ambience.stop()
	accent.volume_db = -14
	accent.pitch_scale = {"rain":[0.75,1.0,1.5,1.12,.91,.72,1.24,1.38,.83,.68,2.0,1.16],"wine":[2.0,0.54,1.0,1.5,2.0],"echo":[0.67,0.5,0.32,0.75,1.0,0.5,1.5]}[clip][index]
	accent.play()


func start(level, id: String, stop := -1) -> void:
	game = level
	clip = id
	position = Vector3(580,0,0)
	add_child(lens)
	lens.current = true
	lens.far = 78
	game.controls.menu("film","","",[])
	prepare_audio()
	if clip=="rain" and stop>=0:
		begin_walk(stop)
		sound_cut()
		return
	next()

func begin_walk(stop := 0) -> void:
	index = 1
	beat = CUTS.rain[1]
	if stage_set:
		stage_set.hide()
		stage_set.queue_free()
	stage_set = preload("res://scripts/ritual_sets.gd").new()
	add_child(stage_set)
	stage_set.build("hall",lens)
	lane = preload("res://scripts/village_walk.gd").new()
	stage_set.add_child(lane)
	lane.populate(lens,game.rain,stop)
	age = 0.
	game.controls.queue_redraw()

func forward() -> void:
	if clip=="rain" and index==1 and not lane:
		begin_walk()
	else:
		next()

func next() -> void:
	var previous: String = beat[0] if not beat.is_empty() else ""
	index += 1
	if index==CUTS[clip].size():
		finish()
		return
	beat = CUTS[clip][index]
	age = 0
	if lane:
		lane.hide()
		lane.queue_free()
		lane = null
		game.controls.menu("film","","",[])
		shot_time = 0.
		shot_total = beat[1]
		game.checkpoint()
	elif previous!=beat[0]:
		if stage_set:
			stage_set.hide()
			stage_set.queue_free()
			stage_set = null
		shot_time = 0
		shot_total = 0
		for row in CUTS[clip]:
			if row[0]==beat[0]:
				shot_total += row[1]
		if beat[0]=="bank":
			lens.environment = game.camera.environment
		else:
			stage_set = preload("res://scripts/ritual_sets.gd").new() if beat[0] in ["hall","steps"] else SET.new()
			add_child(stage_set)
			stage_set.build(beat[0],lens)
	sound_cut()
	frame()

func frame() -> void:
	if stage_set:
		stage_set.pose(shot_time)
	elif beat.size()==6:
		if beat[5]=="rescue":
			rescue()
		else:
			var cast_group = game.ceremony.scenery
			cast_group.pupil.hide()
			cast_group.rescuer.hide()
			cast_group.spray.hide()
			for light in game.ceremony.motes:
				light.hide()
			cast_group.bounce.position = cast_group.leader.position+Vector3(-.68,2.4,-1.56)
			cast_group.leader.sample("Turn",minf(1.3,age*.48))
			cast_group.leader.emote(age,"resolute",age<3.19)
			var at: Vector3 = cast_group.leader.global_position+Vector3.UP*1.58
			lens.global_position = at+Vector3(-1.41+.21*age,.21,-3.38+.32*age)
			lens.fov = 28
			lens.look_at(at)
	elif beat.size()==7:
		var river = game.ceremony
		var boy = river.scenery.pupil
		var n: int = beat[6]
		var role: String = beat[5]
		var end := 2.45 if n in [27,43] else 1.72
		var walk := smoothstep(0.0,end,age)
		boy.dress(role)
		boy.rotation = Vector3.ZERO
		river.scenery.rescuer.hide()
		river.scenery.spray.hide()
		river.scenery.cross_river(Vector3.ZERO,age,0,0)
		river.scenery.student.hide()
		boy.show()
		boy.position = Vector3(0,0,-river.BANK-(n-mini(n,6)*(1.0-walk))*river.STRIDE)
		if age<end-.07:
			boy.sample("Resist",fposmod(age*1.78,1.466))
		else:
			boy.sample("Hit" if n<10 else "Awakening",minf(age-end+.07,1.7))
		river.draw_hope(boy.position,age,0 if n==3 and age>end else mini(16,ceili(n*.36)))
		if n>=10:
			var gather := smoothstep(end-.44,end+.08,age)
			for mote in river.motes:
				mote.position = mote.position.lerp(boy.position+Vector3(0,.98,-.18),gather)
				if gather>=1.:
					mote.hide()
		var focus: Vector3 = boy.global_position
		focus.y = river.global_position.y+1.07
		var reveal := smoothstep(end-.75,beat[1],age)
		lens.fov = 48-4*reveal
		var side := 1.0 if role in ["yuan","mo"] else -1.0
		lens.global_position = focus+Vector3(side*(2.2-reveal*1.02),1.16-.86*reveal,-3.65+1.19*reveal)
		lens.look_at(focus)
		if age>end+.69 and role in ["yuan","zheng"]:
			var close := smoothstep(end+.69,beat[1],age)
			boy.emote(age,"resolute" if role=="yuan" else "startled")
			var eyes: Vector3 = boy.joint("Head")+Vector3.UP*.052
			lens.global_position = eyes+Vector3(side*(.59-.24*close),.085,-1.52+.23*close)
			lens.fov = 29
			lens.look_at(eyes)
	else:
		var u := smoothstep(0.0,beat[1],shot_time)
		var start: Vector3 = game.ceremony.position
		lens.fov = 54+u*10
		lens.global_position = start+Vector3(3.6*(1-u),5.1-u*2.1,1+u*4.2)
		lens.look_at(start+Vector3(0,0.72,-13+u*9))
	game.controls.queue_redraw()

func rescue() -> void:
	var river = game.ceremony
	var set_river = river.scenery
	var boy = set_river.pupil
	var brother = set_river.rescuer
	var rise := smoothstep(1.35,2.46,age)
	var fall := smoothstep(.21,.95,age)*(1.-rise)
	boy.dress("zheng")
	boy.show()
	brother.show()
	for light in river.motes:
		light.hide()
	boy.position = Vector3(.19,-.028*fall,-1.63-1.53*smoothstep(0,1.08,age)-.92*rise)
	boy.rotation.x = -.80*fall
	boy.sample("Dodge",.112*fall)
	brother.position = Vector3(-.47,0,-3.98)
	brother.rotation.y = -PI/2
	brother.sample("Rescue",minf(age,3.0))
	boy.emote(age,"startled",age>1.2 and age<1.63)
	brother.emote(age,"smile" if age>2.3 else "resolute",age>1.75 and age<3.64)
	var grasp := smoothstep(.64,1.1,age)*(1.-smoothstep(2.22,2.92,age))
	var collar: Vector3 = boy.joint("Neck") + Vector3(-.09,0,.05)
	var hand: Vector3 = brother.joint("Hand.L") + Vector3(.065,0,0)
	var diff := collar-hand
	brother.position += Vector3(diff.x,0,diff.z)*grasp
	set_river.splash_at(age)
	set_river.cross_river(boy.position,age,0,0)
	set_river.student.hide()
	var here: Vector3 = river.position+Vector3(0,1.-.25*fall,-3.64-.55*rise)
	lens.fov = 42
	lens.global_position = here+Vector3(-1.3+.82*rise,1.27-.73*rise,-4.32+rise*.8)
	lens.look_at(here)

func tick(dt: float) -> void:
	if paused:
		return
	if lane:
		lane.update_walk(dt,game.controls.movement())
		if lane.milestone()>lane.last_stop:
			lane.last_stop = lane.milestone()
			game.checkpoint()
		if ambience.playing:
			ambience.volume_db = -45.+32.*smoothstep(30.,50.,lane.pupil.position.z)
		game.controls.queue_redraw()
		return
	age += dt
	shot_time += dt
	if age>=beat[1]:
		forward()
	else:
		frame()

func set_paused(value: bool) -> void:
	paused = value
	if lane:
		game.controls.menu("film","","",[])
		if lane.shower:
			lane.shower.speed_scale = 0. if value else 1.
	if pluck:
		accent.stream_paused = value
		ambience.stream_paused = value
	game.controls.queue_redraw()

func skip_rect() -> Rect2:
	return Rect2(game.controls.size.x-184,23,148,64)

func pause_rect() -> Rect2:
	return Rect2(game.controls.size.x-312,23,116,64)

func press(at: Vector2) -> void:
	if skip_rect().has_point(at) and lane:
		if paused:
			set_paused(false)
		next()
	elif skip_rect().has_point(at):
		finish()
	elif paused or pause_rect().has_point(at):
		set_paused(not paused)
	elif lane:
		if lane.join_rect(game.controls).has_point(at):
			advance()
	else:
		advance()

func advance() -> void:
	if paused:
		set_paused(false)
		return
	if lane:
		if lane.ready_at_hall():
			next()
		return
	# A reader tapping through dialogue still sees the start of each action.
	if age<0.18:
		return
	shot_time += beat[1]-age
	forward()

func finish() -> void:
	if clip=="rain":
		game.ceremony.scenery.pupil.hide()
		game.ceremony.scenery.rescuer.hide()
		game.ceremony.scenery.spray.hide()
		game.ceremony.scenery.leader.sample("Idle",0)
		game.ceremony.scenery.student.show()
		game.ceremony.scenery.cross_river(game.hero.position-game.ceremony.position,0,0,0)
		for mote in game.ceremony.motes:
			mote.hide()
	game.camera.current = true
	game.film = null
	if clip=="rain" and index<2:
		game.checkpoint()
	game.controls.close_menu()
	hide()
	queue_free()
	game.after_film(clip)

func draw_hud(ui) -> void:
	var w: float = ui.size.x
	var h: float = ui.size.y
	if lane:
		lane.draw_route(ui,paused)
		if not game.save_ok:
			ui.label("存档失败，请检查存储空间",Vector2(39,153),21,Color("ff765c"))
		for r in [pause_rect(),skip_rect()]:
			ui.panel(r,Color("11222dbb"))
		ui.label("继续" if paused else "暂停",pause_rect().get_center()+Vector2(0,8),23,ui.WHITE,true)
		ui.label("直接集合",skip_rect().get_center()+Vector2(0,8),23,ui.FAINT,true)
		return
	if stage_set and beat[0]=="window":
		for drop in stage_set.drops:
			var p: Vector3 = drop
			p.y = fposmod(p.y-shot_time*3.85,4.0)
			p.x += p.y*0.12
			if absf(p.x)<2.41 and p.y>0.91 and p.y<3.21:
				var a := lens.unproject_position(global_position+p)
				ui.draw_line(a,a+Vector2(1,10),Color("c7f1ff69"),1.6,true)
	if beat.size()==7 and beat[6]>=10:
		var dt := age-(2.45 if beat[6] in [27,43] else 1.72)
		if dt>-.04 and dt<.64:
			var src: Vector3 = game.ceremony.scenery.pupil.global_position
			var p := lens.unproject_position(src+Vector3(0,.98,-.19))
			var u := (dt+.04)/.68
			var light := Color("fff2c2")
			light.a = pow(1.-u,2.)
			for i in 16:
				ui.draw_circle(p,(1.+i)*5.5*sqrt(u),Color(light,.082*light.a))
			for i in 14:
				var ray := Vector2.RIGHT.rotated(i*TAU/14)
				var r := sqrt(u)*(108.+sin(i*4.3)*38.)
				ui.draw_line(p+ray*r*.62,p+ray*r,light,2.3,true)
	var fade := clampf(1.0-shot_time*5,0,1)
	if not paused and fade>0:
		ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color(0.015,0.035,0.05,fade))
	ui.draw_rect(Rect2(0,0,w,104),Color("071219bb"))
	ui.draw_rect(Rect2(0,h-159,w,159),Color("061119ed"))
	ui.draw_rect(Rect2(49,39,4,32),ui.GOLD)
	ui.label(beat[2],Vector2(71,64),25,ui.GOLD)
	for r in [pause_rect(),skip_rect()]:
		ui.panel(r,Color("11222dbb"))
	ui.label("继续" if paused else "暂停",pause_rect().get_center()+Vector2(0,8),23,ui.WHITE,true)
	ui.label("跳过本段",skip_rect().get_center()+Vector2(0,8),23,ui.FAINT,true)
	ui.label("方正" if beat.size()==6 and beat[5]=="rescue" and age<1.75 else beat[3],Vector2(w/2,h-116),24,ui.GOLD,true)
	var line: String = beat[4]
	if beat.size()==7 and age<(2.38 if beat[6] in [27,43] else 1.65):
		line = "……"
	elif beat.size()==7 and beat[6]==43 and age<3.06:
		line = "四十三步！"
	elif beat.size()==6 and beat[5]=="rescue" and age<1.75:
		line = "哥……" if age>1.2 else "……"
	ui.label(line,Vector2(w/2,h-68),31,ui.WHITE,true)
	var step: float = 246.0/CUTS[clip].size()
	for i in CUTS[clip].size():
		var r := Rect2(w/2-123+i*step,h-40,step-6,4)
		ui.draw_rect(r,Color("465862"))
		if i<=index:
			r.size.x *= age/beat[1] if i==index else 1.0
			ui.draw_rect(r,ui.GOLD)
	ui.label("点击继续" if paused else ("轻触下一句" if ui.touch else "空格 下一句    Esc 跳过"),Vector2(w-173,h-27),18,ui.FAINT,true)

