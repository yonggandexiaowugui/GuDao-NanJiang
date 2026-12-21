extends "res://scripts/whitebox.gd"

const WOLF := preload("res://scripts/wolf.gd")
const GU := {
	"moon":preload("res://data/moon.tres"),
	"little_light":preload("res://data/little_light.tres"),
	"copper_skin":preload("res://data/copper_skin.tres"),
	"moon_radiance":preload("res://data/moon_radiance.tres"),
	"moon_mark":preload("res://data/moon_mark.tres")
}
var fists_first := false
var copper_glow: MeshInstance3D
enum Step { CREATE, TRAIN, SHOP, TRAIL, LONE, TRACK, PACK, CAVE, HOME, TRIAL, DONE, JOURNEY, FLOWERS, ROOM, REFINE }

var journey

var main := ""
var support := ""
var hp := 100
var capacity := 100.0
var essence := 100.0
var wolves: Array[CharacterBody3D] = []
var attack_gap := 0.0
var guard_cd := 0.0
var dodge_cd := 0.0
var strike_clip := "Moon"
var strike_serial := 0
const INPUT_GRACE := .12
var pending := ""
var pending_left := 0.0
var feedback := ""
var feedback_left := 0.0
var feedback_origin := Vector3.ZERO

func defense_only() -> bool:
	return false

func request_move(key: String) -> void:
	var wait := 0.0
	match key:
		"attack","alternate":
			wait = maxf(strike_cd,maxf(dodge_cd-.56,guard_cd-.37))
		"guard": wait = maxf(guard_cd,dodge_cd-.55)
		"dodge": wait = dodge_cd
	if wait>INPUT_GRACE:
		return
	pending = key
	pending_left = INPUT_GRACE
	if wait<=0:
		consume_move()

func consume_move() -> void:
	var key := pending
	pending = ""
	match key:
		"attack": strike(fists_first)
		"alternate": strike(not fists_first)
		"guard": guard()
		"dodge": dodge()

func buffered_move(dt: float) -> void:
	if pending.is_empty():
		return
	var ready := strike_cd<=0 and dodge_cd<=.56 and guard_cd<=.37
	if pending=="guard":
		ready = guard_cd<=0 and dodge_cd<=.55
	elif pending=="dodge":
		ready = dodge_cd<=0
	pending_left -= dt
	if ready:
		consume_move()
	elif pending_left<=0:
		pending = ""

func response(kind: String, origin: Vector3) -> void:
	feedback = kind
	feedback_origin = origin
	feedback_left = .36

var strike_cd := 0.0
var damage_cd := 0.0
var manual_aim := false
var blade: MeshInstance3D
var blade_left := 0.0
var blade_hits := false
var combo_time := 0.0
var combo := 0
var dash := Vector3.ZERO
var dodge_from := Vector3.ZERO
var step_hits := 0
var last_hit := 0
var last_cost := 0
var parries := 0
var message := ""
var message_time := 0.0
var target: Node3D
var arm: Node3D
var torso: Node3D
var sounds := {}
var sound_player: AudioStreamPlayer
const CONTACT := preload("res://scripts/contact_fx.gd")
var contact: CONTACT
var trail_mat: StandardMaterial3D
var pose_hold := 0.
var melee_wait := 0.
var step_in := 0.
var melee_target: Node3D

func configure_combat() -> void:
	contact = CONTACT.new()
	add_child(contact)
	target = Node3D.new()
	add_child(target)
	target.position = Vector3(-1.6,0,-3.4)
	# Straw puppets in the academy practice ground (vol. 1, sections 22–23).
	part(target,Vector3.UP*0.93,Vector3(0.24,1.86,0.22),"65442a")
	part(target,Vector3.UP*1.18,Vector3(0.72,0.44,0.58),"c9a357",true)
	part(target,Vector3.UP*1.87,Vector3(0.46,0.24,0.46),"e2c577",true)
	part(target,Vector3.UP*1.35,Vector3(1.65,0.16,0.18),"aa7a40")
	for y in [0.81,1.15,1.54]:
		part(target,Vector3.UP*y,Vector3(0.74,0.048,0.61),"855634",true)
	sound_player = AudioStreamPlayer.new()
	add_child(sound_player)
	if DisplayServer.get_name()=="headless":
		return
	sound_player.volume_db = -13.0
	var tones := {"warn":220, "hit":145, "block":530, "parry":980, "step":680, "hurt":82, "dash":315}
	for cue in tones:
		var frequency: int = tones[cue]
		var sound := AudioStreamWAV.new()
		sound.mix_rate = 22050
		sound.format = AudioStreamWAV.FORMAT_16_BITS
		var bytes := PackedByteArray()
		var n := 5200 if cue in ["warn","parry","step"] else 2600
		bytes.resize(n*2)
		for i in n:
			var t := float(i)/n
			var a := TAU*frequency*i/22050.0*(1+t*(0.45 if cue in ["step","parry"] else -0.3))
			bytes.encode_s16(2*i,int((sin(a)+0.24*sin(2.2*a))*18500*(1-t)*(1-t)))
		sound.data = bytes
		sounds[cue] = sound

func configure_pose() -> void:
	torso = Node3D.new()
	hero.add_child(torso)
	torso.position.y = 0.9
	for mesh in hero.get_children():
		if mesh is MeshInstance3D:
			mesh.reparent(torso)
	copper_glow = part(torso,Vector3.ZERO,Vector3(0.94,0.64,0.77),"de9a39",true)
	copper_glow.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	copper_glow.material_override.albedo_color = Color("ffa4359d")
	copper_glow.hide()
	arm = Node3D.new()
	torso.add_child(arm)
	arm.position = Vector3(0.39,0.37,0)
	part(arm,Vector3.DOWN*0.32,Vector3(0.18,0.67,0.2),"304852")
	part(arm,Vector3.DOWN*0.61,Vector3(0.2,0.15,0.22),"dfb274")
	part(torso,Vector3(-0.39,0.05,0),Vector3(0.18,0.67,0.2),"304852")
	part(torso,Vector3(0,0.89,0.09),Vector3(0.22,0.14,0.22),"171b23",true)

func chime(cue: String) -> void:
	if sounds.is_empty():
		return
	sound_player.stream = sounds[cue]
	sound_player.play()

func hint(value: String, seconds := 1.5) -> void:
	message = value
	message_time = seconds

func clear_line(a: Vector3,b: Vector3) -> bool:
	if a.distance_squared_to(b) < 0.001:
		return true
	var query := PhysicsRayQueryParameters3D.create(a+Vector3.UP*0.85,b+Vector3.UP*0.85,1,[hero.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func moon_id() -> String:
	if journey and journey.state.skill>0:
		return "moon_radiance" if journey.state.skill==1 else "moon_mark"
	return "moon"

func power(extra := "") -> int:
	# Section 106. Little Light only amplifies the unrefined Moonlight Gu.
	var id := moon_id()
	return GU[id].power * (2 if id=="moon" and extra=="little_light" else 1)

func cost(_extra := "") -> int:
	return GU[moon_id()].cost

func aiming_at(reach: float) -> Node3D:
	if journey and journey.lock_chief and not wolves.is_empty():
		var leader := wolves[0]
		if leader.hp>0 and hero.position.distance_to(leader.position)<=reach and clear_line(hero.position,leader.position):
			return leader
		return null
	var best: Node3D = null
	var candidates := []
	if stage in [Step.TRAIN,Step.TRIAL,Step.DONE] or (journey and journey.task=="trial"):
		candidates.append(target)
	candidates.append_array(wolves)
	for node in candidates:
		if node != target and node.hp <= 0:
			continue
		var dist := hero.position.distance_to(node.position)
		if dist <= reach and clear_line(hero.position,node.position):
			best = node
			reach = dist
	return best

func face_point(point: Vector3) -> void:
	var delta := point - hero.position
	if delta.length_squared() > 0.001:
		hero.rotation.y = atan2(-delta.x,-delta.z)

func strike(fists := false) -> void:
	if strike_cd > 0 or dodge_cd > 0.56 or guard_cd > 0.37:
		return
	var expense := 0 if fists else cost(support)
	var reach: float = 2.8 if fists else GU[moon_id()].reach
	if essence < expense:
		hint("真元不足，可改用拳脚",0.75)
		return
	if manual_aim and not fists:
		fire_practice_blade(reach,expense)
		return
	var victim := aiming_at(reach)
	if victim == null:
		hint("靠近目标  ·  有效距离 %.1f 米" % reach,0.75)
		return
	face_point(victim.position)
	strike_serial += 1
	strike_cd = 0.32 if fists else 0.46
	essence -= expense
	combo = combo%3+1 if fists and combo_time>0 else 1
	combo_time = 1.15 if fists else 0.0
	strike_clip = ["Jab","Cross","Kick"][combo-1] if fists else "Moon"
	var amount := (33 if combo==3 else 21) if fists else power(support)
	last_cost = expense
	if fists:
		# Wind-up is interruptible. Validate the original target at hand/foot contact.
		step_in = clampf(hero.position.distance_to(victim.position)-1.22,0.,.76)
		melee_target = victim
		melee_wait = .135 if combo==3 else .097
		return
	var a := hero.position + Vector3.UP*1.2
	var b: Vector3 = victim.position + Vector3.UP
	var slash := crescent()
	slash.position = a
	slash.rotation = Vector3(.51,hero.rotation.y,.26)
	var flight := clampf(a.distance_to(b)*.011,.035,.11)
	# Preserve the established locked-shot damage rules. Time the flash to arrival.
	var tween := create_tween()
	tween.tween_property(slash,"position",b,flight)
	tween.tween_property(slash,"scale",Vector3.ONE*.02,.07)
	tween.tween_callback(slash.queue_free)
	contact.emit_at(b,"cut",1.,flight,null if victim==target else victim.chest)
	last_hit = amount
	hint("%s  ·  %d 伤害    真元 −%d" % [GU[moon_id()].title,amount,expense],.8)
	if victim==target:
		hit_straw()
	else:
		victim.damage(amount)

func resolve_punch(dt: float) -> void:
	if melee_wait<=0:
		return
	melee_wait -= dt
	if melee_wait>0:
		return
	var foe = melee_target
	melee_target = null
	if not is_instance_valid(foe) or (foe!=target and foe.hp<=0):
		return
	if hero.position.distance_to(foe.position)>2.95 or not clear_line(hero.position,foe.position):
		hint("目标已离开拳脚范围",.55)
		return
	var side := -1. if combo==2 else 1.
	var mark: Vector3 = foe.global_position.move_toward(hero.global_position,.33 if foe!=target else .17)
	contact.emit_at(mark+Vector3.UP*(1.17 if combo==3 else .98),"finish" if combo==3 else "fist",side,0.,null if foe==target else foe.chest)
	pose_hold = .078 if combo==3 else .038
	last_hit = 33 if combo==3 else 21
	hint(["直拳","后手拳","三连踢击"][combo-1]+"  ·  %d 伤害"%last_hit,.72)
	if foe==target:
		hit_straw()
	else:
		foe.damage(last_hit)
		foe.recoil = .46 if combo==3 else .19

func cancel_punch() -> void:
	if melee_wait>0:
		combo_time = 0.
	step_in = 0.
	melee_wait = 0.
	melee_target = null
	pose_hold = 0.

func guard() -> void:
	if guard_cd <= 0 and dodge_cd <= 0.55:
		cancel_punch()
		guard_cd = 0.86
		strike_cd = 0.0
		chime("block")

func movement_yaw() -> float:
	# Screen-right on the stick must still mean screen-right in the duel view.
	return camera.rotation.y if not wolves.is_empty() else controls.yaw

func dodge() -> void:
	if dodge_cd > 0:
		return
	var axis: Vector2 = controls.movement()
	dash = Vector3(axis.x,0,axis.y).rotated(Vector3.UP,movement_yaw()).normalized()
	if dash.is_zero_approx():
		dash = Vector3.BACK.rotated(Vector3.UP,hero.rotation.y)
	cancel_punch()
	dodge_from = hero.position
	dodge_cd = 0.91
	guard_cd = 0.0
	strike_cd = 0.0
	chime("dash")

func receive_lunge(wolf) -> void:
	if damage_cd > 0:
		return
	if dodge_cd >= 0.55:
		response("闪避",hero.position)
		hint("闪避成功")
		return
	if guard_cd >= 0.46:
		face_point(wolf.position)
		wolf.damage(34,true)
		var gained := mini(25,int(capacity)-int(essence))
		essence = minf(capacity,essence+25)
		parries += 1
		response("弹反",wolf.position.lerp(hero.position,.5))
		guard_cd = 0.0
		contact.emit_at(feedback_origin+Vector3.UP*1.14,"parry",-1.,0.,wolf.chest)
		wolf.recoil = .56
		hint("弹反成功  ·  反击 34"+("    真元 +%d" % gained if gained>0 else ""))
		return
	var blocked := guard_cd >= 0.15
	var protected := blocked and support=="copper_skin" and essence>=5
	if protected:
		essence -= 5
	hp = maxi(0,hp-(2 if protected else (6 if blocked else 26)))
	damage_cd = 0.52
	response("格挡" if blocked else "受击",hero.position)
	contact.emit_at(hero.global_position+Vector3.UP,"guard" if blocked else "hurt")
	hint("铜皮蛊  ·  气血 −2" if protected else ("格挡  ·  气血 −6" if blocked else "被击中  ·  气血 −26"),0.9)

func clear_fight() -> void:
	cancel_punch()
	contact.clear(camera)
	pending = ""
	feedback = ""
	feedback_left = 0
	set_aim(false)
	copper_glow.hide()
	for wolf in wolves:
		wolf.queue_free()
	wolves.clear()
	guard_cd = 0
	dodge_cd = 0
	damage_cd = 0
	strike_cd = 0
	attack_gap = 0
	combo = 0
	combo_time = 0
	step_hits = 0
	hero.velocity = Vector3.ZERO

func tick_combat(dt: float) -> void:
	if is_instance_valid(blade):
		advance_blade(dt)
	attack_gap = maxf(attack_gap-dt,0)
	guard_cd = maxf(guard_cd-dt,0)
	dodge_cd = maxf(dodge_cd-dt,0)
	strike_cd = maxf(strike_cd-dt,0)
	damage_cd = maxf(damage_cd-dt,0)
	message_time = maxf(message_time-dt,0)
	combo_time = maxf(combo_time-dt,0)
	feedback_left = maxf(feedback_left-dt,0)
	resolve_punch(dt)
	buffered_move(dt)
	if strike_cd == 0:
		essence = minf(capacity,essence+dt*(6 if capacity<100 else 23))
	var axis: Vector2 = controls.movement()
	var dir := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,movement_yaw())
	var rolling := dodge_cd > 0.59
	if rolling:
		hero.velocity = dash * 9.0
	elif dodge_cd > 0.56:
		hero.velocity = Vector3.ZERO
	else:
		hero.velocity = hero.velocity.move_toward(dir*(2.0 if guard_cd>0.15 else 5.5),dt*38)
		if axis.length()>0.05 and strike_cd<0.21:
			hero.rotation.y = lerp_angle(hero.rotation.y,atan2(-dir.x,-dir.z),1-exp(-18*dt))
	hero.move_and_slide()
	phase += dt * hero.velocity.length() * 2.6
	legs[0].rotation.x = sin(phase)*hero.velocity.length()*0.09
	legs[1].rotation.x = -legs[0].rotation.x
	torso.rotation.x = -TAU*(0.91-dodge_cd)/0.32 if rolling and not has_method("update_actor") else 0.0
	if has_method("update_actor"):
		call("update_actor",dt)
	copper_glow.visible = guard_cd>0.15 and support=="copper_skin" and essence>=5
	arm.rotation.x = 1.95 if guard_cd>0.15 else maxf(0,strike_cd*5.0)
	for wolf in wolves.duplicate():
		wolf.tick(dt)
		if wolf.hp <= 0:
			wolves.erase(wolf)
			wolf.queue_free()

func set_aim(enabled: bool) -> void:
	if manual_aim!=enabled:
		target.position.z = -6.9 if enabled else -3.4
	manual_aim = enabled
	if enabled:
		var diff := target.position-hero.position
		controls.yaw = atan2(-diff.x,-diff.z)
		controls.pitch = 0.56
		hint("左右转向，对准草人后放出月刃",2.6)
	elif is_instance_valid(blade):
		blade.queue_free()
		blade = null

func hit_straw() -> void:
	step_hits += 1
	target.rotation.x = -0.2
	create_tween().tween_property(target,"rotation:x",0,0.25)

func practice_ray(reach: float) -> Vector2:
	var dir := Vector3.FORWARD.rotated(Vector3.UP,controls.yaw)
	var origin := hero.position+Vector3.UP*1.22
	var d := target.position-hero.position
	var along := dir.dot(d)
	var hit: bool = along>0 and d.length()<=reach and (d-dir*along).length()<0.54
	var query := PhysicsRayQueryParameters3D.create(origin,origin+dir*reach,1,[hero.get_rid()])
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	var limit := reach if wall.is_empty() else origin.distance_to(wall.position)
	return Vector2(along,1) if hit and along<=limit else Vector2(limit,0)

var moon_mesh: PlaneMesh

func build_crescent() -> PlaneMesh:
	# Kenney slash_02 curves down in UV space. Flip it to travel along -Z.
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(2.16,1.68)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = preload("res://assets/kenney/slash_02.png")
	mat.uv1_scale = Vector3(1,-1,1)
	mat.uv1_offset = Vector3(0,1,0)
	mat.albedo_color = Color(.65,1.55,1.96)
	mesh.material = mat
	return mesh

func crescent(parent: Node3D = self) -> MeshInstance3D:
	if moon_mesh==null:
		moon_mesh = build_crescent()
	var arc := MeshInstance3D.new()
	arc.mesh = moon_mesh
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(arc)
	if not contact.reduce_motion and not contact.simple_fx:
		if trail_mat==null:
			trail_mat = moon_mesh.material.duplicate()
			trail_mat.albedo_color = Color(.26,.85,1.2,.34)
		var trail := MeshInstance3D.new()
		trail.mesh = moon_mesh
		trail.material_override = trail_mat
		trail.position = Vector3(0,.18,.42)
		trail.scale = Vector3(.87,1.,.82)
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arc.add_child(trail)
	return arc

func fire_practice_blade(reach: float, expense: int) -> void:
	if is_instance_valid(blade):
		return
	message_time = 0
	var ray := practice_ray(reach)
	blade_left = ray.x
	blade_hits = ray.y>0
	hero.rotation.y = controls.yaw
	strike_serial += 1
	strike_cd = 0.46
	strike_clip = "Moon"
	essence -= expense
	last_cost = expense
	last_hit = 0
	blade = crescent()
	blade.position = hero.position+Vector3.UP*1.22
	blade.rotation = Vector3(.51,controls.yaw,0.32)
	chime("dash")

func advance_blade(dt: float) -> void:
	var travel := minf(21*dt,blade_left)
	# Tilt only the art towards the camera. Travel stays on the aiming plane.
	blade.position += Vector3.FORWARD.rotated(Vector3.UP,blade.rotation.y)*travel
	blade_left -= travel
	if blade_left<=0:
		blade.queue_free()
		blade = null
		if blade_hits:
			hit_straw()
			last_hit = power(support)
			contact.emit_at(target.global_position+Vector3.UP*1.22,"cut")
			hint("月刃命中  ·  真元 −%d" % last_cost,0.9)
		else:
			hint("未命中  ·  真元 −%d" % last_cost,0.9)

