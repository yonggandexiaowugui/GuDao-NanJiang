extends Node3D

# Source sections 114–116. The student and inventory are left in the parent world.
enum Mode { PACK, AMBUSH, COVER, COUNTER, FALLBACK, RECLAIM, CLAIM, PICKUP, PURSUIT }
const STAGES := ["月芒穿阵","猴王追袭","隐身反击","重返石林"]
const LIMIT := 6.9
const GATE := Vector3(0,0,6)
const CORPSE := Vector3(0,0,-4.4)
const READY := 1.1
const IMPACT := 1.9
var cave
var game
var unit: Node3D
var foes: Array = []
var crumbling := []
var missiles: Array = []
var king: Node3D
var coat: MeshInstance3D
var stone: Node3D
var veil: MeshInstance3D
var new_strike := false
var strike_clip := "Moon"
var mode := Mode.PACK
var round_id := 0
var hp := 100
var mana := 44.0
var full := 44.0
var attack_cd := 0.0
var guard := 0.0
var dodge := 0.0
var dash := Vector3.ZERO
var invul := 0.0
var push := Vector3.ZERO
var clock := 0.0
var state_time := 0.0
var delay := 0.0
var note := ""
var note_time := 0.0
var total := 0
var longest := 0
var next_pack := 0
var facing := Vector3.FORWARD
var scene: Node3D
var last_position := Vector3.ZERO
var rush := 0
var rush_at := Vector3.ZERO
var decor := preload("res://scripts/chapter_sets.gd").new()
var closeup := 0.

func build(parent) -> void:
	cave = parent
	game = cave.game
	position = Vector3(0,0,-125)
	decor.populate(self,"forest")
	game.camera.environment.fog_density = 0.014
	game.camera.fov = 55
	part(self,Vector3(0,-0.28,0),Vector3(32,0.5,32),"493d47")
	preload("res://scripts/terrain_art.gd").finish(part(self,Vector3(0,-0.07,0),Vector3(14.5,0.12,14.5),"826360"),1)
	for i in 20:
		var a := TAU*i/20
		var pos := Vector3(cos(a),0,sin(a))*10.6
		var height := 1.2 if pos.z>6 else 4.3+sin(a*5)
		var pillar := part(self,pos+Vector3.UP*height,Vector3(2.1,height,2.2),"65313d",true)
		preload("res://scripts/terrain_art.gd").finish(pillar)
		for j in 3:
			var shade := pos*0.901+Vector3.UP*(0.62+j*1.16)
			for side in [-1,1]:
				var eye := part(self,shade+Vector3(-sin(a),0,cos(a))*0.12*side,Vector3.ONE*0.09,"79eb96")
				eye.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in [-1,1]:
		part(self,Vector3(i*1.65,0.5,7.25),Vector3(0.52,1.1,0.5),"383743")
		part(self,Vector3(i*1.65,1.12,7.25),Vector3(0.61,0.1,0.66),"ddbb86")
	unit = preload("res://scripts/academy_actor.gd").new()
	add_child(unit)
	veil = part(unit,Vector3.UP*0.96,Vector3(1.48,1,1.42),"c5ffef99",true)
	game.contact.shield(veil,Color("a3ffeb"))
	veil.hide()
	start(0)

func part(parent: Node3D, p: Vector3, dims: Vector3, color: String, rounded := false) -> MeshInstance3D:
	var m: MeshInstance3D = game.part(parent,p,dims,color,rounded)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

const MACAQUE := preload("res://scripts/stone_macaque.gd")

func monkey(p: Vector3, boss := false, petrified := false) -> Node3D:
	var actor := MACAQUE.new(boss,petrified)
	scene.add_child(actor)
	actor.position = p
	return actor

func start(id: int) -> void:
	game.contact.clear(game.camera)
	if scene:
		scene.hide()
		scene.queue_free()
	scene = Node3D.new()
	add_child(scene)
	foes.clear()
	crumbling.clear()
	missiles.clear()
	round_id = id
	closeup = 0.
	hp = 100
	next_pack = 0
	rush = 0
	rush_at = Vector3.DOWN
	total = 0
	longest = 0
	state_time = 0
	delay = 0
	attack_cd = 0
	dodge = 0
	guard = 0
	invul = 0
	clock = 0
	note_time = 0
	push = Vector3.ZERO
	facing = Vector3.FORWARD
	unit.rotation = Vector3.ZERO
	unit.position = Vector3(0,0,[3.8,-3.8,0.0,3.8][id])
	veil.hide()
	full = 11 if id==2 else 44
	mana = full
	match id:
		0:
			mode = Mode.PACK
			wave(0)
			dialog("第 114 节  ·  月芒穿阵","边退边打，让玉眼石猴排成一线。月芒蛊会贯穿一排。\n月刃每次耗十份真元。拳击不耗真元，白玉蛊能挡头槌。\n警示线变红时横移或闪避。敌人数和时机为演练参数。","开始迎战")
		1:
			mode = Mode.PURSUIT
			king = monkey(Vector3.ZERO,true)
			king.hide()
			wave(2)
			dialog("第 115 节  ·  猴王追袭","石猴王隐身追杀，春秋蝉会在它现身前示警。\n留意左侧红圈，及时催动白玉蛊，或闪出它锁定的位置。\n避过三次追袭后向下撤至石门方向。追袭次数为演练设定。","且战且退")
		2:
			mode = Mode.AMBUSH
			king = monkey(Vector3.LEFT*4.8,true)
			king.hide()
			coat = MeshInstance3D.new()
			scene.add_child(coat)
			coat.mesh = unit.body.mesh
			var textile := ShaderMaterial.new()
			textile.shader = preload("res://scripts/cover_coat.gdshader")
			textile.set_shader_parameter("cloth",unit.body.material_override.get_shader_parameter("cloth"))
			coat.material_override = textile
			coat.hide()
			dialog("第 115–116 节  ·  隐身偷袭","二转中阶。方源只剩一成一分真元。\n等左侧偷袭信号亮起，用白玉蛊挡击，再扬起上衣罩住猴王。\n跟着衣服的动向，趁它还没脱身时放出月刃。","等候破绽")
		3:
			mode = Mode.RECLAIM
			var remains := monkey(CORPSE,true,true)
			remains.rotation.z = PI*.43
			remains.position.y = .42
			stone = part(scene,CORPSE+Vector3.UP,Vector3(0.3,0.41,0.33),"abadb0")
			stone.hide()
			wave(2)
			dialog("第 116 节  ·  重返石林","方源退回第二密室，以元石补足真元后折返。\n沿途再清理拦路的石猴，赶回巨柱前。\n重伤的猴王已经死去，新王正要接走隐石蛊。","再入石林")
	view()

func dialog(title: String, text: String, accept: String) -> void:
	game.controls.menu("stone_start",title,text,[accept,"返回"])

func wave(i: int) -> void:
	var count := 8 if i==0 else (7 if i==1 else 6)
	for j in count:
		var pos := Vector3((j%2-0.5)*(1.76+.15*sin(j*2.)),0,-2.44-floorf(j/2.0)*1.33-.24*(j%2))
		if i>0:
			pos = Vector3((-1 if j%2 else 1)*(5.7+0.53*(j%3)),0,-4+floorf(j/2.0)*2.1)
		var m := monkey(pos)
		# Descend the outer pillars before the flanking pack joins the floor.
		var entry := .48+j*.044 if i>0 else 0.0
		if entry>0:
			m.position.y = 2.45
			m.rotation.z = signf(pos.x)*.83
		foes.append({"body":m,"entry":entry,"stage":0,"timer":0.42+0.065*j,"aim":Vector3.ZERO,"from":pos,"id":j,"speed":2.05+j%3*0.26})
	next_pack += 1

func say(text: String, seconds := 1.2) -> void:
	note = text
	note_time = seconds

func fail(why: String) -> void:
	game.controls.menu("stone_down","再试一次  ·  "+STAGES[round_id],why+"\n从本场开头重试，学员存档不受影响。",["重试本场","退出战斗"])

func choose(id: String, i: int) -> void:
	if id=="stone_end":
		if i==1:
			start(0)
		else:
			cave.end_fight(true)
	elif i==1:
		cave.end_fight(false)
	elif id=="stone_down":
		start(round_id)
		game.controls.close_menu()
	else:
		game.controls.close_menu()

func closest() -> Node3D:
	if mode==Mode.COUNTER:
		return coat
	if mode==Mode.CLAIM:
		return king
	var best: Node3D
	var range_sq := INF
	for foe in foes:
		var d: float = unit.position.distance_squared_to(foe.body.position)
		if d<range_sq:
			range_sq = d
			best = foe.body
	return best

func face(delta: Vector3) -> void:
	var flat := Vector3(delta.x,0,delta.z)
	if flat.length_squared()>0.001:
		facing = flat.normalized()
		unit.rotation.y = atan2(-facing.x,-facing.z)

func action(key: String) -> void:
	if key=="bag":
		game.controls.menu("stone_pause","石林  ·  战斗暂停","方源战斗演练独立于学员存档。退出后不保留本场进度。",["继续","退出战斗"])
		return
	if mode==Mode.PURSUIT and key=="use" and rush==3 and unit.position.distance_to(GATE)<2.05:
		start(2)
		return
	if mode==Mode.COVER:
		if key=="use":
			mode = Mode.COUNTER
			state_time = 0
			coat.position = king.position
			coat.show()
			king.hide()
			guard = 0
			game.chime("step")
			say("上衣罩住了它，快发月刃！")
		return
	if mode in [Mode.PICKUP,Mode.FALLBACK]:
		var goal := CORPSE if mode==Mode.PICKUP else GATE
		if key=="use" and unit.position.distance_to(goal)<2.05:
			if mode==Mode.FALLBACK:
				start(3)
			else:
				game.controls.menu("stone_end","第 116 节  ·  隐石蛊","方源用月刃赶跑新王，取走隐石蛊。\n最后一场击退 %d 只石猴，单发最多贯穿 %d 只。\n回顾中的蛊虫归方源，不进入学员行囊。" % [total,longest],["离开石林"] if cave.origin_page=="story" else ["结束演练","再战四场"])
		return
	if key=="guard" and guard<=0 and dodge<=0.52 and mana>=5 and mode in [Mode.PACK,Mode.RECLAIM,Mode.AMBUSH,Mode.PURSUIT]:
		if mode==Mode.AMBUSH and state_time<READY:
			say("等左侧亮起偷袭信号再护体")
			return
		if mode==Mode.AMBUSH:
			face(Vector3.LEFT)
		guard = 1.05
		game.chime("block")
		return
	if mode==Mode.AMBUSH:
		return
	if key=="dodge" and dodge<=0 and mode in [Mode.PACK,Mode.RECLAIM,Mode.PURSUIT]:
		var v: Vector2 = game.controls.movement()
		dash = Vector3(v.x,0,v.y).normalized() if v.length()>0.1 else -facing
		dodge = 0.85
		guard = 0
		game.chime("dash")
		return
	if attack_cd>0 or dodge>0.53 or key not in ["attack","alternate"]:
		return
	var enemy := closest()
	if not enemy:
		return
	face(enemy.position-unit.position)
	if key=="alternate" and mode in [Mode.PACK,Mode.RECLAIM,Mode.PURSUIT]:
		attack_cd = 0.36
		strike_clip = "Jab" if strike_clip!="Jab" else "Cross"
		for foe in foes.duplicate():
			var diff: Vector3 = foe.body.position-unit.position
			diff.y = 0
			if diff.length()<.42 or (diff.length()<2.35 and facing.dot(diff.normalized())>0.24):
				game.contact.emit_at(foe.body.global_position+Vector3.UP*.68,"fist",1.,0.,foe.body.skin)
				remove_foe(foe)
		return
	if key!="attack":
		return
	if unit.position.distance_to(enemy.position)>10.0:
		say("月刃射程十米，再靠近一些")
		return
	var cost := 10 if mode==Mode.PACK else 5
	if mana<cost:
		say("真元不足，近身用拳脚")
		return
	if mode in [Mode.COUNTER,Mode.CLAIM] and not missiles.is_empty():
		return
	mana -= cost
	attack_cd = 0.46
	new_strike = true
	strike_clip = "Moon"
	guard = 0
	var arc: MeshInstance3D = game.crescent(scene)
	arc.position = unit.position+Vector3.UP*0.92
	arc.scale = Vector3(1.92,1,1.34)
	arc.rotation = Vector3(.51,unit.rotation.y,.17)
	missiles.append({"node":arc,"dir":facing,"left":10.0,"hits":0,"special":mode})
	game.chime("dash")

func remove_foe(foe: Dictionary) -> void:
	foes.erase(foe)
	# Retire the target immediately. The visual aftermath never participates in aiming.
	crumbling.append({"actor":foe.body,"age":0.,"origin":foe.body.position,"shards":null})
	total += 1

func stone_fall(dt: float) -> void:
	for i in range(crumbling.size()-1,-1,-1):
		var event: Dictionary = crumbling[i]
		event.age += dt
		var age: float = event.age
		var actor: MACAQUE = event.actor
		if age>=.57:
			actor.queue_free()
			crumbling.remove_at(i)
			continue
		actor.position.y = maxf(0.,event.origin.y-12.*age*age)
		if age<.135:
			actor.coat.set_shader_parameter("dead",smoothstep(0.,.105,age))
			actor.rotation.x = -.41*smoothstep(0.,.135,age)
			continue
		if not event.shards:
			actor.skin.hide()
			actor.rotation.x = 0.
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.use_colors = true
			batch.mesh = preload("res://scripts/terrain_art.gd").outcrop()
			batch.instance_count = 9
			for j in 9:
				batch.set_instance_color(j,Color("50f6a3" if j<2 else ("797678" if j%2 else "aca398")))
			var debris := MultiMeshInstance3D.new()
			debris.multimesh = batch
			debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var paint := StandardMaterial3D.new()
			paint.vertex_color_use_as_albedo = true
			debris.material_override = paint
			actor.add_child(debris)
			event.shards = batch
		var fall := age-.135
		for j in 9:
			var h := maxf(.055,.45+.049*j-10.*fall*fall)
			var pos := Vector3(sin(j*2.4),0.,cos(j*2.4))*(.11+fall*(.72+.17*(j%4)))
			pos.y = h
			var size := (.096 if j<2 else .21)*(1.-smoothstep(.30,.435,fall))
			event.shards.set_instance_transform(j,Transform3D(Basis(Vector3.RIGHT,fall*(6.+j)).scaled(Vector3.ONE*size),pos))

func tick_blades(dt: float) -> void:
	for shot in missiles.duplicate():
		var travel := minf(shot.left,dt*22)
		shot.node.position += shot.dir*travel
		shot.left -= travel
		var pos: Vector3 = shot.node.position
		pos.y = 0
		for foe in foes.duplicate():
			var d: Vector3 = foe.body.position-pos
			if d.y>1.18:
				continue
			d.y = 0
			if d.length()<1.13:
				remove_foe(foe)
				shot.hits += 1
				longest = maxi(longest,shot.hits)
				say("月刃贯穿  × %d" % shot.hits,0.95)
				game.contact.emit_at(global_position+pos+Vector3.UP*.9,"cut",1.,0.,foe.body.skin)
				if shot.hits>=6:
					shot.left = 0
					break
		if mode==Mode.COUNTER and coat.position.distance_to(pos)<1.55:
			shot.left = 0
			coat.hide()
			king.position = coat.position
			king.rotation.y = PI
			king.show()
			last_position = king.position
			mode = Mode.FALLBACK
			state_time = 0
			game.contact.emit_at(king.global_position+Vector3.UP,"cut",1.,0.,king.skin)
			say("猴王重伤逃走  ·  退回石门补充真元",2)
		elif mode==Mode.CLAIM and king.position.distance_to(pos)<1.3:
			shot.left = 0
			king.hide()
			mode = Mode.PICKUP
			game.contact.emit_at(king.global_position+Vector3.UP,"cut",1.,0.,king.skin)
		if shot.left<=0:
			shot.node.queue_free()
			missiles.erase(shot)
			if mode==Mode.COUNTER and mana<5:
				fail("月刃落空了。扬起上衣后趁猴王转向时出手。")

func inside(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x,-LIMIT,LIMIT),0,clampf(p.z,-LIMIT,LIMIT))

func tick_foe(foe: Dictionary,dt: float) -> void:
	var monkey_body: MACAQUE = foe.body
	if foe.entry>0:
		foe.entry = maxf(0,foe.entry-dt)
		var u := clampf(foe.entry/(.48+foe.id*.044),0,1)
		monkey_body.position.y = 2.45*smoothstep(0,1,u)
		monkey_body.rotation.z = signf(monkey_body.position.x)*.83*u
		monkey_body.pose(clock+foe.id,4,1.-u)
		return
	var diff := unit.position-monkey_body.position
	diff.y = 0
	foe.timer -= dt
	var progress: float = 1.-foe.timer/[1.,.88,.26,.69][foe.stage]
	monkey_body.pose(clock+foe.id,foe.stage,progress,foe.stage==0 and diff.length()>1.2)
	match foe.stage:
		0:
			monkey_body.rotation.y = atan2(-diff.x,-diff.z)
			if diff.length()>1.2:
				var move: Vector3 = diff.normalized()*foe.speed
				for other in foes:
					if other.body==monkey_body:
						continue
					var offset: Vector3 = monkey_body.position-other.body.position
					if offset.length_squared()<0.75:
						move += offset.normalized()*1.9
				monkey_body.position = inside(monkey_body.position+move*dt)
			if diff.length()<3.3 and foe.timer<=0 and delay<=0:
				foe.stage = 1
				foe.timer = 0.88
				foe.aim = unit.position
				foe.from = monkey_body.position
				delay = 0.53
				game.chime("warn")
		1:
			monkey_body.rotation.x = -.055-.08*clampf(progress,0,1)
			if foe.timer<=0:
				foe.stage = 2
				foe.timer = 0.26
		2:
			var t := clampf(1-foe.timer/0.26,0,1)
			monkey_body.position = foe.from.lerp(foe.aim,t)+Vector3.UP*sin(t*PI)*1.25
			monkey_body.rotation.x = lerpf(-.13,.38,t)
			if t>=1:
				foe.stage = 3
				foe.timer = 0.69
				diff = unit.position-monkey_body.position
				diff.y = 0
				# At the locked landing point the contact vector can be zero.
				var impact_dir := diff.normalized() if diff.length()>.08 else Vector3(foe.aim-foe.from).normalized()
				if impact_dir.is_zero_approx():
					impact_dir = -facing
				if diff.length()<1.35 and invul<=0:
					if dodge>0.48:
						say("闪过头槌")
					elif guard>0 and mana>=2:
						mana -= 2
						invul = 0.34
						push = impact_dir*3
						say("白玉蛊抵住头槌")
						game.contact.emit_at(unit.global_position+Vector3.UP,"guard")
					else:
						hp = maxi(0,hp-18)
						invul = 0.57
						push = impact_dir*8
						game.contact.emit_at(unit.global_position+Vector3.UP,"hurt")
						say("头槌  ·  气血 −18")
		3:
			if foe.timer>.51 and diff.length()<.95:
				var back := Vector3(foe.from-foe.aim).normalized()
				monkey_body.position = inside(monkey_body.position+back*dt*4.4)
			monkey_body.rotation.x = lerpf(monkey_body.rotation.x,0,dt*6)
			if foe.timer<=0:
				foe.stage = 0
				foe.timer = 0.5

func tick(dt: float) -> void:
	if game.controls.page!="":
		return
	clock += dt
	state_time += dt
	delay = maxf(0,delay-dt)
	attack_cd = maxf(0,attack_cd-dt)
	guard = maxf(0,guard-dt)
	dodge = maxf(0,dodge-dt)
	invul = maxf(0,invul-dt)
	note_time = maxf(0,note_time-dt)
	var v: Vector2 = game.controls.movement()
	var move := Vector3(v.x,0,v.y)*4.8
	if dodge>0.53:
		move = dash*10
	if mode in [Mode.COVER,Mode.AMBUSH,Mode.COUNTER]:
		move = Vector3.ZERO
	unit.position = inside(unit.position+(move+push)*dt)
	push = push.move_toward(Vector3.ZERO,dt*32)
	if move.length()>0.1 and attack_cd<0.12:
		face(move)
	var clip := "Idle"
	if dodge>.53:
		clip = "Dodge"
	elif invul>.39:
		clip = "Hit"
	elif attack_cd>0:
		clip = strike_clip
	elif guard>0:
		clip = "Guard"
	elif move.length()>.1:
		clip = "Run"
	unit.motion(clip,dt,1.25 if clip in ["Run","Dodge"] else 1.0,new_strike and clip=="Moon")
	new_strike = false
	veil.visible = guard>0
	if guard>0 and mode in [Mode.PACK,Mode.RECLAIM,Mode.PURSUIT]:
		mana = maxf(0,mana-dt*1.45)
		if mana<2:
			guard = 0
	unit.rotation.z = 0.27 if invul>0.39 else 0
	stone_fall(dt)
	tick_blades(dt)
	match mode:
		Mode.PACK,Mode.RECLAIM:
			for foe in foes:
				tick_foe(foe,dt)
			if hp<=0:
				fail("别在猴群中站定。拉开距离，让月刃穿过整排石猴。")
			elif foes.is_empty() and missiles.is_empty():
				if mode==Mode.PACK and next_pack==1:
					wave(1)
					say("两侧还有石猴！")
				elif mode==Mode.PACK:
					start(1)
				elif mana<5:
					fail("清路后还需要一记月刃赶走新王。试试多用拳脚。")
				else:
					mode = Mode.CLAIM
					king = monkey(CORPSE+Vector3(0,0,0.65))
					king.rotation.y = PI
					stone.show()
		Mode.PURSUIT:
			for foe in foes:
				tick_foe(foe,dt)
			pursuit()
			if hp<=0:
				fail("留意春秋蝉示警。保持移动，闪开红圈或用白玉蛊格挡。")
		Mode.AMBUSH:
			if state_time>=READY and state_time-dt<READY:
				game.chime("warn")
			if state_time>IMPACT-0.22:
				king.show()
				king.rotation.y = -PI/2
				king.position.x = lerpf(-4.7,-0.92,clampf((state_time-IMPACT+0.22)/0.22,0,1))
			if state_time>=IMPACT:
				if guard<=0:
					fail("猴王从左侧偷袭。看见左侧警示时，立即催动白玉蛊。")
				else:
					mana -= 5
					game.contact.emit_at(unit.global_position+Vector3(-.46,1.,0.),"guard")
					mode = Mode.COVER
					state_time = 0
		Mode.COVER:
			king.position.x -= dt*1.65
			if state_time>1.32:
				fail("猴王再次隐身了。挡击后马上按交互，扬起上衣。")
		Mode.COUNTER:
			coat.position = Vector3(-2.55-sin(state_time*2.5),0,sin(state_time*3)*1.45)
			face(coat.position-unit.position)
			coat.rotation.y = PI+sin(state_time*5.)*.72
			coat.rotation.z = .23*sin(state_time*8.)
			coat.material_override.set_shader_parameter("phase",state_time)
			if state_time>3.6:
				fail("猴王挣脱了上衣，错过了月刃的反击时机。")
		Mode.FALLBACK:
			king.visible = state_time<0.45
			king.position.z = last_position.z-state_time*2.4
			if state_time<1.6 and int(state_time*6)>int((state_time-dt)*6):
				var p := last_position+Vector3(sin(state_time*4)*0.6,0,-state_time*2.4)
				part(scene,p,Vector3(0.24,0.035,0.13),"a33b42")
		Mode.CLAIM,Mode.PICKUP:
			stone.position.y = 1.22+sin(clock*4)*0.17
			stone.rotation.y = clock*2
	if is_instance_valid(king) and king.visible:
		match mode:
			Mode.PURSUIT,Mode.AMBUSH:
				var start_time := 2.28 if mode==Mode.PURSUIT else IMPACT-.22
				var leap := clampf((state_time-start_time)/(.28 if mode==Mode.PURSUIT else .22),0,1)
				king.position.y = sin(leap*PI)*.64
				king.rotation.x = .28*sin(leap*PI)
				king.pose(clock,2,leap)
			Mode.COVER,Mode.FALLBACK:
				king.rotation.x = 0.
				king.position.y = 0.
				king.pose(clock,5,state_time/.46,true)
			Mode.CLAIM:
				king.pose(clock,0,0.)
	var ambush := mode in [Mode.AMBUSH,Mode.COVER,Mode.COUNTER]
	var urgent := mode==Mode.PURSUIT and rush<3 and state_time>1.65
	var weight := 1.-exp(-dt*5.)
	closeup = lerpf(closeup,1. if ambush and not game.contact.reduce_motion else 0.,weight)
	var lit := unit.position+Vector3(-1.33,2.66,-1.1)
	if not missiles.is_empty():
		lit = missiles[0].node.position+Vector3.UP*.79
	decor.bounce.position = decor.bounce.position.lerp(lit,minf(1.,weight*1.7))
	decor.bounce.light_energy = 2.4 if missiles.is_empty() else 4.1
	decor.bounce.light_color = Color("ffbd79") if urgent else Color("91dbee")
	view()

func pursuit() -> void:
	if rush>=3:
		return
	# Telegraph the target on the ground, then commit to it. Moving out avoids the hit.
	if state_time>=1.65 and not king.visible and state_time<2.28 and rush_at.y<0:
		rush_at = unit.position
		game.chime("warn")
		say("春秋蝉示警  ·  猴王从左侧袭来",0.85)
	if state_time>=2.28:
		king.show()
		king.rotation.y = -PI/2
		king.position = rush_at+Vector3.LEFT*lerpf(4.7,0.5,clampf((state_time-2.28)/0.28,0,1))
	if state_time>=2.56:
		king.hide()
		if unit.position.distance_to(rush_at)>1.85 or dodge>0.48:
			say("避开了猴王")
			game.chime("dash")
		elif guard>0 and mana>=5:
			mana -= 5
			say("白玉蛊挡住猴爪  ·  真元 −5")
			game.contact.emit_at(unit.global_position+Vector3.UP,"guard")
		else:
			hp = maxi(0,hp-36)
			invul = 0.44
			push = Vector3.RIGHT*6
			say("遭到偷袭  ·  气血 −36")
			game.contact.emit_at(unit.global_position+Vector3.UP,"hurt")
		rush_at = Vector3.DOWN
		rush += 1
		state_time = 0
		if rush==1:
			wave(1)

func view() -> void:
	var anchor := global_position+unit.position*.47+Vector3.UP*.55
	anchor += Vector3(-1.34,.3,0.)*closeup
	var offset := Vector3(0,11.3,8.5).lerp(Vector3(0,3.7,5.45),closeup)
	game.camera.position = anchor+offset*(1.-game.contact.push*.14)
	game.camera.look_at(anchor)
	game.controls.queue_redraw()


func cue_button() -> String:
	if mode==Mode.AMBUSH and state_time>=READY and guard<=0:
		return "guard"
	if mode==Mode.PURSUIT and rush<3 and state_time>=2.21 and unit.position.distance_to(rush_at)<=1.85:
		if dodge<=0 and guard<=0:
			return "dodge"
	for foe in foes:
		if foe.stage not in [1,2]:
			continue
		var eta: float = foe.timer+(.26 if foe.stage==1 else 0.)
		if eta<=.35 and unit.position.distance_to(foe.aim)<1.35 and guard<eta and dodge<=0:
			return "dodge"
	return ""

func buttons(p: Vector2) -> Dictionary:
	match mode:
		Mode.AMBUSH: return {"guard":[p,71]}
		Mode.COVER, Mode.FALLBACK, Mode.PICKUP: return {"use":[p,71]}
		Mode.COUNTER, Mode.CLAIM: return {"attack":[p,71]}
	if mode==Mode.PURSUIT and rush==3 and unit.position.distance_to(GATE)<2.05:
		return {"use":[p,71]}
	return {"attack":[p,65],"alternate":[p+Vector2(-139,33),53],"guard":[p+Vector2(-128,-92),53],"dodge":[p+Vector2(24,-139),51]}

func caption(key: String) -> String:
	match key:
		"attack": return "月刃"
		"guard": return "白玉"
		"dodge": return "闪避"
		"alternate": return "拳脚"
	return "扬衣" if mode==Mode.COVER else ("回撤" if mode in [Mode.FALLBACK,Mode.PURSUIT] else "取蛊")

func objective() -> String:
	match mode:
		Mode.PACK: return "清理猴群    %d / 15" % total
		Mode.PURSUIT:
			if rush==3:
				return "向下撤至石门，按交互"
			return "春秋蝉示警！闪开红圈" if state_time>=1.65 else "边战边退  ·  追袭 %d / 3" % rush
		Mode.AMBUSH: return "左侧偷袭！催动白玉蛊" if state_time>=READY else "猴王隐身  ·  等待偷袭"
		Mode.COVER: return "扬起上衣罩住猴王"
		Mode.COUNTER: return "朝上衣放出月刃"
		Mode.FALLBACK: return "向下退回石门，按交互"
		Mode.RECLAIM: return "打通归路    %d / 6" % total
		Mode.CLAIM: return "用月刃赶走新王"
	return "靠近石雕，收取隐石蛊"

func screen(p: Vector3) -> Vector2:
	return game.camera.unproject_position(global_position+p)

func draw_hud(ui) -> void:
	var mid: Vector2 = ui.size/2
	for foe in foes:
		if foe.stage not in [1,2]:
			continue
		var a := screen(foe.from)
		var b := screen(foe.aim)
		var until_hit: float = foe.timer+(.26 if foe.stage==1 else 0.)
		var tint: Color = ui.GOLD if until_hit>.35 else Color("ff614d")
		ui.draw_line(a,b,Color(tint,0.49),4,true)
		ui.landing_ring(global_position+foe.aim,1.35,tint,.08)
		if until_hit<=.35 and unit.position.distance_to(foe.aim)<1.35:
			var safe: bool = dodge-.48>until_hit or (guard>until_hit and mana>=2+until_hit*1.45)
			ui.label("已防备" if safe else "闪避",b+Vector2(87,-56),20,ui.TEAL if safe else tint,true)
		ui.draw_arc(a+Vector2(-32,-54),16,-PI/2,TAU*(1-clampf(until_hit/1.14,0,0.99))-PI/2,32,tint,4,true)
	if mode==Mode.PURSUIT and rush<3 and state_time>=1.65:
		var p := screen(rush_at)
		ui.landing_ring(global_position+rush_at,1.85,Color("ff765a"),.15)
		ui.landing_ring(global_position+rush_at,1.85+(2.56-state_time),ui.GOLD)
		ui.label("!",p+Vector2(-98,8),36,ui.GOLD,true)
	if mode in [Mode.FALLBACK,Mode.PICKUP,Mode.CLAIM] or (mode==Mode.PURSUIT and rush==3):
		var goal := screen(GATE if mode in [Mode.FALLBACK,Mode.PURSUIT] else CORPSE)
		ui.draw_arc(goal,47+sin(clock*5)*4,0,TAU,48,ui.GOLD,3,true)
	if mode==Mode.AMBUSH and state_time>=READY:
		var mark := screen(unit.position+Vector3.UP*1.85)+Vector2.LEFT*115
		ui.draw_arc(mark,32,-PI/2,-PI/2+TAU*maxf(0.02,(IMPACT-state_time)/(IMPACT-READY)),40,Color("ff6747"),6,true)
		ui.label("护" if guard>0 else "!",mark+Vector2(0,10),28,ui.TEAL if guard>0 else ui.GOLD,true)
	var target := closest()
	if target:
		var dot := screen(target.position+Vector3.UP*1.4)
		ui.draw_colored_polygon(PackedVector2Array([dot,dot+Vector2(-8,-10),dot+Vector2(8,-10)]),ui.GOLD)
	ui.panel(Rect2(25,23,348,132))
	ui.label("石林    /    %d · %s" % [round_id+1,STAGES[round_id]],Vector2(46,57),20,ui.GOLD)
	ui.label("气血  %d" % hp,Vector2(46,95),18,ui.WHITE)
	ui.label("真元  %d / %d" % [mana,full],Vector2(211,95),18,ui.WHITE)
	ui.meter(Vector2(46,112),138,hp/100.0,Color("ef967e"))
	ui.meter(Vector2(211,112),138,mana/full,ui.TEAL)
	ui.panel(Rect2(mid.x-203,25,406,62))
	var urgent := mode in [Mode.COVER,Mode.COUNTER] or (mode==Mode.AMBUSH and state_time>=READY)
	ui.label(objective(),Vector2(mid.x,64),23,ui.GOLD if urgent else ui.WHITE,true)
	if urgent:
		var ratio := (IMPACT-state_time)/(IMPACT-READY) if mode==Mode.AMBUSH else 1-state_time/(1.32 if mode==Mode.COVER else 3.6)
		ui.meter(Vector2(mid.x-200,80),400,ratio,ui.GOLD)
	ui.panel(ui.bag_rect())
	ui.label("暂停" if ui.touch else "暂停   B",ui.bag_rect().get_center()+Vector2(0,7),20,ui.GOLD,true)
	if note_time>0:
		ui.panel(Rect2(mid.x-208,ui.size.y-89,416,50))
		ui.label(note,Vector2(mid.x,ui.size.y-56),19,ui.WHITE,true)
	ui.draw_controls()

