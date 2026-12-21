extends "res://scripts/scenery_batch.gd"

const ACTOR := preload("res://scripts/academy_actor.gd")
var rng := RandomNumberGenerator.new()
var ripples: Array[Node3D] = []
var echoes: Array[Node3D] = []
var bounce: OmniLight3D
var elder: ACTOR
var leader: ACTOR
var student: ACTOR
var pupil: ACTOR
var rescuer: ACTOR
var spray: MultiMeshInstance3D
var swarm: Node3D
var blade: Node3D
var targets: Array[Node3D] = []
var demo: Node3D

func populate(parent: Node3D, location: String) -> void:
	parent.add_child(self)
	rng.seed = 921
	prepare_meshes()
	for shape in ["bell","peak","rod"]:
		meshes[shape].radial_segments = 6
	meshes.ball.radial_segments = 8
	meshes.ball.rings = 4
	match location:
		"river": river()
		"court": court(parent)
		"forest": stone_forest()
		"cave": tunnel()
		"king": nest()
	bake()

func lamp(p: Vector3, tint: String, energy: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	add_child(light)
	light.position = p
	light.light_color = Color(tint)
	light.light_energy = energy
	light.omni_range = radius
	return light

func rings(tint: String, count: int) -> Array[Node3D]:
	var result: Array[Node3D] = []
	var torus := TorusMesh.new()
	torus.inner_radius = 0.976
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 4
	for i in count:
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.material_override = material(tint,true)
		add_child(ring)
		ring.visible = false
		result.append(ring)
	return result

func river() -> void:
	specks(Vector3(0,1.53,-24),Vector3(8.,1.3,12.8),210,"b3edfb",.31)
	var places := []
	for side in [-1,1]:
		for j in 54:
			var p := Vector3(side*rng.randf_range(7.85,10.6),0,rng.randf_range(-36.,2.))
			var h := rng.randf_range(.92,5.2)
			piece("crag",p+Vector3.UP*h*.29,Vector3(2.2,h,2.8),"294551",Vector3(.12,j,.18*side))
			piece("crag",p+Vector3.UP*(8.8-h*.43),Vector3(1.65,h*1.55,1.45),"315268",Vector3(PI,j,.07*side))
			if j%9==0:
				lamp(p+Vector3(-side,.9,0),"64d5e1",2.64,4.6)
		for i in 12:
			places.append([Vector3(side*(2.8+i%4*0.97),0,-1.37+i/4*0.97),side*.47+PI])
		for bank in [-9.95,-2.05]:
			for i in 32:
				var p := Vector3(side*rng.randf_range(1.74,8.2),0.12,bank+rng.randf_range(-0.28,0.28))
				var size := rng.randf_range(0.47,1.08)
				piece("ball",p,Vector3(size,size*.78,size*.86),"426078" if i%3 else "2f5069")
		lamp(Vector3(side*3.8,2,-6),"4acbff",2.4,7)
		lamp(Vector3(side*3,3,-1),"ffc987",1.8,5.6)
	elder = ACTOR.new("elder")
	add_child(elder)
	elder.position = Vector3(-1.67,0,-1.58)
	elder.rotation.y = -.42
	leader = ACTOR.new("leader")
	add_child(leader)
	leader.position = Vector3(1.78,0,-1.44)
	leader.rotation.y = .38
	for side in [-1,1]:
		lamp(Vector3(side*3.1,2.6,-0.5),"95d5ff",1.7,5.8)
	ACTOR.crowd(self,places)
	student = ACTOR.new("player")
	add_child(student)
	rescuer = ACTOR.new()
	add_child(rescuer)
	rescuer.hide()
	pupil = ACTOR.new()
	add_child(pupil)
	var light := OmniLight3D.new()
	pupil.add_child(light)
	light.position = Vector3(.67,2.22,-1.38)
	light.light_color = Color("ffe8c6")
	light.light_energy = 4.2
	light.omni_range = 4.3
	pupil.hide()
	bounce = lamp(Vector3.ZERO,"a8dfff",3.,4.5)
	ripples = rings("82dded",3)
	spray = MultiMeshInstance3D.new()
	spray.multimesh = MultiMesh.new()
	spray.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	spray.multimesh.mesh = meshes.ball
	spray.multimesh.instance_count = 34
	spray.material_override = material("a8eafa",true)
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)
	spray.hide()

func splash_at(age: float) -> void:
	spray.visible = age>.56 and age<1.72
	if not spray.visible:
		return
	for i in spray.multimesh.instance_count:
		var t := clampf((age-.56-(i%4)*.056)/(.62+.076*(i%5)),0,1)
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var p := Vector3(.2,.38,-3.7)+d*(.14+t*1.19)+Vector3.UP*4*t*(1-t)*(.36+.14*(i%5))
		var size := Vector3(.07,.147,.07)*maxf(.001,sin(PI*t))
		spray.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(size),p))

func cross_river(p: Vector3, t: float, yaw: float, speed: float, dt := 0.0) -> void:
	student.position = p
	student.rotation.y = yaw
	var clip := "Idle"
	if speed>.05:
		clip = "Resist" if p.z<-10 else ("Wade" if p.z<-2 else "Walk")
	student.motion(clip,dt,clampf(speed*.57,.82,1.95) if clip!="Idle" else 1.)
	var hope := smoothstep(9.6,16.,-p.z)
	bounce.position = p+Vector3(1.1,2.15,1.4)
	bounce.light_color = Color("81dfff").lerp(Color("ffe5a0"),hope)
	bounce.light_energy = 3.+hope*(1.2+.32*sin(t*3.))
	for i in ripples.size():
		var ring := ripples[i]
		var u := fposmod(t*0.77+i/3.0,1.0)
		ring.visible = p.z<-2 and p.z>-10
		ring.position = Vector3(p.x,0.394,p.z)
		ring.scale = Vector3(1,0.28,1)*(0.18+1.01*u)

func court(zone) -> void:
	bounce = lamp(Vector3.ZERO,"98eaff",2.,4.6)
	specks(Vector3(0,2.81,-26.),Vector3(13.,2.4,17.),110,"f8e5b1",.18)
	var places := []
	# Bamboo-leaf canopy and the layered eaves beyond the practice targets.
	for side in [-1,1]:
		for j in 18:
			var stem := Vector3(15.7*side,4.4,-9.-j*2.2)
			for k in 14:
				var p := stem+Vector3(rng.randf_range(-2.,2.),rng.randf_range(-.4,1.5),rng.randf_range(-1.8,1.8))
				var yaw := rng.randf_range(-PI,PI)
				for b in 4:
					piece("ball",p+Vector3(0,-b*.07,.22*b).rotated(Vector3.UP,yaw),Vector3(.27,.09,1.18),["264a38","668340","426743"][k%3],Vector3(.3,yaw+.41*sin(b*3.),.42))
		for j in 12:
			var h := rng.randf_range(12.,30.)+absf(5-j)*1.3
			piece("crag",Vector3(side*(j*7.+4.),1,-78.-j*1.33),Vector3(22,h,24),"416866",Vector3(0,j,0))
		for j in 4:
			var home := preload("res://assets/GuYue_Bamboo.glb").instantiate()
			add_child(home)
			home.position = Vector3(side*(6.2+j*9.3),0,-66.+(j%2)*2.5)
		for j in 3:
			var flag := Vector3(side*11.18,3.,-18.91-j*8)
			for s in [-1,1]:
				piece("box",flag+Vector3(s*.61,0,0),Vector3(.045,1.8,.035),"d6a258")
				piece("box",flag+Vector3(0,s*.81,0),Vector3(1.29,.04,.04),"d6a258")
			piece("rod",flag,Vector3(.68,.04,.68),"dbac65",Vector3(PI/2,0,0))
			piece("rod",flag+Vector3(.122,.045,.026),Vector3(.57,.04,.57),"903629",Vector3(PI/2,0,0))
	for i in 3:
		var y := 3.15+2.43*i
		var w := 22.-4*i
		piece("box",Vector3(0,y-1.31,-66.),Vector3(w,2.71,5.),"7b4836")
		for j in 13:
			var x := (j-6)*w/13.
			piece("box",Vector3(x,y-1.25,-63.44),Vector3(w/16.,1.62,.18),"bc8654")
			piece("rod",Vector3(x-w/27.,y-1.35,-63.1),Vector3(.21,2.76,.21),"923832")
		for j in range(-18,19):
			var u := j/18.
			piece("box",Vector3(u*(w*.5+1.3),y+.84*pow(u,6.),-65.),Vector3(w/28.,.32,8.),"29393d",Vector3(0,0,.39*pow(u,5.)))
			piece("box",Vector3(u*(w*.5+1.3),y-.22+.84*pow(u,6.),-61.06),Vector3(w/28.,.085,.14),"bd8353")
	for x in range(-7,8):
		for j in 17:
			piece("slate",Vector3(x*1.96,0.016,-11-j*1.94),Vector3(1.96,0.022,1.94),["9b9482","928e7f","948d79"][rng.randi_range(0,2)])
	for side in [-1,1]:
		for i in 177:
			var z := -7-i*0.22
			var p := Vector3(side*15.6,0,z)
			var h := rng.randf_range(4.75,5.68)
			piece("rod",p+Vector3.UP*h/2,Vector3(0.26,h,0.26),"54794a" if i%3 else "416944")
			for y in [0.76,2.56,4.21]:
				piece("rod",p+Vector3.UP*(y+sin(i)*0.08),Vector3(0.29,0.092,0.29),"879d5a")
			if i%6==0:
				for k in 6:
					var bud := p+Vector3(-side*0.34,0.12+k*0.28,sin(k)*0.32)
					piece("ball",bud,Vector3(0.48,0.62,0.51),"53733e")
					piece("ball",bud-Vector3.RIGHT*side*0.26,Vector3.ONE*0.146,"f59694")
		for j in 9:
			places.append([Vector3(side*11.25,0,-20-j*1.96),-side*PI/2])
		for z in [-17,-26,-35]:
			var p := Vector3(13.42*side,0,z)
			piece("rod",p+Vector3.UP,Vector3(0.41,2,0.41),"885635")
			for h in [0.85,1.45]:
				piece("box",p+Vector3.UP*h,Vector3(1.21,0.11,0.14),"ae7850")
	ACTOR.crowd(self,places)
	# All six dummies are present. The original combat target replaces the active one.
	for id in ["A","B","C","D","E","F"]:
		var dummy := Node3D.new()
		dummy.position = zone.mark(id)
		add_child(dummy)
		targets.append(dummy)
		piece("rod",Vector3.UP*0.9,Vector3(0.17,1.8,0.17),"684431",Vector3.ZERO,false,dummy)
		piece("bell",Vector3.UP*1.02,Vector3(0.71,0.91,0.49),"bd8c4a",Vector3.ZERO,false,dummy)
		piece("box",Vector3.UP*1.31,Vector3(1.43,0.17,0.17),"9b6835",Vector3.ZERO,false,dummy)
		piece("ball",Vector3.UP*1.69,Vector3.ONE*0.47,"d5ae61",Vector3.ZERO,false,dummy)
		for h in [0.82,1.14]:
			piece("rod",Vector3.UP*h,Vector3(0.71,0.068,0.5),"754633",Vector3.ZERO,false,dummy)
	elder = ACTOR.new("elder")
	add_child(elder)
	elder.position = zone.mark("Tutor")+Vector3.LEFT*1.2
	demo = targets[0].duplicate()
	add_child(demo)
	demo.position = zone.mark("Tutor")+Vector3(-1.2,0,-10)
	blade = Node3D.new()
	add_child(blade)
	for j in range(-6,7):
		piece("ball",Vector3(j*0.082,0,j*j*0.008),Vector3(0.15,0.115,0.22-abs(j)*0.024),"75efff",Vector3.ZERO,true,blade)
	blade.hide()

func practice(task: String, hit: int, t: float) -> void:
	for i in targets.size():
		targets[i].visible = task!="trial" or i!=hit
		targets[i].rotation.x = -0.34 if task=="trial" and i<hit else 0.0
	var u := fposmod(t,3.5)
	demo.visible = task=="tuition"
	demo.rotation.x = -0.31*sin(clampf((u-1.24)*5,0,PI))
	if demo.visible:
		elder.sample("Moon",minf(.49,u*.41))
	else:
		elder.sample("Idle",fposmod(t,3.))
	blade.visible = demo.visible and u<1.24
	bounce.visible = blade.visible
	if blade.visible:
		blade.position = (demo.position+Vector3(0,1.37,10)).lerp(demo.position+Vector3.UP*1.2,u/1.24)
		bounce.position = blade.position+Vector3.UP*.5

func stone_forest() -> void:
	for side in [-1,1]:
		specks(Vector3(7.69*side,1.69,-1.),Vector3(1.36,1.57,6.4),29,"fbb474",.39)
	for i in 42:
		var angle := TAU*i/42.0
		var p := Vector3(cos(angle),0,sin(angle))*rng.randf_range(9.5,11.6)
		if p.z>5.9 and absf(p.x)<7:
			continue
		var h := rng.randf_range(4.3,9.6)
		piece("crag",p+Vector3.UP*(h/2+.44),Vector3(2.35,h,2.45),"87434a",Vector3(PI,i,.09))
		for j in 4:
			var q := p+Vector3(cos(j*1.57),0,sin(j*1.57))*0.81
			piece("peak",q+Vector3.UP*2.61,Vector3(0.68,4.26,0.73),"863d45",Vector3(PI,i,0.08))
			piece("ball",q,Vector3(1.35,1.44,1.32),"443440")
	for side in [-1,1]:
		lamp(Vector3(side*6.4,2,-5.3),"ff5737",3.4,6.5)
		for j in 42:
			var p := Vector3(side*rng.randf_range(7.46,8.35),0,rng.randf_range(-8,8))
			piece("crag",p,Vector3(.97,.86,1.02),"a66057",Vector3(0,j,.33))
	scree(7.2,7.2,"984e50")
	bounce = lamp(Vector3(-2.3,4.3,.6),"91d1e2",3.2,8.)

func tunnel() -> void:
	for side in [-1,1]:
		for i in 54:
			var z := -20-i*0.72
			if absf(z+55)<2.25:
				continue
			var p := Vector3(side*2.44,0,z)
			piece("crag",p,Vector3(1.4,rng.randf_range(0.86,3.36),1.44),"46313a",Vector3(0,i,0.14*side))
			if z<-22 and z>-32:
				piece("vase",p+Vector3.UP*3,Vector3(1.09,5.34,1.16),"853e46")
		piece("box",Vector3(side*2.11,1.64,-41),Vector3(0.49,3.38,0.81),"52434a")
		lamp(Vector3(side*1.84,2,-38.8),"ffb561",1.61,4.1)
		lamp(Vector3(side*1.92,1.86,-26),"ff604d",2.53,5)
	for i in 42:
		var p := Vector3(-1.4,0.052,-39)+Vector3(rng.randf_range(-0.66,0.66),0,rng.randf_range(-0.59,0.59))
		piece("ball",p,Vector3(0.14,0.065,0.11),"55362a")
	piece("box",Vector3(0,3.29,-41),Vector3(4.99,0.38,0.92),"493843")
	lamp(Vector3(-8,2.1,-69.87),"71dffa",3.14,5)
	echoes = rings("ffdb8b",3)
	swarm = Node3D.new()
	add_child(swarm)
	for i in 15:
		var x := rng.randf_range(-1.75,1.75)
		var z := rng.randf_range(-3,0)
		for j in 4:
			piece("ball",Vector3(x,0.09,z+j*0.09),Vector3(0.16,0.095,0.12),"8f5733",Vector3.ZERO,false,swarm)
			piece("box",Vector3(x,0.067,z+j*0.09),Vector3(0.29,0.036,0.035),"c99353",Vector3.ZERO,false,swarm)
	swarm.hide()

func listen(cave) -> void:
	var probing: bool = cave.point==cave.Point.PROBE
	swarm.visible = probing
	swarm.position = Vector3(0.18*sin(cave.time*3),0,-44.16+0.58*sin(cave.time*2))
	for i in echoes.size():
		var ring := echoes[i]
		ring.visible = cave.listening>0
		var t := fposmod(cave.time*0.95+i/3.0,1.0)
		ring.position = cave.avatar.position+Vector3.UP*0.105
		ring.scale = Vector3(1,0.25,1)*(0.17+1.61*t)

func nest() -> void:
	specks(Vector3(0,2.5,-1.69),Vector3(6.6,2.2,6.6),57,"f6bd65",.34)
	for side in [-1,1]:
		for i in 72:
			var k := float(i%3)
			var p := Vector3(side*(8.6+k*2.95),1.+k*.57,rng.randf_range(-13.,12.))
			piece("crag",p,Vector3(5.,rng.randf_range(3.,7.),4.4),"382c36" if k<1. else "211f2b",Vector3(.2,i,side*.15))
		for j in 21:
			var p := Vector3(side*rng.randf_range(5.55,6.81),.52,rng.randf_range(-8.,7.))
			for i in 3:
				piece("crag",p+Vector3(.086*i,.17*i,.14*i),Vector3(.14,.79,.25),"cb904a" if i==1 else "77512f",Vector3(-.28,j,side*(.15+.23*i)))
		for i in 55:
			var z := rng.randf_range(-8.7,8.1)
			var p := Vector3(side*rng.randf_range(5.55,7.1),0,z)
			piece("crag",p,Vector3(1.6,rng.randf_range(1.64,5.9),1.75),"594140",Vector3(0,i,side*0.15))
			if i%3==0:
				piece("ball",p-Vector3.RIGHT*side*0.26+Vector3.UP*0.62,Vector3(1.12,0.73,0.92),"8a5d3a")
		lamp(Vector3(side*4.85,2.4,-4.41),"f49e43",2.3,5.6)
	scree(5.2,7.44,"97623e")
	lamp(Vector3(-2.8,4.2,1.),"89cadb",1.52,8.)

func scree(w: float, d: float, tint: String) -> void:
	for side in [-1,1]:
		for j in 120:
			var p := Vector3(w*side,0,rng.randf_range(-d,d))
			var offset := Vector3(side,0,0)
			if j%2:
				p = Vector3(rng.randf_range(-w,w),0,d*side)
				offset = Vector3(0,0,side)
				if side>0 and absf(p.x)<1.75:
					continue
			var s := rng.randf_range(.05,1.1)
			var q := p+offset*(s*.63-rng.randf_range(.0,.84))
			piece("crag",q,Vector3(s,.18+s*s*.65,s*1.37),tint if j%3==0 else "584451",Vector3(.24,j,.31))
			if j%4==0:
				piece("crag",p-offset*1.1,Vector3(.18,.087,.29),tint,Vector3(0,j,.18))

