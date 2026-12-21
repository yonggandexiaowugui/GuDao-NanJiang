extends Node3D

var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var yaw := 0.54
var elevation := 0.28
var distance := 18.6
var dusk := false
var rng := RandomNumberGenerator.new()

func form(geo: Mesh, p: Vector3, dims: Vector3, color: String) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = geo
	item.position = p
	item.scale = dims
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	item.material_override = mat
	add_child(item)
	return item

func _ready() -> void:
	rng.seed = 51
	add_child(cam)
	cam.fov = 33
	cam.environment = Environment.new()
	var env := cam.environment
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_density = 0.004
	add_child(sun)
	sun.rotation_degrees = Vector3(-41,37,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40
	for s in [-1,1]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(s*2.5,3.25,2.93)
		lamp.light_color = Color("ffad56")
		lamp.omni_range = 5.4
		lamp.light_energy = 2.9
		add_child(lamp)
	light()
	var cube := BoxMesh.new()
	form(cube,Vector3(0,-0.13,0),Vector3(150,0.25,150),"577563")
	var hill := CylinderMesh.new()
	hill.radial_segments = 8
	hill.top_radius = 0.2
	for i in 45:
		var a := TAU*i/45
		var r := rng.randf_range(33,59)
		form(hill,Vector3(r*cos(a),0,r*sin(a)),Vector3(23,rng.randf_range(9,24),20),"375a57")
	for i in 12:
		form(cube,Vector3(0,0.014,5.4+i*0.52),Vector3(1.94,0.045,0.48),"ada586").rotation.y = rng.randf_range(-0.06,0.06)
	var bamboo := CylinderMesh.new()
	bamboo.radial_segments = 6
	for i in 68:
		var x := rng.randf_range(-17,17)
		var z := rng.randf_range(-17,4)
		if absf(x)<8 and z>-7:
			continue
		var h := rng.randf_range(3,7)
		form(bamboo,Vector3(x,h/2,z),Vector3(0.16,h/2,0.16),"214d41")
		form(hill,Vector3(x,h,z),Vector3(3.4,1.4,3.4),"276452")
	orbit()

func light() -> void:
	var env := cam.environment
	sun.light_energy = 0.15 if dusk else 0.49
	sun.light_color = Color("95bbef" if dusk else "ffe2b5")
	env.ambient_light_color = Color("7eaddb" if dusk else "c4e1ed")
	env.ambient_light_energy = 0.42 if dusk else 0.51
	env.background_color = Color("142945" if dusk else "bdd9ce")
	env.fog_light_color = env.background_color

func orbit() -> void:
	var at := Vector3(0,2.82,0.5)
	cam.position = at+Vector3.BACK.rotated(Vector3.RIGHT,-elevation).rotated(Vector3.UP,yaw)*distance
	cam.look_at(at)

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT or e is InputEventScreenDrag:
		yaw -= e.relative.x*0.008
		elevation = clampf(elevation+e.relative.y*0.006,0.03,1.15)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: distance = maxf(9,distance-1)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: distance = minf(27,distance+1)
	elif e is InputEventKey and e.pressed and e.keycode==KEY_N:
		dusk = not dusk
		light()
	orbit()

