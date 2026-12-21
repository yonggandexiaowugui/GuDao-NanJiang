extends Node3D

# Section 162. The contest is over the wild Gu's will, not its life.
enum Stage { FIRE, LURE, PRESS, WINDUP, LEAP, COIL, HOLD, SUBDUE, REFINE, WON }
const NAMES := ["虫群压境","泄露气息","引蜈近身","金线扑击","金线扑击","缠身","锯齿绞磨","春秋蝉震慑","炼化","收服"]
const BODY_COUNT := 15
const APPROACH := 3.8
const COST := 4.0
var cave
var game
var phase := Stage.FIRE
var elapsed := 0.0
var t := 0.0
var hp := 100
var mana := 42.0
var wild := 100.0
var covered := false
var dodge := 0.0
var guard := 0.0
var attack_cd := 0.0
var dash := Vector3.ZERO
var hurt := 0.0
var start := Vector3.ZERO
var locked := Vector3.ZERO
var head := Vector3.ZERO
var previous := Vector3.ZERO
var turn := Vector3.FORWARD
var swarm: Array = []
var body: Array[Node3D] = []
var unit: Node3D
var crystal: MeshInstance3D
var flame: OmniLight3D
var bug_light := OmniLight3D.new()
var torch: MeshInstance3D
var note := ""
var note_time := 0.0
var attempts := 0
var saved_light := 0.0
var zoom := 0.0
var view_yaw := 0.0
var armor_links := preload("res://scripts/centipede_shell.gd").new()
var sparks: Array[MeshInstance3D] = []

func piece(parent: Node3D, p: Vector3, dims: Vector3, color: String, bright := false) -> MeshInstance3D:
	var mesh: MeshInstance3D = game.part(parent,p,dims,color)
	if bright:
		mesh.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func build(parent) -> void:
	cave = parent
	game = cave.game
	position = Vector3(0,0,-122)
	preload("res://scripts/chapter_sets.gd").new().populate(self,"king")
	var env: Environment = game.camera.environment
	saved_light = env.ambient_light_energy
	env.ambient_light_energy = 0.42
	env.fog_density = 0.019
	piece(self,Vector3.DOWN*0.16,Vector3(24,0.28,28),"443f48")
	const ART := preload("res://scripts/terrain_art.gd")
	ART.finish(piece(self,Vector3.ZERO,Vector3(10.8,0.04,16.56),"82624b"),2)
	for i in range(-4,5):
		for side in [-1,1]:
			var slab := piece(self,Vector3(6.8*side,0.4,i*1.9),Vector3(3.2,2.2+cos(i),2.2),"423945")
			slab.rotation.y = sin(i)*0.23
			ART.finish(slab)
		var back := piece(self,Vector3(i*1.55,1,-8.0),Vector3(2.6,4.+cos(i),1.7),"494050")
		back.rotation.z = i*.12
		ART.finish(back)
	unit = preload("res://scripts/academy_actor.gd").new()
	add_child(unit)
	crystal = game.part(unit,Vector3.UP*0.99,Vector3(1.49,1.0,1.32),"ceefff55",true)
	game.contact.shield(crystal,Color("c2edff"))
	torch = piece(unit,Vector3(0.55,1.63,-0.43),Vector3(0.1,0.98,0.1),"873c22")
	torch.mesh = CylinderMesh.new()
	torch.mesh.height = 1.
	var fire := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(.84,1.16)
	fire.mesh = quad
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var blaze := ShaderMaterial.new()
	blaze.shader = preload("res://scripts/flame.gdshader")
	fire.material_override = blaze
	torch.add_child(fire)
	fire.position.y = .72
	flame = OmniLight3D.new()
	unit.add_child(flame)
	flame.position = Vector3(0.38,2.62,-0.72)
	flame.omni_range = 8.8
	flame.light_color = Color("ffc98a")
	bug_light.light_color = Color("ffe3a0")
	bug_light.omni_range = 5
	bug_light.light_energy = 1.4
	add_child(bug_light)
	for i in BODY_COUNT:
		var seg := Node3D.new()
		add_child(seg)
		body.append(seg)
		seg.scale = Vector3.ONE*(1.2 if i==0 else 1.0-i*0.026)
	add_child(armor_links)
	armor_links.build(BODY_COUNT)
	for i in 14:
		sparks.append(piece(unit,Vector3.ZERO,Vector3(0.026,0.13,0.025),"edffff",true))
	bug_light.reparent(body[0],false)
	bug_light.position.y = 1.45
	for i in 10:
		var insect := Node3D.new()
		add_child(insect)
		swarm.append({"node":insect,"id":i,"age":0.0,"spot":Vector3.ZERO,"cool":0.0,"fall":false})
	armor_links.build_swarm(swarm.size())
	reset()
	game.controls.menu("boss_start","三转虫王  ·  锯齿金蜈","原著第 162 节  ·  方源以四成二淡银真元入洞。\n移动避开虫群，催动天蓬蛊挡住噬咬。等虫王逼近，收敛气息引它缠身。\n抓住头部，再以春秋蝉压服。时机与场地为演练设定。",["进入金蜈洞","返回"])

func reset() -> void:
	game.contact.clear(game.camera)
	hp = 100
	mana = 42
	wild = 100
	covered = false
	hurt = 0
	elapsed = 0
	zoom = 0
	view_yaw = 0
	attempts = 0
	dodge = 0
	attack_cd = 0
	guard = 0
	note_time = 0
	unit.position = Vector3(0,0,3)
	unit.rotation = Vector3.ZERO
	head = Vector3(0,0.32,-4.3)
	previous = head
	turn = Vector3.BACK
	for i in BODY_COUNT:
		body[i].position = head+Vector3(sin(i*0.43)*0.77,0,-i*0.21)
	for s in swarm:
		respawn(s,true)
	change(Stage.FIRE)
	pose(0.01)

func change(next: int) -> void:
	phase = next
	t = 0
	note_time = 0
	if next==Stage.WINDUP:
		locked = unit.position
		cave.sound(2)
	elif next==Stage.LEAP:
		start = head
		game.chime("dash")
	elif next==Stage.COIL:
		# Choose the side with enough space to see the grapple by either cave wall.
		var best := -INF
		for angle in [2.14,-2.14,1.54,-1.54]:
			var yaw := wrapf(unit.rotation.y+angle,-PI,PI)
			var eye := unit.position+Vector3.BACK.rotated(Vector3.UP,yaw)*3.9
			var clearance := minf(5.0-absf(eye.x),eye.z+6.5)
			var score := minf(clearance,1.0)-0.25*absf(angle-2.14)
			if score>best:
				best = score
				view_yaw = yaw
	elif next==Stage.HOLD:
		game.chime("block")
	elif next==Stage.SUBDUE:
		game.chime("parry")
	elif next==Stage.WON:
		covered = false
		game.chime("step")
		cave.audio.stop()

func respawn(s: Dictionary, initial := false) -> void:
	var i: int = s.id
	s.cool = (0.32+i*0.5) if initial else 2.2+(i%3)*0.49
	s.age = 0
	s.fall = i%3==2
	s.node.position = Vector3((-1 if i%2 else 1)*4.88,0.13,((i*7)%11)-5)
	s.node.show()

func say(text: String) -> void:
	note = text
	note_time = 1.15

func fail(why: String) -> void:
	cave.audio.stop()
	game.controls.menu("boss_failed","金蜈洞  ·  再探",why+"\n重试只重开这场战斗，不会扣除学员资源。",["重新迎战","返回"])

func choose(page: String, i: int) -> void:
	if page=="boss_won":
		if i==0:
			close(true)
		else:
			reset()
			game.controls.close_menu()
	elif i==1:
		close(false)
	else:
		if page=="boss_failed":
			reset()
		cave.audio.stream_paused = false
		game.controls.close_menu()

func close(won: bool) -> void:
	game.camera.environment.ambient_light_energy = saved_light
	cave.audio.stop()
	cave.end_fight(won)

func distance() -> float:
	return Vector2(head.x-unit.position.x,head.z-unit.position.z).length()

func action(key: String) -> void:
	if key=="bag":
		cave.audio.stream_paused = true
		game.controls.menu("boss_pause","金蜈洞  ·  暂停","本场战斗仅在回顾中进行。",["继续","退出战斗"])
		return
	if phase<=Stage.LEAP and key=="guard" and guard==0:
		covered = not covered
		guard = 0.22
		game.chime("block")
	elif phase<=Stage.LEAP and key=="dodge" and dodge==0:
		var axis: Vector2 = game.controls.movement()
		dash = Vector3(axis.x,0,axis.y).normalized() if axis.length()>0.1 else Vector3.RIGHT*(-1 if unit.position.x>0 else 1)
		dodge = 0.85
		game.chime("dash")
	elif phase==Stage.LURE and key=="attack":
		change(Stage.PRESS)
		game.chime("step")
	elif phase==Stage.PRESS and key=="attack":
		if distance()<=APPROACH:
			change(Stage.WINDUP)
		else:
			say("还太远，等虫王进入金圈")
	elif phase==Stage.COIL and key=="use":
		if t>=0.32:
			change(Stage.HOLD)
	elif phase==Stage.HOLD and key=="alternate":
		change(Stage.SUBDUE)
	elif phase==Stage.SUBDUE and key=="attack":
		if mana<COST:
			fail("剩余真元不足以炼化。减少护甲空耗，抓住金蜈后尽快压服。")
		else:
			change(Stage.REFINE)

func hit(damage: int) -> void:
	if hurt>0 or dodge>0.48:
		return
	if covered:
		mana = maxf(0,mana-0.46)
		hurt = 0.27
		game.contact.emit_at(unit.global_position+Vector3.UP,"guard")
	else:
		hp = maxi(0,hp-damage)
		hurt = 0.5
		game.contact.emit_at(unit.global_position+Vector3.UP,"hurt")

func tick_swarm(dt: float) -> void:
	for s in swarm:
		var node: Node3D = s.node
		if phase>=Stage.SUBDUE:
			node.position += Vector3((-1 if s.id%2 else 1)*dt*4,0,0)
			node.visible = absf(node.position.x)<5.1
			continue
		if s.cool>0:
			s.cool -= dt
			if s.cool<=0 and s.fall:
				s.spot = unit.position
			continue
		s.age += dt
		if s.fall:
			node.position = s.spot+Vector3.UP*(0.1+3.05*clampf((1.28-s.age)*2.6,0,1))
			node.visible = s.age>0.86
			if s.age>=1.28:
				if node.position.distance_to(unit.position)<1.32:
					hit(15)
				respawn(s)
		else:
			var v := unit.position-node.position
			v.y = 0
			node.rotation.y = atan2(-v.x,-v.z)+0.29*sin(elapsed*12+s.id)
			node.position += v.normalized()*dt*(2.05+0.3*(s.id%3))
			if v.length()<0.68:
				hit(11)
				respawn(s)

func tick(dt: float) -> void:
	if game.controls.page!="":
		return
	t += dt
	elapsed += dt
	note_time = maxf(0,note_time-dt)
	dodge = maxf(0,dodge-dt)
	guard = maxf(0,guard-dt)
	hurt = maxf(0,hurt-dt)
	previous = head
	var axis: Vector2 = game.controls.movement()
	if phase<=Stage.LEAP:
		var v := Vector3(axis.x,0,axis.y)*3.92 if dodge<0.54 else dash*10
		unit.position += v*dt
		unit.position.x = clampf(unit.position.x,-4.54,4.54)
		unit.position.z = clampf(unit.position.z,-5.2,5.8)
		var d := head-unit.position
		if phase!=Stage.LEAP and d.length_squared()>0.01:
			unit.rotation.y = atan2(-d.x,-d.z)
		var clip := "Run" if v.length()>.1 else "Idle"
		if dodge>.53:
			clip = "Dodge"
		elif hurt>.26:
			clip = "Hit"
		elif covered and phase in [Stage.WINDUP,Stage.LEAP]:
			clip = "Guard"
		unit.motion(clip,dt)
	if covered and phase<Stage.COIL:
		mana -= dt*1.45
	tick_swarm(dt)
	match phase:
		Stage.FIRE:
			if t>=3.1:
				change(Stage.LURE)
		Stage.PRESS:
			var delta := unit.position-head
			delta.y = 0
			if delta.length()>1.65:
				head += delta.normalized()*dt*1.38
			if delta.length()<1.8:
				hit(17)
			mana -= dt*0.38
		Stage.WINDUP:
			if t>0.71:
				change(Stage.LEAP)
		Stage.LEAP:
			head = start.lerp(locked+Vector3.UP*0.45,clampf(t/0.28,0,1))
			if t>=0.28:
				if distance()<1.4 and dodge<=0.48 and covered:
					game.contact.emit_at(unit.global_position+Vector3.UP,"parry")
					dodge = 0
					change(Stage.COIL)
				else:
					if distance()<1.4:
						hit(34)
					repel()
		Stage.COIL,Stage.HOLD:
			mana -= dt*(5 if phase==Stage.COIL else 8.5)
			if phase==Stage.COIL and t>1.77:
				hp = maxi(0,hp-28)
				repel()
			elif phase==Stage.HOLD and t>2.6:
				fail("金蜈挣脱了。抓住头部后立刻催动春秋蝉。")
				return
		Stage.SUBDUE:
			covered = false
			wild = move_toward(wild,32,dt*78)
		Stage.REFINE:
			wild = move_toward(wild,0,dt*56)
			if wild<=0:
				mana -= COST
				change(Stage.WON)
		Stage.WON:
			if t>1.08:
				game.controls.menu("boss_won","锯齿金蜈  ·  收服","第 162 节  ·  方源以白银真元炼化了锯齿金蜈，虫群退散。\n剩余真元 %.1f / 42     再次引诱 %d 次\n金蜈归方源，学员存档不变。" % [mana,attempts],["继续探向三岔口"] if cave.origin_page=="story" else ["结束回顾" if cave.standalone else "继续探向三岔口","再战一次"])
	if hp<=0:
		fail("虫群突破了防御。跑出落点，用天蓬蛊挡下近身噬咬。")
	elif mana<=0 and phase<Stage.REFINE:
		fail("淡银真元耗尽。天蓬蛊持续消耗真元，可在安全时关掉。")
	pose(dt)

func repel() -> void:
	attempts += 1
	head = Vector3(-3.4 if unit.position.x>0 else 3.4,0.32,clampf(unit.position.z-3.1,-5.2,3.5))
	change(Stage.PRESS)
	say("引它接近，开天蓬蛊接住扑击")

func pose(dt: float) -> void:
	zoom = move_toward(zoom,1 if phase>=Stage.COIL else 0,dt*2.4)
	crystal.visible = covered
	crystal.rotation.y = elapsed*2
	torch.visible = phase<Stage.COIL
	flame.light_energy = 1.84+sin(elapsed*17)*0.12
	var wrap := phase>=Stage.COIL
	
	if wrap:
		unit.motion("Guard" if phase in [Stage.COIL,Stage.HOLD] else "Awakening",dt)
	for i in sparks.size():
		var spark := sparks[i]
		spark.visible = phase==Stage.HOLD or (phase==Stage.COIL and t>=0.22)
		if spark.visible:
			var life := fmod(elapsed*3.8+i*0.37,1.0)
			var ray := Vector3.FORWARD.rotated(Vector3.UP,i*2.4+floorf(elapsed*3.8+i*0.37))
			spark.position = ray*(0.8+life*0.56)+Vector3.UP*(0.68+i%4*0.17+life*0.45)
			spark.rotation.z = i+elapsed*5
			spark.scale.y = 0.14*(1-life)
	var diff := head-previous
	if diff.length_squared()>0.000001:
		turn = diff.normalized()
	for i in BODY_COUNT:
		var seg := body[i]
		var r := i/float(BODY_COUNT-1)
		var goal := head
		var lift := 0.0
		if phase==Stage.WINDUP:
			lift = smoothstep(0,.68,t)
		elif phase==Stage.LEAP:
			lift = 1.-smoothstep(0,.28,t)
		seg.rotation.x = .55*lift*(1.-r)
		if wrap:
			var a := r*TAU*1.15+unit.rotation.y
			var scale_radius := 0.71+0.055*sin(elapsed*37+i) if phase<=Stage.HOLD else 0.6
			goal = unit.position+Vector3(-sin(a)*scale_radius,1.6-r*1.24,-cos(a)*scale_radius)
			if phase==Stage.COIL:
				goal.y -= (1-r)*0.75*(1-smoothstep(0.03,0.36,t))
			if phase==Stage.WON:
				goal = unit.position+Vector3(0.5+sin(a*2)*0.22,1.24+cos(a*2)*0.21,-0.48+r*0.62).rotated(Vector3.UP,unit.rotation.y)
			seg.rotation.y = a-PI/2 if i==0 else a+PI/2
			seg.scale = Vector3.ONE*(1-r*0.34)*(0.51 if phase==Stage.WON else 1)
		else:
			seg.scale = Vector3.ONE*(1.2 if i==0 else 1.0-i*0.026)
			if i>0:
				var lead := body[i-1].position
				var delta := seg.position-lead
				var aim := delta.normalized() if delta.length()>0.01 else -turn
				goal = lead+aim.rotated(Vector3.UP,0.13*sin(elapsed*6-i*0.45))*0.30
				goal.y = 0.31
				seg.rotation.y = atan2(aim.x,aim.z)
			else:
				seg.rotation.y = atan2(-turn.x,-turn.z)
		if lift>0:
			goal.y += lift*1.27*pow(1.-r,4.)
		seg.position = seg.position.lerp(goal,minf(1,dt*22)) if wrap else goal
		seg.rotation.z = sin(elapsed*22+i)*0.16 if phase<Stage.SUBDUE else 0
	var alert := smoothstep(0.,.6,t) if phase==Stage.WINDUP else (1. if phase==Stage.LEAP else 0.)
	bug_light.position = body[0].position+Vector3(.35,1.52,.48)
	bug_light.light_energy = (1.7+alert*2.6)*(1.-.66*zoom)
	bug_light.light_color = Color("ffda83").lerp(Color("ff7729"),alert)
	armor_links.update_swarm(swarm)
	armor_links.update_links(body,elapsed,alert,phase in [Stage.COIL,Stage.HOLD],phase>=Stage.SUBDUE)
	var threat := 0.
	if not game.contact.reduce_motion:
		if phase==Stage.WINDUP:
			threat = smoothstep(0.,.6,t)
		elif phase==Stage.LEAP:
			threat = 1.-smoothstep(.0,.28,t)
	var anchor := global_position+unit.position.lerp(head,(.32+.09*threat)*(1-zoom))
	anchor.y = 0.58+zoom*0.47
	game.camera.position = anchor+Vector3(0,11.5-zoom*8.9,8.6-zoom*4.7).rotated(Vector3.UP,view_yaw*zoom)*(1.-.18*threat)
	game.camera.look_at(anchor)
	game.camera.fov = 54.-game.contact.push*6.
	game.controls.queue_redraw()

func cue_button() -> String:
	return "guard" if not covered and phase in [Stage.WINDUP,Stage.LEAP] else ""

func buttons(p: Vector2) -> Dictionary:
	if phase<=Stage.LEAP:
		var keys := {"guard":[p+Vector2(-149,10),62],"dodge":[p+Vector2(0,-149),55]}
		if phase in [Stage.LURE,Stage.PRESS]:
			keys.attack = [p,68]
		return keys
	if phase==Stage.COIL and t>=0.32: return {"use":[p,72]}
	if phase==Stage.HOLD: return {"alternate":[p,72]}
	if phase==Stage.SUBDUE: return {"attack":[p,72]}
	return {}

func caption(key: String) -> String:
	match key:
		"guard": return "撤甲" if covered else "天蓬蛊"
		"dodge": return "闪避"
		"alternate": return "春秋蝉"
		"use": return "抓取"
	return "引出" if phase==Stage.LURE else ("收息" if phase==Stage.PRESS else "炼化")

func objective() -> String:
	match phase:
		Stage.FIRE: return "避开落点，天蓬蛊可挡虫群"
		Stage.LURE: return "按引出，释放三转气息"
		Stage.PRESS: return "进入金圈，按收息引它扑来" if distance()<=APPROACH else "靠近虫王，等待收息"
		Stage.WINDUP,Stage.LEAP: return "保持天蓬蛊，接住扑击" if covered else "快开天蓬蛊！"
		Stage.COIL: return "现在抓住头部！" if t>=0.32 else "等它抬头"
		Stage.HOLD: return "催动春秋蝉，压制金蜈！"
		Stage.SUBDUE: return "灌入白银真元，炼化虫王"
		Stage.REFINE: return "白银真元正在替代野生意志"
	return "收服成功"

func screen(p: Vector3) -> Vector2:
	return game.camera.unproject_position(global_position+p)

func draw_hud(ui) -> void:
	var mid: Vector2 = ui.size/2
	if phase<Stage.COIL:
		for s in swarm:
			if s.cool<=0 and s.fall:
				ui.landing_ring(global_position+s.spot,1.32,Color("ff6551"),.17,clampf(s.age/1.28,0,1))
		var mask: Color = ui.GOLD if phase==Stage.PRESS and distance()<=APPROACH else Color("ebac7355")
		if phase in [Stage.LURE,Stage.PRESS]:
			var ring := PackedVector2Array()
			for i in 65:
				ring.append(screen(head+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/64)*APPROACH))
			ui.draw_polyline(ring,mask,2,true)
		if phase in [Stage.LEAP,Stage.WINDUP]:
			var tint: Color = ui.TEAL if covered else Color("ff7654")
			ui.landing_ring(global_position+locked,1.4,tint,.1)
			ui.draw_dashed_line(screen(body[0].position),screen(locked),Color(tint,.75),3.,13.)
			var delay := (.71-t+.28) if phase==Stage.WINDUP else .28-t
			ui.landing_ring(global_position+locked,1.4+maxf(0,delay),Color(tint,.6))
	if hurt>0.27 and not game.contact.simple_fx:
		ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color(1,0.2,0.11,(hurt-0.27)*0.5))
	ui.panel(Rect2(22,22,286,118))
	ui.label("方源   /   三转初阶",Vector2(42,55),19,ui.WHITE)
	ui.label("气血  %d       淡银真元  %.1f" % [hp,mana],Vector2(42,92),17,ui.FAINT)
	ui.meter(Vector2(42,110),84,hp*0.01,Color("ec8065"))
	ui.meter(Vector2(143,110),141,mana/42,Color("c2dcf8"))
	ui.panel(Rect2(mid.x-283,22,566,102))
	ui.label("锯 齿 金 蜈   ·   "+NAMES[phase],Vector2(mid.x,58),25,ui.GOLD,true)
	ui.label("野生意志",Vector2(mid.x-251,98),17,ui.FAINT)
	ui.meter(Vector2(mid.x-166,88),417,wild/100,Color("eda553"))
	ui.panel(ui.bag_rect())
	ui.label("暂停" if ui.touch else "暂停   B",ui.bag_rect().get_center()+Vector2(0,7),20,ui.GOLD,true)
	if phase>=Stage.COIL and phase<=Stage.HOLD:
		var remaining := 1-t/(1.77 if phase==Stage.COIL else 2.6)
		ui.draw_arc(mid,172,-PI/2,-PI/2+maxf(0.01,remaining)*TAU,90,ui.GOLD if t>0.32 else ui.TEAL,5,true)
	ui.draw_controls()
	ui.panel(Rect2(mid.x-209,ui.size.y-109,418,68))
	ui.label(note if note_time>0 else objective(),Vector2(mid.x,ui.size.y-67),21,ui.GOLD if phase>=Stage.WINDUP else ui.WHITE,true)

