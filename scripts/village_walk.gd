extends "res://scripts/mountain_scenery.gd"

# Same axis as the ceremony set. The pupil stays on the near side of the crowd.
const ACTOR := preload("res://scripts/academy_actor.gd")
const START := 54.
const END := 12.35
const ARRIVAL := 15.5
const STOPS := [START,44.,28.,ARRIVAL]
const DOOR := 50.
var pupil := ACTOR.new("player")
var lens: Camera3D
var shower: GPUParticles3D
var time := 0.
var companions := []
var last_stop := 0

func populate(view: Camera3D, rain, stop: int) -> void:
	lens = view
	last_stop = stop
	rng.seed = 725
	prepare_meshes()
	for shape in ["rod","peak","bell"]:
		meshes[shape].radial_segments = 5
	meshes.ball.radial_segments = 8
	meshes.ball.rings = 4
	piece("box",Vector3(0,-.26,40),Vector3(61,.48,35),"485046")
	for i in 52:
		for j in range(-3,4):
			piece("slate",Vector3(j*.78,.003,13+i*.72),Vector3(.756,.053,.70),
				["777d79","8e8778","737670","858377"][rng.randi_range(0,3)])
	for s in [-1,1]:
		for i in 4:
			var home := preload("res://assets/GuYue_Bamboo.glb").instantiate()
			add_child(home)
			var z := 22.+i*8.
			home.position = Vector3(9.6*s,0,z)
			home.rotation.y = -s*PI/2
			for part in home.find_children("*","MeshInstance3D",true,false):
				part.lod_bias = .38
			lantern(Vector3(4.82*s,2.94,z+1.24))
			for j in 6:
				bamboo(s*rng.randf_range(4.5,7.1),z+rng.randf_range(3.2,4.7))
		for j in 21:
			bamboo(s*rng.randf_range(9.5,15.),rng.randf_range(7.,50.))
		stall(s,31. if s==1 else 35.)
		for j in 41:
			var z := 20.75+j*.65
			piece("slate",Vector3(s*2.85,.02,z),Vector3(.22,.18,.63),"555955")
			if absf(z-(31. if s==1 else 35.))<2.1:
				continue
			if absf(fposmod(z-22.+4.,8.)-4.)>1.8:
				piece("crag",Vector3(s*4.47,.1,z),Vector3(1.51,.77,1.34),"475955",Vector3(0,z,.12))
				piece("ball",Vector3(s*4.62,.43,z),Vector3(1.8,rng.randf_range(.49,1.09),1.24),"264335")
		for j in 8:
			piece("slate",Vector3(s*3.55,.02,19+j*3.97),Vector3(1.15,.06,1.03),"586052")
		for i in range(6):
			# Low stone edging at the square, leaving the middle open.
			piece("slate",Vector3(s*3.35,.24,14+i*1.3),Vector3(.58,.52,1.26),"585c50")
			piece("ball",Vector3(s*4.1,.38,14+i*1.3),Vector3(1.87,1.07,2),"416043")
	bedroom()
	bake()
	specks(Vector3(0,2,27),Vector3(5,2,11),38,"ffdc9a",.075)
	add_child(pupil)
	pupil.position = Vector3(0,0,STOPS[stop])
	time = (START-pupil.position.z)/4.55
	for role in ["chen","mo"]:
		var actor := ACTOR.new(role)
		add_child(actor)
		actor.body.lod_bias = .4
		companions.append(actor)
	if rain:
		shower = rain.duplicate()
		add_child(shower)
		shower.amount = 92
		shower.local_coords = false
		shower.emitting = true
	update_walk(0.,Vector2.ZERO)

func bedroom() -> void:
	for i in 21:
		piece("timber",Vector3(0,1.16,DOOR+i*.43),Vector3(9,.12,.423),"57362a" if i%2 else "633e2c")
	for i in 8:
		piece("timber",Vector3(0,1.14-i*.15,DOOR-.41-i*.41),Vector3(4.55,.16,.41),"684631")
	for s in [-1,1]:
		piece("timber",Vector3(3.12*s,3.03,DOOR),Vector3(2.74,3.72,.19),"392622")
		piece("timber",Vector3(4.4*s,3.,54),Vector3(.19,4,8),"412b20")
		piece("timber",Vector3(1.72*s,3.,DOOR),Vector3(.23,3.84,.42),"804932")
		piece("box",Vector3(3.16*s,3.18,DOOR+.11),Vector3(1.98,2.2,.05),"e39d55",Vector3.ZERO,true)
		for i in 9:
			piece("timber",Vector3(s*(2.19+i*.24),3.18,DOOR+.17),Vector3(.065,2.29,.09),"462a20")
		for i in 6:
			piece("timber",Vector3(s*3.16,2.11+i*.43,DOOR+.18),Vector3(2.05,.074,.1),"462a20")
		lantern(Vector3(1.96*s,3.61,DOOR+.62))
		light_at(Vector3(s*2.1,3.15,51.5),"ffb169",1.87,4.76)
		for i in 5:
			piece("timber",Vector3(s*2.2,1.68-i*.30,DOOR-.82*i),Vector3(.12,1.14,.12),BEAM)
		piece("timber",Vector3(s*2.2,1.65,DOOR-1.57),Vector3(.16,.17,3.85),TRIM,Vector3(-.35,0,0))
	piece("timber",Vector3(0,5.04,54),Vector3(9,.22,8.5),BEAM)
	piece("timber",Vector3(0,4.82,DOOR),Vector3(9.18,.35,.45),BEAM)
	piece("timber",Vector3(-3,1.56,54.1),Vector3(1.84,.67,3.8),BEAM)
	piece("timber",Vector3(-3,1.92,54.1),Vector3(1.78,.13,3.6),"42716b")
	piece("timber",Vector3(-3,2.04,52.85),Vector3(1.23,.19,.46),"c4ab77")
	for x in [2.65,3.55]:
		for z in [52.75,54.87]:
			piece("timber",Vector3(x,1.7,z),Vector3(.13,.94,.13),BEAM)
		piece("timber",Vector3(x,2.04,53.8),Vector3(.105,.24,2.32),"753e24")
		piece("timber",Vector3(x,1.43,53.8),Vector3(.096,.1,2.32),TRIM)
	for s in [-1,1]:
		for z in [51.4,53.8,56.2]:
			piece("timber",Vector3(4.25*s,3.,z),Vector3(.22,3.8,.19),BEAM)
		for y in [1.45,2.68,4.29]:
			piece("timber",Vector3(4.3*s,y,54),Vector3(.18,.15,8.1),TRIM)
		piece("timber",Vector3(-3.+s*.85,1.99,54.1),Vector3(.13,.48,3.91),BEAM)
	for z in [52.17,56.05]:
		piece("timber",Vector3(-3.,2.11,z),Vector3(1.84,.68,.14),BEAM)
		piece("timber",Vector3(-3.,2.47,z),Vector3(1.94,.08,.21),TRIM)
	for j in 6:
		piece("timber",Vector3(-3.5,2.13,53.2+j*.32),Vector3(.58,.22,.31),"2d514f")
	piece("vase",Vector3(3.32,2.46,53.13),Vector3(.37,.41,.37),"295856")
	piece("rod",Vector3(3.32,2.68,53.13),Vector3(.28,.09,.28),TRIM)
	piece("timber",Vector3(3.1,2.2,53.8),Vector3(1.35,.1,2.66),TRIM)

func ready_at_hall() -> bool:
	return pupil.position.z<=ARRIVAL

func milestone() -> int:
	var z := pupil.position.z
	return 3 if ready_at_hall() else (2 if z<=STOPS[2] else (1 if z<=STOPS[1] else 0))

func update_walk(dt: float, axis: Vector2) -> void:
	time += dt
	var p := pupil.position
	var speed := lerpf(4.55,2.73,smoothstep(45.,50.,p.z))
	if axis.length()<.12:
		axis = Vector2.ZERO
	p.z = clampf(p.z+speed*dt*axis.y,END,START+.4)
	var width := 1.28+1.09*(1.-smoothstep(43.,48.,p.z))
	p.x = clampf(p.x+axis.x*dt*speed,-width,width)
	p.y = .065+1.18*clampf((p.z-46.52)/3.28,0.,1.)
	var delta := p-pupil.position
	var moving := delta.length_squared()>.000001
	if moving:
		pupil.rotation.y = lerp_angle(pupil.rotation.y,atan2(-delta.x,-delta.z),minf(1.,dt*13.))
	pupil.position = p
	pupil.motion(("Run" if speed*axis.length()>3.2 else "Walk") if moving else "Idle",dt)
	for i in companions.size():
		var actor = companions[i]
		var z := maxf(11.7,43.-time*1.86+i*1.31)
		actor.position = Vector3((-1. if i==0 else 1.)*(1.45+smoothstep(0,6,18.-z)*1.53),.04,z)
		actor.visible = z<p.z+2.45
		if actor.visible:
			actor.motion("Walk" if z>11.7 else "Idle",dt)
	var out := 1.-smoothstep(43.,51.,p.z)
	var square := 1.-smoothstep(14.,28.,p.z)
	var view := Vector3(p.x*.71,p.y+2.19+out*.67+square*.91,p.z+3.7+out*1.38)
	lens.global_position = global_position+view
	lens.look_at(global_position+Vector3(p.x*.64,p.y+1.11+out*.45+square*1.01,p.z-1.55))
	lens.fov = 57.+out*5.
	var clearing := 1.-smoothstep(27.,49.,p.z)
	var mist := lens.environment
	mist.ambient_light_energy = lerpf(.32,.62,clearing)
	mist.ambient_light_color = Color("8aadc7").lerp(Color("d8d9dd"),clearing)
	mist.fog_density = lerpf(.014,.005,clearing)
	mist.fog_light_color = Color("a6beca").lerp(Color("eed5b5"),clearing)
	mist.fog_sky_affect = lerpf(.63,.16,clearing)
	if shower:
		shower.position = Vector3(p.x,7.3,p.z-4.)
		shower.emitting = p.z<49. and p.z>33.

func draw_route(ui, paused: bool) -> void:
	var z := pupil.position.z
	var place := "卧房" if z>49. else ("竹楼长街" if z>22. else "家主阁前")
	var goal := "走出卧房" if z>49. else ("随同届少年集合" if z>22. else "走到队伍后方")
	var r := Rect2(38,28,356,93)
	ui.panel(r,Color("091b23cc"))
	ui.label("古月山寨   ·   "+place,r.position+Vector2(23,35),25,ui.GOLD)
	ui.label(goal if not ready_at_hall() else "已到达广场",r.position+Vector2(23,70),21,ui.WHITE)
	ui.meter(Vector2(39,119),354,(START-z)/(START-ARRIVAL),ui.GOLD)
	if paused:
		ui.draw_rect(Rect2(0,134,ui.size.x,ui.size.y-134),Color("06111985"))
		ui.label("已暂停   ·   点击继续",ui.size*.5,28,ui.WHITE,true)
		return
	ui.draw_stick()
	if ready_at_hall():
		var button := join_rect(ui)
		ui.panel(button,Color("183c3afa"),ui.GOLD)
		ui.label("入列" if ui.touch else "E   入列",button.get_center()+Vector2(0,10),29,ui.GOLD,true)
	elif z>45.:
		ui.label("向上推摇杆前进" if ui.touch else "WASD 或方向键移动",Vector2(ui.size.x*.5,ui.size.y-63),23,ui.WHITE,true)

func join_rect(ui) -> Rect2:
	return Rect2(ui.size.x-259,ui.size.y-177,202,91)

