extends CharacterBody3D

enum Mode { STALK, CROUCH, LEAP, RECOVER, STUN }
const WINDUP := 1.05
const FLIGHT := 0.22
const REACH := 4.6
const HIT_RADIUS := 1.05
const PARRY_LEAD := 0.36
const LOCK_LEAD := .4
const ALERT := .32
var cue_played := false

var game
var body := Node3D.new()
var warning: MeshInstance3D
var lane := ShaderMaterial.new()
var evaded := false
var feet: Array[MeshInstance3D] = []
var chest: MeshInstance3D
var snout: MeshInstance3D
var jaw: MeshInstance3D
var tail: MeshInstance3D
var ears: Array[MeshInstance3D] = []
var eyes: Array[MeshInstance3D] = []
var paws: Array[MeshInstance3D] = []
var round_mesh := SphereMesh.new()
var spike := CylinderMesh.new()

func fur(p: Vector3, size: Vector3, tint: String, pointed := false) -> MeshInstance3D:
	var m: MeshInstance3D = game.part(body,p,size,tint)
	m.mesh = spike if pointed else round_mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

var state := Mode.STALK
var remaining := 0.0
var hp := 90
var max_hp := 90
var chief := false
var species := "野狼"
var blast := 0.0
var hit_flash := 0.0
var recoil := 0.
var heading := Vector3.FORWARD
var travel := 0.0
var landed := false
var flank := 0.0
var stride := 0.0
var model: Node3D
var player: AnimationPlayer
var pose_clock := 0.
var last_clip := ""

func pose_wolf(dt: float) -> void:
	var clip := "Idle"
	var sample := -1.
	var rate := 1.
	match state:
		Mode.CROUCH:
			var u := clampf(1.-remaining/WINDUP,0.,1.)
			clip = "Attack" if u>.59 else "Idle_2_HeadLow"
			sample = .42*smoothstep(.59,1.,u) if u>.59 else .32+u*1.6
			# Load the hind legs, hold the line, then release with the jump clip.
			var brace := smoothstep(.02,.63,u)
			var spring := smoothstep(.88,1.,u)
			body.position.y = -.085*brace+.09*spring
			body.position.z -= .21*spring
			body.rotation.x = -.145*brace+.17*spring
		Mode.LEAP:
			clip = "Gallop_Jump"
			sample = lerpf(.22,.79,clampf(1.-remaining/FLIGHT,0.,1.))
			body.position.y *= .52
		Mode.RECOVER:
			clip = "Jump_ToIdle"
			sample = lerpf(.66,1.,clampf(1.-remaining/1.24,0.,1.))
			body.position.y = -.05*clampf(remaining/1.24,0.,1.)
		Mode.STUN:
			clip = "Idle_HitReact_Left"
			sample = clampf((1.55-remaining)*.76,0.,.95)
			body.rotation.z *= .45
			body.position.y = -.05
		_:
			if velocity.length()>.12:
				clip = "Gallop" if velocity.length()>2.5 else "Walk"
				rate = clampf(velocity.length()/2.5,.56,1.42)
	if hit_flash>0 and state not in [Mode.STUN,Mode.CROUCH,Mode.LEAP]:
		clip = "Idle_HitReact_Left"
		sample = (.12-hit_flash)*3.6
	if clip!=last_clip:
		pose_clock = 0.
		player.play(clip,0.)
		last_clip = clip
	pose_clock += dt*rate
	var length := player.current_animation_length
	player.seek(clampf(sample,0.,.999)*length if sample>=0 else fposmod(pose_clock,length),true)


func setup(level, origin: Vector3, offset: float) -> void:
	game = level
	game.add_child(self)
	position = origin
	flank = offset
	remaining = absf(offset) * 0.3
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var col := CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	col.shape.radius = 0.38
	col.shape.height = 1.15
	col.position.y = 0.58
	add_child(col)
	add_child(body)
	model = preload("res://assets/WildWolf.glb").instantiate()
	body.add_child(model)
	model.rotation.y = PI
	model.scale = Vector3(.59,.495,.49)
	chest = model.find_children("*","MeshInstance3D",true,false)[0]
	chest.custom_aabb = AABB(Vector3(-.013,-.038,-.012),Vector3(.026,.08,.06))
	player = model.find_children("*","AnimationPlayer",true,false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	pose_wolf(0.)
	warning = MeshInstance3D.new()
	add_child(warning)
	var strip := PlaneMesh.new()
	strip.size = Vector2.ONE
	warning.mesh = strip
	lane.shader = preload("res://scripts/lunge_lane.gdshader")
	lane.set_shader_parameter("radius",HIT_RADIUS)
	warning.material_override = lane
	warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	warning.hide()

func pose_boar(dt: float) -> void:
	stride += dt * velocity.length() * 3.5
	for i in feet.size():
		feet[i].rotation.x = sin(stride)*0.45*(-1 if i in [0,3] else 1) if velocity.length()>0.1 else 0.0
	if state==Mode.CROUCH or state==Mode.LEAP:
		for i in feet.size():
			var fore := i%2==0
			var power := (1.-remaining/WINDUP) if state==Mode.CROUCH else -1.
			feet[i].rotation.x = power*(.75 if fore else -.56)
	var crouch := clampf(1.-remaining/WINDUP,0,1) if state==Mode.CROUCH else 0.
	var airborne := state==Mode.LEAP
	var landing := clampf((remaining-1.04)/.2,0,1) if state==Mode.RECOVER else 0.
	body.position.y -= .15*landing
	tail.rotation.x = 2.12-.47*crouch+.23*landing
	tail.rotation.y = sin(stride*.36)*.25
	jaw.position.y = .765-.15*crouch-(.206 if airborne else 0.)
	for i in 2:
		ears[i].rotation.x = .24+crouch*.89
		eyes[i].scale.y = .065+(.072 if state==Mode.CROUCH and parry_cue() else .0)
	for i in feet.size():
		var leg := feet[i]
		var paw := paws[i]
		var offset := sin(leg.rotation.x)
		var lift := maxf(0,cos(stride)*(1 if i in [0,3] else -1))*.16 if state==Mode.STALK and velocity.length()>.1 else 0.
		paw.position.z = leg.position.z-.074-.27*offset
		paw.position.y = .094+lift+.16*absf(offset)+.115*landing
		leg.position.y = .39+.51*lift+.07*crouch
		leg.scale.y = .735-lift*.42-.14*crouch

func make_boar() -> void:
	model.free()
	model = null
	player = null
	round_mesh.radial_segments = 8
	round_mesh.rings = 4
	round_mesh.height = 1
	spike.radial_segments = 6
	spike.top_radius = 0.
	spike.bottom_radius = .5
	spike.height = 1.
	fur(Vector3(0,.69,.02),Vector3(.76,.72,1.6),"40475a")
	fur(Vector3(0,.94,-.62),Vector3(.72,.62,.76),"63697a")
	snout = fur(Vector3(0,.87,-.978),Vector3(.43,.29,.56),"a39c8e")
	tail = fur(Vector3(0,.62,.98),Vector3(.32,1.14,.32),"454b5b",true)
	tail.rotation.x = 2.12
	chest = fur(Vector3(0,.78,-.35),Vector3(.81,.92,.84),"4c5366")
	fur(Vector3(0,.92,-1.205),Vector3(.24,.15,.18),"181924")
	jaw = fur(Vector3(0,.765,-1.005),Vector3(.35,.126,.43),"282733")
	for side in [-1,1]:
		var ear := fur(Vector3(side*.228,1.26,-.582),Vector3(.269,.485,.27),"292c3c",true)
		ear.rotation.z = -side*.29
		ears.append(ear)
		for j in 3:
			var tuft := fur(Vector3(side*.26,.98-j*.095,-.38+j*.24),Vector3(.29,.62,.37),"535c70",true)
			tuft.rotation.x = 1.06
			tuft.rotation.z = -side*.42
		var eye := fur(Vector3(side*.172,1.028,-.939),Vector3(.129,.069,.074),"ffc261")
		eye.rotation.z = -side*.36
		eye.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eyes.append(eye)
		for end in [-1,1]:
			var x: float = side*.222
			var z: float = end*.46
			feet.append(fur(Vector3(x,.38,z),Vector3(.248,.731,.268),"353b4a"))
			paws.append(fur(Vector3(x,.105,z-.062),Vector3(.23,.18,.36),"807c76"))
	species = "野猪"
	tail.hide()
	for node in body.get_children():
		node.material_override.albedo_color = Color("594136")
	game.part(body,Vector3.UP*0.8,Vector3(0.97,0.94,1.45),"6b4936")
	game.part(body,Vector3(0,0.83,-1.12),Vector3(0.45,0.29,0.29),"a77567")
	for side in [-1,1]:
		game.part(body,Vector3(side*0.25,0.8,-1.12),Vector3(0.1,0.43,0.12),"f6e1b3").rotation.z = -side*0.34

func electrify(elite: bool) -> void:
	chief = elite
	species = "豪电狼" if chief else "电狼"
	for side in [-1,1]:
		var bolt = game.part(body,Vector3(side*0.34,0.87,-0.32),Vector3(0.07,0.12,0.83),"88e5ff")
		bolt.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if not chief:
		return
	hp = 510
	max_hp = hp
	body.scale *= 1.45

func enter(mode: Mode, seconds: float) -> void:
	state = mode
	remaining = seconds
	warning.visible = mode == Mode.CROUCH
	cue_played = false
	if mode == Mode.LEAP:
		landed = false
		evaded = false

func face(delta: Vector3) -> void:
	if delta.length_squared() > 0.001:
		heading = delta.normalized()
		rotation.y = atan2(-heading.x,-heading.z)
	travel = clampf(delta.length(),0.55,REACH)

func damage(amount: int, stunned := false) -> void:
	hp = maxi(0,hp-amount)
	hit_flash = 0.12
	if stunned:
		enter(Mode.STUN,1.55)

func stalk(delta: Vector3) -> void:
	face(delta)
	if delta.length() > 3.3:
		velocity = heading * 3.2
	elif remaining <= 0 and game.attack_gap <= 0 and game.clear_line(position,game.hero.position):
		game.attack_gap = 1.52
		enter(Mode.CROUCH,WINDUP)
		game.chime("warn")
	elif delta.length() < 1.25:
		velocity = -heading * 1.6
	else:
		velocity = Vector3(heading.z,0,-heading.x)*flank*0.45

# One clock drives the crouch, aim lock, warning, lunge and contact.
func tick(dt: float) -> void:
	if hp <= 0:
		return
	var delta: Vector3 = game.hero.position - position
	remaining -= dt
	hit_flash = maxf(0,hit_flash-dt)
	body.position.z = 0.0
	body.position.y = 0.0
	body.rotation.x = 0.0
	body.rotation.z = -0.16 if hit_flash > 0.0 else 0.0
	velocity = Vector3.ZERO
	match state:
		Mode.STALK:
			stalk(delta)
		Mode.CROUCH:
			if remaining > LOCK_LEAD:
				face(delta)
			var k := clampf(1.0-remaining/WINDUP,0,1)
			body.position.z = .26*k
			body.position.y = -0.22*k
			body.rotation.x = -0.21*k
			var diameter := HIT_RADIUS*2.+.12
			warning.scale = Vector3(diameter,1.,travel+diameter)
			warning.position = Vector3(0,.052,-travel*.5)
			var ready := parry_cue()
			lane.set_shader_parameter("path_length",travel)
			lane.set_shader_parameter("stage",2 if ready else int(remaining<=LOCK_LEAD))
			if ready and not cue_played:
				cue_played = true
				game.chime("step")
			if remaining <= 0:
				enter(Mode.LEAP,FLIGHT)
		Mode.LEAP:
			velocity = heading * (travel / FLIGHT)
			body.position.y = sin(PI*clampf(remaining/FLIGHT,0,1))*0.42
		Mode.STUN,Mode.RECOVER:
			body.rotation.z = 0.45 if state == Mode.STUN else 0.0
			body.position.y = -0.15
			if delta.length() < 1.55:
				velocity = -heading * 3.8
			if remaining <= 0:
				enter(Mode.STALK,0.28)
	# Offset the visual only, preserving the committed path and collision radius.
	if recoil>0:
		body.position.z += recoil
		body.rotation.x += .41*recoil
		recoil = maxf(0.,recoil-dt*3.1)
	if model:
		pose_wolf(dt)
	else:
		pose_boar(dt)
	var before := position
	move_and_slide()
	if state == Mode.LEAP:
		var near := Geometry3D.get_closest_point_to_segment(game.hero.position,before,position) if before != position else position
		if not landed and near.distance_to(game.hero.position) <= HIT_RADIUS and game.clear_line(near,game.hero.position):
			landed = true
			game.receive_lunge(self)
			if state==Mode.LEAP and game.dodge_cd<0.55:
				enter(Mode.RECOVER,1.24)
		# A well-timed sidestep often leaves the hit volume before contact.
		# Check the takeoff point for feedback only. Never grant extra immunity.
		if not landed and not evaded and game.dodge_cd>=.48 and position!=before:
			var past := Geometry3D.get_closest_point_to_segment(game.dodge_from,before,position)
			if past.distance_to(game.dodge_from)<=HIT_RADIUS and game.clear_line(past,game.dodge_from):
				evaded = true
				game.response("闪避",game.hero.position)
				game.hint("闪避成功",.72)
		if remaining <= 0 and state == Mode.LEAP:
			enter(Mode.RECOVER,1.24)

func approach_time() -> float:
	# The leading edge of the swept sphere hits before the jump ends.
	return FLIGHT*maxf(0.,travel-HIT_RADIUS)/maxf(.001,travel)

func parry_cue() -> bool:
	return remaining+approach_time() <= PARRY_LEAD

func warning_fraction() -> float:
	var cue_mark := PARRY_LEAD-approach_time()
	return clampf(remaining/cue_mark if parry_cue() else (remaining-cue_mark)/(WINDUP-cue_mark),0.,1.)

func tell() -> String:
	if blast>0:
		return "闪避！" if blast<=ALERT else "电流"
	match state:
		Mode.CROUCH:
			return "弹反！" if parry_cue() else "蓄力"
		Mode.LEAP:
			return "扑击"
		Mode.STUN:
			return "破绽"
		Mode.RECOVER:
			return "喘息"
	return species
