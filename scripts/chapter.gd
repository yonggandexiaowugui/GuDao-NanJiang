extends "res://scripts/combat.gd"

const SAVE := preload("res://scripts/rain_save.gd")
const NODES := ["开窍","草人傀儡","客栈","青矛竹林","对练","林中","对练","石缝","回寨","学堂","结算","青茅山","月兰花海","学堂蛊室","炼化月光蛊"]
const CEREMONY := preload("res://scripts/ceremony.gd")
var ceremony
var academy
var film
var cave
const CAVE_REPLAY := preload("res://scripts/legacy_cave.gd")
var stones := 4
var aptitude := false
var petals := 0
var save := SAVE.new()
var player_name := "阿青"
var route := 0
var outings := 0
var rewards := []
var saved := {}
var inventory := {}
var guide: Node3D
var coach_active := false
var coach_delay := 0.0
var save_ok := true
var moonlit := false
var trail: Node3D
var beacon: MeshInstance3D
var rain: GPUParticles3D
var goal := Vector3.ZERO
var objective := ""
var interact := ""
var tutorial := false
var combat_blend := 0.0
var signs: Array[Node] = []

func build_level() -> void:
	camera.environment.fog_density = 0.014
	camera.environment.fog_light_color = Color("526d81")
	camera.environment.background_color = Color("688391")
	camera.environment.ambient_light_color = Color("a7bdde")
	camera.environment.ambient_light_energy = 0.44
	for n in get_children():
		if n is DirectionalLight3D:
			n.directional_shadow_max_distance = 28.
			n.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			n.light_energy = 0.29
			n.light_color = Color("cadaff")
	controls.pitch = 0.37
	configure_combat()
	fill = OmniLight3D.new()
	add_child(fill)
	fill.omni_range = 5.6
	fill.hide()
	var landscape := preload("res://scripts/mountain_scenery.gd").new()
	add_child(landscape)
	landscape.setup(self)
	signs = find_children("*","Label3D",true,false)
	for sign in signs:
		sign.pixel_size = 0.009
		sign.visibility_range_begin = 2.5
	trail = Node3D.new()
	add_child(trail)
	beacon = part(self,Vector3.ZERO,Vector3(0.36,0.36,0.36),"ffdf8b")
	beacon.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon.rotation.z = PI/4
	# Only a small local shower follows the player.
	if DisplayServer.get_name() != "headless":
		rain = GPUParticles3D.new()
		var drops := ParticleProcessMaterial.new()
		drops.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		drops.emission_box_extents = Vector3(8,0.1,8)
		drops.gravity = Vector3(-2,-26,0)
		drops.direction = Vector3(0,-1,0)
		drops.spread = 0
		drops.initial_velocity_min = 9
		drops.initial_velocity_max = 13
		rain.process_material = drops
		rain.amount = 380
		rain.lifetime = 0.66
		rain.visibility_aabb = AABB(Vector3(-10,-12,-10),Vector3(20,14,20))
		var drop := BoxMesh.new()
		drop.size = Vector3(0.012,0.18,0.012)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("b5e3ff66")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		drop.material = mat
		rain.draw_pass_1 = drop
		add_child(rain)

func _ready() -> void:
	super._ready()
	configure_pose()
	for node in torso.get_children():
		if node!=copper_glow:
			node.hide()
	academy = preload("res://scripts/academy_actor.gd").new("player")
	torso.add_child(academy)
	academy.position.y = -.9
	open_title()
	refresh_goal()
	update_view(0)

func is_story() -> bool:
	return true

func open_title() -> void:
	saved = save.load_slot()
	if saved.is_empty():
		open_creation()
	else:
		controls.menu("resume","第一卷  ·  青茅山","%s   /   %s   /   %s\n%s" % [saved.name,GU[saved.main].title if saved.main!="" else "尚未选蛊",saved.get("entry",NODES[int(saved.stage)]),
			"主存档损坏，已找回上次备份。" if save.recovered else ("旧版白盒已校正，停用旧道具并保留章节进度。" if saved.get("migrated",false) else "继续上次的进度。")],["继续游玩","重新开窍"])

func play_film(id: String, stop := -1) -> void:
	film = preload("res://scripts/first_act.gd").new()
	add_child(film)
	film.start(self,id,stop)

func after_film(id: String) -> void:
	match id:
		"wine":
			route = -1
			controls.yaw = 0.0
			controls.pitch = 0.37
			enter(Step.TRAIL)
			hint("月下竹林  ·  沿白光前行",2.4)
		"echo":
			enter(Step.HOME)
			hint("同届学员  ·  返回学堂喂养月光蛊",3)
	update_view(0)

func open_creation() -> void:
	controls.menu("create","春雨开窍","明日，古月山寨将举行开窍大典。\n你与方源同届。先为自己取名，选定惯用招式。",[
		"基础拳脚优先\n近身连击，不耗真元","月刃优先\n催动月光蛊，射程十米"])

func preview(id: String) -> String:
	return "%s\n%s" % [GU[id].title,GU[id].description]

func start_ceremony(step: int, state := {}) -> void:
	controls.close_menu()
	stage = step
	aptitude = true
	capacity = CEREMONY.CAP
	ceremony = CEREMONY.new()
	add_child(ceremony)
	ceremony.setup(self,state)

func end_ceremony() -> void:
	torso.show()
	stones = ceremony.stones
	ceremony.queue_free()
	ceremony = null
	camera.environment.background_color = Color("688391")
	camera.environment.fog_light_color = Color("526d81")
	camera.environment.fog_density = 0.014
	controls.pitch = 0.37
	controls.yaw = 0
	hero.position = Vector3.ZERO
	hero.rotation.y = 0
	enter(Step.SHOP)
	hint("月光蛊炼成  ·  行囊可内视空窍",3)

func checkpoint() -> void:
	for id in [main,support]:
		if not id.is_empty():
			if not inventory.has(id):
				inventory[id] = {"level":1,"fed":false}
			if stage in [Step.TRAIN,Step.TRIAL,Step.DONE,Step.JOURNEY] and id=="moon":
				inventory[id].fed = true
	var data := {"version":SAVE.VERSION, "stage":stage,"name":player_name,"route":route,
		"main":main,"support":support,"hp":hp,"fists":fists_first,"petals":petals,"inventory":inventory.duplicate(true),
		"aptitude":aptitude,"stones":stones,"sea":essence,
		"entry":NODES[stage],"rewards":rewards,"outings":outings,"tutorial":tutorial,
		"parries":parries,"last_hit":last_hit,"last_cost":last_cost,"elapsed":elapsed,"unlocked":outings>0}
	if ceremony:
		data.ceremony = ceremony.snapshot()
		data.stones = ceremony.stones
		if film and film.clip=="rain" and film.index<2:
			var stop: int = film.lane.last_stop if film.lane else 0
			data.ceremony.street = stop
			data.entry = ["古月山寨 · 卧房","古月山寨 · 竹楼","古月山寨 · 长街","家主阁 · 广场"][stop]
	if journey:
		data.journey = journey.state.duplicate(true)
		data.entry = journey.save_label()
	save_ok = save.write(data)
	if save_ok:
		saved = data
	else:
		hint("写入失败，请检查本地存储空间",3)

func resume_slot() -> void:
	main = saved.main
	support = saved.support
	route = int(saved.route)
	player_name = saved.name
	hp = clampi(int(saved.hp),1,100)
	fists_first = saved.fists
	petals = int(saved.petals)
	rewards = saved.rewards.duplicate()
	inventory = saved.inventory.duplicate(true)
	outings = int(saved.outings)
	tutorial = saved.get("tutorial",false)
	parries = int(saved.get("parries",0))
	last_hit = int(saved.get("last_hit",0))
	last_cost = int(saved.get("last_cost",0))
	elapsed = float(saved.get("elapsed",0))
	aptitude = saved.get("aptitude",false)
	stones = int(saved.get("stones",4))
	capacity = CEREMONY.CAP if aptitude else 100.0
	if saved.stage>=Step.FLOWERS:
		start_ceremony(int(saved.stage),saved.ceremony)
		var stop = saved.ceremony.get("street")
		if stage==Step.FLOWERS and ceremony.steps==0 and save.integer_in(stop,0,3):
			play_film("rain",int(stop))
	elif saved.stage==Step.JOURNEY:
		begin_journey(saved.journey)
	else:
		enter(int(saved.stage),true)
		if aptitude:
			essence = float(saved.sea)

func begin_journey(data := {}) -> void:
	stage = Step.JOURNEY
	trail.hide()
	if is_instance_valid(guide):
		guide.hide()
	journey = preload("res://scripts/journey.gd").new()
	add_child(journey)
	journey.setup(self,data)

func return_home() -> void:
	stones = int(journey.state.stones)
	journey.queue_free()
	journey = null
	target.position = Vector3(-1.6,0,-3.4)
	target.visible = true
	camera.environment.fog_light_color = Color("526d81")
	camera.environment.background_color = Color("688391")
	camera.environment.ambient_light_color = Color("a7bdde")
	camera.environment.ambient_light_energy = 0.44
	camera.environment.fog_density = 0.014
	camera.fov = 75
	controls.distance = 6.5
	controls.pitch = 0.37
	hp = 100
	enter(Step.DONE,true)
	checkpoint()

func spawn_point() -> Vector3:
	match stage:
		Step.SHOP: return Vector3(0,0,-4)
		Step.TRAIL: return Vector3(0,0,-10)
		Step.LONE: return Vector3(route*8,0,-25)
		Step.TRACK: return Vector3(route*8,0,-29)
		Step.PACK: return Vector3(route*7.3,0,-49)
		Step.CAVE: return Vector3(route*7,0,-53)
		Step.HOME: return $Route/Cave.position if route<0 else Vector3(7,0,-52)
	return Vector3.ZERO

func set_moonlight(enabled: bool) -> void:
	if moonlit==enabled:
		return
	moonlit = enabled
	var env := camera.environment
	env.fog_density = 0.037 if enabled else 0.014
	env.fog_light_color = Color("174051" if enabled else "526d81")
	env.background_color = Color("102a42" if enabled else "688391")
	env.ambient_light_color = Color("71adbb" if enabled else "a7bdde")
	env.ambient_light_energy = 0.25 if enabled else 0.44
	for light in get_children():
		if light is DirectionalLight3D:
			light.light_energy = 0.16 if enabled else 0.29
			light.light_color = Color("8fcce4" if enabled else "cadaff")

func enter(step: int, restoring := false) -> void:
	clear_fight()
	coach_active = false
	coach_delay = 0
	controls.close_menu()
	stage = step
	set_moonlight(route<0 and step in [Step.TRAIL,Step.TRACK,Step.CAVE])
	if restoring:
		hero.position = spawn_point()
		controls.yaw = PI if step==Step.HOME else 0.0
		hero.rotation.y = controls.yaw
		essence = capacity
	if step == Step.TRAIL or restoring or step == Step.TRAIN:
		draw_tracks()
	if step in [Step.LONE,Step.PACK]:
		message_time = 0.
	if step == Step.LONE:
		spawn_wolf(Vector3(route*8.2,0,-30.4),0)
		if not tutorial:
			controls.menu("teach","听见狼嚎","狼伏低时会锁定扑击方向。虚线转实线后，等红边亮起再格挡弹反。\n也可以横向闪避。按早了会格挡，仍会受少量伤害。",["试一次弹反","跳过教学"])
	elif step == Step.PACK:
		spawn_wolf(Vector3(route*7.7,0,-54.5),-1)
		spawn_wolf(Vector3(route*4.4,0,-54.5),1)
	elif step == Step.HOME:
		if is_instance_valid(guide):
			guide.hide()
		controls.yaw = PI
		hero.rotation.y = PI
	elif step in [Step.TRAIN,Step.TRIAL]:
		hero.position = Vector3(0,0,-1.85)
		controls.yaw = 0
		face_point(target.position)
	elif step == Step.DONE:
		show_summary()
	if not restoring:
		chime("step")
		checkpoint()
	refresh_goal()

func spawn_wolf(pos: Vector3, side: float) -> void:
	var wolf := WOLF.new()
	wolf.setup(self,pos,side)
	wolves.append(wolf)

func draw_tracks() -> void:
	guide = null
	for child in trail.get_children():
		child.queue_free()
	if route == 0:
		return
	var points := [Vector3(0,0,-22),Vector3(route*8,0,-22),Vector3(route*8.4,0,-32),
		Vector3(route*7.3,0,-43),Vector3(route*7.6,0,-54),Vector3(0,0,-54)]
	if route<0:
		guide = preload("res://scripts/wine_guide.gd").new()
		trail.add_child(guide)
		guide.setup(self,points)
	for i in points.size()-1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i+1]
		var n := ceili(a.distance_to(b)/1.55)
		for j in n:
			var p := a.lerp(b,float(j)/n)
			if route<0:
				var glow := part(trail,p+Vector3.UP*(0.62+sin(j)*0.22),Vector3(0.13,0.13,0.13),"f3ffff")
				glow.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				glow.rotation.z = PI/4
			else:
				var paw := part(trail,p+Vector3((j%2-0.5)*0.42,0.04,0),Vector3(0.22,0.012,0.32),"442e24",true)
				paw.rotation.y = atan2(a.x-b.x,a.z-b.z)
				for x in [-1,0,1]:
					part(paw,Vector3(x*0.44,0,-0.68+abs(x)*0.1),Vector3(0.36,0.8,0.31),"442e24",true)

func inventory_text() -> String:
	if ceremony:
		if stage==Step.FLOWERS:
			return "%s  ·  开窍大典\n花海已行 %d 步  ·  尚未开窍\n向河对岸前行，白色光点是希望蛊。" % [player_name,ceremony.steps]
		return "%s  ·  一转初阶  ·  乙等资质\n青铜元海  %d / %d  ·  测试元石 %d 块\n靠近蛊架，在白银盘中选取月光蛊。" % [player_name,essence,capacity,ceremony.stones]
	if journey:
		return journey.report()
	var second: String = GU[support].title if support!="" else "未选第二只蛊"
	return "%s  ·  学堂学员    一转    元石 × %d\n月光蛊    %s    月兰花瓣 × %d\n月刃射程十米，拳脚不耗真元。" % [player_name,stones,second,petals]

func show_summary() -> void:
	if is_story() and "first_volume" not in rewards:
		controls.menu("end","第一幕  ·  春雨开窍","方源炼化了酒虫和月光蛊。他的本命蛊，依然是春秋蝉。\n学堂里，家老正要传授月刃。",["第二幕  ·  前往演武场"])
		return
	controls.menu("end","春雨开窍  ·  学堂","原著第 19–24 节\n方源的本命蛊是春秋蝉。他也炼化了酒虫和月光蛊。\n同届学员已完成学堂练习，可继续前往演武场。",["第二幕 · 学堂与商队","自由演武与重游","石林战斗回顾"])

const BOAR := preload("res://scripts/boar_king.gd")
const CROWN := preload("res://scripts/crown_wolf.gd")
const STORM := preload("res://scripts/storm_wolves.gd")

func open_battle(battle: GDScript) -> void:
	cave = CAVE_REPLAY.new()
	add_child(cave)
	cave.begin_battle(self,battle)

func open_cave(start: int) -> void:
	cave = CAVE_REPLAY.new()
	add_child(cave)
	cave.setup(self,controls.page,start)

func choose(index: int) -> void:
	var page: String = controls.page
	if cave:
		cave.choose(page,index)
		return
	match page:
		"opened","select_moon","refine":
			ceremony.choose(page,index)
		"inspect":
			action_bag()
		"wine_note":
			if index==1:
				open_cave(CAVE_REPLAY.Point.FOREST)
				cave.begin_fight(true)
			else:
				controls.close_menu()
		"river_intro":
			journey.go("river" if index==0 else "ending")
		"story":
			journey.play_scene()
		"journey":
			journey.choose(index)
		"resume":
			if index==0:
				resume_slot()
			else:
				controls.menu("confirm","重新开窍","确认新学员的名字和招式后会替换当前进度。",["保留进度","重新开窍"])
		"confirm":
			if index==0:
				resume_slot()
			else:
				open_creation()
		"create":
			player_name = controls.name_field.text.strip_edges().left(8)
			if player_name.is_empty():
				player_name = "阿青"
			fists_first = index==0
			start_ceremony(Step.FLOWERS)
			play_film("rain")
			checkpoint()
		"shop":
			if index==0:
				play_film("wine")
			else:
				route = 1
				enter(Step.TRAIL)
				hint("自由对练  ·  不计入原著情节",2.5)
		"teach":
			controls.close_menu()
			tutorial = true
			if index==0:
				coach_active = true
				hint("变红按格挡，或横向闪避",3)
			checkpoint()
		"relic":
			if index==1 and not is_story():
				open_cave(CAVE_REPLAY.Point.WALL)
				return
			play_film("echo")
		"feed":
			hp = 100
			essence = capacity
			if outings==0:
				stones -= 1
			petals = 8 if outings==0 else petals
			enter(Step.TRAIN)
			hint("月光蛊进食  ·  月兰花瓣余 %d 片" % petals,1.8)
		"evening":
			petals -= 2
			outings += 1
			enter(Step.DONE)
		"down":
			hp = 100
			if journey:
				journey.go(journey.task,true)
			else:
				enter(stage,true)
			checkpoint()
		"end":
			if index==2:
				open_cave(CAVE_REPLAY.Point.FOREST)
				cave.begin_fight(true)
			elif index==0:
				begin_journey()
			else:
				controls.menu("replay","重游青茅山","保留蛊虫和喂养状态。自由探索时按交互可返回结算。",["再去后山","自由探索","月刃瞄准练习"])
		"replay":
			if index==0:
				route = 0
				parries = 0
				elapsed = 0
				hp = 100
				essence = capacity
				hero.position = Vector3.ZERO
				enter(Step.SHOP)
			else:
				controls.close_menu()
				if index==2:
					hero.position = Vector3(0,0,0.5)
					step_hits = 0
					set_aim(true)
				else:
					hint("可自由探索学堂、客栈和竹林",2.5)
		"bag":
			controls.close_menu()
			if index==2:
				controls.menu("inspect","内视空窍","",["返回行囊"])
			if index==1:
				checkpoint()
				if save_ok:
					hint("已保存至「%s」入口" % saved.entry)
		"retreat":
			controls.close_menu()
			if journey:
				journey.go(journey.task,true)
			elif index==0:
				enter(stage,true)

func action_bag() -> void:
	var options := ["返回","保存到当前节点"]
	if aptitude and stage!=Step.FLOWERS and not journey:
		options.append("内视空窍")
	controls.menu("bag","行囊与修为",inventory_text(),options)

func action(key: String) -> void:
	if controls.page!="":
		return
	if cave:
		if cave.fight:
			cave.fight.action(key)
		elif key=="use":
			cave.use()
		elif key=="bag":
			cave.audio.stream_paused = true
			controls.menu("cave_pause","花酒遗藏  ·  暂停","退出后从本次入洞的起点重来。" if is_story() else "独立回顾不写入存档，退出后可从入口再来。",["继续探查","退出回顾"])
		return
	if stage==Step.CREATE:
		return
	if ceremony:
		if key=="bag":
			action_bag()
		elif key=="camera":
			controls.yaw = 0
			controls.pitch = 0.28
		elif key=="use" and interact!="":
			controls.menu("select_moon","学堂蛊室  ·  月光蛊","第 8 节  ·  一转，浅蓝色，形如月牙。\n同届学员演练只开放月光蛊，取蛊后回家潜修。",["取一只，回家炼化","再看看"])
		return
	if journey:
		if key=="use":
			journey.action()
			return
		if journey.area>=4 and key not in ["bag","camera"]:
			return
	match key:
		"attack","alternate","guard","dodge": request_move(key)
		"bag":
			action_bag()
		"camera":
			var d := goal-hero.position
			controls.yaw = atan2(-d.x,-d.z) if d.length()>0.2 else 0.0
			controls.pitch = 0.56 if manual_aim else 0.37
		"use":
			if interact=="":
				return
			match stage:
				Step.SHOP:
					if is_story():
						play_film("wine")
						return
					controls.menu("shop","客栈  ·  青竹酒","西路跟随方源，东路练习野狼扑击。",[
						"原著回顾  ·  西路\n跟随酒虫进入石缝","自由对练  ·  东路\n野狼扑击与闪避练习"])
				Step.CAVE:
					if is_story():
						play_film("echo")
						return
					controls.menu("relic","花酒行者  ·  石缝秘洞","跟随方源进入石缝，或直接试玩后续遗藏。\n独立试玩包含第 46–182 节的情节。",["查看秘洞，回到学堂","后续回顾  ·  花酒遗藏"])
				Step.HOME:
					if outings>0:
						enter(Step.TRAIN)
						return
					controls.menu("feed","学堂  ·  早间喂养","第 23 节  ·  一块元石可买十片月兰花瓣。\n月光蛊每天早晚各吃一顿，每顿两片。\n现有元石 %d 块，喂过早食还剩八片花瓣。" % stones,["买十片，喂两片"])
				Step.TRAIN: set_aim(not manual_aim)
				Step.DONE:
					set_aim(false)
					show_summary()

func refresh_goal() -> void:
	interact = ""
	var pos := hero.position
	var marker := Vector3(0,0,-22)
	var back := Vector3(route*7.5,0,-54)
	var branch := Vector3(route*8,0,-22)
	goal = target.position
	match stage:
		Step.TRAIN:
			objective = "击中草人傀儡  %d / 3" % step_hits
			interact = "助瞄" if manual_aim else "手瞄"
		Step.SHOP:
			goal = $Route/Market.position
			objective = "去客栈，看看方源买了什么"
			if pos.distance_to(goal)<2.65:
				interact = "查看"
		Step.TRAIL:
			goal = marker if pos.z > -20 else branch
			if pos.x*route>5:
				goal = Vector3(route*8.2,0,-27)
			objective = "方源  ·  沿西路跟上酒虫" if route<0 else "东路  ·  自由对练"
		Step.LONE,Step.PACK:
			objective = "野狼对练  ·  剩余 %d 只" % wolves.size()
			if not wolves.is_empty():
				goal = wolves[0].position
				for w in wolves:
					if w.position.distance_to(pos)<goal.distance_to(pos):
						goal = w.position
		Step.TRACK:
			goal = Vector3(route*7.3,0,-49)
			objective = "方源  ·  沿白光深入竹林" if route<0 else "沿兽径深入竹林"
		Step.CAVE:
			goal = $Route/Cave.position if absf(pos.x)<2.0 else Vector3(0,0,-54)
			objective = "方源  ·  穿过石缝，寻找酒虫"
			if pos.distance_to($Route/Cave.position)<2.5:
				interact = "查看"
		Step.HOME:
			goal = $Route/Home.position
			if pos.z < -56:
				goal = Vector3(0,0,-54)
			elif pos.z < -49 and absf(pos.x)<5.5:
				goal = back
			elif pos.z < -25:
				goal = Vector3(signf(pos.x)*8,0,-22)
			elif pos.z < -17 and absf(pos.x)>2:
				goal = marker
			objective = "学员  ·  回学堂喂养月光蛊" if outings==0 else "回学堂，再练草人"
			if pos.distance_to($Route/Home.position)<2.45:
				interact = "喂养" if outings==0 else "练习"
		Step.TRIAL:
			objective = "重温草人傀儡练习"
		Step.DONE:
			objective = "手动瞄准  ·  命中 %d" % step_hits if manual_aim else "自由演武  ·  可再次外出"
			interact = "结算"
	beacon.visible = stage not in [Step.CREATE,Step.LONE,Step.PACK,Step.DONE]
	beacon.position = goal + Vector3.UP*((2.38 if goal==target.position else 1.42)+sin(elapsed*3)*0.12)
	beacon.rotation.y = elapsed
	if rain:
		rain.position = pos+Vector3.UP*7.5
		rain.emitting = not moonlit and pos.z > -57
	trail.visible = stage in [Step.TRAIL, Step.TRACK, Step.CAVE, Step.HOME]

func progress() -> void:
	var pos := hero.position
	if hp<=0:
		controls.menu("down","气力不支","退回这场遭遇的起点，恢复气血再试。",["重试"])
		return
	match stage:
		Step.TRAIN:
			if step_hits>=3:
				if aptitude and outings==0 and petals>=2:
					controls.menu("evening","学堂  ·  傍晚喂养","第 23 节  ·  月光蛊早晚各吃两片月兰花瓣。\n早间购入十片，现有 %d 片。喂过晚食还剩 %d 片。" % [petals,petals-2],["喂两片月兰花瓣"])
				else:
					outings += 1
					enter(Step.DONE)
		Step.TRAIL:
			if pos.z < -25 and pos.x*route>5:
				enter(Step.LONE if route>0 else Step.TRACK)
		Step.LONE,Step.PACK:
			if wolves.is_empty():
				# Let the last impact play before the route change clears FX and turns the camera.
				if not contact.bursts.is_empty():
					return
				enter(Step.TRACK if stage==Step.LONE else Step.HOME)
				hint("对练结束  ·  继续前行")
			elif pos.distance_to(spawn_point())>10:
				controls.menu("retreat","离开了战圈","回到遭遇起点，重新迎战野狼。",["返回战圈"])
		Step.TRACK:
			if pos.z < -49 and pos.x*route>4:
				enter(Step.PACK if route>0 else Step.CAVE)
		Step.TRIAL:
			if step_hits>=1:
				outings += 1
				enter(Step.DONE)

var last_animation_strike := 0

func update_actor(dt: float) -> void:
	var move := "Idle"
	var restart := false
	var rate := 1.0
	if dodge_cd>.56:
		move = "Dodge"
		rate = 1.2
	elif guard_cd>.15:
		move = "Guard"
	elif damage_cd>.31:
		move = "Hit"
	elif strike_cd>0:
		move = strike_clip
		restart = last_animation_strike!=strike_serial
		last_animation_strike = strike_serial
		rate = 1.45 if move=="Kick" else 1.08
	elif feedback=="弹反" and feedback_left>.06:
		move = "Cross"
		rate = 1.1
	elif hero.velocity.length()>.1:
		move = "Run" if hero.velocity.length()>3.7 else "Walk"
		rate = clampf(hero.velocity.length()/(3.6 if move=="Run" else 1.6),.7,1.82)
	var thrust := 0.
	if strike_cd>0 and move in ["Jab","Cross","Kick"]:
		var t := .32-strike_cd
		thrust = step_in*smoothstep(0.,.115,t)*(1.-smoothstep(.16,.32,t))
	academy.position.z = -thrust
	# Hold the striking pose for a few visual frames without suspending input.
	if pose_hold>0:
		pose_hold = maxf(0.,pose_hold-dt)
		if move==strike_clip and not restart:
			return
	academy.motion(move,dt,rate,restart)

func _physics_process(dt: float) -> void:
	contact.tick(dt,camera,not controls.page.is_empty() or film!=null)
	if film:
		film.tick(dt)
		return
	if cave:
		cave.tick(dt)
		return
	if ceremony:
		if controls.page=="":
			elapsed += dt
			ceremony.tick(dt)
		elif controls.page=="opened":
			ceremony.scenery.student.motion("Awakening",dt)
		elif controls.page=="refine":
			ceremony.flow = maxf(0,ceremony.flow-dt)
		update_view(dt)
		return
	if journey:
		if controls.page.is_empty():
			elapsed += dt
			journey.tick(dt)
			if journey:
				journey.refresh()
		update_view(dt)
		return
	if controls.page.is_empty():
		if coach_active and not wolves.is_empty() and wolves[0].tell()=="弹反！":
			coach_active = false
			coach_delay = 2.5
		if coach_delay>0 and guard_cd<=0.46 and dodge_cd<=0.55:
			coach_delay = maxf(0.0,coach_delay-dt)
			hint("现在按格挡" if controls.touch else "现在按 K 格挡",0.25)
			update_view(dt)
			return
		coach_delay = 0
		elapsed += dt
		if is_instance_valid(guide):
			guide.visible = stage in [Step.TRAIL,Step.TRACK,Step.CAVE] and hero.position.z > -63
			if guide.visible:
				guide.follow(hero.position,elapsed,dt)
		tick_combat(dt)
		# Prevent crossing a story gate before its interaction, including by rolling.
		var limit := -72.0
		if stage == Step.TRAIN:
			limit = -7
		elif stage == Step.SHOP:
			limit = -15
		elif stage == Step.TRAIL and hero.position.x*route<5:
			limit = -24
		if hero.position.z < limit:
			hero.position.z = limit
			hint("先完成当前目标",0.5)
		progress()
		refresh_goal()
	update_view(dt)

var fill: OmniLight3D
var windup_zoom := 0.
var duel_blend := 0.
var framing := Vector3.ZERO
var orbit := 0.
var spread := 0.

# Keep controls and aiming in the player's space. Only offset the existing
# collision-tested boom, and ease out as the player turns to a side view.
func update_view(dt: float) -> void:
	var fight := not wolves.is_empty()
	var duel: bool = wolves.size()==1 and not wolves[0].chief
	var chief: bool = journey!=null and journey.task=="chief" and fight
	var still := contact.reduce_motion
	if not controls.page.is_empty() and fight:
		dt = 0.
	var step := 1.-exp(-dt*7.)
	combat_blend = move_toward(combat_blend,1. if fight else 0.,dt*2.8)
	duel_blend = move_toward(duel_blend,1. if duel else 0.,dt*2.4)
	var center := Vector3.ZERO
	var extent := 0.
	var bias := 0.
	if fight:
		for enemy in wolves:
			var relative: Vector3 = enemy.position-hero.position
			center += relative
			extent = maxf(extent,relative.length())
		center /= wolves.size()
		if duel and not still:
			var local := center.normalized().rotated(Vector3.UP,-controls.yaw)
			bias = -.55*smoothstep(.45,.99,absf(local.z))
		center = center.limit_length(4.6)*(.4 if duel else .31)
		if chief:
			center = (wolves[0].position-hero.position)*.32
	framing = framing.lerp(center,step)
	orbit = lerpf(orbit,bias,step)
	spread = lerpf(spread,clampf((extent-3.)*.48,0.,2.35),step)
	var angle := lerpf(controls.pitch,maxf(controls.pitch,.94-.39*duel_blend),combat_blend)
	var height := 1.25-.37*combat_blend
	var radius: float = controls.distance*(1.-.32*duel_blend)+spread
	var close_in := 0.
	if duel and not still and wolves[0].warning.visible:
		close_in = .24*smoothstep(.0,.65,1.-wolves[0].remaining/wolves[0].WINDUP)
	windup_zoom = lerpf(windup_zoom,close_in,step)
	fill.visible = fight
	if fight:
		fill.position = hero.position+framing+Vector3(1.25,2.86,-1.38).rotated(Vector3.UP,controls.yaw)
		fill.light_energy = 2.8+windup_zoom*2.6
		fill.light_color = Color("9fdcff") if moonlit or chief else Color("ffe1b6")
	if chief:
		angle = 1.04
		height = .66
		radius = 11.4
	else:
		radius = maxf(3.95*duel_blend,radius-windup_zoom)
	if manual_aim:
		boom = minf(boom,4.8-dt*9)
	if ceremony:
		# Keep the boom inside the room when looking sideways or up.
		var room_box := AABB(Vector3(-5.75,0,-6.46),Vector3(11.5,6.72,15.16)) if ceremony.room else AABB(Vector3(-7.7,0,-34),Vector3(15.4,8.7,40))
		var offset := Vector3.BACK.rotated(Vector3.RIGHT,-angle).rotated(Vector3.UP,controls.yaw)
		var base: Vector3 = hero.position-ceremony.position+Vector3.UP*1.25
		for axis in 3:
			if absf(offset[axis])>0.001:
				var edge := room_box.end[axis] if offset[axis]>0 else room_box.position[axis]
				boom = minf(boom,maxf(0.1,(edge-base[axis])/offset[axis]-dt*9))
	place_camera(dt,hero.position+Vector3.UP*height+framing,angle,radius-contact.push,orbit)
	for sign in signs:
		var passed_inn: bool = moonlit and sign.text.contains("客")
		sign.visible = not (is_story() and sign.name=="EastLabel") and not passed_inn and not fight and not manual_aim and camera.position.distance_to(sign.global_position)>5.5 and hero.position.distance_to(sign.global_position)<19

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and is_node_ready():
		if film:
			film.set_paused(true)
			return
		if ceremony and controls.page=="":
			checkpoint()
		if controls.page=="" and (stage>Step.CREATE or cave):
			action("bag")

func _unhandled_key_input(_event: InputEvent) -> void:
	pass
