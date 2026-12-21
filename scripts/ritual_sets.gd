extends "res://scripts/scenery_batch.gd"

const ACTOR := preload("res://scripts/academy_actor.gd")
var lens: Camera3D
var hall := false
var lead: Node3D
var walkers := []
var drops := []
var lanterns := []

func build(kind: String, view: Camera3D) -> void:
	lens = view
	hall = kind=="hall"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("adbac2" if hall else "12162b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffeddb" if hall else "8597bc")
	env.ambient_light_energy = .78
	env.fog_enabled = true
	env.fog_density = .006 if hall else .072
	env.fog_light_color = env.background_color
	lens.environment = env
	prepare_meshes()
	if hall:
		var clouds := ShaderMaterial.new()
		clouds.shader = preload("res://scripts/morning_sky.gdshader")
		clouds.set_shader_parameter("grain",TERRAIN.grain())
		env.sky = Sky.new()
		env.sky.radiance_size = Sky.RADIANCE_SIZE_64
		env.sky.sky_material = clouds
		env.background_mode = Environment.BG_SKY
		env.fog_sky_affect = .16
		for shape in ["rod","peak"]:
			meshes[shape].radial_segments = 6
		build_hall()
	else:
		build_steps()
	bake()

func build_hall() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-39,-44,0)
	sun.light_color = Color("ffdf9e")
	sun.light_energy = .46
	add_child(sun)
	# Layer the mountain slopes behind the roofline, keeping the central axis clear.
	piece("box",Vector3(0,-.72,-28),Vector3(228,1.,166),"4d6e58")
	var rng := RandomNumberGenerator.new()
	rng.seed = 385
	for layer in 3:
		for i in range(-9,10):
			var x := i*10.2+rng.randf_range(-4.,4.)
			var z := -25.-layer*17.+rng.randf_range(-4.,3.)
			var height := rng.randf_range(5.,10.)+layer*3.1+absf(x)*.075
			piece("crag",Vector3(x,-1,z),Vector3(22.,height*2.5,22.),["183c38","284649","365668"][layer],Vector3(.11,i,.31*sin(i)))
			piece("crag",Vector3(x+4.7,0,z+3.4),Vector3(11.,height*1.72,14.),"234536",Vector3(.08,i*.73,-.24))
	for i in 124:
		var x := rng.randf_range(-34.,34.)
		var z := rng.randf_range(-22.,-12.)
		var height := rng.randf_range(2.6,7.1)
		piece("rod",Vector3(x,height*.47,z),Vector3(.23,height,.23),"405040")
		piece("peak",Vector3(x,height*.72,z),Vector3(2.2,height*.86,2.4),"2c5344" if i%2 else "426b4c")
	for side in [-1,1]:
		for j in 14:
			var x: float = side*rng.randf_range(20.,29.)
			var z := rng.randf_range(-14,20)
			piece("crag",Vector3(x,0,z),Vector3(8.,rng.randf_range(9.,18.),10.),"34574f",Vector3(.2,j,.04*side))
	piece("box",Vector3(0,-.18,1),Vector3(54,.35,46),"665f52")
	for row in range(-3,13):
		for col in range(-11,12):
			piece("slate",Vector3(col*1.04,-.048,row),Vector3(1.022,.103,.983),
				["858577","777369","827f6d"][rng.randi_range(0,2)])
	var pavilion := preload("res://assets/GuYue_Hall.glb").instantiate()
	add_child(pavilion)
	pavilion.position = Vector3(0,-.08,-9.53)
	pavilion.scale = Vector3(1.15,1.,1.)
	for i in 4:
		piece("box",Vector3(0,.075+i*.15,-.6-i*.5),Vector3(6,.15,.54),"867a68")
	for s in [-1,1]:
		for j in 4:
			var home := preload("res://assets/GuYue_Bamboo.glb").instantiate()
			add_child(home)
			home.position = Vector3(16*s,0,-6+j*8)
			for part in home.find_children("*","MeshInstance3D",true,false):
				part.lod_bias = .28
			home.rotation.y = -s*PI/2
	var places := []
	for i in 104:
		var x := (i%13-6)*1.21
		if x==0:
			x = .65
		elif x<0:
			x += .46
		else:
			x += .55
		places.append([Vector3(x,0,1.75+floori(i/13.0)*1.21),PI-.045*x])
	ACTOR.crowd(self,places)
	get_node("Classmates").lod_bias = .42
	lead = Node3D.new()
	add_child(lead)
	lead.position = Vector3(0,.32,-1.16)
	var elder := ACTOR.new("elder")
	lead.add_child(elder)
	elder.rotation.y = PI

func build_steps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 511
	var tones := ["ff5955","ffa552","ffe48c","66dfa7","36ceff","6681ff","cf84ff"]
	for j in 36:
		var z := 9.0-j*.62
		var y := z*.25
		piece("slate",Vector3(0,y-.26,z),Vector3(6.3,.52,.63),"414156" if j%2 else "494b62")
		for side in [-1,1]:
			var x: float = side*rng.randf_range(3.28,4.2)
			piece("crag",Vector3(x,y+2.65,z),Vector3(2.7,8,1.99),"29253c",Vector3(0,j,.1*side))
			var c: String = tones[(j+(3 if side>0 else 0))%7]
			var h := rng.randf_range(2.5,5.2)
			var p := Vector3(x*.73,y+5.85-h*.5,z)
			piece("crag",p,Vector3(1.07,h,.92),"394257",Vector3(PI,j,0))
			piece("peak",p-Vector3.UP*h*.45,Vector3(.225,h*.16,.23),c,Vector3(PI,j,0),true)
			piece("crag",Vector3(x*.76,y+.03,z),Vector3(1.26,.78,1.2),"494558",Vector3(.2,j,.26))
			if j%5==0:
				var glow := OmniLight3D.new()
				add_child(glow)
				glow.position = Vector3(x*.61,y+2,z)
				glow.light_color = Color(c)
				glow.light_energy = 3.8
				glow.omni_range = 5.2
				lanterns.append(glow)
	specks(Vector3(0,1.9,-2),Vector3(2.5,1.7,7.),44,"bed9fa",.17)
	lead = ACTOR.new("elder")
	add_child(lead)
	for i in 6:
		var student := ACTOR.new(["yuan","zheng","player","mo","chi","chen"][i])
		add_child(student)
		walkers.append(student)

func pose(t: float) -> void:
	var u := smoothstep(0,3.55,t)
	if hall:
		u = smoothstep(.42,2.85,t)
		lead.get_child(0).sample("Idle",fposmod(t,3.))
		lead.get_child(0).emote(t,"resolute" if t>2.12 else "idle",t<3.62)
		if t>2.35:
			var close := smoothstep(2.35,3.8,t)
			var face: Vector3 = lead.get_child(0).joint("Head")+Vector3.UP*.024
			lens.global_position = face+Vector3(.37-.19*close,.09,1.81-.21*close)
			lens.look_at(face+Vector3.UP*.012)
			lens.fov = 32
			return
		lens.global_position = global_position+Vector3(7.4*(1-u),12.8-10.55*u,39-34.4*u)
		lens.look_at(global_position+Vector3(0,8.2-6.88*u,-2))
		lens.fov = 55-20*u
	else:
		var front := -.93-t*1.48
		lead.position = Vector3(.07,front*.25+.08,front)
		lead.sample("Walk",fposmod(t*1.08,1.0))
		lead.emote(t,"idle",t<1.1)
		for i in walkers.size():
			var z := .36+floori(i/2.0)*1.25-t*1.48
			walkers[i].position = Vector3(.64 if i%2 else -.64,z*.25+.08,z)
			walkers[i].sample("Walk",fposmod(t*1.08+i*.23,1.0))
		if t<1.88:
			lens.global_position = global_position+Vector3(-1.46+2.74*u,1.79-t*.35,-4.1-t*1.48)
			lens.look_at(global_position+Vector3(0,1.26-t*.35,.7-t*1.48))
			lens.fov = 50
		else:
			lens.global_position = global_position+Vector3(.51-.49*u,4.78-t*.37,6.1-t*1.48)
			lens.look_at(lead.global_position+Vector3.UP*1.33)
			lens.fov = 57

