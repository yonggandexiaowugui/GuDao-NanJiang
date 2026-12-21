extends "res://scripts/wolf_arena.gd"

# Vol. 1 §§163–170. Two different animals and perspectives. Meter, ranges,
# reactions and timing are drill rules. Nothing is given to the saved student.
enum Stage { GATHER, SLASH, AIM, RUSH, PLASMA, BREAK, RAGE, NET, BIND, BACK, CLOUD,
	SIGHT, FLIGHT, BOLT, FALL, SEARCH, LISTEN, ESCAPE, SAFE }
const BOUNDS := Vector3(9.2,0,7.15)
const HOME := Vector3(0,0,6.5)
const BAI := Vector3(-4.7,0,-2.9)
const GAP := Vector3(7.65,0,5.95)
const RED := Color("ff7252")
const BLUE := Color("8bbfff")
const GOLD := Color("ffd277")
const HIT := 2.28
const CLAW := 3.27
const WEB := 3.72
const SPRAY := 1.03
var clan_leader: Node3D
var fang_yuan: Node3D
var phase := Stage.GATHER
var hp := 100
var pressure := 0.0
var attack_cd := 0.0
var dodge := 0.0
var guard := 0.0
var hurt := 0.0
var dash := Vector3.ZERO
var heading := FACING
var start := Vector3.ZERO
var aim := Vector3.ZERO
var t := 0.0
var clock := 0.0
var duration := 0.0
var hit := false
var defended := false
var listening := false
var message := ""
var message_time := 0.0
var gait := 0.0
var ally := []
var moons := []
var guards := []
var red_swarm: Node3D
var coils: Node3D
var mire: MeshInstance3D
var armor: MeshInstance3D
var cover: MeshInstance3D
var crescent: Node3D
var golden: Node3D
var mesh_web: Node3D
var wind: Node3D
var hearing := 0.0
var plasma_left := 0.0
var plasma_axis := FACING
var smoke: Node3D
var black_ball: MeshInstance3D
var friend: Node3D
var flight: Node3D
var bolt: Node3D
var lunge := 0.0
var ambush := Vector3.ZERO
var ambush_start := Vector3.ZERO
var hunter: Node3D
var hunter_hit := false
var ambush_id := 0

func build(host) -> void:
	replay = host
	game = host.game
	position = Vector3(0,0,-190)
	base_mesh.radial_segments = 10
	base_mesh.rings = 5
	game.camera.fov = 55
	var env: Environment = game.camera.environment
	env.background_color = Color("645262")
	env.fog_light_color = Color("6e6989")
	env.ambient_light_color = Color("e1d6f1")
	env.ambient_light_energy = 0.72
	foothills()
	player = group(self)
	clan_leader = preload("res://scripts/academy_actor.gd").new("leader")
	fang_yuan = preload("res://scripts/academy_actor.gd").new()
	player.add_child(clan_leader)
	player.add_child(fang_yuan)
	friend = actor("ebf3ff")
	shape(friend,Vector3(0,1.81,0.03),Vector3(0.62,0.4,0.64),"dbf7ff")
	shape(friend,Vector3(0,1.51,0.24),Vector3(0.58,0.91,0.24),"effaff")
	cover = shape(player,Vector3.UP,Vector3(1.78,2.49,1.68),"97fafa82",true,true)
	flight = group(player,Vector3.UP*1.38)
	for side in [-1,1]:
		for j in 4:
			shape(flight,Vector3(side*(0.94-j*0.11),0,0.37*j),Vector3(1.9-0.27*j,0.09,0.37),"90eaff",true,true).rotation.z = side*0.37
	for i in 7:
		var actor_node := actor("784b52" if i%2 else "4c5275")
		ally.append(actor_node)
		if i<5:
			moons.append(shape(self,Vector3.ZERO,Vector3(0.8,0.14,0.42),"c3dcff",true,true))
	build_wolf()
	regalia()
	effects()
	reset(false)
	game.controls.menu("crown_intro","万兽王  ·  出寨迎战","第 163–165 节  ·  代入古月博，随家老出寨。\n五道月刃汇拢后催动邀月蛊。闪过冲撞和电浆，趁隙进攻。\n目标是牵制雷冠头狼，听令结阵后回撤。",["出寨","返回"])

func foothills() -> void:
	var fixed := group(self)
	shape(fixed,Vector3.DOWN*0.27,Vector3(120,0.5,105),"3a4d47")
	var rng := RandomNumberGenerator.new()
	rng.seed = 163
	var crown := CylinderMesh.new()
	crown.top_radius = 0
	crown.radial_segments = 7
	crown.rings = 0
	for i in 100:
		var angle := TAU*i/100
		var s := rng.randf_range(1.0,1.6)
		var p := Vector3(cos(angle)*14.6*s,0,sin(angle)*11.3*s)
		var h := rng.randf_range(0.86,1.76) if p.z<4 else 0.68
		shape(fixed,p+Vector3.UP*h,Vector3(0.39,h*2,0.39),"463838")
		for j in 3:
			var w := h*(2.6-j*0.52)
			shape(fixed,p+Vector3.UP*h*(1.62+0.64*j),Vector3(w,0.61*w,w),"1c4143" if j==0 else "285250").mesh = crown
	for i in 74:
		var p := Vector3(rng.randf_range(-11,11),0.002,rng.randf_range(-8,8))
		shape(fixed,p,Vector3(rng.randf_range(0.46,2.72),0.012,0.62),"4e5d50" if i%2 else "334741",true)
	for s in [-1,1]:
		for i in 13:
			var z := -8.5+i*1.4
			var x: float = s*rng.randf_range(10.6,11.58)
			shape(fixed,Vector3(x,0.14,z),Vector3(1.9,rng.randf_range(0.6,1.8),1.75),"555967",true)
		for i in 12:
			var p := Vector3((i+0.53)*s,0.28,-9.24)
			shape(fixed,p,Vector3(1.55,0.92,1.6),"63636b",true)
	batch_scenery(fixed)

func regalia() -> void:
	wolf.scale = Vector3.ONE*1.23
	var fur := group(head)
	for j in range(-4,5):
		var h := 1.74-absf(j)*0.19
		var tuft := shape(fur,Vector3(j*0.207,0.82+h*0.28,0.12),Vector3(0.27,h,0.39),"ffcb4f" if j%2 else "ffc044",true,true)
		tuft.rotation = Vector3(-0.29,0,-j*0.13)
	batch_scenery(fur)
	for leg in legs:
		shape(leg,Vector3(0,-1.01,0.05),Vector3(0.81,0.49,0.88),"d8a448",true)
	shape(body,Vector3(0,1.29,-3.35),Vector3(0.69,0.79,1.39),"ddaa41",true).rotation.x = -0.51
	var scales := group(body)
	for i in 9:
		for j in range(-3,4):
			var a := j*0.37
			var p := Vector3(1.28*sin(a),1.79+1.12*cos(a),0.91-i*0.29)
			shape(scales,p,Vector3(0.61,0.31,0.66),"246aa4" if (i+j)%2 else "195289",true).rotation = Vector3(0.42,0,-a)
	batch_scenery(scales)
	armor = shape(body,Vector3.UP*1.96,Vector3(3.1,3.5,5.36),"6fceff63",true,true)

func effects() -> void:
	crescent = group(self)
	for i in range(-9,10):
		var a := i*0.158
		shape(crescent,Vector3(2.55*sin(a),0,-1.2*cos(a)),Vector3(0.49,0.19,0.63-absf(i)*0.052),"cf9cff",true,true).rotation.y = -a
	golden = group(self)
	for i in range(-7,8):
		var a := i*0.19
		shape(golden,Vector3(1.42*sin(a),0,-1.16*cos(a)),Vector3(0.36,0.17,0.29),"ffce59" if i%2 else "b98722",true,true)
	mesh_web = group(self)
	for i in range(-5,6):
		var d := 0.64*i
		var w := 2*sqrt(WEB*WEB-d*d)
		shape(mesh_web,Vector3(d,0.1,0),Vector3(0.052,0.035,w),"bc8bff",false,true)
		shape(mesh_web,Vector3(0,0.1,d),Vector3(w,0.035,0.052),"80ceff",false,true)
	wind = group(wolf)
	for i in 24:
		var a := i*TAU/24
		shape(wind,Vector3(1.85*sin(a),0.8+0.37*sin(a*3),1.85*cos(a)),Vector3(0.48,0.073,0.11),"7ffbd2",true,true).rotation.y = a
	coils = group(body)
	for i in 10:
		var band := shape(coils,Vector3(0,3.23,0.28*(i-5)),Vector3(3.57,0.16,0.16),"202336")
		band.rotation.y = 0.47 if i%2 else -0.47
		for side in [-1,1]:
			shape(coils,Vector3(side*1.56,1.5,band.position.z),Vector3(0.15,3.7,0.14),"272c42").rotation.z = -side*0.25
	mire = shape(wolf,Vector3.UP*0.055,Vector3(5.3,0.12,5.5),"463330",true)
	red_swarm = group(self)
	smoke = group(self)
	for i in 48:
		var a := i*2.4
		var p := Vector3(cos(a)*(1.6+i%3),0.39+i%6*0.59,sin(a)*(1.6+i%3))
		shape(red_swarm,p,Vector3(0.62,0.36,0.6),"b3223d" if i%2 else "ea5345",true,true)
		if i%2==0:
			var r := 7.3+i%5
			shape(smoke,Vector3(r*cos(a),0.36+i%5*0.28,r*sin(a)),Vector3(6.6,4.2,5.5),"0a10236a",true,true)
	black_ball = shape(self,Vector3.ZERO,Vector3.ONE*1.3,"101122",true,true)
	bolt = group(self)
	for i in 10:
		var a := 0.45 if i%2 else -0.45
		shape(bolt,Vector3(0,i*0.82,0),Vector3(0.19,1.05,0.17),"aee7ff",false,true).rotation.z = a
	for i in 6:
		var small := group(self)
		shape(small,Vector3.UP*0.57,Vector3(0.86,0.8,1.64),"2b334b",true)
		shape(small,Vector3(0,0.88,0.71),Vector3(0.76,0.72,0.75),"435470")
		for s in [-1,1]:
			shape(small,Vector3(s*0.24,1.31,0.59),Vector3(0.18,0.42,0.21),"24283e").rotation.z = -0.3*s
			shape(small,Vector3(s*0.18,0.94,1.1),Vector3(0.11,0.08,0.08),"c3ff9f",false,true)
			for z in [-1,1]:
				shape(small,Vector3(0.26*s,0.3,z*0.5),Vector3(0.18,0.6,0.21),"24283e")
		guards.append(small)


func reset(second: bool) -> void:
	attack_cd = 0
	hp = 100
	hurt = 0
	guard = 0
	dodge = 0
	clock = 0
	gait = 0
	pressure = 0
	message_time = 0
	heading = FACING
	defended = false
	listening = false
	hearing = 0
	plasma_left = 0
	lunge = 0
	ambush_id = 0
	hunter = null
	player.position = Vector3(0,0,4.45)
	player.rotation = Vector3.ZERO
	wolf.position = Vector3(0,0,-3)
	friend.position = BAI
	for i in ally.size():
		var a := (i-3)*0.48
		ally[i].position = Vector3(sin(a)*8.25,0,cos(a)*5.9)
		if i==3:
			ally[i].position.x = 1.8
	for i in guards.size():
		guards[i].position = Vector3((-1 if i%2 else 1)*(5+i%3),0,-6.5+i)
		guards[i].rotation = Vector3.ZERO
	change(Stage.SIGHT if second else Stage.GATHER)
	pose(0)

func choose(id: String, i: int) -> void:
	if id=="crown_win":
		if i==0:
			replay.finish(true)
			return
		reset(false)
	elif i==1:
		replay.finish()
		return
	elif id=="crown_failed":
		reset(phase>=Stage.SIGHT)
	elif id=="crown_bridge":
		reset(true)
	elif id=="crown_reveal":
		change(Stage.FLIGHT,1.87)
	elif id=="crown_pair":
		change(Stage.LISTEN)
	game.controls.close_menu()

func change(next: int, seconds := 0.0) -> void:
	phase = next
	t = 0
	duration = seconds
	hit = false
	message_time = 0
	match phase:
		Stage.AIM,Stage.PLASMA,Stage.RAGE,Stage.NET:
			start = wolf.position
			var d := player.position-start
			heading = d.normalized() if d.length()>0.01 else FACING
			aim = player.position
			if phase==Stage.AIM:
				aim = (aim+heading*1.3).clamp(-BOUNDS*0.68,BOUNDS*0.68)
				if start.distance_to(aim)<2.2:
					aim = Vector3.ZERO if start.length()>2.3 else Vector3(0,0,-4)
				heading = (aim-start).normalized()
			game.chime("warn")
		Stage.RUSH,Stage.SLASH:
			game.chime("dash")
		Stage.BREAK,Stage.BIND,Stage.BACK:
			game.chime("step")
		Stage.CLOUD:
			start = wolf.position
			aim = start+Vector3(0,0,-14)
			heading = Vector3.FORWARD
		Stage.FLIGHT:
			start = player.position
			game.chime("warn")
		Stage.FALL:
			game.contact.emit_at(player.global_position+Vector3.UP,"hurt")
		Stage.SEARCH:
			hunter = null
			lunge = 0
		Stage.ESCAPE:
			hearing = 1.15
			lunge = 0
			game.chime("step")
		Stage.SAFE:
			game.chime("parry")

func say(value: String) -> void:
	message = value
	message_time = 1.1

func action(key: String) -> void:
	if key=="bag":
		game.controls.menu("crown_pause","狼潮决战  ·  暂停","失败可从当前视角重试。退出演练后，下次从出寨开始。",["继续","退出演练"])
		return
	if key=="use":
		match phase:
			Stage.BIND:
				if t>=0.92:
					change(Stage.BACK,6.5)
				else:
					say("等风索蛊和泥沼蛊生效")
			Stage.SIGHT:
				if t<1.35:
					say("先看看它如何行走")
				else:
					game.controls.menu("crown_reveal","第 168 节  ·  狡电狈","前肢短小，靠后腿蹦跳。方源认出这头万兽王是狡电狈。\n它吐出黑色烟球，方源振动雷翼撤离。\n闪电袭来时，按防御同时催动雷盾蛊和天蓬蛊。",["振翼撤离","返回"])
			Stage.SEARCH:
				listening = true
				hearing = 1.15
				game.chime("step")
			Stage.LISTEN:
				change(Stage.ESCAPE,6.8)
		return
	if phase==Stage.FLIGHT and key=="guard":
		defended = true
		game.chime("block")
		return
	if phase in [Stage.SIGHT,Stage.FLIGHT,Stage.BOLT,Stage.FALL,Stage.CLOUD,Stage.SAFE,Stage.LISTEN]:
		return
	if key=="guard" and guard<=0 and dodge<0.54:
		guard = 1.05
		game.chime("block")
	if key=="dodge" and dodge<=0:
		var axis: Vector2 = game.controls.movement()
		dash = Vector3(axis.x,0,axis.y).normalized()
		if dash.length()<0.01:
			dash = Vector3(heading.z,0,-heading.x)
			if phase in [Stage.RAGE,Stage.NET]:
				dash = (player.position-aim).normalized() if player.position!=aim else Vector3.LEFT
			if phase==Stage.BACK:
				dash = (HOME-player.position).normalized()
			if phase==Stage.ESCAPE:
				dash = (GAP-player.position).normalized()
			if (player.position+dash*2).abs().x>BOUNDS.x or absf(player.position.z+dash.z*2)>BOUNDS.z:
				dash = -dash
		dodge = 0.85
		guard = 0
		game.chime("dash")
	if key!="attack" or attack_cd>0 or dodge>0.54:
		return
	if phase==Stage.GATHER:
		if t<1.45:
			say("等待五道月刃汇拢")
			return
		change(Stage.SLASH,0.78)
		return
	if phase in [Stage.SEARCH,Stage.ESCAPE]:
		attack_cd = 0.46
		if hunter and not hunter_hit and player.position.distance_to(hunter.position)<3.45:
			hunter_hit = true
			game.contact.emit_at(hunter.global_position+Vector3.UP,"fist")
			say("逼退电狼")
		return
	if phase not in [Stage.AIM,Stage.RUSH,Stage.PLASMA,Stage.BREAK]:
		return
	if player.position.distance_to(wolf.position)>11:
		say("靠近到十一米内")
		return
	attack_cd = 0.46
	pressure = minf(100,pressure+(13 if phase==Stage.BREAK else 4))
	game.contact.emit_at(wolf.global_position+Vector3.UP*1.8,"cut")
	if phase!=Stage.BREAK:
		say("雷光护甲  ·  牵制 +4")

func contact(amount: int) -> void:
	if hit:
		return
	hit = true
	if dodge>0.49:
		say("闪避成功")
	elif hurt<=0:
		var loss := ceili(amount*0.32) if guard>0.16 else amount
		hp = maxi(0,hp-loss)
		hurt = 0.48
		say("气血 −%d" % loss)
		game.contact.emit_at(player.global_position+Vector3.UP,"hurt")

func failed(reason: String) -> void:
	game.controls.menu("crown_failed","狼潮决战  ·  重试",reason+"\n从"+("第四头现身" if phase>=Stage.SIGHT else "古月博出寨")+"处重新开始。",["重试","返回"])

func spray_end(i: int) -> Vector3:
	return start+heading.rotated(Vector3.UP,i*0.55)*12.0

func move_player(dt: float) -> void:
	var axis: Vector2 = game.controls.movement()
	var motion := dash*11.7 if dodge>0.54 else Vector3(axis.x,0,axis.y)*5.55
	player.position = (player.position+motion*dt).clamp(-BOUNDS,BOUNDS)
	if phase<Stage.CLOUD and phase!=Stage.RUSH:
		var diff := player.position-wolf.position
		if diff.length()<2.3:
			player.position = (wolf.position+(diff.normalized() if diff.length()>0.01 else FACING)*2.3).clamp(-BOUNDS,BOUNDS)
	if motion.length()>0.1:
		gait += dt*motion.length()*2.4
		player.rotation.y = lerp_angle(player.rotation.y,atan2(-motion.x,-motion.z),1-exp(-dt*19))
	elif phase<Stage.BACK:
		var d := wolf.position-player.position
		player.rotation.y = atan2(-d.x,-d.z)
	var clip := "Run" if motion.length()>.1 else "Idle"
	if listening:
		clip = "Listen"
	elif dodge>.54:
		clip = "Dodge"
	elif hurt>.24:
		clip = "Hit"
	elif attack_cd>0:
		clip = "Moon"
	elif guard>0:
		clip = "Guard"
	var active := fang_yuan if phase>=Stage.SIGHT else clan_leader
	active.motion(clip,dt)

func tick(dt: float) -> void:
	if game.controls.page!="":
		return
	clock += dt
	hearing = maxf(0,hearing-dt)
	plasma_left = maxf(0,plasma_left-dt)
	t += dt
	attack_cd = maxf(0,attack_cd-dt)
	dodge = maxf(0,dodge-dt)
	guard = maxf(0,guard-dt)
	hurt = maxf(0,hurt-dt)
	message_time = maxf(0,message_time-dt)
	if phase in [Stage.AIM,Stage.RUSH,Stage.PLASMA,Stage.BREAK,Stage.RAGE,Stage.NET,Stage.BIND,Stage.BACK,Stage.SEARCH,Stage.ESCAPE]:
		move_player(dt)
	var k := minf(1,t/duration) if duration>0 else 0.0
	match phase:
		Stage.SLASH:
			if k>=1:
				pressure = 20
				game.chime("hit")
				change(Stage.AIM,1.35)
		Stage.AIM:
			if k>=1:
				change(Stage.RUSH,maxf(0.39,start.distance_to(aim)/14))
		Stage.RUSH:
			var old := wolf.position
			wolf.position = start.lerp(aim,k)
			var near := Geometry3D.get_closest_point_to_segment(player.position,old,wolf.position) if old!=wolf.position else old
			if near.distance_to(player.position)<=HIT:
				contact(28)
			if k>=1:
				change(Stage.PLASMA,1.37)
		Stage.PLASMA:
			if k>=1:
				plasma_left = 0.3
				plasma_axis = heading
				for i in range(-1,2):
					var near := Geometry3D.get_closest_point_to_segment(player.position,start,spray_end(i))
					if near.distance_to(player.position)<=SPRAY:
						contact(26)
				change(Stage.BREAK,2.04)
		Stage.BREAK:
			if k>=1:
				if pressure>=100:
					change(Stage.RAGE,1.09)
				else:
					pressure = maxf(0,pressure-8)
					change(Stage.AIM,1.13)
					say("伤口愈合  ·  牵制回落")
		Stage.RAGE,Stage.NET:
			if k>=1:
				if player.position.distance_to(aim)<=(CLAW if phase==Stage.RAGE else WEB):
					contact(36)
				if phase==Stage.RAGE:
					change(Stage.NET,1.28)
				else:
					change(Stage.BIND,3.65)
		Stage.BIND:
			if k>=1:
				failed("错过结阵时机。等风索和泥沼生效，及时下令。")
		Stage.BACK:
			if player.position.distance_to(HOME)<1.65:
				change(Stage.CLOUD,3.4)
			elif k>=1:
				failed("铁链蛇阵已松动，尽快退到下方金圈。")
		Stage.CLOUD:
			wolf.position = start.lerp(aim,smoothstep(0.48,1,k))
			if k>=1:
				game.controls.menu("crown_bridge","第 165–167 节  ·  第四头？","古月博回祠堂求援。血滴子围攻雷冠头狼，头狼重伤逃走。\n追击中，白凝冰以冰刃风暴杀死了它。两族争夺逃出的野生蛊。\n狼群再度涌来。切换至方源，观察新出现的巨兽。",["观察来敌","返回"])
		Stage.FLIGHT:
			player.position = start+Vector3.UP*sin(k*PI/2)*2.45
			if k>=1:
				change(Stage.BOLT,0.45)
				game.chime("hit")
		Stage.BOLT:
			if k>=1:
				if not defended:
					failed("闪电击中。振翼后立刻按防御，雷盾和天蓬要一起催动。")
				else:
					change(Stage.FALL,0.65)
		Stage.FALL:
			player.position = start+Vector3.UP*(1-k*k)*2.45
			if k>=1:
				change(Stage.SEARCH)
				say("雷盾蛊毁，雷翼蛊重伤")
		Stage.SEARCH,Stage.ESCAPE:
			attack_pack(dt)
			if hp>0 and phase==Stage.SEARCH and listening and player.position.distance_to(BAI)<1.87:
				game.controls.menu("crown_pair","第 169 节  ·  寻路","循声赶到，眼前竟是白凝冰。两人暂时联手。\n电眼蛊辨方位，地听肉耳草辨狼群。正南有重围，东南有缺口。\n再用一次地听，趁缺口尚在，向右下方突围。",["并肩突围","返回"])
			elif hp>0 and phase==Stage.ESCAPE:
				if player.position.distance_to(GAP)<1.64 and k<1:
					change(Stage.SAFE,1.5)
				elif k>=1:
					change(Stage.LISTEN)
					say("缺口合拢，重新地听")
		Stage.SAFE:
			if k>=1:
				game.controls.menu("crown_win","第 169–170 节  ·  冲出狼烟","重见天日，两人随即交手，又各自收手。\n两位族长仍在苦战，铁血冷赶到，强势击退狡电狈。\n狼潮终于退去。",["第六幕  ·  青茅山之变"] if replay.origin_page=="story" else ["返回上页","重新演练"])
	if hp<=0:
		failed("气血耗尽。看准预警再闪避，利用破绽进攻。")
	pose(dt)


func attack_pack(dt: float) -> void:
	lunge -= dt
	if lunge<=0:
		if hunter:
			hunter.hide()
		hunter = guards[ambush_id%guards.size()]
		ambush_id += 1
		var dir := FACING.rotated(Vector3.UP,ambush_id*2.37)
		ambush = player.position
		ambush_start = ambush+dir*5.2
		hunter.rotation.y = atan2(-dir.x,-dir.z)
		lunge = 1.92
		hunter_hit = false
		hit = false
		game.chime("warn")
	var progress := 1-smoothstep(0.6,1.14,lunge)
	hunter.position = ambush_start.lerp(ambush,progress)
	if not hunter_hit and lunge<=0.65:
		hunter_hit = true
		if player.position.distance_to(ambush)<1.7:
			contact(24)

func pose(dt: float) -> void:
	var second := phase>=Stage.SIGHT
	clan_leader.visible = not second
	fang_yuan.visible = second
	var smoke_on := phase>=Stage.BOLT and phase<Stage.SAFE
	var k := minf(1,t/duration) if duration>0 else 0.0
	var rage := phase in [Stage.RAGE,Stage.NET,Stage.BIND]
	var airborne := phase in [Stage.FLIGHT,Stage.BOLT]
	var env: Environment = game.camera.environment
	env.fog_density = 0.046 if smoke_on else 0.009
	env.fog_light_color = Color("0d1222") if smoke_on else Color("736e84")
	wolf.visible = phase<=Stage.BOLT
	wolf.rotation.y = atan2(heading.x,heading.z)
	if phase==Stage.SIGHT:
		wolf.position.z = -3.6+minf(t,2.0)*0.94
	body.position.y = 0.38*absf(sin(t*5)) if phase==Stage.SIGHT else sin(clock*3)*0.065
	body.rotation.x = -0.29 if second else (0.17 if phase==Stage.AIM else 0.0)
	body.rotation.y = PI*smoothstep(0.0,0.45,k) if phase==Stage.PLASMA else 0.0
	head.rotation.x = -0.22 if phase==Stage.RAGE else 0.06*sin(clock*4)
	jaw.rotation.x = 0.38 if phase in [Stage.RUSH,Stage.RAGE,Stage.FLIGHT] else 0.08
	for i in legs.size():
		legs[i].scale.y = 0.34 if second and i%2==1 else 1.0
		legs[i].rotation.x = 0.61*sin(clock*18+i*2.7) if phase==Stage.RUSH else 0.0
		if phase==Stage.RAGE and i==1:
			legs[i].rotation.x = -1.5*sin(k*PI)
		elif phase==Stage.SIGHT and i%2==0:
			legs[i].rotation.x = -0.55*absf(sin(t*5))
	aura.light_color = Color("ff3928") if rage else Color("4eacff")
	aura.light_energy = 4.5 if rage or phase==Stage.PLASMA else 1.1
	armor.visible = phase in [Stage.SLASH,Stage.AIM,Stage.RUSH,Stage.PLASMA] or rage
	armor.material_override.albedo_color = Color("ff25256e") if rage else Color("62caff62")
	coils.visible = phase==Stage.BACK
	mire.visible = phase==Stage.BIND or phase==Stage.BACK
	red_swarm.visible = phase==Stage.CLOUD
	red_swarm.position = wolf.position
	red_swarm.rotation.y = t*4
	mesh_web.visible = phase==Stage.NET
	if mesh_web.visible:
		mesh_web.position = aim+Vector3.UP*(1-k)*1.25
		mesh_web.rotation.y = 0.62
		mesh_web.scale = Vector3.ONE*(0.15+0.85*k)
	wind.visible = phase==Stage.BIND
	wind.rotation.y = clock*4
	smoke.visible = smoke_on
	smoke.position = Vector3(player.position.x,0,player.position.z)
	smoke.rotation.y = clock*0.067
	flight.visible = airborne
	cover.visible = guard>0.15 or (airborne and defended)
	black_ball.visible = phase==Stage.FLIGHT
	black_ball.position = (wolf.position+Vector3(0,2,2.1)).lerp(Vector3(2,0,2),k)+Vector3.UP*sin(PI*k)
	black_ball.scale = Vector3.ONE*(0.55+k*1.15)
	bolt.visible = phase==Stage.BOLT
	bolt.position = player.position
	player.rotation.x = -0.46 if dodge>0.54 else 0.0
	for i in ally.size():
		ally[i].visible = not second and (phase<Stage.BACK or (phase==Stage.BACK and i in [0,6]))
		if ally[i].visible and phase>=Stage.AIM:
			var away: Vector3 = ally[i].position-wolf.position
			if away.length()<4.2:
				ally[i].position = (ally[i].position+away.normalized()*dt*5).clamp(-BOUNDS,BOUNDS)
		var diff: Vector3 = wolf.position-ally[i].position
		ally[i].rotation.y = atan2(-diff.x,-diff.z)
	for i in moons.size():
		moons[i].visible = phase==Stage.GATHER
		var f := clampf((t-0.11*i)/0.99,0,1)
		moons[i].position = (ally[i+1].position+Vector3.UP).lerp(player.position+Vector3.UP*2.7,f)+Vector3.UP*sin(PI*f)*2
	var slash := phase==Stage.SLASH
	golden.visible = second and attack_cd>0.23
	if golden.visible:
		golden.position = player.position+Vector3.UP
		var foe: Vector3 = hunter.position-player.position if hunter else Vector3.FORWARD
		golden.rotation.y = atan2(-foe.x,-foe.z)+(0.345-attack_cd)*8
	crescent.visible = slash or (not second and attack_cd>0.23)
	if crescent.visible:
		var a := player.position+Vector3.UP*(2.7 if slash else 1.24)
		var b := wolf.position+Vector3.UP*1.6
		crescent.position = a.lerp(b,k if slash else clampf((0.46-attack_cd)/0.23,0,1))
		crescent.rotation.y = atan2(a.x-b.x,a.z-b.z)
		crescent.scale = Vector3.ONE*(1 if slash else 0.42)
	for i in guards.size():
		var unit: Node3D = guards[i]
		unit.visible = phase in [Stage.SIGHT,Stage.FLIGHT] or (unit==hunter and not hunter_hit and phase in [Stage.SEARCH,Stage.ESCAPE])
	friend.visible = phase in [Stage.LISTEN,Stage.ESCAPE,Stage.SAFE] or (phase==Stage.SEARCH and listening)
	if phase==Stage.ESCAPE or phase==Stage.SAFE:
		friend.position = friend.position.move_toward(player.position+Vector3.LEFT*1.45,dt*6.1)
	var focus := global_position+Vector3.UP*1.44+player.position*0.29
	if phase<Stage.CLOUD:
		focus += wolf.position*0.15
	if phase==Stage.SIGHT:
		focus = global_position+Vector3.UP*1.3
	game.camera.position = focus+(Vector3(7.8,6.3,10.8) if phase==Stage.SIGHT else Vector3(0,16,12))
	game.camera.look_at(focus)
	game.controls.queue_redraw()

func buttons(p: Vector2) -> Dictionary:
	match phase:
		Stage.GATHER: return {"attack":[p,67]}
		Stage.SLASH,Stage.CLOUD,Stage.BOLT,Stage.FALL,Stage.SAFE: return {}
		Stage.SIGHT,Stage.LISTEN,Stage.BIND: return {"use":[p,67]}
		Stage.FLIGHT: return {"guard":[p,67]}
		Stage.BACK: return {"dodge":[p,67]}
		Stage.NET,Stage.RAGE: return {"dodge":[p,67],"guard":[p+Vector2(-137,18),54]}
	var result := {"attack":[p,67],"guard":[p+Vector2(-139,20),54],"dodge":[p+Vector2(21,-138),53]}
	if phase==Stage.SEARCH and not listening:
		result.use = [p+Vector2(-133,-108),54]
	return result

func caption(key: String) -> String:
	match key:
		"guard": return "防御" if phase==Stage.FLIGHT else "格挡"
		"dodge": return "闪避"
		"use": return "结阵" if phase==Stage.BIND else ("观察" if phase==Stage.SIGHT else "地听")
	if phase==Stage.GATHER:
		return "邀月"
	return "金蜈" if phase>=Stage.SEARCH else "进攻"

func objective() -> String:
	match phase:
		Stage.GATHER: return "五道月刃正在汇拢" if t<1.45 else "月刃已聚，催动邀月蛊"
		Stage.SLASH: return "紫色月刃  ·  雷光护甲"
		Stage.AIM,Stage.RUSH: return "疾扑   ·   侧移避开红线"
		Stage.PLASMA: return "狼尾电浆   ·   躲入空隙"
		Stage.BREAK: return "趁伤口愈合前连续进攻"
		Stage.RAGE: return "狂暴蛊   ·   闪开爪击"
		Stage.NET: return "电网   ·   退出紫圈"
		Stage.BIND: return "风索缠足，泥沼减速" if t<0.92 else "现在下令，铁链蛇结阵！"
		Stage.BACK: return "赤光、索平留守，你撤至下方金圈"
		Stage.CLOUD: return "祠堂求援   ·   血滴子围攻"
		Stage.SIGHT: return "观察前肢和步态，真是第四头？"
		Stage.FLIGHT: return "雷盾与天蓬已催动" if defended else "立刻按防御，抵挡闪电！"
		Stage.BOLT,Stage.FALL: return "雷盾破碎   ·   坠入黑烟"
		Stage.SEARCH: return "循金圈靠近打斗声" if listening else "用地听肉耳草寻找打斗声"
		Stage.LISTEN: return "电眼辨方位，按地听找缺口"
		Stage.ESCAPE: return "向东南突围   ·   前往右下金圈"
	return "已冲出狼烟"

func draw_hud(ui) -> void:
	var cx: float = ui.size.x/2
	var pos := wolf.position
	var second := phase>=Stage.SIGHT
	var tint: Color = GOLD
	match phase:
		Stage.AIM,Stage.RUSH:
			zone(ui,pos,aim,HIT,RED)
			tint = RED
		Stage.PLASMA:
			for i in range(-1,2):
				zone(ui,start,spray_end(i),SPRAY,BLUE)
			tint = BLUE
		Stage.RAGE: zone(ui,aim,aim,CLAW,RED)
		Stage.NET: zone(ui,aim,aim,WEB,Color("c29cff"))
		Stage.BACK: zone(ui,HOME,HOME,1.65,GOLD)
		Stage.SEARCH,Stage.ESCAPE:
			if hunter and not hunter_hit:
				zone(ui,ambush,ambush,1.7,RED)
			if phase==Stage.ESCAPE or listening:
				var goal := GAP if phase==Stage.ESCAPE else BAI
				var radius := 1.64 if phase==Stage.ESCAPE else 1.87
				zone(ui,goal,goal,radius,GOLD)
				ui.draw_dashed_line(screen(player.position),screen(goal),GOLD,2.0,9.0)
	if plasma_left>0:
		for i in range(-1,2):
			var d := plasma_axis.rotated(Vector3.UP,i*0.55)
			var side := Vector3(d.z,0,-d.x)
			var points := PackedVector2Array()
			for j in 17:
				points.append(screen(pos+d*0.75*j+side*0.31*sin(4*j+clock*43)+Vector3.UP*0.7))
			ui.draw_polyline(points,Color("9872f6a4"),14,true)
			ui.draw_polyline(points,Color("b5edff"),4,true)
	if hearing>0:
		for i in 3:
			var r := fposmod((1.15-hearing)*0.97+i/3.0,1)
			ui.draw_arc(screen(player.position),17+r*116,0,TAU,48,Color(ui.TEAL,1-r),3,true)
	if phase!=Stage.SIGHT:
		var p := screen(player.position+Vector3.UP*2.26)
		ui.draw_colored_polygon(PackedVector2Array([p,p+Vector2(-10,-14),p+Vector2(10,-14)]),RED if hurt>0 else ui.TEAL)
	ui.panel(Rect2(22,18,252,90))
	ui.label(("方源" if second else "古月博")+"   /   气血 %d" % hp,Vector2(40,55),20,ui.WHITE)
	ui.meter(Vector2(40,75),213,hp/100.0,Color("f39879"))
	ui.panel(Rect2(cx-246,18,492,104))
	var title := "第四头？" if phase==Stage.SIGHT else ("狡电狈   ·   狼烟" if second else "雷冠头狼   ·   牵制 %d%%" % int(pressure))
	ui.label(title,Vector2(cx,49),21,ui.GOLD,true)
	ui.label(objective(),Vector2(cx,94),23,ui.WHITE,true)
	if not second:
		ui.meter(Vector2(cx-223,60),446,pressure/100.0,ui.TEAL)
	if duration>0:
		ui.meter(Vector2(cx-223,109),446,1-t/duration,tint)
	if message_time>0:
		ui.panel(Rect2(22,113,252,45))
		ui.label(message,Vector2(148,143),17,ui.WHITE,true)
	ui.panel(ui.bag_rect())
	ui.label("暂停" if ui.touch else "暂停   B",ui.bag_rect().get_center()+Vector2(0,7),20,ui.GOLD,true)
	ui.draw_controls()
