extends "res://scripts/replay_arena.gd"

# Vol. 1, 94–95. Play the events from Fang Yuan's perspective. All times, health,
# warning shapes, aim tolerances and the size of the clearing are for practice.
enum Stage { WEB, BRACE, LAUNCH, WARN, CHARGE, STOMP, SWEEP, REST, NET, ESCAPE, CLOUD, END }
const NAMES := ["蛛网将断","压住獠牙","收力腾空","蓄势","冲撞","蹄踏","横扫","回身","刀鳞网","破网","黄云","倒地"]
const HIT_RANGE := 2.08
const STOMP_RANGE := 4.05
const SWEEP_RANGE := 4.85
const CLOUD_RANGE := 5.1
const RANGE_X := 8.3
const RANGE_Z := 6.5
const SAFE := Vector3(0,0,5.8)
const SKY := Color("263853")
var phase := Stage.WEB
var boar: Node3D
var torso: Node3D
var skull: Node3D
var coil: Node3D
var web: Node3D
var net: Node3D
var cloud: Node3D
var vine: Node3D
var glow: MeshInstance3D
var squad := []
var legs := []
var gait := 0.0
var shots := []
var snow := []
var clock := 0.0
var t := 0.0
var duration := 0.0
var hp := 100
var attack_cd := 0.0
var guard := 0.0
var dodge := 0.0
var dash := Vector3.ZERO
var hurt := 0.0
var impulse := Vector3.ZERO
var heading := FACING
var origin := Vector3.ZERO
var destination := Vector3.ZERO
var landed := false
var connected := false
var cuts := 0
var cycle := 0
var post_net := false
var notice := ""
var notice_time := 0.0
var elapsed_gallop := 0.0
var camera_center := Vector3.ZERO
var zoom := 0.0
var rock_glow: OmniLight3D

func build(parent) -> void:
	replay = parent
	game = replay.game
	position = Vector3(0,0,-135)
	base_mesh.radial_segments = 10
	base_mesh.rings = 5
	var env: Environment = game.camera.environment
	env.fog_density = 0.012
	env.background_color = SKY
	env.fog_light_color = SKY
	env.ambient_light_energy = 0.72
	env.ambient_light_color = Color("c7d8f1")
	game.camera.fov = 54
	forest()
	player = preload("res://scripts/academy_actor.gd").new()
	add_child(player)
	glow = shape(player,Vector3.UP,Vector3(1.28,2.23,1.23),"9affb675",true,true)
	for color in ["99512d","3d5a4e","584163","6a5f45"]:
		squad.append(actor(color))
	build_boar()
	make_cloud()
	reset()
	game.controls.menu("boar_intro","小兽潮  ·  野猪王","第 94–95 节  ·  代入方源。野猪王负伤，角三收回红岩蟒疗伤。\n趁蛛网还在，靠近獠牙压住它。等华欣种下腐血草蛊，再收力。\n腾空时催动玉皮蛊护身。战斗距离和时间已压缩。",["进入雪林","返回"])

func edge(a: float) -> Vector3:
	var c := cos(a)
	var s := sin(a)
	return Vector3(10.5*signf(c)*sqrt(absf(c)),0,8.7*signf(s)*sqrt(absf(s)))

func forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9495
	var scenery := group(self)
	var pine := CylinderMesh.new()
	pine.radial_segments = 7
	pine.rings = 0
	pine.top_radius = 0
	pine.bottom_radius = 0.5
	pine.height = 1
	shape(scenery,Vector3.DOWN*0.2,Vector3(120,0.36,100),"475f78")
	shape(scenery,Vector3.DOWN*0.04,Vector3(23,0.09,19),"7891ab")
	for i in 134:
		var a := i*TAU/43+int(i/43.0)*0.34
		var p := edge(a)*(1.13+0.29*int(i/43.0))+Vector3(rng.randf_range(-0.45,0.45),0,rng.randf_range(-0.45,0.45))
		var h := rng.randf_range(1.1,2.0) if p.z<5 else rng.randf_range(0.65,1.04)
		shape(scenery,p+Vector3.DOWN*0.015,Vector3(2.4*h,0.05,2*h),"314359",true)
		shape(scenery,p+Vector3.UP*h,Vector3(0.36,h*2.0,0.39),"3d3740")
		for j in 3:
			var w := h*(2.03-j*0.36)
			var crown := p+Vector3.UP*h*(1.41+j*0.6)
			shape(scenery,crown,Vector3(w,w*0.96,w),"173e42").mesh = pine
			shape(scenery,crown+Vector3.UP*w*0.134,Vector3(w*0.85,w*0.84,w*0.85),"94b5ce" if p.z<4 else "6b8caa").mesh = pine
	for i in 66:
		var p := edge(i*TAU/66)
		shape(scenery,p,Vector3(rng.randf_range(0.74,1.85),0.48,0.95),"627991",true)
		shape(scenery,p+Vector3.UP*0.21,Vector3(1.2,0.3,0.96),"c3d8e7",true)
	for i in 64:
		var p := Vector3(rng.randf_range(-10,10),rng.randf_range(0,5),rng.randf_range(-7,7))
		snow.append(shape(self,p,Vector3.ONE*rng.randf_range(0.025,0.064),"e9f5ff",false,true))
	for i in 65:
		var p := Vector3(rng.randf_range(-10,10),0.012,rng.randf_range(-8,8))
		shape(scenery,p,Vector3(0.3+rng.randf(),0.024,0.29+rng.randf()*0.3),"7794ab" if i%2 else "91aabf",true)
	batch_scenery(scenery)

func build_boar() -> void:
	boar = group(self)
	shape(boar,Vector3.UP*0.065,Vector3(2.9,0.04,4.2),"18203184",true)
	torso = group(boar,Vector3.UP*1.41)
	shape(torso,Vector3.ZERO,Vector3(2.74,2.44,4.05),"392c32",true)
	shape(torso,Vector3(0,0.24,0.68),Vector3(2.88,2.44,2.79),"49343c",true)
	for i in 8:
		var p := Vector3(0,1.27-0.12*absf(i-5),-1.3+i*0.34)
		shape(torso,p,Vector3(0.63,0.62,0.34),"241f2c").rotation.x = -0.55
	for side in [-1,1]:
		for front in [-1,1]:
			var joint := group(boar,Vector3(side*0.84,1.21,front*1.08))
			legs.append(joint)
			shape(joint,Vector3.DOWN*0.49,Vector3(0.58,1.04,0.53),"49333a")
			shape(joint,Vector3(0,-1.04,0.08),Vector3(0.61,0.35,0.69),"1f1b27")
	skull = group(torso,Vector3(0,0.09,1.52))
	shape(skull,Vector3.ZERO,Vector3(2.32,2.06,1.91),"493840",true)
	shape(skull,Vector3(0,-0.22,0.67),Vector3(1.22,1,1.41),"765055",true)
	shape(skull,Vector3(0,-0.23,1.31),Vector3(1,0.69,0.34),"a36b65",true)
	for side in [-1,1]:
		shape(skull,Vector3(side*0.21,-0.19,1.46),Vector3(0.17,0.22,0.085),"2f222d",true)
		shape(skull,Vector3(side*0.92,0.79,-0.17),Vector3(0.51,0.93,0.46),"33212e",true).rotation.z = -side*0.59
		shape(skull,Vector3(side*0.67,0.32,0.71),Vector3(0.23,0.14,0.16),"ff8a38",true,true)
		shape(skull,Vector3(side*0.67,0.5,0.61),Vector3(0.65,0.16,0.24),"231d29").rotation.z = side*0.25
		var root := Vector3(side*0.52,-0.49,0.99)
		for j in 6:
			var a := j*0.35
			var p := root+Vector3(side*0.67*sin(a),0.74*(1-cos(a)),0.28*a)
			shape(skull,p,Vector3.ONE*(0.38-j*0.037),"ffedc6",true,true)
	coil = group(torso)
	var scales := group(coil)
	for i in 61:
		var a := 0.31*i
		var pos := Vector3(cos(a)*1.34,sin(a)*1.26,0.57-i*0.038)
		var stone := shape(scales,pos,Vector3(0.59,0.59,0.54),"c84427" if i%3 else "9a3123",true)
		stone.rotation.z = a
		shape(scales,pos*1.09,Vector3(0.23,0.107,0.26),"ff8036",true,true).rotation.z = a
	batch_scenery(scales)
	shape(coil,Vector3(1.29,0.1,0.78),Vector3(0.69,0.61,0.95),"e8572c",true)
	for side in [-1,1]:
		shape(coil,Vector3(1.29+side*0.18,0.28,1.08),Vector3.ONE*0.12,"ffcc59",false,true)
	rock_glow = OmniLight3D.new()
	coil.add_child(rock_glow)
	rock_glow.position = Vector3(1.6,1.11,0)
	rock_glow.light_color = Color("ff6639")
	rock_glow.omni_range = 4
	web = group(torso)
	net = group(torso)
	for i in 7:
		for side in [-1,1]:
			shape(web,Vector3((i-3)*0.53,1.57,0),Vector3(0.033,0.034,4.1),"e4f5ff",false,true).rotation.y = side*0.62
			shape(net,Vector3((i-3)*0.43,1.69,0),Vector3(0.081,0.07,3.64),"ced8db",false,true).rotation.y = side*0.74
	vine = group(self)
	for i in 12:
		shape(vine,Vector3(i*0.21,0.13*sin(i*1.8),0),Vector3(0.34,0.15,0.15),"b271d6",true,true)

func make_cloud() -> void:
	cloud = group(self)
	for i in 20:
		var r := 1.15+float(i%4)*0.85
		shape(cloud,Vector3(cos(i*2.4)*r,0.29+(i%3)*0.23,sin(i*2.4)*r),Vector3(3.25,1.55,3.0),"e5b93672",true,true)


func reset() -> void:
	for s in shots:
		s.mesh.queue_free()
	shots.clear()
	hp = 100
	clock = 0
	gait = 0
	attack_cd = 0
	guard = 0
	dodge = 0
	hurt = 0
	impulse = Vector3.ZERO
	elapsed_gallop = 0
	landed = false
	post_net = false
	cycle = 0
	cuts = 0
	zoom = 0
	player.position = Vector3(0,0,5.7)
	player.rotation = Vector3.ZERO
	boar.position = Vector3(0,0,-2.7)
	boar.rotation = Vector3.ZERO
	torso.rotation = Vector3.ZERO
	heading = FACING
	squad[0].position = Vector3(-5.4,0,-3.8)
	squad[1].position = Vector3(5.4,0,-1)
	squad[2].position = Vector3(4.9,0,1.6)
	squad[3].position = Vector3(-5.2,0,-2)
	squad[2].show()
	camera_center = Vector3.ZERO
	change(Stage.WEB)
	update_model(0.0)

func change(next: int, seconds := 0.0) -> void:
	phase = next
	t = 0
	duration = seconds
	notice_time = 0
	connected = false
	web.visible = phase in [Stage.WEB,Stage.BRACE]
	net.visible = phase==Stage.NET
	vine.visible = phase==Stage.BRACE
	cloud.visible = phase==Stage.CLOUD
	if phase==Stage.LAUNCH:
		origin = player.position
		game.chime("dash")
	if phase==Stage.NET:
		game.chime("block")
		say("空井罩住了野猪王，靠近后连发月刃")
	if phase==Stage.CLOUD:
		cloud.position = boar.position
		squad[0].position = boar.position+Vector3.RIGHT*(2.45 if boar.position.x<0 else -2.45)
	if phase==Stage.END:
		game.chime("step")

func say(msg: String) -> void:
	notice = msg
	notice_time = 1.05

func choose(id: String,i: int) -> void:
	if id=="boar_win":
		if i==0:
			replay.finish(true)
			return
		reset()
	elif i==1:
		replay.finish()
		return
	elif id=="boar_failed":
		reset()
	game.controls.close_menu()

func fail(reason: String) -> void:
	game.controls.menu("boar_failed","雪林  ·  重试",reason+"\n门槛、圈线与判定时间为白盒演练设定。",["重新迎战","返回"])

func point() -> Vector3:
	return boar.position+heading*3.23

func near() -> bool:
	return player.position.distance_to(point())<1.65

func action(key: String) -> void:
	if key=="bag":
		game.controls.menu("boar_pause","小兽潮  ·  暂停","本场演练不消耗学员资源。退出后可从入口重新挑战。",["继续","返回"])
		return
	if phase==Stage.END:
		return
	if phase==Stage.WEB and key=="use":
		if near():
			player.position = point()
			player.rotation.y = 0
			game.chime("step")
			change(Stage.BRACE)
		else:
			say("走到两根獠牙正前方")
		return
	if phase==Stage.BRACE and key=="use":
		if t>=2.1:
			change(Stage.LAUNCH,1.53)
		else:
			say("再等一等，藤蔓尚未探入")
		return
	if phase in [Stage.BRACE,Stage.WEB]:
		return
	if key=="guard" and phase not in [Stage.NET,Stage.CLOUD,Stage.ESCAPE] and guard<=0 and dodge<=0.54:
		guard = 1.05
		game.chime("block")
		if phase==Stage.LAUNCH:
			landed = true
		return
	if phase==Stage.LAUNCH:
		return
	if key=="dodge" and dodge<=0:
		var axis: Vector2 = game.controls.movement()
		dash = Vector3(axis.x,0,axis.y).normalized()
		if axis.length()<0.1:
			dash = Vector3(heading.z,0,-heading.x)
			if (player.position+dash*3).length()>(player.position-dash*3).length():
				dash = -dash
		dodge = 0.85
		guard = 0
		game.chime("dash")
	if phase==Stage.NET and key=="attack" and attack_cd<=0 and dodge<=0.52:
		var delta := boar.position-player.position
		if t<0.35:
			say("等刀鳞网落下")
			return
		if delta.length()>10:
			say("离刀鳞网太远，靠近到十米内")
			return
		if cuts+shots.size()>=3:
			return
		attack_cd = 0.46
		player.rotation.y = atan2(-delta.x,-delta.z)
		var slash := group(self,player.position+Vector3.UP*1.21)
		slash.rotation.y = player.rotation.y
		for i in range(-5,6):
			var a := i*0.28
			shape(slash,Vector3(0.62*sin(a),0,-0.44*cos(a)),Vector3(0.23,0.071,0.135),"88e9ff",false,true).rotation.y = -a
		shots.append({"mesh":slash})
		game.chime("dash")

func strike(damage: int, radius: float) -> void:
	if connected:
		return
	var d := player.position-boar.position
	if d.length()>radius:
		return
	connected = true
	if dodge>0.49:
		say("闪避成功")
		return
	if hurt>0:
		return
	var defended := guard>0
	hp = maxi(0,hp-(int(damage*0.33) if defended else damage))
	impulse = d.normalized()*(4 if defended else 10)
	hurt = 0.55
	game.contact.emit_at(player.global_position+Vector3.UP,"guard" if defended else "hurt")
	say("玉皮蛊减轻了冲击" if defended else "被撞中，注意地面预警")

func keep_in_field(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x,-RANGE_X,RANGE_X),0,clampf(p.z,-RANGE_Z,RANGE_Z))

func windup() -> void:
	change(Stage.WARN,0.94 if post_net else 1.24)
	origin = boar.position
	var d := player.position-origin
	heading = d.normalized() if d.length()>0.01 else FACING
	destination = Vector3(clampf(player.position.x+heading.x*1.5,-7,7),0,clampf(player.position.z+heading.z*1.5,-5.3,5.3))
	if destination.distance_to(origin)<2.7:
		destination = Vector3.ZERO if origin.length()>2.6 else Vector3(0,0,-3.4)
	heading = (destination-origin).normalized()
	boar.rotation.y = atan2(heading.x,heading.z)
	game.chime("warn")

func tick(dt: float) -> void:
	if game.controls.page!="":
		return
	clock += dt
	t += dt
	for k in shots.duplicate():
		var target := boar.position+Vector3.UP*2.6
		k.mesh.position = k.mesh.position.move_toward(target,dt*18)
		if k.mesh.position.distance_to(target)<0.1:
			k.mesh.queue_free()
			shots.erase(k)
			cuts += 1
			game.contact.emit_at(boar.global_position+Vector3.UP*2.6,"cut")
			if cuts==3:
				post_net = true
				cycle = 0
				windup()
	dodge = maxf(0,dodge-dt)
	attack_cd = maxf(0,attack_cd-dt)
	guard = maxf(0,guard-dt)
	hurt = maxf(0,hurt-dt)
	notice_time = maxf(0,notice_time-dt)
	var moving := phase not in [Stage.BRACE,Stage.LAUNCH,Stage.END]
	var axis: Vector2 = game.controls.movement()
	if moving:
		var speed := dash*11 if dodge>0.54 else Vector3(axis.x,0,axis.y)*5.15
		gait += speed.length()*dt*2.52
		player.position = keep_in_field(player.position+(speed+impulse)*dt)
		impulse = impulse.move_toward(Vector3.ZERO,dt*35)
		if speed.length()>0.1 and attack_cd<0.15:
			player.rotation.y = lerp_angle(player.rotation.y,atan2(-speed.x,-speed.z),1-exp(-dt*20))
		if phase!=Stage.CHARGE and phase!=Stage.WEB:
			var delta := player.position-boar.position
			if delta.length()<1.91:
				player.position = keep_in_field(boar.position+delta.normalized()*1.91)
	match phase:
		Stage.WEB:
			if t>0.6 and near():
				squad[2].position = squad[2].position.move_toward(Vector3(2.7,0,0),dt*2)
		Stage.BRACE:
			squad[2].position = squad[2].position.move_toward(Vector3(2.7,0,0),dt*3)
			vine.position = Vector3(0.46,1,0)
			vine.scale.x = clampf(t/2.1,0.01,1)
			if t>2.1 and t-dt<=2.1:
				game.chime("step")
		Stage.LAUNCH:
			var progress := minf(1,t/duration)
			player.position = origin.lerp(SAFE,progress)+Vector3.UP*(sin(progress*PI)*2.65)
			player.rotation.x = -TAU*progress
			if progress>0.42:
				squad[2].hide()
			if progress>=1:
				player.rotation.x = 0
				guard = 0
				if not landed:
					hp -= 25
					game.contact.emit_at(player.global_position+Vector3.UP,"hurt")
				squad[0].position = Vector3(-9.28,0,-1.6)
				squad[3].position = Vector3(-9.0,0,-4.55)
				squad[1].position = Vector3(9.27,0,-3.75)
				windup()
				game.controls.menu("boar_return","雪林  ·  重返战圈","方源收力后被挑飞，华欣被野猪王扫中身亡。\n红岩蟒缠住后腿。侧移躲开冲撞，再退出红圈。\n等空井抛出刀鳞网，用月刃暗中破网。",["回到战圈"])
		Stage.WARN:
			if t>=duration:
				change(Stage.CHARGE,maxf(0.37,origin.distance_to(destination)/11.5))
				game.chime("dash")
		Stage.CHARGE:
			var progress := minf(1,t/duration)
			boar.position = origin.lerp(destination,progress)
			elapsed_gallop += dt*16
			strike(29,HIT_RANGE)
			if progress>=1:
				change(Stage.STOMP if cycle==0 else Stage.SWEEP,1.12 if not post_net else 0.89)
				game.chime("warn")
		Stage.STOMP,Stage.SWEEP:
			if t>=duration:
				strike(23,STOMP_RANGE if phase==Stage.STOMP else SWEEP_RANGE)
				game.chime("hit")
				change(Stage.REST,0.72)
		Stage.REST:
			if t>=duration:
				cycle += 1
				if cycle<2:
					windup()
				elif post_net:
					change(Stage.ESCAPE,2.15)
				else:
					change(Stage.NET)
		Stage.ESCAPE:
			if t>=duration:
				change(Stage.CLOUD,5.0)
		Stage.CLOUD:
			var radius := cloud_radius()
			if boar.position.distance_to(player.position)<radius:
				if hurt<=0:
					hp = maxi(0,hp-12)
					hurt = 0.62
					game.contact.emit_at(player.global_position+Vector3.UP,"hurt")
			elif t>=duration:
				change(Stage.END)
		Stage.END:
			if t>1.1:
				game.controls.menu("boar_win","野猪王倒下  ·  电狼将至","角三放出黄云，五分钟后野猪王倒地。\n方源与空井等人开始处理野猪王，电狼群随即涌来。\n本场剩余气血 %d，回顾不发放猪牙或蛊虫。" % hp,["继续山道"] if game.is_story() else ["继续山道" if replay.origin_page=="journey" else "返回上页","再战一次"])
	if hp<=0:
		fail("气血耗尽。侧移避开冲撞，远离蹄踏范围，在黄云外等待。")
	update_model(dt)

func update_model(dt: float) -> void:
	boar.position.y = 0
	var winding := phase==Stage.WARN
	var charging := phase==Stage.CHARGE
	var leap := phase==Stage.LAUNCH
	var stomp := phase==Stage.STOMP
	var backing := phase<Stage.WARN
	coil.rotation.z = 0.13*sin(clock*3.8)
	rock_glow.light_energy = 1.16+sin(clock*5)*0.22
	if backing:
		coil.position = boar.to_local(to_global(Vector3(-4.1,0.89,-2.9)))-torso.position
		coil.scale = Vector3.ONE*0.65
	else:
		coil.position = Vector3.ZERO
		coil.scale = Vector3.ONE
	if phase==Stage.NET:
		var cast := smoothstep(0,0.35,t)
		net.position = torso.to_local(squad[1].global_position+Vector3.UP*1.5)*(1-cast)
		net.position.y += sin(cast*PI)*1.5
		net.scale = Vector3.ONE*(0.08+cast*0.92)
		for i in net.get_child_count():
			net.get_child(i).visible = i>=cuts*4
	torso.position.y = 1.41+sin(clock*(15 if charging else 3))*0.05
	torso.rotation.x = -0.38*sin(PI*t/duration) if stomp else (0.15 if winding else 0.0)
	torso.rotation.z = -1.16*smoothstep(0,0.84,t) if phase==Stage.END else sin(clock*9)*0.05
	skull.rotation.x = -0.79*maxf(0,1-t*1.3) if leap else (-0.25 if phase==Stage.BRACE else 0.05*sin(clock*5))
	skull.rotation.y = 1.2*sin(PI*(t/duration-0.5)) if phase==Stage.SWEEP else 0.12*sin(clock*6)
	for i in legs.size():
		legs[i].rotation.x = (0.66*sin(elapsed_gallop+i*2.5) if charging else 0.0)
		if stomp and i%2==1:
			legs[i].rotation.x = -0.81*sin(t/duration*PI)
	glow.visible = guard>0 or (phase==Stage.LAUNCH and landed)
	var running: bool = phase not in [Stage.BRACE,Stage.LAUNCH,Stage.END] and game.controls.movement().length()>0.1
	var clip := "Run" if running else "Idle"
	if phase==Stage.BRACE:
		clip = "Guard"
	elif dodge>.54:
		clip = "Dodge"
	elif attack_cd>0:
		clip = "Moon"
	player.motion(clip,dt)
	if not leap:
		player.rotation.x = -0.56 if dodge>0.54 else (-0.12 if running else 0.0)
	for npc in squad:
		var d: Vector3 = boar.position-npc.position
		npc.rotation.y = atan2(-d.x,-d.z)
	if cloud.visible:
		cloud.scale = Vector3.ONE*clampf(0.25+t*0.46,0.2,1)
		cloud.rotation.y = clock*0.35
	for flake in snow:
		flake.position.y = fposmod(flake.position.y-dt*0.95,5)
		flake.position.x += 0.24*dt*cos(clock+flake.position.z)
	zoom = move_toward(zoom,1 if phase==Stage.BRACE else 0,dt*1.8)
	var focus := (player.position*0.34+boar.position*0.23)*Vector3(1,0,1)
	camera_center = camera_center.lerp(focus,1-exp(-dt*5))
	var target := global_position+camera_center.lerp(Vector3(0,0,-0.94),zoom)+Vector3.UP
	game.camera.position = target+Vector3(0,14.6-8.6*zoom,10.8-5*zoom)
	game.camera.look_at(target)
	game.controls.queue_redraw()


func cloud_radius() -> float:
	return minf(CLOUD_RANGE,1.4+t*2.6)

func buttons(p: Vector2) -> Dictionary:
	match phase:
		Stage.WEB,Stage.BRACE: return {"use":[p,68]}
		Stage.LAUNCH: return {"guard":[p,68]}
		Stage.NET: return {"attack":[p,68],"dodge":[p+Vector2(-139,18),53]}
		Stage.ESCAPE,Stage.CLOUD: return {"dodge":[p,68]}
		Stage.END: return {}
	return {"dodge":[p,68],"guard":[p+Vector2(-138,18),53]}

func caption(key: String) -> String:
	match key:
		"use": return "压制" if phase==Stage.WEB else "收力"
		"attack": return "月刃"
		"guard": return "玉皮"
	return "闪避"

func objective() -> String:
	match phase:
		Stage.WEB: return "压住獠牙，给华欣争取时间" if near() else "向前移动，靠近獠牙前的金圈"
		Stage.BRACE: return "华欣催动腐血草蛊，保持压制" if t<2.1 else "现在收力！腾空时用玉皮蛊"
		Stage.LAUNCH: return "玉皮蛊已催动" if landed else "催动玉皮蛊，护住落地一瞬"
		Stage.WARN,Stage.CHARGE: return "向两侧闪开，避开冲撞路线"
		Stage.STOMP,Stage.SWEEP: return "退出红圈，来不及时用玉皮蛊"
		Stage.REST: return "拉开距离，准备侧移" if cycle==0 else ("角三准备放出黄云" if post_net else "空井准备抛出刀鳞网")
		Stage.NET:
			if t<0.35:
				return "空井抛出刀鳞网"
			return "靠近野猪王，再发月刃" if player.position.distance_to(boar.position)>10 else "月刃破网    %d / 3" % cuts
		Stage.ESCAPE: return "角三示警，立刻撤出黄圈"
		Stage.CLOUD: return "离开黄云！" if player.position.distance_to(boar.position)<cloud_radius() else "守在黄云之外，等野猪王倒下"
	return "黄云散尽，野猪王倒地"

func draw_hud(ui) -> void:
	var mid: Vector2 = ui.size/2
	var red := Color("ff5d46")
	var pos := boar.position
	match phase:
		Stage.WEB:
			zone(ui,point(),point(),1.65,ui.TEAL if near() else ui.GOLD)
		Stage.WARN,Stage.CHARGE:
			zone(ui,pos,destination,HIT_RANGE,red)
			for i in 3:
				var center := pos.lerp(destination,0.25+0.24*i)
				var side := Vector3(heading.z,0,-heading.x)*0.52
				ui.draw_polyline(PackedVector2Array([screen(center+side),screen(center+heading*0.45),screen(center-side)]),Color("ffdec0"),4,true)
		Stage.STOMP,Stage.SWEEP:
			var radius := STOMP_RANGE if phase==Stage.STOMP else SWEEP_RANGE
			zone(ui,pos,pos,radius,red)
			if t>0.04:
				zone(ui,pos,pos,radius*t/duration,Color("ffd4aa"))
		Stage.ESCAPE,Stage.CLOUD:
			zone(ui,pos,pos,CLOUD_RANGE if phase==Stage.ESCAPE else cloud_radius(),Color("ffd440"))
	if phase!=Stage.LAUNCH:
		var mark := screen(player.position+Vector3.UP*2.32)
		ui.draw_colored_polygon(PackedVector2Array([mark,mark+Vector2(-9,-12),mark+Vector2(9,-12)]),Color("ff6943") if hurt>0 else ui.TEAL)
	ui.panel(Rect2(24,23,255,94))
	ui.label("方源    /    气血  %d" % hp,Vector2(45,64),22,ui.WHITE)
	ui.meter(Vector2(45,83),212,hp/100.0,Color("ef967e"))
	ui.panel(Rect2(mid.x-233,23,466,94))
	ui.label("野猪王    ·    "+NAMES[phase],Vector2(mid.x,56),21,ui.GOLD,true)
	ui.label(objective(),Vector2(mid.x,94),23,ui.WHITE,true)
	if duration>0 or phase==Stage.BRACE:
		var ratio := minf(1,t/2.1) if phase==Stage.BRACE else maxf(0,1-t/duration)
		ui.meter(Vector2(mid.x-226,109),452,ratio,red if phase in [Stage.WARN,Stage.STOMP,Stage.SWEEP] else ui.GOLD)
	ui.panel(ui.bag_rect())
	ui.label("暂停" if ui.touch else "暂停   B",ui.bag_rect().get_center()+Vector2(0,7),20,ui.GOLD,true)
	if notice_time>0:
		ui.panel(Rect2(mid.x-220,ui.size.y-85,440,50))
		ui.label(notice,Vector2(mid.x,ui.size.y-52),20,ui.WHITE,true)
	ui.draw_controls()
