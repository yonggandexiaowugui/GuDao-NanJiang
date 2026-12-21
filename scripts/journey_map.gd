extends Node3D

var scenery

const DATA := preload("res://scripts/journey_data.gd")
const GROUND := ["9e9b88","64877b","829975","8e7766","736883","ad8741"]
const ROAD := ["e1c28f","9ebda6","c1b383","c49770","aa98a4","d5ab52"]
const SKY := ["aec6d1","91b6ac","ead5b9","ae837f","494256","90bfcb"]
var game
var area := -1
var layout: Node3D
var labels: Array[Label3D] = []
var rocks: Array[Vector3] = []
var raft: Node3D
var props := {}
var paths := []
var wall := StaticBody3D.new()
var materials := {}
var cube := BoxMesh.new()

func block(p: Vector3, dims: Vector3, color: String, solid := false, parent: Node3D = self) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = cube
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		materials[color] = mat
	item.material_override = materials[color]
	parent.add_child(item)
	item.position = p
	item.scale = dims
	if solid:
		var col := CollisionShape3D.new()
		col.shape = BoxShape3D.new()
		col.shape.size = dims
		col.position = p
		wall.add_child(col)
	return item

func path(a: Vector3,b: Vector3,width: float,shade: String) -> void:
	var d := b-a
	if area!=5:
		paths.append([a,b])
	var strip := block((a+b)*0.5+Vector3.UP*(0.008+paths.size()*0.004),Vector3(width,0.012,d.length()),shade)
	strip.rotation.y = atan2(d.x,d.z)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func mark(id: String) -> Vector3:
	return layout.get_node(id).position

func caption(pos: Vector3, value: String) -> void:
	var label := Label3D.new()
	label.text = value
	label.font_size = 36
	label.outline_size = 11
	label.pixel_size = 0.011
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = pos
	add_child(label)
	labels.append(label)

func person(pos: Vector3, cloth: String) -> Node3D:
	var actor := Node3D.new()
	add_child(actor)
	actor.position = pos
	for x in [-0.15,0.15]:
		block(Vector3(x,0.36,0),Vector3(0.23,0.72,0.24),"252f3e",false,actor)
	block(Vector3.UP*1.02,Vector3(0.67,0.85,0.48),cloth,false,actor)
	block(Vector3.UP*0.92,Vector3(0.71,0.1,0.52),"efd092",false,actor)
	block(Vector3.UP*1.63,Vector3(0.4,0.41,0.4),"d8ae88",false,actor)
	block(Vector3.UP*1.87,Vector3(0.48,0.18,0.5),"293644",false,actor)
	return actor

func arch(x: float,z: float,span: float, tint: String) -> void:
	for side in [-1,1]:
		var base := Vector3(x+side*span*0.5,0,z)
		block(base+Vector3.UP*2.5,Vector3(0.62,5,0.62),tint,true)
		block(base+Vector3.UP*0.34,Vector3(1.05,0.7,1.05),"635c56")
		block(base+Vector3(-side*0.74,3.95,0),Vector3(0.55,0.82,0.55),"fba052")
	block(Vector3(x,4.95,z),Vector3(span+2,0.64,1.1),tint)
	block(Vector3(x,5.42,z),Vector3(span+3.2,0.44,1.86),"344550")

func house(x: float,z: float,tint: String) -> void:
	block(Vector3(x,2.1,z),Vector3(6,4.2,6),tint,true)
	block(Vector3(x,4.4,z),Vector3(7.4,0.54,7.4),"3f4d58")
	block(Vector3(x,4.95,z),Vector3(5.5,0.52,5.5),"536170")
	block(Vector3(x-signf(x)*3.05,1.4,z),Vector3(0.18,2.8,1.8),"523f38")

func setup(level, index: int) -> void:
	game = level
	area = index
	add_child(wall)
	layout = DATA.MAPS[index].instantiate()
	add_child(layout)
	var env: Environment = game.camera.environment
	env.fog_light_color = Color(SKY[area])
	env.background_color = env.fog_light_color
	env.fog_density = .0085 if area==0 else (0.015 if area!=4 else 0.016)
	env.ambient_light_color = Color("c8d3db") if area!=4 else Color("b1a0c7")
	env.ambient_light_energy = 0.60 if area!=4 else 0.70
	if area==0:
		env.fog_light_color = Color("f0d4a6")
		env.ambient_light_color = Color("ffe4bd")
		env.ambient_light_energy = .52
	block(Vector3(0,-0.26,-28),Vector3(50,0.52,70),GROUND[area],true)
	for s in [-1,1]:
		block(Vector3(s*24.6,2,-28),Vector3(1.2,4,70),"495761",true)
		block(Vector3(0,1.4,-28+s*34.5),Vector3(50,2.8,1),"495761",true)
		if area in [0,3]:
			for i in 5:
				house(s*20,-6-i*11,"c4b6a1" if area==0 else "a28779")
		else:
			for i in 13:
				var h := 3.0+(i*7+3*area)%6
				var x: float = s*(19+i%3)
				var z := 2-i*5
				if area in [1,2]:
					block(Vector3(x,h*0.5,z),Vector3(0.55,h,0.55),"385851",true)
					block(Vector3(x,h,z),Vector3(4.2,2,3.7),"467761" if i%2==0 else "62916b").rotation.y = i
				else:
					block(Vector3(x,h*0.5,z),Vector3(7,h,5.5),"51485d" if area==4 else "567164",true)
	if area!=5:
		path(Vector3.ZERO,Vector3.FORWARD*59,3.3,ROAD[area])
	match area:
		0:
			scenery = preload("res://scripts/chapter_sets.gd").new()
			scenery.populate(self,"court")
			arch(0,-14,14,"974639")
			arch(0,-58,10,"974639")
			for s in [-1,1]:
				block(Vector3(s*10,0.025,-27),Vector3(0.17,0.03,23),"eac079")
				for j in 3:
					var f := Vector3(s*12,0,-19-j*8)
					block(f+Vector3.UP*2,Vector3(0.16,4,0.16),"493939")
					block(f+Vector3(-s*0.82,3,0),Vector3(1.5,1.86,0.12),"b54b3a")
			for z in [-16,-38]:
				block(Vector3(0,0.025,z),Vector3(20,0.03,0.17),"eac079")
			caption(mark("Tutor")+Vector3(-1.2,2.5,0),"学堂家老")
			for i in 3:
				block(mark("Trade")+Vector3(1.8,0.54,-1+i),Vector3(1,1,0.9),"aa6a43")
			props.merchant = person(mark("Trade")+Vector3.RIGHT,"286770")
			caption(mark("Trade")+Vector3.UP*2.5,"远行商队")
			caption(Vector3(0,4,-57),"学堂蛊室")
		1:
			var last := Vector3.ZERO
			for id in ["Paw","Fur","Blood","Spring"]:
				var pt := mark(id)
				path(last,pt,1.85,"acb887")
				if id!="Spring":
					for i in 4:
						var spot := last.lerp(pt,0.2+i*0.2)
						spot.x += (i%2-0.5)*0.42
						block(spot+Vector3.UP*0.044,Vector3(0.24,0.025,0.38),"445a50")
				last = pt
			for s in [-1,1]:
				for i in 7:
					var x: float = s*14 if i>=4 else 8+i%2*3
					block(Vector3(x,3,-8-i*6),Vector3(0.34,6,0.34),"395d51")
			for i in 12:
				var a := TAU*i/12
				var p := mark("Spring")+Vector3(sin(a)*4,0.12,cos(a)*4)
				block(p,Vector3(0.52,0.24,0.64),"5d766d")
			game.part(self,mark("Spring")+Vector3.UP*0.04,Vector3(7,0.014,7),"678989",true)
			caption(mark("Spring")+Vector3.UP*3.1,"修炼演练")
		2:
			caption(mark("Team")+Vector3.UP*2.6,"小组外勤")
			var last := mark("Team")
			for id in ["MountainPath","BoarKing","Wolves","Recipes"]:
				path(last,mark(id),1.8,"cda975")
				last = mark(id)
			arch(0,-52,9,"784337")
			caption(mark("Recipes")+Vector3.UP*2.6,"蛊方推演")
		3:
			arch(0,-53,11,"864039")
			for s in [-1,1]:
				path(mark("Orders"),Vector3(s*12,0,-20),2.8,"cbab88")
				for i in 4:
					block(Vector3(s*(7+i*3.4),1.6,-53),Vector3(3.3,3.2,1.5),"5f5b61",true)
			block(mark("Orders")+Vector3.LEFT*1.7+Vector3.UP,Vector3(1.6,2,0.25),"795745")
			caption(mark("Orders")+Vector3(-1.7,2.5,0),"战功榜")
			if not game.is_story():
				caption(mark("LeftField")+Vector3.UP*3,"左侧对练区")
				caption(mark("RightField")+Vector3.UP*3,"右侧对练区")
			caption(mark("Gate")+Vector3.UP*3,"古月山寨")
			caption(mark("Recap")+Vector3.UP*2.4,"寨墙" if game.is_story() else "狼潮回顾")
		4:
			var last := Vector3.ZERO
			for id in ["Lake","Crane","Veil","Ice"]:
				path(last,mark(id),2.0,"c3b3a5")
				last = mark(id)
			caption(mark("Lake")+Vector3.UP*3.1,"血湖墓地")
			caption(mark("Crane")+Vector3.UP*3.1,"三族大比")
			var veil := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 27
			sphere.height = 32
			veil.mesh = sphere
			var veil_mat := StandardMaterial3D.new()
			veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			veil_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			veil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			veil_mat.albedo_color = Color("ce314e96")
			veil.material_override = veil_mat
			veil.position = Vector3(0,0,-14)
			add_child(veil)
			props.veil = veil
			props.ice = Node3D.new()
			add_child(props.ice)
			for s in [-1,1]:
				for i in 9:
					var h := 2+i%5
					block(Vector3(s*(6+i%3),h*0.45,-38-i*2.6),Vector3(3,h,3),"aedcea",false,props.ice).rotation.z = -s*0.24
		5:
			for i in 18:
				var x := float((i*7)%21-10)
				path(Vector3(x,0,-i*3),Vector3(x,0,-i*3-2.5),0.15,"fde1ae")
			for s in [-1,1]:
				for i in 12:
					block(Vector3(s*11,0.2,-5*i),Vector3(1.6+sin(i),0.9,4.7),"5a7876")
					block(Vector3(s*9.75,0.02,-5*i),Vector3(0.3,0.035,4),"ffe7b1")
			for pair in [[0,-10],[4,-19],[-8,-19],[-3,-27],[8,-27],[1,-39],[-8,-39],[-5,-48],[8,-48]]:
				var rock := Vector3(pair[0],0,pair[1])
				rocks.append(rock)
				block(rock+Vector3.UP*0.35,Vector3(3,1.0,2.1),"595064")
				block(rock+Vector3.UP*0.95,Vector3(1.9,0.7,1.4),"786e7d")
			build_raft(Vector3.ZERO)
			caption(mark("Exit")+Vector3.UP*2.4,"试驾终点")

func build_raft(pos: Vector3) -> void:
	raft = Node3D.new()
	add_child(raft)
	raft.position = pos
	for i in 9:
		block(Vector3((i-4)*0.34,0.14,0),Vector3(0.31,0.24,4.5),"658750" if i%2 else "87a46a",false,raft)
	block(Vector3(0,2.05,-1.18),Vector3(0.12,4.1,0.12),"694936",false,raft)
	block(Vector3(0,3.1,-1.18),Vector3(2.25,1.45,0.06),"e7e1cb",false,raft)
	for side in [-1,1]:
		block(Vector3(side*0.52,0.51,-1.16),Vector3(0.66,0.52,0.69),"93714b",false,raft)
	for z in [-1.55,1.55]:
		block(Vector3(0,0.28,z),Vector3(3.2,0.11,0.23),"614636",false,raft)
