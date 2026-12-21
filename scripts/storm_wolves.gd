extends "res://scripts/wolf_arena.gd"

# Vol. 1 §150 describes three separate battles. Each exercise controls one
# of a group of three, never the student or Fang Yuan. No inventory writes.
enum Phase { READY, AIM, BALL, RUSH, RUN, RISE, DIVE, HOWL, WAVE, OPEN, WON }
const TRAITS := ["炸雷蛊 × 2","雷翼蛊","雷啸蛊"]
const TINT := [Color("76dbff"),Color("9af9ea"),Color("e0afff")]
const HINTS := [
	"两只炸雷蛊各发一球。避开两个蓝圈，再横移躲过冲撞。",
	"狂电狼会短暂飞起。金圈锁定后闪出落点，落地再反击。",
	"迎着音波闪避，或在波纹到达前格挡。留意第二道波纹。"
]
const LIMIT := Vector3(8.75,0,6.75)
const BALL_RADIUS := 2.7
const RUSH_RADIUS := 1.95
const DIVE_RADIUS := 3.5
const WAVE_SPEED := 6.6
const FULL := 208
const REACH := 11.0
const ALERT := Color("ff795b")
var phase := Phase.READY
var battle := 0
var hp := 100
var health := FULL
var guard := 0.0
var dodge := 0.0
var attack_cd := 0.0
var dash := Vector3.ZERO
var hurt := 0.0
var clock := 0.0
var gait := 0.0
var t := 0.0
var duration := 0.0
var serial := 0
var hit := false
var assist := false
var heading := FACING
var start := Vector3.ZERO
var aim := Vector3.ZERO
var impact := Vector3.ZERO
var impact_left := 0.0
var impact_size := 0.0
var cue := ""
var cue_time := 0.0
var ball: Node3D
var shield: MeshInstance3D
var wings := []
var allies := []
var beams := []
var strikes := []

func build(host) -> void:
	replay = host
	game = host.game
	position = Vector3(0,0,-160)
	base_mesh.radial_segments = 12
	base_mesh.rings = 5
	var env: Environment = game.camera.environment
	env.fog_density = 0.009
	env.background_color = Color("0c1931")
	env.fog_light_color = Color("182945")
	env.ambient_light_color = Color("9eb7e7")
	env.ambient_light_energy = 0.77
	game.camera.fov = 54
	build_gate()
	player = actor("118998")
	shield = shape(player,Vector3.UP,Vector3(1.63,2.38,1.63),"6ceaff79",true,true)
	for color in ["8c4935","875e38"]:
		allies.append(actor(color))
	for i in 3:
		beams.append(shape(self,Vector3.ZERO,Vector3.ONE,"ffdf8b" if i else "a6f8ff",false,true))
		strikes.append(0.0)
	build_wolf()
	reset(0)
	game.controls.menu("storm_intro","千兽王  ·  狂电狼","第 150 节  ·  三处战场，各有三位家老迎战一头狂电狼。\n代入其中一人。"+HINTS[0]+"\n露出破绽时按攻击，带动另两人合击。战团分开演练。",["迎战","返回"])

func build_gate() -> void:
	var fixed := group(self)
	shape(fixed,Vector3.DOWN*0.24,Vector3(120,0.42,100),"1c293e")
	var rng := RandomNumberGenerator.new()
	rng.seed = 150
	for row in 16:
		for col in 16:
			var p := Vector3((col-7.5)*1.72+(row%2)*0.86,0,(row-7.5)*1.17)
			var tint: String = ["43556a","3d4e65","44566c","3e526b"][rng.randi_range(0,3)]
			shape(fixed,p,Vector3(1.72,0.068,1.17),tint)
	for side in [-1,1]:
		for i in 9:
			var p := Vector3(side*(3.8+i*1.96),0,-9.65)
			var h := 3.9 if i>0 else 2.4
			shape(fixed,p+Vector3.UP*h/2,Vector3(1.92,h,1.6),"36435a")
			shape(fixed,p+Vector3.UP*h,Vector3(2,0.25,1.86),"708097")
			shape(fixed,p+Vector3.UP*(h+0.49),Vector3(1.02,0.92,1.53),"42516a")
		for i in 6:
			var p := Vector3(side*10.2,0,-6.8+i*2.62)
			shape(fixed,p+Vector3.UP*0.28,Vector3(0.78,0.56,2.57),"66758b")
			if i%2==0:
				shape(fixed,p+Vector3.UP*1.31,Vector3(0.26,2.62,0.26),"442830")
				shape(fixed,p+Vector3.UP*2.23,Vector3(0.66,0.94,0.66),"ffa757",true,true)
				shape(fixed,p+Vector3.UP*2.71,Vector3(0.78,0.16,0.78),"242134")
				var light := OmniLight3D.new()
				add_child(light)
				light.position = p+Vector3.UP*2.25
				light.light_color = Color("ff8d3a")
				light.omni_range = 4.4
				light.light_energy = 2.2
		for j in 2:
			var center := Vector3(side*(13.6+j*4.4),0,-4.4+j*6)
			shape(fixed,center+Vector3.UP*1.6,Vector3(4.6,3.2,5),"613e3d")
			for k in 4:
				shape(fixed,center+Vector3.UP*(3.25+k*0.42),Vector3(5.7-k,0.52,5.9-k),"22344b")
				shape(fixed,center+Vector3(-side*2.31,1.9,k-1.5),Vector3(0.06,1.03,0.65),"eb994e",false,true)
		for i in 14:
			var p := Vector3(side*rng.randf_range(0.5,4.1),0.2,rng.randf_range(-11,-8.15))
			shape(fixed,p,Vector3(1.03,0.64,0.73),"556479").rotation = Vector3(i,0.7*i,0.2*i)
	for i in 36:
		var a := TAU*i/36
		var mark := shape(fixed,Vector3(sin(a)*5.55,0.046,cos(a)*5.55),Vector3(0.82,0.013,0.061),"8c856d")
		mark.rotation.y = a
	batch_scenery(fixed)

func build_wolf() -> void:
	super.build_wolf()
	for side in [-1,1]:
		var wing := group(body,Vector3(side*0.98,2.44,0.31))
		wings.append(wing)
		for i in 6:
			var feather := shape(wing,Vector3(side*(1.77-0.16*i),0.35,-i*0.4),Vector3(3.98-i*0.39,0.16,0.48),"77e6f2" if i%2==0 else "328bdb",true,true)
			feather.rotation = Vector3(0,side*(0.17+i*0.083),side*0.22)
	ball = group(self)
	shape(ball,Vector3.ZERO,Vector3.ONE*0.94,"d8f8ff",true,true)
	shape(ball,Vector3.ZERO,Vector3.ONE*1.42,"47affda9",true,true)


func reset(index: int) -> void:
	battle = index
	hp = 100
	health = FULL
	dodge = 0
	guard = 0
	attack_cd = 0
	hurt = 0
	impact_left = 0
	cue_time = 0
	clock = 0
	gait = 0
	serial = 0
	assist = false
	heading = FACING
	player.position = Vector3(0,0,4.25)
	player.rotation = Vector3.ZERO
	wolf.position = Vector3(0,0,-3.8)
	body.position = Vector3.ZERO
	aim = player.position
	for i in 2:
		allies[i].position = Vector3(-5.8 if i==0 else 5.8,0,1.65)
	for i in 3:
		strikes[i] = 0.0
	change(Phase.READY,1.05)
	pose(0,0)

func choose(id: String, i: int) -> void:
	if id=="storm_win":
		if i==0:
			replay.finish(true)
			return
		reset(0)
	elif i==1:
		replay.finish()
		return
	elif id=="storm_failed":
		reset(battle)
	elif id=="storm_next":
		reset(battle+1)
	game.controls.close_menu()

func change(next: int, seconds: float) -> void:
	phase = next
	t = 0
	hit = false
	duration = seconds
	match phase:
		Phase.AIM,Phase.RUSH,Phase.RISE,Phase.HOWL:
			game.chime("warn")
		Phase.BALL,Phase.RUN,Phase.DIVE,Phase.WAVE:
			game.chime("dash")
		Phase.OPEN:
			assist = true
			game.chime("step")
		Phase.WON:
			game.chime("parry")
	match phase:
		Phase.AIM:
			aim = player.position
		Phase.BALL:
			start = wolf.position+heading*2.9+Vector3.UP*1.92
		Phase.RUSH:
			start = wolf.position
			var diff := player.position-start
			var dir := diff.normalized() if diff.length()>0.1 else FACING
			aim = (player.position+dir*2.1).clamp(-LIMIT*0.79,LIMIT*0.79)
			if start.distance_to(aim)<2.25:
				aim = Vector3.ZERO if start.length()>2.5 else Vector3(0,0,-4)
		Phase.RISE:
			start = wolf.position
			aim = player.position
		Phase.HOWL:
			start = wolf.position

func message(value: String) -> void:
	cue = value
	cue_time = 0.84

func action(key: String) -> void:
	if key=="bag":
		game.controls.menu("storm_pause","狂电狼  ·  暂停","第 %d 处战团   /   %s\n演练不消耗学员资源，退出后从第一场开始。" % [battle+1,TRAITS[battle]],["继续","退出演练"])
		return
	if phase==Phase.WON:
		return
	if key=="dodge" and dodge<=0:
		var axis: Vector2 = game.controls.movement()
		dash = Vector3(axis.x,0,axis.y).normalized()
		if dash.length()<0.1:
			dash = Vector3(heading.z,0,-heading.x)
			if (player.position+dash*3).length()>(player.position-dash*3).length():
				dash = -dash
			if phase==Phase.WAVE:
				dash = (wolf.position-player.position).normalized()
		dodge = 0.85
		guard = 0
		game.chime("dash")
	elif key=="guard" and guard<=0 and dodge<0.51:
		guard = 1.05
		game.chime("block")
	elif key=="attack" and attack_cd<=0 and dodge<0.51:
		if phase in [Phase.RISE,Phase.DIVE]:
			message("目标在空中，等它落地")
			return
		var d := wolf.position-player.position
		if d.length()>REACH:
			message("靠近狂电狼再出手")
			return
		player.rotation.y = atan2(-d.x,-d.z)
		attack_cd = 0.46
		strikes[0] = 0.16
		var damage := 10
		if phase==Phase.OPEN and assist:
			assist = false
			damage += 48
			strikes[1] = 0.23
			strikes[2] = 0.23
			message("三人合击    −58")
			game.contact.emit_at(wolf.global_position+Vector3.UP,"finish")
		else:
			game.contact.emit_at(wolf.global_position+Vector3.UP,"cut")
		health = maxi(0,health-damage)
		if health<=0:
			change(Phase.WON,1.05)

func contact(amount: int) -> void:
	if hit:
		return
	hit = true
	if dodge>0.49:
		message("闪避成功")
	elif guard>0.66:
		message("精准格挡")
		game.contact.emit_at(player.global_position+Vector3.UP,"parry")
	elif hurt<=0:
		var loss := ceili(amount*0.48) if guard>0.19 else amount
		hp = maxi(0,hp-loss)
		hurt = 0.4
		message("气血  −%d" % loss)
		game.contact.emit_at(player.global_position+Vector3.UP,"hurt")

func erupt(radius: float, damage: int) -> void:
	impact = aim
	impact_size = radius
	impact_left = 0.38
	game.chime("hit")
	if player.position.distance_to(aim)<=radius:
		contact(damage)

func tick(dt: float) -> void:
	if game.controls.page!="":
		return
	t += dt
	clock += dt
	attack_cd = maxf(0,attack_cd-dt)
	dodge = maxf(0,dodge-dt)
	guard = maxf(0,guard-dt)
	hurt = maxf(0,hurt-dt)
	impact_left = maxf(0,impact_left-dt)
	cue_time = maxf(0,cue_time-dt)
	for i in 3:
		strikes[i] = maxf(0,strikes[i]-dt)
	var axis: Vector2 = game.controls.movement()
	var motion := dash*11.2 if dodge>0.54 else Vector3(axis.x,0,axis.y)*5.45
	if phase!=Phase.WON:
		player.position = (player.position+motion*dt).clamp(-LIMIT,LIMIT)
		if phase not in [Phase.RISE,Phase.DIVE,Phase.RUN]:
			var offset := player.position-wolf.position
			if offset.length()<2.03:
				player.position = (wolf.position+(offset.normalized() if offset.length()>0.001 else FACING)*2.03).clamp(-LIMIT,LIMIT)
		if motion.length()>0.1 and attack_cd<0.2:
			player.rotation.y = lerp_angle(player.rotation.y,atan2(-motion.x,-motion.z),1-exp(-dt*19))
			gait += motion.length()*dt*2.65
	var k := minf(1,t/duration)
	match phase:
		Phase.READY,Phase.OPEN:
			if k>=1:
				serial = 0
				match battle:
					0: change(Phase.AIM,0.92)
					1: change(Phase.RISE,1.22)
					2: change(Phase.HOWL,1.25)
		Phase.AIM:
			if k>=1:
				change(Phase.BALL,0.43)
		Phase.BALL:
			if k>=1:
				erupt(BALL_RADIUS,28)
				serial += 1
				if serial==1:
					change(Phase.AIM,0.72)
				else:
					change(Phase.RUSH,1.17)
		Phase.RUSH:
			if k>=1:
				change(Phase.RUN,maxf(0.43,start.distance_to(aim)/14))
		Phase.RUN:
			var before := wolf.position
			wolf.position = start.lerp(aim,k)
			var near := Geometry3D.get_closest_point_to_segment(player.position,before,wolf.position) if before!=wolf.position else before
			if player.position.distance_to(near)<=RUSH_RADIUS:
				contact(33)
			if k>=1:
				change(Phase.OPEN,2.42)
		Phase.RISE:
			aim = player.position.clamp(-LIMIT*0.87,LIMIT*0.87)
			wolf.position = start.lerp(aim,0.31*smoothstep(0,1,k))
			if k>=1:
				start = wolf.position
				change(Phase.DIVE,1.03)
		Phase.DIVE:
			wolf.position = start.lerp(aim,smoothstep(0,1,k))
			if k>=1:
				erupt(DIVE_RADIUS,38)
				change(Phase.OPEN,2.48)
		Phase.HOWL:
			wolf.position = start.lerp(Vector3.ZERO,smoothstep(0,1,k))
			if k>=1:
				change(Phase.WAVE,2.05)
		Phase.WAVE:
			if absf(player.position.distance_to(wolf.position)-t*WAVE_SPEED)<=0.39:
				contact(29)
			if k>=1:
				serial += 1
				if serial==1:
					change(Phase.HOWL,0.64)
				else:
					change(Phase.OPEN,2.35)
		Phase.WON:
			if k>=1:
				if battle<2:
					game.controls.menu("storm_next","战团 %d  ·  局势已稳" % (battle+1),"下一处战团   /   "+TRAITS[battle+1]+"\n"+HINTS[battle+1]+"\n每处战团独立计算气血，失败只重试当前一场。",["转往下一处","返回"])
				else:
					game.controls.menu("storm_win","三大战团  ·  东门突变","第 150、152 节  ·  三处战团渐占上风，东门又现第四头狂电狼。\n方源推测它以敛息蛊混入狼群。三天三夜后，四头已先后被消灭。\n演练完成，不改变学员战功与装备。",["再探金蜈洞"] if replay.origin_page=="story" else ["返回上页","从头再战"])
	if hp<=0:
		game.controls.menu("storm_failed","战团 %d  ·  重试" % (battle+1),HINTS[battle]+"\n出手后仍可直接闪避或格挡。",["重试本场","返回"])
	pose(motion.length(),dt)


func pose(speed: float, dt: float) -> void:
	var k := minf(1,t/duration)
	var flight := phase in [Phase.RISE,Phase.DIVE]
	var running := phase==Phase.RUN
	var roaring := phase in [Phase.HOWL,Phase.WAVE]
	var delta := player.position-wolf.position
	if phase in [Phase.AIM,Phase.BALL,Phase.RUSH,Phase.RUN,Phase.RISE,Phase.DIVE]:
		delta = aim-wolf.position
	if delta.length()>0.05 and phase!=Phase.WON:
		heading = delta.normalized()
	wolf.rotation.y = atan2(heading.x,heading.z)
	body.position.y = 0.07*sin(clock*3.9)
	if flight:
		body.position.y = 3.3*(smoothstep(0,0.9,k) if phase==Phase.RISE else 1-smoothstep(0.35,1,k))
	elif phase==Phase.OPEN:
		body.position.y -= 0.36
	body.rotation.z = -smoothstep(0,0.83,k)*1.21 if phase==Phase.WON else 0.0
	body.rotation.x = 0.2 if phase==Phase.RUSH else (-0.31 if roaring else 0.0)
	head.rotation.x = 0.19 if running else (-0.3 if roaring else 0.08*sin(clock*4))
	jaw.rotation.x = 0.58 if phase==Phase.AIM or roaring else 0.16
	for i in legs.size():
		legs[i].rotation.x = 0.67*sin(clock*19+i*2.8) if running or (phase==Phase.HOWL and serial==0) else (0.43 if flight else 0.0)
	for i in 2:
		wings[i].visible = battle==1
		wings[i].rotation.z = (-1 if i==0 else 1)*(0.53*sin(clock*13) if flight else -1.06)
		strides[i].rotation.x = sin(gait)*0.57*(1 if i else -1) if speed>0.1 else 0.0
		var ally: Node3D = allies[i]
		var target := Vector3(-6.5 if i==0 else 6.5,0,clampf(wolf.position.z+1.5,-3.5,4.7))
		if target.distance_to(wolf.position)<3.6 or target.distance_to(player.position)<2.2:
			target.z = -4.65 if target.z>0 else 4.65
		ally.position = ally.position.move_toward(target,dt*4.55)
		var diff := wolf.position-ally.position
		ally.rotation.y = atan2(-diff.x,-diff.z)
	shield.visible = guard>0.19
	player.rotation.x = -0.48 if dodge>0.54 else 0.0
	aura.light_color = TINT[battle]
	aura.light_energy = 0.6+(k*4.0 if phase in [Phase.AIM,Phase.HOWL] else 0.4)
	ball.visible = phase in [Phase.AIM,Phase.BALL]
	if phase==Phase.AIM:
		ball.position = wolf.position+heading*2.9+Vector3.UP*1.92
		ball.scale = Vector3.ONE*(0.17+k*0.83)
	elif phase==Phase.BALL:
		ball.position = start.lerp(aim,k)+Vector3.UP*sin(PI*k)*0.65
		ball.scale = Vector3.ONE
	for i in 3:
		var beam: MeshInstance3D = beams[i]
		beam.visible = strikes[i]>0
		if beam.visible:
			var at: Vector3 = (player if i==0 else allies[i-1]).position+Vector3.UP*1.2
			var end := wolf.position+Vector3.UP*1.61
			beam.position = (at+end)/2
			beam.scale = Vector3(strikes[i]*0.8,0.075,at.distance_to(end))
			beam.look_at(to_global(end))
	var focus := global_position+Vector3.UP*1.12+player.position*0.23+wolf.position*0.16
	if flight:
		focus += Vector3(0,0.14,-0.29)*body.position.y
	game.camera.position = focus+Vector3(0,15.8,11.2)
	game.camera.look_at(focus)
	game.controls.queue_redraw()

func buttons(p: Vector2) -> Dictionary:
	return {"attack":[p,67],"guard":[p+Vector2(-144,24),54],"dodge":[p+Vector2(20,-142),54]}

func caption(key: String) -> String:
	match key:
		"attack": return "合击" if phase==Phase.OPEN and assist else "攻击"
		"dodge": return "闪避"
	return "格挡"

func objective() -> String:
	match phase:
		Phase.READY: return ["躲开两颗雷球，留意后续冲撞","雷翼短飞，落点固定后再闪","音波扩散，迎着波纹闪避"][battle]
		Phase.AIM,Phase.BALL: return "雷球  %d / 2    ·    离开蓝圈" % (serial+1)
		Phase.RUSH,Phase.RUN: return "低头冲撞   ·   横移避开红线"
		Phase.RISE: return "雷翼腾空   ·   落点跟随中"
		Phase.DIVE: return "落点已定   ·   立即闪出金圈"
		Phase.HOWL: return "雷啸蓄势  %d / 2    ·    拉开距离" % (serial+1)
		Phase.WAVE:
			var gap := player.position.distance_to(wolf.position)-t*WAVE_SPEED
			if hit or gap< -0.39:
				return "还有一道音波" if serial==0 else "准备合击"
			return "现在格挡或闪避！" if gap<2.1 else "音波逼近   ·   注意脚下"
		Phase.OPEN:
			if player.position.distance_to(wolf.position)>REACH:
				return "靠近首领，在破绽消失前合击"
			return "破绽   ·   按攻击发动三人合击" if assist else "趁势追击"
	return "战局已稳"

func draw_hud(ui) -> void:
	var cx: float = ui.size.x/2
	var pos := wolf.position
	var tint: Color = TINT[battle]
	match phase:
		Phase.AIM,Phase.BALL:
			zone(ui,aim,aim,BALL_RADIUS,tint)
		Phase.RUSH,Phase.RUN:
			zone(ui,pos,aim,RUSH_RADIUS,ALERT)
		Phase.RISE,Phase.DIVE:
			zone(ui,aim,aim,DIVE_RADIUS,ui.GOLD if phase==Phase.DIVE else tint)
		Phase.WAVE:
			if t>0:
				var points := PackedVector2Array()
				for i in 73:
					var a := i*TAU/72
					points.append(screen(pos+Vector3(cos(a),0,sin(a))*t*WAVE_SPEED))
				ui.draw_polyline(points,Color(tint,0.33),20,true)
				ui.draw_polyline(points,tint,4,true)
	if impact_left>0:
		zone(ui,impact,impact,impact_size,Color("fff4bf"))
	if phase!=Phase.WON:
		var p := screen(player.position+Vector3.UP*2.26)
		ui.draw_colored_polygon(PackedVector2Array([p,p+Vector2(-10,-14),p+Vector2(10,-14)]),ALERT if hurt>0 else ui.TEAL)
	ui.panel(Rect2(24,24,259,95))
	ui.label("家老   /   气血  %d" % hp,Vector2(44,63),22,ui.WHITE)
	ui.meter(Vector2(44,84),217,hp/100.0,Color("ed9377"))
	ui.panel(Rect2(cx-231,16,462,102))
	ui.label("狂电狼   ·   "+TRAITS[battle],Vector2(cx-210,46),23,tint)
	ui.label("战团   %d / 3" % (battle+1),Vector2(cx+106,46),19,ui.FAINT)
	ui.meter(Vector2(cx-210,57),420,float(health)/FULL,Color("ed896d"))
	ui.label(objective(),Vector2(cx,97),23,ui.GOLD if phase==Phase.OPEN else ui.WHITE,true)
	ui.meter(Vector2(cx-210,108),420,1-t/duration,ui.GOLD if phase==Phase.OPEN else tint)
	ui.panel(ui.bag_rect())
	ui.label("暂停" if ui.touch else "暂停   B",ui.bag_rect().get_center()+Vector2(0,7),20,ui.GOLD,true)
	if cue_time>0:
		ui.panel(Rect2(24,125,259,46))
		ui.label(cue,Vector2(153,155),18,ui.WHITE,true)
	ui.draw_controls()
