extends Node3D

@onready var hero: CharacterBody3D = $Player
@onready var camera: Camera3D = $View
@onready var controls = $Overlay/Controls
var focus := Vector3.UP
var legs: Array[Node3D] = []
var phase := 0.0

func part(parent: Node3D, pos: Vector3, dims: Vector3, color: String, round_shape := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = CylinderMesh.new() if round_shape else BoxMesh.new()
	node.scale = dims
	node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	node.material_override = mat
	parent.add_child(node)
	return node

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9fbfbb")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("adcac9")
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color("96b9b4")
	env.fog_density = 0.025
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-38,0)
	sun.shadow_enabled = true
	add_child(sun)
	build_level()
	for x in [-0.16,0.16]:
		legs.append(part(hero,Vector3(x,0.36,0),Vector3(0.22,0.72,0.26),"132026"))
	part(hero,Vector3(0,1,0),Vector3(0.7,0.41,0.56),"192633",true)
	part(hero,Vector3(0,0.94,0),Vector3(0.74,0.055,0.6),"9e3726",true)
	part(hero,Vector3(0,1.59,0),Vector3(0.44,0.2,0.44),"171b23",true)
	part(hero,Vector3(0,1.55,-0.19),Vector3(0.29,0.23,0.07),"d9ab80")
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.8
	col.shape = shape
	col.position.y = 0.9
	hero.add_child(col)
	hero.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING

func _physics_process(dt: float) -> void:
	var axis: Vector2 = controls.movement()
	var direction := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,controls.yaw)
	hero.velocity = hero.velocity.move_toward(direction * 5.5, dt * 36)
	hero.move_and_slide()
	constrain_player()
	if axis.length() > 0.05:
		hero.rotation.y = lerp_angle(hero.rotation.y, atan2(-direction.x,-direction.z), 1-exp(-18*dt))
	phase += dt * hero.velocity.length() * 2.6
	legs[0].rotation.x = sin(phase)*hero.velocity.length()*0.09
	legs[1].rotation.x = -legs[0].rotation.x
	focus = focus.lerp(hero.position + Vector3.UP,1-exp(-12*dt))
	update_view(dt)

func update_view(_dt: float) -> void:
	camera.position = focus + Vector3.BACK.rotated(Vector3.RIGHT,-controls.pitch).rotated(Vector3.UP,controls.yaw)*controls.distance
	camera.look_at(focus)

func constrain_player() -> void:
	hero.position = hero.position.limit_length(12)

func build_level() -> void:
	part(self,Vector3(0,-0.12,0),Vector3(100,0.2,100),"314e42")
	part(self,Vector3(0,-0.1,0),Vector3(28,0.1,28),"707c76",true)
	for i in 36:
		var angle := TAU * i / 36
		var marker := part(self, Vector3(sin(angle),0.005,cos(angle))*Vector3(12,1,12),Vector3(1.95,0.01,0.12),"c59b5b")
		marker.rotation.y = angle
	for i in 80:
		var angle := i * 2.4
		var pos := Vector3(sin(angle),0,cos(angle)) * (23 + i % 12)
		part(self,pos + Vector3.UP*5,Vector3(0.25,6,0.25),"254f39",true)
		part(self,pos + Vector3.UP*(6+i%4),Vector3(4,1,3),"386348").rotation.y = angle
	for side in [-1,1]:
		part(self,Vector3(side*3,2,-15),Vector3(0.5,4,0.5),"872d20")
		part(self,Vector3(side*2,3,-15),Vector3(0.6,0.45,0.6),"d0542c",true)
	part(self,Vector3(0,4,-15),Vector3(9,0.4,1.8),"172d32")
	part(self,Vector3(0,3.6,-15),Vector3(8,0.3,0.45),"923c26")
