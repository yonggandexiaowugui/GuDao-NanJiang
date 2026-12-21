extends "res://scripts/wolf.gd"

# Practice combines the pack opening a path (§134), scattering (§135)
# and a discharge from the jaws (§149). Phase lengths and repeats are drills.
const RANGE := 14.0
const HALF_WIDTH := 0.91
var leader
var next_shot := true
var wait := 1.1
var volley_left := 0
var shot_time := 0.0
var spark_time := 0.0
var charge: MeshInstance3D
var stripe: MeshInstance3D
var arcs: Node3D
var turn := -1.0
var attack_side := -1.0
var pack_open := false
var rapid := false
var jump_side := 0.0

func join_pack(alpha) -> void:
	leader = self if alpha==null else alpha
	electrify(alpha==null)
	for child in body.get_children():
		if child is MeshInstance3D and child.position.y>1.0 and child.position.z< -0.9:
			child.material_override.albedo_color = Color("aaff9f")
	if not chief:
		return
	body.scale *= 1.12
	for side in [-1,1]:
		for i in 4:
			var ruff = game.part(body,Vector3(side*0.32,1.12-i*0.052,-0.5+i*0.22),Vector3(0.24,0.34,0.42),"3a5069")
			ruff.rotation.x = 0.48
			ruff.rotation.z = -side*0.39
		game.part(body,Vector3(side*0.14,0.73,-1.13),Vector3(0.07,0.19,0.08),"f9eac9")
	charge = game.part(body,Vector3(0,0.87,-1.21),Vector3.ONE,"99faff",true)
	charge.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	charge.hide()
	stripe = game.part(self,Vector3(0,0.06,-RANGE/2),Vector3(HALF_WIDTH*2,0.025,RANGE),"68caff")
	stripe.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stripe.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stripe.hide()
	for side in [-1,1]:
		var edge = game.part(stripe,Vector3(side*0.5,0.52,0),Vector3(0.028,0.5,1),"b4f6ff")
		edge.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arcs = Node3D.new()
	add_child(arcs)
	arcs.hide()
	var last := Vector3(0,1.36,-1.78)
	for i in 15:
		var point := Vector3(sin(i*4.2)*0.24,1.14+cos(i*2.3)*0.16,-1.78-(RANGE-1.78)*(i+1)/15)
		var bolt = game.part(arcs,(last+point)*0.5,Vector3(0.12,0.12,last.distance_to(point)+0.06),"96eeff")
		bolt.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bolt.look_at(to_global(point))
		last = point

func tick(dt: float) -> void:
	if hp<=0 or leader.hp<=0:
		return
	if chief:
		spark_time = maxf(0,spark_time-dt)
		arcs.visible = spark_time>0
		rapid = hp*2<=max_hp
		if volley_left>0 and blast<=0:
			remaining -= dt
			if remaining<=0:
				state = Mode.STALK
				begin_shot()
			return
		if blast>0:
			discharge(dt)
			return
		wait = maxf(0,wait-dt)
		jump_side = maxf(0,jump_side-dt)
	super.tick(dt)

func face(delta: Vector3) -> void:
	super.face(delta)
	if chief:
		travel = clampf(delta.length(),0.55,8.5)

func damage(amount: int, stunned := false) -> void:
	super.damage(amount,stunned)
	if chief and state==Mode.STALK and wait>0.32 and jump_side<=0:
		turn *= -1
		jump_side = 0.24

func enter(mode: Mode, seconds: float) -> void:
	super.enter(mode,seconds)
	if chief and mode in [Mode.RECOVER,Mode.STUN]:
		# Only release one flanker after the leader completes its attack.
		pack_open = true
		attack_side *= -1
		if game.wolves.size()==2:
			attack_side = game.wolves[1].flank
		wait = seconds+(1.22 if rapid else 1.85)
		game.attack_gap = 0.3
		if mode==Mode.STUN:
			blast = 0
			volley_left = 0
			stripe.hide()
			charge.hide()

func stalk(delta: Vector3) -> void:
	face(delta)
	if not chief:
		flank_move(delta)
		return
	var side := Vector3(heading.z,0,-heading.x)
	var dist := delta.length()
	var in_range := dist<=(RANGE-0.4 if next_shot else 8.5)
	if wait<=0 and game.attack_gap<=0 and in_range and game.clear_line(position,game.hero.position):
		pack_open = false
		if next_shot:
			volley_left = 2 if rapid else 1
			begin_shot()
		else:
			enter(Mode.CROUCH,WINDUP)
			game.chime("warn")
		next_shot = not next_shot
		return
	if jump_side>0:
		velocity = side*turn*6.0
	elif dist>6.7 or not game.clear_line(position,game.hero.position):
		velocity = heading*4.3
	elif dist<3.12:
		velocity = -heading*3.6
	else:
		velocity = side*turn*1.55

func flank_move(delta: Vector3) -> void:
	if leader.pack_open and flank==leader.attack_side:
		if delta.length()<=3.3 and game.attack_gap<=0 and game.clear_line(position,game.hero.position):
			enter(Mode.CROUCH,WINDUP)
			game.attack_gap = WINDUP+FLIGHT+0.25
			leader.pack_open = false
			game.chime("warn")
		else:
			velocity = heading*4.9
		return
	# Stay outside the locked corridor and move around the player's sides.
	var axis: Vector3 = (game.hero.position-leader.position).normalized()
	var side := Vector3(axis.z,0,-axis.x)
	var target: Vector3 = game.hero.position+side*flank*4.7-axis*1.15
	velocity = ((target-position)*2.55).limit_length(4.7)

func begin_shot() -> void:
	face(game.hero.position-position)
	shot_time = 0.99 if rapid else 1.4
	blast = shot_time
	stripe.material_override.albedo_color = Color("53cfff49")
	stripe.show()
	charge.show()
	game.chime("warn")

func discharge(dt: float) -> void:
	# Each direction locks at the start of its own warning. The same local
	# volume drives the ground stripe, the dodge prompt and the actual hit.
	blast = maxf(0,blast-dt)
	var progress := 1-blast/shot_time
	charge.scale = Vector3.ONE*(0.15+progress*0.43+sin(blast*35)*0.042)
	body.rotation.x = 0.16*sin(progress*PI)
	stripe.material_override.albedo_color = Color("53cfff49") if blast>ALERT else Color("ff604872")
	if blast>0:
		return
	var point := to_local(game.hero.position)
	if absf(point.x)<=HALF_WIDTH and point.z>=-RANGE and point.z<=0 and game.dodge_cd<0.55 and game.damage_cd<=0 and game.clear_line(position,game.hero.position):
		game.hp = maxi(0,game.hp-32)
		game.damage_cd = 0.52
		game.hint("电流  ·  气血 −32",0.85)
		game.contact.emit_at(game.hero.global_position+Vector3.UP,"hurt")
	else:
		game.hint("避开电流",0.7)
		game.chime("dash")
	stripe.hide()
	charge.hide()
	spark_time = 0.2
	arcs.show()
	volley_left -= 1
	if volley_left>0:
		# Keep the beam facing its original target until it fades.
		super.enter(Mode.RECOVER,0.29)
	else:
		enter(Mode.RECOVER,1.18)

func tell() -> String:
	if chief and state==Mode.CROUCH and not parry_cue():
		return "冲撞"
	return super.tell()


# A single floor mesh lives with the encounter, with a line at the retreat radius.
func build_field(origin: Vector3) -> void:
	var field := MeshInstance3D.new()
	add_child(field)
	field.top_level = true
	field.global_position = origin
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var surface := ImmediateMesh.new()
	surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 149
	for i in 96:
		sector(surface,0,12.0,i*TAU/96,(i+1)*TAU/96,0.028,Color("524d50"))
	for ring in 8:
		var count := 12+ring*6
		for j in count:
			var a := TAU*j/count + ring*0.17
			var shade := Color("605f63").lerp(Color("81756b"),rng.randf())
			sector(surface,ring*1.5+0.04,ring*1.5+1.5,a,a+TAU/count-0.004,0.031,shade)
	for i in 96:
		var a := TAU*i/96
		var b := a+TAU/96
		sector(surface,11.96,12.13,a,b,0.035,Color("453f44"))
		sector(surface,14.84,15.0,a,b-0.012,0.037,Color("eb9d59"))
		sector(surface,6.9,6.96,a,b,0.036,Color("9b8d75"))
		if i%4==0:
			sector(surface,6.7,7.16,a,a+0.018,0.038,Color("c1aa87"))
		if i%12<9:
			sector(surface,3.94,4.01,a,b,0.037,Color("988874"))
	surface.surface_end()
	field.mesh = surface

func sector(mesh: ImmediateMesh, inner: float, outer: float, a: float, b: float, y: float, tint: Color) -> void:
	var v := Vector3(cos(a),0,sin(a))
	var w := Vector3(cos(b),0,sin(b))
	mesh.surface_set_normal(Vector3.UP)
	mesh.surface_set_color(tint)
	for p in [v*inner,w*inner,v*outer,v*outer,w*inner,w*outer]:
		mesh.surface_add_vertex(p+Vector3.UP*y)

