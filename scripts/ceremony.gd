extends Node3D

var scenery

# A classmate's practice profile. These are tuning values, not an NPC's biography.
const STEPS := 32
const CAP := 64
const BANK := 10.0
const STRIDE := 0.57
const ORIGIN := Vector3(-170,0,0)
const NEED := 160
const START_STONES := 5
var game
var steps := 0
var work := 0
var stones := START_STONES
var flow := 0.0
var old_work := 0
var old_sea := 0.0
var note := ""
var rng := RandomNumberGenerator.new()
var room := false
var motes: Array[MeshInstance3D] = []

func setup(owner_game, record: Dictionary) -> void:
	game = owner_game
	position = ORIGIN
	rng.seed = 53662
	steps = int(record.get("steps",0))
	work = int(record.get("work",0))
	stones = int(record.get("stones",START_STONES))
	game.essence = float(record.get("sea",0))
	game.controls.yaw = 0
	game.controls.pitch = 0.28
	game.hero.rotation.y = 0
	game.camera.environment.background_color = Color("091426")
	game.camera.environment.fog_light_color = Color("122d44")
	game.camera.environment.fog_density = 0.043
	if game.rain:
		game.rain.emitting = false
	if game.stage==game.Step.FLOWERS:
		cavern()
		game.hero.position = ORIGIN + Vector3.FORWARD*(BANK+STRIDE*steps if steps>0 else 0.0)
		scenery.cross_river(game.hero.position-position,game.elapsed,0,0)
		if steps==STEPS:
			opened(false)
	else:
		show_room()
		if game.stage==game.Step.REFINE:
			refine_page()
	refresh()

func snapshot() -> Dictionary:
	return {"steps":steps,"work":work,"stones":stones,"sea":game.essence}

func batch(mesh: Mesh, transforms: Array, colors: Array, luminous := false) -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = transforms.size()
	for i in transforms.size():
		m.set_instance_transform(i,transforms[i])
		m.set_instance_color(i,colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = m
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	if luminous:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func imported_mesh(asset: PackedScene) -> Mesh:
	var root := asset.instantiate()
	var model := root as MeshInstance3D
	if not model:
		model = root.find_children("*","MeshInstance3D",true,false)[0]
	var result := model.mesh
	root.free()
	return result

func cavern() -> void:
	game.part(self,Vector3(0,-0.2,-14),Vector3(50,0.32,68),"204449")
	var river := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(42,8)
	river.mesh = surface
	river.position = Vector3(0,0.37,-6)
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river)
	var water := ShaderMaterial.new()
	water.shader = preload("res://scripts/river.gdshader")
	water.set_shader_parameter("grain",preload("res://scripts/terrain_art.gd").grain())
	river.material_override = water
	var pieces := []
	var colors := []
	var stone := SphereMesh.new()
	stone.radial_segments = 7
	stone.rings = 3
	stone.height = 1
	for i in 470:
		var size := rng.randf_range(0.07,0.48)
		var bed := Vector3(rng.randf_range(-10,10),0,rng.randf_range(-10,-2))
		pieces.append(Transform3D(Basis.from_scale(Vector3(size,size*0.46,size*0.8)),bed))
		colors.append(Color("356685") if i%3 else Color("669bab"))
	batch(stone,pieces,colors,true)
	var grotto := MeshInstance3D.new()
	grotto.mesh = imported_mesh(preload("res://assets/RiverGrotto.glb"))
	var rock := ShaderMaterial.new()
	rock.shader = preload("res://scripts/limestone.gdshader")
	grotto.material_override = rock
	grotto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grotto)
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = imported_mesh(preload("res://assets/MoonOrchid.glb"))
	field.instance_count = 2450
	for i in field.instance_count:
		var p := Vector3(rng.randf_range(-9,9),-0.035,rng.randf_range(-36,-10.1))
		var h := rng.randf_range(0.58,1.24)
		field.set_instance_transform(i,Transform3D(Basis(Vector3.UP,i*2.4).scaled(Vector3(1,h,1)),p))
	var meadow := MultiMeshInstance3D.new()
	meadow.multimesh = field
	var orchid := ShaderMaterial.new()
	orchid.shader = preload("res://scripts/orchid.gdshader")
	meadow.material_override = orchid
	meadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(meadow)
	game.part(self,Vector3(0,9.5,-14),Vector3(44,1,65),"111e33")
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://scripts/hope.gdshader")
	var sprite := QuadMesh.new()
	sprite.size = Vector2.ONE*0.39
	for i in 16:
		var light := MeshInstance3D.new()
		light.mesh = sprite
		light.material_override = glow
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(light)
		light.hide()
		motes.append(light)
	scenery = preload("res://scripts/chapter_sets.gd").new()
	scenery.populate(self,"river")
	game.torso.hide()

func show_room() -> void:
	game.torso.show()
	room = true
	for node in get_children():
		node.hide()
		node.queue_free()
	motes.clear()
	scenery = null
	game.camera.environment.fog_density = 0.012
	game.camera.environment.fog_light_color = Color("584639")
	game.hero.position = ORIGIN
	game.controls.yaw = 0
	game.hero.rotation.y = 0
	game.controls.pitch = 0.27
	game.part(self,Vector3(0,-0.17,0),Vector3(20,0.3,24),"826053")
	for i in range(-5,6):
		game.part(self,Vector3(i*1.2,2.7,-7.2),Vector3(0.11,5.4,0.98),"ad7950")
		if abs(i)==5:
			game.part(self,Vector3(i*1.2,3,0),Vector3(0.3,7,22),"5c4138")
		elif i>=-4 and i<4:
			game.part(self,Vector3(i*1.2+0.6,1.39,-6.99),Vector3(0.68,0.046,0.65),"dee7ee",true)
			for j in range(-4,5):
				var a := j*0.29
				var bit = game.part(self,Vector3(i*1.2+0.6+sin(a)*0.24,1.7-cos(a)*0.18,-6.94),Vector3(0.089,0.081-abs(j)*0.014,0.04),"82e6ff")
				bit.rotation.z = a
				bit.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 6:
		game.part(self,Vector3(0,0.32+i*1.0,-7.2),Vector3(12,0.09,1.02),"c78f62")
	game.part(self,Vector3(0,3,-7.72),Vector3(13,7,0.12),"352431")
	game.part(self,Vector3(0,3,9),Vector3(13,7,0.2),"493130")
	game.part(self,Vector3(0,7,0),Vector3(18,0.2,24),"533f33")
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0,3,-4)
	lamp.light_color = Color("ffddaa")
	lamp.omni_range = 12
	lamp.light_energy = 2
	lamp.shadow_enabled = false
	add_child(lamp)

func refresh() -> void:
	var p: Vector3 = game.hero.position-position
	game.interact = ""
	game.beacon.visible = room and game.stage==game.Step.ROOM
	if room:
		game.goal = position+Vector3(clampf(p.x,-3,3),0,-6.6)
		game.beacon.position = game.goal+Vector3.UP*2.3
		game.objective = "靠近蛊架，查看白银盘"
		if game.hero.position.distance_to(game.goal)<2.5:
			game.interact = "选蛊"
			game.objective = "在白银盘中取一只月光蛊"
	else:
		game.goal = position+Vector3.FORWARD*(BANK+STEPS*STRIDE)
		game.objective = "涉过地下河，走入月兰花海" if -p.z<BANK else "迎着灵泉的压力继续走"

func tick(dt: float) -> void:
	var hero = game.hero
	var p: Vector3 = hero.position-position
	var axis: Vector2 = game.controls.movement()
	var dir := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,game.controls.yaw)
	var speed := 4.5
	if not room:
		if -p.z>BANK:
			speed = lerpf(3.9,1.1,clampf((-p.z-BANK)/(STEPS*STRIDE),0,1))
		elif -p.z>2:
			speed = 3.0
	hero.velocity = dir*speed
	hero.move_and_slide()
	hero.position.x = clampf(hero.position.x,position.x-4.7,position.x+4.7)
	hero.position.z = clampf(hero.position.z,-5.95 if room else -BANK-STEPS*STRIDE,1.2)
	if not dir.is_zero_approx():
		hero.rotation.y = lerp_angle(hero.rotation.y,atan2(-dir.x,-dir.z),1-exp(-16*dt))
	game.phase += dt*speed*axis.length()*PI/STRIDE
	game.legs[0].rotation.x = sin(game.phase)*0.37*axis.length()
	game.legs[1].rotation.x = -game.legs[0].rotation.x
	if room:
		game.academy.motion("Walk" if axis.length()>.05 else "Idle",dt)
	else:
		scenery.cross_river(hero.position-position,game.elapsed,hero.rotation.y,hero.velocity.length(),dt)
		var reached := floori((-hero.position.z-BANK+0.001)/STRIDE)
		if reached>steps:
			steps = reached
			if steps==STEPS:
				opened()
			elif steps%8==0:
				game.chime("step")
				game.checkpoint()
		if steps>0:
			draw_hope(hero.position-position,game.elapsed,steps+3)
	refresh()

func draw_hope(center: Vector3, time: float, count: int) -> void:
	for i in motes.size():
		var t := fposmod(time*0.74+i*0.327,1.0)
		var a := i*2.4+t*1.9
		var radius := (0.96+sin(i*4.1)*0.36)*(1.0-smoothstep(0.35,1.0,t))
		motes[i].visible = i<count
		motes[i].position = center+Vector3(cos(a)*radius,0.32+sin(t*PI)*0.64+t*0.6,sin(a)*radius)

func opened(write := true) -> void:
	game.essence = CAP
	game.chime("parry")
	game.controls.menu("opened","开窍", "",["七日后  ·  前往学堂蛊室"])
	if write:
		game.checkpoint()

func choose(page: String, i: int) -> void:
	match page:
		"opened":
			game.controls.close_menu()
			game.stage = game.Step.ROOM
			show_room()
			refresh()
			game.checkpoint()
		"select_moon":
			if i==1:
				game.controls.close_menu()
				return
			game.main = "moon"
			game.inventory.moon = {"level":1,"fed":false}
			game.stage = game.Step.REFINE
			refine_page()
			game.checkpoint()
		"refine":
			if flow>0:
				return
			if work==NEED:
				game.end_ceremony()
				return
			turn(i)

func refine_page() -> void:
	var options := ["灌注真元","静坐调息","汲取元石"] if work<NEED else ["炼化完成  ·  前往客栈"]
	game.controls.menu("refine","炼化月光蛊","",options)

func turn(i: int) -> void:
	old_work = work
	old_sea = game.essence
	var missing := CAP-int(old_sea)
	if i==0:
		if old_sea<1:
			note = "真元已尽，先调息或汲取元石。"
			return
		var spend := mini(int(old_sea),NEED-work)
		game.essence -= spend
		work += spend
		note = "灌注 %d 份青铜真元，绿意从月牙两端向中心延伸。" % spend
	else:
		if missing==0:
			note = "元海已满，可以灌注真元。"
			return
		if i==2 and stones<=3:
			note = "留三块元石供后续喂养和商队练习，请静坐调息。"
			return
		if i==2:
			stones -= 1
		# Compressed turns. Resting costs more of the infused progress than using a stone.
		var loss := mini(work,ceili(missing*(0.0625 if i==2 else 0.75)))
		work -= loss
		game.essence = CAP
		note = "%s，真元恢复。月光蛊反抗，驱散了 %d 份真元。" % ["汲取一块元石" if i==2 else "静坐调息",loss]
	flow = 0.7
	game.chime("step" if work<NEED else "parry")
	refine_page()
	game.checkpoint()
