extends Node3D

var scenery

# F5 returns to the student's timeline at the end of each visit. F6 can traverse the full cave.
const BASE := Vector3(320,0,0)
enum Point { WALL, FLOWER, ROCK, JADE, FOREST, STEPS, DOOR, SOIL, LISTEN, PROBE, RETREAT, KING, FORK, RIGHT, BACK, LEFT, WATER, LOTUS }
# label, objective, action, map coordinates, source
const PATH := [
	["影壁","靠近影壁，查看异变","磨壁",0,-5,"46–47、60"],
	["密室","查看地藏花中的蛊虫","查看",0,-10,"63"],
	["上坡甬道","试推堵路的巨石","推石",0,-15,"71、79"],
	["第二密室","查探门前湿土","探查",0,-20,"79"],
	["山体石林","循暗红石柱穿过猴群","查看",0,-26,"79、100、114–116"],
	["石林中央","寻找巨柱下的石阶","下阶",0,-32,"122、128"],
	["金蜈洞","查读石门刻字","读刻",0,-40,"128"],
	["石门之前","检查门前湿土","挖掘",-1.4,-39,"128"],
	["重返石门","让参须扎入石门","地听",0,-40,"129"],
	["门内甬道","推门试探，贴壁再听","地听",0,-42,"129"],
	["二转中阶","退至门外，合上石门","关门",0,-38,"129"],
	["三转再探","引出锯齿金蜈","迎敌",0,-49,"162"],
	["三条岔道","停步地听，排查岔道","地听",0,-55,"162"],
	["右道","循方源足迹，先探右道","查探",8,-55,"162"],
	["原路返回","退回岔路口","换道",0,-55,"162"],
	["左道","查看裸露的洞壁","察看",-8,-55,"162"],
	["下行甬道","沿途停步地听","地听",-8,-63,"162"],
	["水晶之墙","隔墙观察天然元泉","察看",-8,-70,"162–163"]
]
const VISIT_END := {"wall":Point.WALL,"flower":Point.ROCK,"jade":Point.JADE,
	"listen":Point.RETREAT,"king":Point.LOTUS}
var game
var origin_page := ""
var fight
var standalone := false
var source_menu := []

func begin_boss(single: bool) -> void:
	standalone = single
	fight = preload("res://scripts/golden_centipede.gd").new()
	add_child(fight)
	fight.build(self)

func begin_fight(single: bool) -> void:
	standalone = single
	fight = preload("res://scripts/stone_fight.gd").new()
	add_child(fight)
	fight.build(self)

func end_fight(completed: bool) -> void:
	game.contact.clear(game.camera)
	fight.queue_free()
	fight = null
	if standalone:
		finish(completed)
		return
	game.camera.environment.fog_density = 0.04
	game.camera.fov = 57
	if point==Point.KING:
		advance(Point.FORK if completed else Point.KING)
	else:
		advance(Point.STEPS if completed else Point.FOREST)
	view()

var point := 0
var mark := Vector3.ZERO
var avatar: Node3D
var signal_light: MeshInstance3D
var door: MeshInstance3D
var boulder: MeshInstance3D
var wall: MeshInstance3D
var king: Node3D
var audio := AudioStreamPlayer.new()
var time := 0.0
var old_cam: Transform3D
var old_fov := 0.0
var old_env: Environment
var old_beacon := false
var was_raining := false
var old_hero := true
var leaf: Node3D
var buried: Node3D
var listening := 0.0
var waves := PackedFloat32Array()
var cues := {}

func begin_battle(g, battle: GDScript) -> void:
	save_view(g,g.controls.page)
	standalone = true
	fight = battle.new()
	add_child(fight)
	fight.build(self)

func save_view(g, page: String) -> void:
	game = g
	position = BASE
	origin_page = page
	source_menu = [page,game.controls.title,game.controls.body,game.controls.choices.duplicate()]
	old_cam = game.camera.transform
	old_fov = game.camera.fov
	old_env = game.camera.environment
	old_beacon = game.beacon.visible
	old_hero = game.hero.visible
	if game.rain:
		was_raining = game.rain.emitting
		game.rain.emitting = false
	game.beacon.hide()
	game.hero.hide()
	game.camera.environment = old_env.duplicate()
	game.camera.environment.fog_density = 0.04
	game.camera.environment.background_color = Color("111523")
	game.camera.environment.fog_light_color = Color("171e31")
	game.camera.environment.ambient_light_energy = 0.72
	game.camera.fov = 57
	add_child(audio)

func setup(g, page: String, start: int) -> void:
	save_view(g,page)
	build()
	var from_z: int = 0 if start==Point.WALL else PATH[start-1][4]
	avatar.position = Vector3(0,0,-41 if start==Point.KING else from_z)
	advance(start)
	view()
	if origin_page=="story":
		return
	game.controls.menu("cave_intro","花酒遗藏  ·  方源回顾","按原著分次入洞，包含后续情节。距离与时间经压缩。\n移动至金色标记，交互查探。行囊键可中途退出。\n独立回顾不改动学员装备与存档。",["开始探查","返回","直入石林战斗"] if start==0 else ["开始探查","返回","首领 · 锯齿金蜈"])

func finish(completed := false) -> void:
	game.contact.clear(game.camera)
	audio.stop()
	game.camera.environment = old_env
	game.camera.fov = old_fov
	game.camera.transform = old_cam
	game.beacon.visible = old_beacon
	game.hero.visible = old_hero
	if game.rain:
		game.rain.emitting = was_raining
	game.cave = null
	game.controls.close_menu()
	if origin_page=="story":
		game.journey.finish_scene(completed)
	elif completed and origin_page=="journey" and game.journey.task=="collect":
		game.journey.next_point()
	elif origin_page in ["end","wine_note","preview_gear"]:
		game.controls.menu.callv(source_menu)
	elif origin_page=="preview":
		game.open_title()
	elif origin_page=="relic":
		game.action("use")
	else:
		game.journey.action()
	queue_free()

func block(p: Vector3, dims: Vector3, color: String, glow := false) -> MeshInstance3D:
	var m = game.part(self,p,dims,color)
	if glow:
		m.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func flower(p: Vector3, color: String, count: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = p
	for i in count:
		var a := TAU*i/count
		var petal := block(Vector3(sin(a)*0.36,0.35,cos(a)*0.36),Vector3(0.28,0.78,0.19),color,true)
		petal.reparent(root,false)
		petal.rotation = Vector3(0.58,a,0)
		if count==9 and i==8:
			petal.scale.y *= 0.5
	return root

func build() -> void:
	avatar = preload("res://scripts/academy_actor.gd").new()
	add_child(avatar)
	var light := OmniLight3D.new()
	avatar.add_child(light)
	light.position = Vector3(0.38,2.4,-0.8)
	light.light_color = Color("ffd3a0")
	light.omni_range = 7
	light.light_energy = 2
	signal_light = block(Vector3.ZERO,Vector3.ONE*0.34,"ffdb84",true)
	signal_light.rotation.z = PI/4
	const ART := preload("res://scripts/terrain_art.gd")
	ART.finish(block(Vector3(0,-0.25,-35),Vector3(5,0.45,80),"735e59"),2)
	block(Vector3(0,-0.26,-55),Vector3(21,0.45,4.6),"645454")
	block(Vector3(-8,-0.25,-64),Vector3(4.8,0.45,17),"485b65")
	for i in 31:
		var z := -i*2.5
		for side in [-1,1]:
			if absf(z+55)<3:
				continue
			var red := z<=-22 and z>=-33
			var rock := block(Vector3(side*3.35,0.65,z),Vector3(2.25,2.1+i%2,2.9),"8c3c42" if red else "403d4b")
			rock.rotation.z = 0.15*sin(i)
			ART.finish(rock)
			if red:
				var pillar := block(Vector3(side*2.34,3.6,z),Vector3(0.68,5.5,0.72),"78313a")
				pillar.material_override.emission_enabled = true
				pillar.material_override.emission = Color("3e1017")
				for eye in [-1,1]:
					block(Vector3(side*1.89+eye*0.09,0.65,z+0.24),Vector3.ONE*0.087,"8ffbaf",true)
				block(Vector3(side*1.89,0.62,z),Vector3(0.47,0.51,0.43),"646068")
	for i in 8:
		for side in [-1,1]:
			block(Vector3(-8+side*3.1,0.56,-59-i*2),Vector3(2,1.9,2.3),"334457")
	for i in 10:
		block(Vector3(0,0.08,-32.9-i*0.57),Vector3(4.2,0.18,0.5),"645a53" if i%2 else "776c5f")
	block(Vector3(10,1,-55),Vector3(1.7,2.9,4.6),"51454b")
	wall = block(Vector3(0,1.55,-6),Vector3(4.8,3.2,0.48),"755654")
	boulder = block(Vector3(0,1.28,-15.8),Vector3(3.2,2.8,2.7),"645d5c")
	boulder.rotation.z = 0.23
	door = block(Vector3(0,1.47,-41.1),Vector3(4.9,3.0,0.46),"655964")
	door.material_override = ART.stone(0,Color("4e4142"))
	for i in 2:
		var line := Label3D.new()
		door.add_child(line)
		line.position = Vector3(0,0.267-i*.149,0.51)
		line.scale = Vector3(0.21,0.34,2.1)
		line.pixel_size = .0093
		line.outline_size = 5
		line.font_size = 39
		line.modulate = Color("efc07e")
		line.text = ["金蜈洞中杀身祸","可用地听避凶灾"][i]
	for p in [Vector3(-0.45,0,-10),Vector3(0.5,0,-20),Vector3(-1.45,0,-39)]:
		block(p,Vector3(1.37,0.065,1.14),"372c28")
		buried = flower(p,"baa677",7)
	king = Node3D.new()
	add_child(king)
	king.position = Vector3(0,0.27,-49.6)
	for i in 12:
		var seg := Node3D.new()
		king.add_child(seg)
		seg.position.z = -i*0.16
		game.part(seg,Vector3.ZERO,Vector3(0.4,0.22,0.145),"d09532")
		for side in [-1,1]:
			game.part(seg,Vector3(side*0.235,-0.05,0),Vector3(0.16,0.07,0.07),"e6e6df").rotation.y = side*0.65
	for i in 2:
		var pool := block(Vector3(-8,1.65,-71.5-i*0.45),Vector3(4.7,3.4,0.1),"619ab755" if i==0 else "185273",true)
		if i==0:
			pool.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	leaf = flower(Vector3(-8,1.15,-71.78),"c6f6ff",9)
	scenery = preload("res://scripts/chapter_sets.gd").new()
	scenery.populate(self,"cave")

func advance(next: int) -> void:
	point = next
	var data: Array = PATH[point]
	mark = Vector3(data[3],0,data[4])
	signal_light.position = mark+Vector3.UP*1.27
	door.visible = point<=Point.LISTEN or point==Point.RETREAT
	wall.visible = point==Point.WALL
	boulder.visible = point<=Point.ROCK
	buried.visible = false
	king.visible = point==Point.KING
	game.controls.close_menu()
	game.chime("step")

func near() -> bool:
	return mark.distance_to(avatar.position)<2.1

func view() -> void:
	scenery.listen(self)
	var p := avatar.global_position
	var lead := (mark-avatar.position).limit_length(1.5)
	var at := p+lead*0.85+Vector3.UP*0.65
	game.camera.position = at+(Vector3(0,3.05,5.0) if point in [Point.DOOR,Point.SOIL,Point.LISTEN] else Vector3(0,6.4,5.8))
	if point==Point.PROBE:
		game.camera.position = at+Vector3(0,4.15,4.3)
	game.camera.look_at(at)
	game.controls.queue_redraw()

func tick(dt: float) -> void:
	if fight:
		fight.tick(dt)
		return
	time += dt
	if game.controls.page=="":
		if listening>0:
			listening = maxf(0,listening-dt)
			avatar.sample("Listen",(2.4-listening)*.625)
			if listening==0:
				listen_question()
			view()
			return
		var input: Vector2 = game.controls.movement()
		var p := avatar.position+Vector3(input.x,0,input.y)*4.8*dt
		var prev := Vector3.ZERO
		if point>0:
			prev = Vector3(PATH[point-1][3],0,PATH[point-1][4])
		if point==Point.KING:
			prev.z = -41
		p.x = clampf(p.x,minf(prev.x,mark.x)-1.3,maxf(prev.x,mark.x)+1.3)
		p.z = clampf(p.z,minf(prev.z,mark.z)-0.5,maxf(prev.z,mark.z)+1.2)
		avatar.motion("Run" if p.distance_to(avatar.position)>.001 else "Idle",dt)
		avatar.position = p
		if input.length()>0.1:
			avatar.rotation.y = atan2(-input.x,-input.y)
		signal_light.rotation.y = time*2
		signal_light.visible = not (point==Point.KING and near())
		signal_light.position.y = 1.57+sin(time*3)*0.15
		leaf.position.y = 1.12+sin(time)*0.13
		if king.visible:
			for seg in king.get_children():
				seg.position.x = 0.32*sin(time*4+seg.get_index()*0.54)
	view()

func page(title: String, text: String, choices: Array = ["继续"]) -> void:
	if ends_visit():
		choices = [{"wall":"回学堂选蛊","flower":"参加年中考核","jade":"回到学堂","listen":"回寨迎战电狼","king":"回到山寨"}[game.journey.task]]
	game.controls.menu("cave_note",title,text,choices)

func ends_visit() -> bool:
	return origin_page=="story" and point==VISIT_END.get(game.journey.task,-1)

func use() -> void:
	if listening>0:
		return
	if not near():
		return
	if origin_page=="story" and point==Point.ROCK:
		if ends_visit():
			page("第 71 节  ·  巨石挡路","甬道里横着一块巨石。方源用尽力气，巨石纹丝不动。\n想推开它，还得继续用白豕蛊增长力气。")
		else:
			page("第 79 节  ·  巨石松动","这一次，巨石动了。方源沿斜坡把它推上台阶。\n绕过巨石，眼前又是一间密室。",["查探第二间密室"])
		return
	match point:
		Point.WALL: page("第 46–47、60 节  ·  影壁异变","留影回放近百天后，花酒行者留下传承的画面出现了。\n血字提示破壁。方源为免惊动旁人，连续六天用月光蛊磨壁。\n壁后露出斜向下的甬道。",["查看壁后甬道"])
		Point.FLOWER: page("第 63 节  ·  地花藏白豕","方源从地藏花蛊中发现白豕蛊。\n得蛊之后，还要持续使用，才能逐步增长力气。")
		Point.ROCK: page("第 71、79 节  ·  巨石挡路","第一次推石，巨石纹丝不动。\n后来方源再来，将巨石沿上坡推上平面台阶，绕入第二密室。",["日后再来  ·  推开巨石"])
		Point.JADE: page("第 79 节  ·  第二朵地藏花","门前湿土下，第二朵地藏花中藏着玉皮蛊。\n推开沉重的石门，暗红石柱从洞顶倒垂下来。")
		Point.FOREST: page("第 79、100、114–116 节  ·  石林","方源多次清理玉眼石猴，以白豕蛊和玉皮蛊合炼白玉蛊。\n猴群会迁徙，打通的路径还需重新清理。\n接下来可体验第 114–116 节的四场战斗。",["进入石林战斗","略过战斗，前往石阶"])
		Point.STEPS: page("第 122、128 节  ·  石林中央","巨柱阴影下露出人工洞口，粗糙的石阶通往地下。\n方源举着火把，逐步探向深处。")
		Point.DOOR: page("第 128 节  ·  石门刻字","金蜈洞中杀身祸，可用地听避凶灾。\n先别推门。前一次发现地藏花时，地面有什么不同？",["查探湿土"])
		Point.SOIL:
			buried.visible = true
			page("第 128 节  ·  地听肉耳草","地藏花中藏着二转地听肉耳草。方源炼化后先离开。\n几天里，他用战功换参须喂养，再以草蛊替代右耳。\n参须接触地面或石壁，方能发挥远距离侦察的作用。",["第 129 节  ·  带幼鹿重返"])
		Point.LISTEN,Point.PROBE: listen()
		Point.RETREAT: page("第 129 节  ·  退回石林","方源只有二转中阶，收服三转虫王为时尚早。\n他关上石门，用隐鳞蛊退了出去。",["第 162 节  ·  晋升三转后再来"])
		Point.KING:
			begin_boss(false)
		Point.FORK:
			sound(1)
			page("第 162 节  ·  三道分岔","方源停步催动地听肉耳草，首先排除了中间的岔道。\n余下两道，他先走了哪一条？",["先探右道","先探左道"])
		Point.RIGHT: page("第 162 节  ·  此路不通","走了半个小时，右道尽头竟是死路。",["原路回撤"])
		Point.BACK: page("第 162 节  ·  重回岔道","右道不通，方源回到原处，换走左道。",["改走左道"])
		Point.LEFT: page("第 162 节  ·  洞壁痕迹","虫群避开金蜈的气息，裸露的洞壁上现出人工开采的痕迹。\n方源推测，这是花酒行者用千里地狼蛛开出的通道。")
		Point.WATER:
			sound(3)
			page("第 162 节  ·  地底水声","下行近三里，历时六个多时辰。方源沿途停步地听。\n前方渐渐传来哗哗的水声。")
		Point.LOTUS: page("第 162–163 节  ·  天元宝莲","水晶墙后是天然元泉，蓝白花骨朵只有八片半莲叶。\n九片完整方能摘取。方源试投元石，这次并没有摘走它。",["第 182 节  ·  后来如何"])

func listen() -> void:
	game.controls.close_menu()
	listening = 2.4
	sound(2 if point==Point.PROBE else 1)

func listen_question() -> void:
	var probe := point==Point.PROBE
	game.controls.menu("cave_listen","第 129 节  ·  "+("贴壁地听" if probe else "参须扎入石门"),
		"幼鹿进入甬道。虫群爬行声中突然响起强烈的嗡嗡声，\n像是锯齿在急速转动。辨认声源。" if probe else "身后有石猴的心跳，门后传来的声音却更细微、繁密。\n稀稀疏疏，连成一片。门后是什么？",
		["锯齿金蜈","玉眼石猴","再听一次"] if probe else ["玉眼石猴","蜈蚣群","再听一次"])

func sound(kind: int) -> void:
	if cues.has(kind):
		audio.stream = cues[kind][0]
		waves = cues[kind][1]
		audio.play()
		return
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 16000
	var bytes := PackedByteArray()
	bytes.resize(76800)
	waves = PackedFloat32Array()
	waves.resize(120)
	var random := RandomNumberGenerator.new()
	random.seed = 231
	var filtered := 0.0
	for i in 38400:
		var t := i/16000.0
		var noise := random.randf_range(-1,1)
		filtered = lerpf(filtered,noise,0.22)
		var sample := filtered*1.3
		if kind==1:
			var beat := fmod(t,0.63)
			var thump := exp(-20*beat)+0.65*exp(-28*absf(beat-0.16))
			sample = sin(TAU*84*t)*thump + noise*pow(absf(sin(29*t)*cos(51*t)),4)*minf(1,t*0.7)
		elif kind==2:
			sample = 0.48*sin(TAU*116*t+sin(t*24))+0.28*sin(TAU*348*t)+noise*0.12
		sample *= minf(1,minf(t,2.4-t)*12)
		waves[floori(i/320.0)] += absf(sample)/320
		bytes.encode_s16(i*2,int(clampf(sample,-1,1)*10800))
	stream.data = bytes
	if DisplayServer.get_name()!="headless":
		cues[kind] = [stream,waves]
		audio.stream = stream
		audio.play()

func choose(id: String, index: int) -> void:
	if fight:
		fight.choose(id,index)
		return
	if id=="cave_intro" and index==2:
		if point==Point.WALL:
			begin_fight(true)
		else:
			begin_boss(true)
		return
	match id:
		"cave_intro","cave_pause":
			if index==1:
				finish()
			else:
				game.controls.close_menu()
				audio.stream_paused = false
		"cave_end": finish()
		"cave_retry": use()
		"cave_listen":
			if index==2:
				listen()
			elif index!=(1 if point==Point.LISTEN else 0):
				game.controls.menu("cave_retry","再辨声源","后方是心跳声，虫群的爬行细碎繁密。\n虫王接近时才出现强烈的锯鸣。",["再听一次"])
			else:
				page("第 129 节  ·  声源已辨","门后有成群的蜈蚣。方源推开石门，让幼鹿进入甬道试探。" if point==Point.LISTEN else "三转野生蛊虫锯齿金蜈，才是洞中的真正杀机。\n这一次方源决定撤退。")
		"cave_note":
			if ends_visit():
				finish(true)
			elif point==Point.FOREST and index==0:
				begin_fight(false)
			elif point==Point.FORK and index==1:
				game.controls.menu("cave_retry","回顾原路","左道确实通向深处，但方源先试探了右道。",["回到岔道"])
			elif point==Point.LOTUS:
				game.controls.menu("cave_end","第 182 节  ·  取莲入血湖","后来方源投入元石，取得天元宝莲。元泉中的漩涡消散，\n水色转红，血水将他卷向下方。\n本段为分次入洞回顾，所获蛊虫均归方源。",["结束回顾"])
			else:
				if point==Point.RETREAT:
					avatar.position = Vector3(0,0,-41)
				advance(point+1)

func draw_hud(ui) -> void:
	if fight:
		fight.draw_hud(ui)
		return
	var data: Array = PATH[point]
	ui.panel(Rect2(26,24,408,132))
	var section: String = data[5]
	if origin_page=="story" and point==Point.ROCK:
		section = "71" if ends_visit() else "79"
	ui.label("花酒遗藏   /   第 %s 节" % section,Vector2(46,58),20,ui.GOLD)
	ui.label(data[1],Vector2(46,96),22)
	ui.label("方源回顾   ·   "+data[0],Vector2(46,134),18,ui.TEAL)
	var delta := Vector2(mark.x-avatar.position.x,mark.z-avatar.position.z)
	var mid: Vector2 = ui.size/2
	if not near():
		var dir := delta.normalized()
		var tip := mid+dir*154
		ui.draw_colored_polygon(PackedVector2Array([tip,tip-dir.rotated(0.55)*23,tip-dir.rotated(-0.55)*23]),ui.GOLD)
	ui.panel(ui.bag_rect())
	ui.label("退出回顾" if ui.touch else "退出回顾  B",ui.bag_rect().get_center()+Vector2(0,7),19,ui.GOLD,true)
	if listening>0:
		var played := int(120*(1-listening/2.4))
		var center := Vector2(mid.x,ui.size.y-133)
		ui.panel(Rect2(center-Vector2(343,87),Vector2(686,165)))
		ui.label("地听肉耳草    /    "+("贴壁探听" if point==Point.PROBE else "扎根石门"),center+Vector2(0,-45),22,ui.GOLD,true)
		for i in 120:
			var bar := Vector2(0,clampf(waves[i]*77,1,34) if i<played else 1)
			var x := center+Vector2((i-60)*5,0)
			ui.draw_line(x-bar,x+bar,ui.TEAL if i<played else ui.FAINT,3)
		ui.label("嗡鸣陡起，盖过虫群爬行声" if point==Point.PROBE else "身后心跳沉重，门后细响繁密",center+Vector2(0,58),18,ui.WHITE,true)
		return
	ui.draw_controls()
	ui.panel(Rect2(mid.x-198,ui.size.y-92,396,48))
	ui.label("靠近标记后点击「%s」" % data[2] if ui.touch else "WASD 移动    E "+data[2],Vector2(mid.x,ui.size.y-60),19,ui.WHITE,true)

