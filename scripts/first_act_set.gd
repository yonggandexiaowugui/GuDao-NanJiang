extends "res://scripts/scenery_batch.gd"

# Miniature sets for the first act. Static scenery is instanced per mesh and lighting mode.
var lens: Camera3D
var kind: String
var rng := RandomNumberGenerator.new()
var drops := []
var moving: Node3D
var worm: Node3D
var waist: Node3D
var lamp: OmniLight3D
var halves: Array[Node3D] = []

func build(id: String, view: Camera3D) -> void:
	kind = id
	lens = view
	rng.seed = 18476
	prepare_meshes()
	var env := Environment.new()
	lens.environment = env
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bddbe8")
	env.ambient_light_energy = 0.67
	env.fog_enabled = true
	match kind:
		"window":
			mist("253a57",0.024)
			village()
		"inn":
			mist("331e1c",0.041)
			inn()
		"bamboo":
			mist("1a4654",0.071)
			grove()
		"roots":
			mist("341623",0.076)
			roots()
		"wall":
			mist("441b2c",0.047)
			vision()
		"sea":
			mist("0b3d4a",0.075)
			aperture()
	bake()

func group(p: Vector3, parent: Node3D = null) -> Node3D:
	var g := Node3D.new()
	(parent if parent else self).add_child(g)
	g.position = p
	return g

func mist(tint: String, amount: float) -> void:
	lens.environment.background_color = Color(tint)
	lens.environment.fog_light_color = Color(tint)
	lens.environment.fog_density = amount

func fire(p: Vector3, color: String, strength: float, radius: float) -> void:
	lamp = OmniLight3D.new()
	add_child(lamp)
	lamp.position = p
	lamp.light_color = Color(color)
	lamp.light_energy = strength
	lamp.omni_range = radius

func camera_pose(eye: Vector3, focus: Vector3, angle: float) -> void:
	lens.global_position = global_position+eye
	lens.look_at(global_position+focus)
	lens.fov = angle

func actor(where: Vector3, robe: String, sash: String) -> Node3D:
	var body := group(where)
	piece("bell",Vector3(0,0.42,0),Vector3(0.78,0.84,0.55),robe,Vector3.ZERO,false,body)
	piece("vase",Vector3(0,1.06,0),Vector3(0.69,0.57,0.43),robe,Vector3.ZERO,false,body)
	piece("rod",Vector3(0,0.87,0),Vector3(0.54,0.084,0.43),sash,Vector3.ZERO,false,body)
	for side in [-1,1]:
		piece("bell",Vector3(side*0.34,1,0),Vector3(0.37,0.63,0.43),robe,Vector3(0,0,side*0.2),false,body)
	piece("ball",Vector3(0,1.56,-0.04),Vector3(0.41,0.48,0.41),"dfa881",Vector3.ZERO,false,body)
	piece("ball",Vector3(0,1.65,0.035),Vector3(0.46,0.45,0.47),"101421",Vector3.ZERO,false,body)
	piece("bell",Vector3(0,1.36,0.18),Vector3(0.44,0.68,0.19),"121625",Vector3.ZERO,false,body)
	piece("ball",Vector3(0,1.88,0.09),Vector3(0.22,0.2,0.21),"111522",Vector3.ZERO,false,body)
	piece("rod",Vector3(0,1.81,0.09),Vector3(0.2,0.042,0.19),sash,Vector3.ZERO,true,body)
	return body

func village() -> void:
	# Looking out over the lights of Gu Yue village from the open window.
	for i in 28:
		var depth := rng.randf_range(21,48)
		var x := rng.randf_range(-42,42)
		var high := rng.randf_range(11,23)+absf(x)*0.36
		piece("crag",Vector3(x,-6,-depth),Vector3(8,high,10),"10243a",Vector3(0,0,rng.randf_range(-0.25,0.25)))
	for i in 65:
		var x := rng.randf_range(-24,24)
		var z := rng.randf_range(-19,-5)
		var y := -2.25+absf(x)*0.14-z*0.13+rng.randf_range(-0.45,0.45)
		piece("box",Vector3(x,y-1.6,z),Vector3(3.4,3.2,2.8),"0a192d")
		piece("box",Vector3(x,y,z+.06),Vector3(3.98,.18,3.19),"211c27")
		for s in [-1,1]:
			piece("box",Vector3(x+s*1.93,y+.15,z+1.53),Vector3(.82,.13,.19),"152438",Vector3(0,0,.45*s))
		piece("roof",Vector3(x,y+0.34,z),Vector3(6.3,0.98,5.6),"09152b",Vector3(0,PI/4,0))
		for j in 4:
			if rng.randf()>0.42:
				piece("box",Vector3(x-1.03+j*0.68,y-0.57,z+1.42),Vector3(0.41,0.51,0.05),"ffd693" if j%2 else "ed9254",Vector3.ZERO,true)
	for side in [-1,1]:
		piece("box",Vector3(3.18*side,1.5,0),Vector3(1.45,5,0.28),"281c1c")
		for j in 5:
			piece("box",Vector3(side*(2.42+j*0.16),1.8,0.18),Vector3(0.045,3.2,0.08),"985332")
		for j in 6:
			piece("box",Vector3(side*2.84,j*0.5+0.5,0.19),Vector3(0.89,0.042,0.1),"845432")
	piece("box",Vector3(0,0.32,0),Vector3(8,1.03,0.4),"2c1f20")
	piece("box",Vector3(0,0.9,0),Vector3(8,0.08,0.62),"865030")
	piece("box",Vector3(0,3.43,0),Vector3(8,0.45,0.43),"312324")
	piece("box",Vector3(0,-0.05,2),Vector3(14,0.1,6),"21191c")
	waist = preload("res://scripts/academy_actor.gd").new()
	add_child(waist)
	waist.position = Vector3(-0.91,0,0.55)
	waist.scale = Vector3.ONE*1.13
	fire(Vector3(-2.3,1.65,1.1),"ffab5a",2.4,4.4)
	for side in [-1,1]:
		for j in 9:
			var a := -.67+j*.19
			piece("box",Vector3(side*2.72,2.+a,.23),Vector3(.73,.039,.09),"c49355",Vector3(0,0,(-1 if j%2 else 1)*.54))
	for i in 138:
		drops.append(Vector3(rng.randf_range(-4,4),rng.randf_range(0,4),rng.randf_range(-3,-0.3)))

func inn() -> void:
	for i in 13:
		piece("box",Vector3(0,-0.12,-2.3+i*0.39),Vector3(8,0.22,0.38),"945032" if i%2 else "87452c")
	for x in range(-7,8):
		piece("box",Vector3(x,1.4,-3.4),Vector3(0.14,4.8,0.2),"492923")
		piece("box",Vector3(x+0.5,1.4,-3.5),Vector3(0.96,4.8,0.13),"b56a40")
		for j in 4:
			piece("box",Vector3(x+0.23*j+0.14,1.45,-3.32),Vector3(0.04,4.1,0.06),"4e2820")
	for y in range(-1,5):
		piece("box",Vector3(0,y*0.63,-3.21),Vector3(17,0.08,0.15),"45261c")
	for side in [-1,1]:
		for y in [0.3,1.3]:
			piece("rod",Vector3(2*side,y,-1.3),Vector3(0.17,1.24,0.17),"391d16")
		for j in [-1,1]:
			piece("rod",Vector3(2*side,1.33+j*0.406,-1.28),Vector3(0.41,0.105,0.41),"462720")
		piece("ball",Vector3(2*side,1.33,-1.28),Vector3(0.7,0.89,0.7),"ffb854",Vector3.ZERO,true)
	moving = group(Vector3.ZERO)
	piece("vase",Vector3(0,0.35,0),Vector3(0.98,0.69,0.98),"286863",Vector3.ZERO,false,moving)
	piece("bell",Vector3(0,0.79,0),Vector3(0.98,0.21,0.98),"398c75",Vector3.ZERO,false,moving)
	for y in [0.14,0.59,0.65,0.95]:
		var diameter: float = 0.59 if y>0.8 else 0.59+y*0.66
		piece("rod",Vector3(0,y,0),Vector3(diameter,0.046,diameter),"c2a270",Vector3.ZERO,false,moving)
	piece("rod",Vector3(0,0.94,0),Vector3(0.51,0.15,0.51),"544033",Vector3.ZERO,false,moving)
	piece("vase",Vector3(0,1.055,0),Vector3(0.51,0.1,0.51),"a9452b",Vector3.ZERO,false,moving)
	waist = group(Vector3.ZERO)
	for s in [-1,1]:
		piece("ball",Vector3(-0.44+0.17*s,0.008,0.17+s*0.045),Vector3(0.36,0.01,0.32),"46261f")
		piece("box",Vector3(-0.44+0.17*s,0.087,0.17+s*0.045),Vector3(0.26,0.18,0.21),"a2d9d6",Vector3(0,s*0.21,0),false,waist)
	fire(Vector3(-1.36,1.8,1.22),"ffbd73",1.89,6)

func pearl() -> void:
	worm = group(Vector3.ZERO)
	for i in 5:
		var r := 0.132-absf(float(i)-2)*0.011
		piece("ball",Vector3(0,i*0.05,0),Vector3.ONE*r,"fffcee" if i%2 else "d0faff",Vector3.ZERO,true,worm)
	piece("ball",Vector3(0,0.1,0),Vector3(0.25,0.42,0.25),"c4fffa39",Vector3.ZERO,true,worm)

func grove() -> void:
	piece("box",Vector3(0,-0.11,0),Vector3(28,0.2,22),"16403c")
	for i in 76:
		var x := rng.randf_range(-10,10)
		var z := rng.randf_range(-10,-1.32)
		if i==0:
			x = -1.35
			z = 0
		var tint: String = ["13463b","135853","092e32","206053"][i%4]
		var r := rng.randf_range(0.11,0.28)
		for j in 6:
			piece("rod",Vector3(x,j+0.47,z),Vector3(r,1,r),tint)
			piece("rod",Vector3(x,j,z),Vector3(r*1.13,0.051,r*1.13),"528169")
		for j in 7:
			var a := rng.randf_range(-1.2,1.2)
			piece("peak",Vector3(x+0.36*sin(a),2.25+cos(a)*0.39+rng.randf_range(-1.5,1.5),z),Vector3(0.14,0.97,0.08),"458261",Vector3(0,0,-a))
	for i in 62:
		piece("ball",Vector3(rng.randf_range(-5,5),0.015,rng.randf_range(-3.3,-0.6)),Vector3(rng.randf_range(0.3,0.71),rng.randf_range(0.15,0.53),0.52),"173d3c" if i%2 else "244643")
	for i in 440:
		piece("peak",Vector3(rng.randf_range(-5,5),0.1,rng.randf_range(-2,1.42)),Vector3(0.055,rng.randf_range(0.26,0.58),0.073),"296553" if i%3 else "144444",Vector3(0,0,rng.randf_range(-0.6,0.6)))
	for s in [-1,1]:
		var x: float = 0.6+0.28*s
		piece("rod",Vector3(x,0.305,0),Vector3(0.036,0.61,0.036),"628747")
		for i in 7:
			var a := i*TAU/7
			piece("ball",Vector3(x+cos(a)*0.106,0.63,sin(a)*0.106),Vector3(0.15,0.23,0.13),"ffe497" if i%2 else "edb747",Vector3(0,-a,-0.42),true)
		piece("ball",Vector3(x,0.678,0),Vector3(0.18,0.078,0.18),"feffdc",Vector3.ZERO,true)
	pearl()
	fire(Vector3.ZERO,"a5ffd7",1.25,1.65)

func stone(dark: String) -> void:
	piece("box",Vector3(0,-0.13,0),Vector3(25,0.24,18),"361c25")
	for i in 58:
		var x := rng.randf_range(-8,8)
		var z := rng.randf_range(-4,-2)
		piece("box",Vector3(x,rng.randf_range(0,3.1),z),Vector3(2,3.5,1.21),dark,Vector3(0.1,x,0.3))
	for i in 64:
		var x := rng.randf_range(-5,5)
		if absf(x)>1.75:
			piece("box",Vector3(x,0,0),Vector3(0.8,1.3,1.1),dark,Vector3(x,x*2,0))

func roots() -> void:
	stone("48232b")
	# The remains appear behind two parting curtains of old vines.
	piece("ball",Vector3(0,1.04,0),Vector3(0.46,0.5,0.42),"c4b89f")
	piece("box",Vector3(0,0.82,0.06),Vector3(0.27,0.129,0.28),"b7a381")
	for s in [-1,1]:
		piece("ball",Vector3(0.093*s,1.04,0.196),Vector3(0.119,0.135,0.068),"231924")
		piece("rod",Vector3(0.29*s,0.36,0.04),Vector3(0.072,0.58,0.072),"c4ad88",Vector3(0,0,0.44*s))
		var vines := group(Vector3.ZERO)
		halves.append(vines)
		for i in 8:
			var off := rng.randf_range(0.0,0.39)
			for j in 8:
				var a := j*0.4+off*0.71
				piece("rod",Vector3(s*(off+0.55-0.86*sin(a)),0.12+0.225*j,0.27+i*0.026),Vector3(0.054,0.4,0.054),"583326" if i%2 else "371e25",Vector3(0,0,s*0.87*cos(a)),false,vines)
	piece("rod",Vector3(0,0.53,0),Vector3(0.073,0.65,0.072),"ccb093")
	piece("peak",Vector3(0,0.961,0.198),Vector3(0.075,0.089,0.042),"251c1b")
	for i in 6:
		piece("ball",Vector3(0,0.3+i*0.083,0),Vector3(0.43+0.16*sin(PI*i/5),0.052,0.254),"baa082")
		piece("box",Vector3(-0.093+i*0.036,0.842,0.215),Vector3(0.029,0.057,0.028),"f2d9b3")
	pearl()
	fire(Vector3(0.82,1.3,1.34),"ff875c",2.5,4.75)

func vision() -> void:
	stone("442032")
	piece("box",Vector3(0,1.64,-0.72),Vector3(6.4,3.44,0.32),"be694e",Vector3.ZERO,true)
	for i in 34:
		var x := rng.randf_range(-3.1,3.1)
		piece("peak",Vector3(x,0.28,-0.49),Vector3(1.62,1.32+absf(x)*1.05,0.17),"883a3c",Vector3.ZERO,true)
	for s in [-1,1]:
		for i in 3:
			var watcher := actor(Vector3(s*(1.84+0.39*i),0.3,-0.17),"3b2930","986944")
			watcher.scale = Vector3(0.62,0.73,0.18)
			watcher.rotation.y = -s*0.44
	waist = actor(Vector3(-0.57,0.23,0),"f7a4ac","f5c88b")
	waist.rotation.y = -1.32
	var kneeling := actor(Vector3(1.03,0.22,0),"28313a","e8b358")
	kneeling.rotation.y = PI/2
	# Bow from the waist while the knees stay on the ground.
	var skirt = kneeling.get_child(0)
	skirt.scale.y = 0.44
	skirt.position.y = 0.22
	moving = group(Vector3(0,0.44,0),kneeling)
	for child in kneeling.get_children():
		if child==skirt or child==moving:
			continue
		child.reparent(moving,false)
		child.position.y -= 0.84
	for s in [-1,1]:
		piece("ball",Vector3(0.17*s,0.14,-0.19),Vector3(0.31,0.28,0.77),"28313a",Vector3.ZERO,false,kneeling)
		piece("rod",Vector3(0.31*s,0.09,-0.35),Vector3(0.21,0.59,0.21),"28313a",Vector3(PI/2,0,0),false,moving)
	fire(Vector3(-0.22,1.18,1.5),"ffb68c",2.9,5)

func aperture() -> void:
	piece("box",Vector3(0,-0.17,0),Vector3(45,0.32,40),"0e575a")
	for i in 420:
		piece("box",Vector3(rng.randf_range(-8,8),0,rng.randf_range(-9,5)),Vector3(rng.randf_range(0.13,0.65),0.012,0.021),"24676b" if i%2 else "387f77",Vector3.ZERO,true)
	waist = group(Vector3.ZERO)
	for i in 7:
		var w := 0.48-absf(i-2)*0.075
		piece("ball",Vector3(0,0.57-i*0.17,0),Vector3(w,0.31,0.31),"d3974c" if i%2 else "a26436",Vector3.ZERO,false,waist)
	for s in [-1,1]:
		piece("ball",Vector3(0.2*s,0.57,0.072),Vector3.ONE*0.152,"502f19",Vector3.ZERO,false,waist)
		var wing := group(Vector3(0.12*s,0.37,0.056),waist)
		halves.append(wing)
		piece("ball",Vector3(0,-0.76,0),Vector3(0.69,1.74,0.08),"d7eb8c90",Vector3.ZERO,true,wing)
		piece("rod",Vector3(0,-0.77,0.046),Vector3(0.023,1.56,0.023),"ffdd8c",Vector3.ZERO,true,wing)
		for i in 5:
			for side in [-1,1]:
				piece("rod",Vector3(side*0.113,-0.37-i*0.206,0.05),Vector3(0.013,0.29,0.013),"f4d889",Vector3(0,0,side*0.88),true,wing)
		for i in 3:
			piece("rod",Vector3(s*0.296,0.28-i*0.16,0),Vector3(0.028,0.41,0.028),"ac7237",Vector3(0,0,s*(1.72-i*0.55)),false,waist)
	moving = group(Vector3.ZERO)
	for i in 4:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.99+i*0.34
		torus.outer_radius = torus.inner_radius+0.024
		torus.rings = 64
		torus.ring_segments = 4
		meshes.ripple = torus
		piece("ripple",Vector3(0,0.025,0),Vector3.ONE,"8be5bb",Vector3.ZERO,true,moving)
	fire(Vector3(-0.54,2,1.32),"ffca68",3.1,5.0)

func pose(t: float) -> void:
	match kind:
		"window":
			var u := smoothstep(0.0,6.4,t)
			camera_pose(Vector3(0.48+u*0.65,1.95,5.42-u*0.86),Vector3(-0.12,1.6,-0.74),34)
			waist.rotation.y = -0.23-0.22*u
			waist.sample("Turn",clampf(t-3.1,0,1.33))
			lamp.light_energy = 1.48+0.09*sin(t*8)
		"inn":
			var u := smoothstep(0.0,5.0,t)
			camera_pose(Vector3(-0.6+u*1.23,1.87,3.99-u*0.44),Vector3(-0.18+0.33*u,0.24+0.22*u,0),37)
			waist.position.y = 1.65*(1-smoothstep(0,0.6,t))
			var f := 1-smoothstep(2.44,3.31,t)
			moving.position = Vector3(0.47+4.2*f,0.46*f,0)
		"bamboo":
			var u := smoothstep(3.9,6.62,t)
			var v := smoothstep(6.62,7.51,t)
			var w := smoothstep(8,9.52,t)
			worm.position = Vector3(-1.21,1.29,0.08).lerp(Vector3(0.32,0.68,0.02),u)+Vector3(0.56*v,0.19*sin(PI*u)+0.22*sin(PI*v),0)+Vector3(0.57,0.85,-1.79)*w
			worm.rotation.z = 0.12+sin(t*9)*(0.56 if u==1 else 0.12)
			worm.scale.y = 1.0-0.54*(sin(PI*u)+w)
			lamp.position = worm.position+Vector3(0,0.1,0.23)
			camera_pose(Vector3(-0.18+u*0.95,1.31,3.52-1.46*u+w),Vector3(-0.39+u*0.94+0.48*w,1.02-0.20*u+0.64*w+0.09*sin(PI*u),0),36)
		"roots":
			camera_pose(Vector3(0.66-t*0.11,1.24,3.25-t*0.12),Vector3(0,0.87,0),36)
			worm.position = Vector3(-0.04,0.98,0.55)
			worm.rotation.z = PI/2
			worm.scale = Vector3.ONE*maxf(0.001,1-smoothstep(0.68,1.32,t))
			for i in 2:
				halves[i].position.x = (i*2-1)*smoothstep(1.34,2.9,t)*0.72
			lamp.light_energy = 1.28-1.03*smoothstep(5.6,6.14,t)
		"wall":
			var u := smoothstep(0.0,3.15,t)
			camera_pose(Vector3(1.1-u*1.28,1.41,5.66),Vector3(0,1.17,0),39)
			moving.rotation.x = -0.83+sin(t*2.8)*0.087
			waist.rotation.z = -0.14*sin(t*1.91)
			lamp.light_energy = 0.22+u*(1.62+0.25*sin(t*12))
		"sea":
			var u := smoothstep(0.47,3.48,t)
			camera_pose(Vector3(1.85-u*1.89,2.7,5.05-u*1.12),Vector3(0,0.65+0.48*u,0),37)
			waist.position.y = 0.39+u*0.83+0.047*sin(t*2.6)
			waist.rotation.x = -0.31
			waist.scale = Vector3.ONE*(0.27+u*0.73)
			for i in 2:
				halves[i].rotation.z = (i*2-1)*(0.15+u*0.66+0.038*sin(t*4))
			moving.scale = Vector3.ONE*(0.13+smoothstep(0,4.53,t)*3.28)

