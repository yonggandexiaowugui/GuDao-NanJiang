extends Node3D

# Local -Z is forward. Drive playback explicitly so pauses, film skips and retries
# all use the same clock as the simulation.
const RIG := preload("res://assets/Academy.glb")
const EXTRA := preload("res://assets/Classmate.glb")
const CLOTH := preload("res://scripts/academy_cloth.gdshader")
const SHAPES := {"player":"Student","mo":"MoBei","chi":"ChiCheng","chen":"ChenBo","zheng":"Twin"}
const PROFILES := {
	"yuan":["354960",Vector3.ONE],
	"zheng":["568a82",Vector3(.96,.972,.97)],
	"player":["356777",Vector3(1.04,1.0,1.04)],
	"mo":["88714c",Vector3(1.23,1.082,1.17)],
	"chi":["824b3a",Vector3(.96,.884,.97)],
	"chen":["756475",Vector3(1,.963,1)]
}
var skeleton: Skeleton3D
var animator: AnimationPlayer
var body: MeshInstance3D
var current := ""
var identity := ""
var face_time := 0.
var landmarks := Vector4(1.74,1.675,.036,0)
var muscles := PackedInt32Array()
var feeling := Vector4(-1.,-1.,-1.,-1.)

static func cloth_for(surface: MeshInstance3D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CLOTH
	material.set_shader_parameter("cloth",surface.mesh.surface_get_material(0).albedo_texture)
	return material

func _init(role := "yuan") -> void:
	var source := RIG
	if role=="elder":
		source = load("res://assets/AcademyElder.glb")
	elif role=="leader":
		source = load("res://assets/ClanLeader.glb")
	var model := source.instantiate()
	add_child(model)
	model.rotation.y = PI
	body = model.find_children("*","MeshInstance3D",true,false)[0]
	if role=="elder":
		landmarks = Vector4(1.738,1.671,.034,0.)
	elif role=="leader":
		landmarks = Vector4(1.75,1.688,.032,0.)
	for shape in ["BrowLift","Resolve","Voice","Smile"]:
		muscles.append(body.find_blend_shape_by_name(shape))
	skeleton = model.find_children("*","Skeleton3D",true,false)[0]
	body.material_override = cloth_for(body)
	body.material_override.set_shader_parameter("lid_color",Color("f3cda4" if role=="elder" else ("bc8055" if role=="leader" else "efb899")))
	animator = model.find_children("*","AnimationPlayer",true,false)[0]
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in ["Idle","Run","Walk","Wade","Resist","Guard"]:
		animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if role in ["elder","leader"]:
		identity = role
		scale = Vector3.ONE*(1.055 if role=="leader" else 1.015)
	else:
		dress(role)

func _ready() -> void:
	sample("Idle",0)

func dress(role: String) -> void:
	if role==identity:
		return
	identity = role
	var profile: Array = PROFILES[role]
	scale = profile[1]
	var shape: String = SHAPES.get(role,"")
	for i in SHAPES.size():
		body.set_blend_shape_value(i,1.0 if body.mesh.get_blend_shape_name(i)==shape else 0.0)
	var mat := body.material_override as ShaderMaterial
	mat.set_shader_parameter("dye",Color(profile[0]))
	mat.set_shader_parameter("strength",0.0 if role=="yuan" else .86)
	mat.set_shader_parameter("freckled",role=="chi")

# Brow lift, concentration, jaw opening and curvature at the corners of the mouth.
func express(values: Vector4, blink: float) -> void:
	if feeling==values and landmarks.w==blink:
		return
	for i in muscles.size():
		if not is_equal_approx(feeling[i],values[i]):
			body.set_blend_shape_value(muscles[i],clampf(values[i],0.,1.))
	feeling = values
	landmarks.w = clampf(blink,0.,1.)
	body.material_override.set_shader_parameter("features",landmarks)
	body.material_override.set_shader_parameter("speech",values.z)

func emote(t: float, mood := "idle", speaking := false) -> void:
	var phase := fposmod(t+float(identity.hash()%117)*.017,3.61)
	var shut := smoothstep(.0,.074,phase)*(1.-smoothstep(.085,.19,phase))
	var v := Vector4.ZERO
	match mood:
		"startled": v = Vector4(.67,0.,.58,0.)
		"resolute": v.y = .54 if identity=="leader" else .76
		"smile": v = Vector4(.12,.1,0.,.91)
		"strain": v = Vector4(.0,.92,.36+.12*sin(t*7.),0.)
		"hurt":
			v = Vector4(.27,.85,.7,0.)
			shut = maxf(shut,1.-smoothstep(.12,.34,t))
		"awaken":
			v = Vector4(.52,.0,.23,.06)
			shut = maxf(shut,1.-smoothstep(.28,.65,t))
	if speaking:
		var pause := smoothstep(.03,.28,absf(sin(t*3.82+.3)))
		v.z = pause*clampf(.41+.28*sin(21*t)+.16*sin(35*t),0.,.85)
		v.x += .13*pause
	express(v,shut)

func joint(bone: String) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin)

func sample(clip: String, age: float) -> void:
	if current!=clip:
		animator.play(clip,0.0)
		current = clip
	animator.seek(maxf(0,age),true)
	act_face(clip,age)

func motion(clip: String, dt: float, rate := 1.0, restart := false) -> void:
	if restart or current!=clip:
		face_time = 0
	if restart and current==clip:
		animator.play(clip,0.)
		animator.seek(0,true)
	elif current!=clip:
		animator.play(clip,.075 if clip in ["Jab","Cross","Kick","Hit","Dodge","Moon"] else .15)
		current = clip
	animator.advance(dt*rate)
	face_time += dt
	act_face(clip,face_time)

func act_face(clip: String, age: float) -> void:
	match clip:
		"Hit": emote(age,"hurt")
		"Resist","Kick": emote(age,"strain")
		"Guard","Dodge","Moon","Jab","Cross","Listen","Rescue": emote(age,"resolute")
		"Awakening": emote(age,"awaken")
		_: emote(age)

# Bake the entire group into a single draw. No background skeletons or scripts.
static func crowd(parent: Node3D, places: Array) -> void:
	var scene := EXTRA.instantiate()
	var source := scene.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = source.mesh
	batch.instance_count = places.size()
	var palette := ["78423c","38525c","675378","347063","78553f","3c5378"]
	for i in places.size():
		var p: Vector3 = places[i][0]
		var yaw: float = places[i][1]
		var size := Vector3(.96+sin(i)*.07,.957+cos(i*6.47)*.052,1.)
		batch.set_instance_transform(i,Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),p))
		batch.set_instance_color(i,Color(palette[i%palette.size()]))
	var group := MultiMeshInstance3D.new()
	group.name = "Classmates"
	group.multimesh = batch
	var mat := cloth_for(source)
	mat.set_shader_parameter("crowd",true)
	group.material_override = mat
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(group)
	scene.free()
