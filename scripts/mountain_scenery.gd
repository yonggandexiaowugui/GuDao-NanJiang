extends "res://scripts/scenery_batch.gd"

const HOUSE := preload("res://scenes/BambooHouse.tscn")
const BEAM := "572f26"
const TRIM := "af7441"
var rng := RandomNumberGenerator.new()

func setup(game) -> void:
	rng.seed = 273
	prepare_meshes()
	for shape in ["rod","bell","peak"]:
		meshes[shape].radial_segments = 6
	meshes.ball.radial_segments = 8
	meshes.ball.rings = 4
	var bounds = game.get_node("Bounds")
	for block in bounds.get_children():
		tint(block,"465d47" if block.name=="Floor" else "273f43")
	bounds.get_node("Floor").material = TERRAIN.stone(4,Color("847654"))
	street(game.get_node("Village"))
	bake()
	forest(game.get_node("BambooTrail/Forest"))
	bake()
	grotto(game.get_node("HiddenCave/Cave"))
	bake()

func tint(node, color: String) -> void:
	node.material = material(color,false)

func lantern(p: Vector3) -> void:
	piece("rod",p+Vector3.UP*0.44,Vector3(0.035,0.58,0.035),BEAM)
	piece("ball",p,Vector3(0.5,0.68,0.5),"ff8439",Vector3.ZERO,true)
	for s in [-1,1]:
		piece("rod",p+Vector3.UP*0.305*s,Vector3(0.33,0.08,0.33),TRIM)
	piece("rod",p-Vector3.UP*0.49,Vector3(0.063,0.29,0.063),"b53021")

func light_at(p: Vector3, color: String, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = p
	light.light_color = Color(color)
	light.light_energy = energy
	light.omni_range = reach
	light.distance_fade_enabled = true
	light.distance_fade_begin = 13
	light.distance_fade_length = 7
	add_child(light)

func roof(p: Vector3, width: float, depth: float) -> void:
	for side in [-1,1]:
		var tilt := Vector3(side*0.4,0,0)
		var center := p+Vector3(0,0.31*depth,side*depth*0.47)
		piece("box",center,Vector3(width,0.22,depth*1.11),"152e32",tilt)
		for i in int(width*3):
			piece("box",center+Vector3(i/3.0-width/2+0.18,0.115,0),Vector3(0.066,0.09,depth*1.14),"3b6257",tilt)
	piece("box",p+Vector3.UP*depth*0.55,Vector3(width+0.4,0.21,0.23),"37504a")

func street(village) -> void:
	var market = village.get_node("Market")
	var academy = village.get_node("Academy")
	tint(academy.get_node("School"),"86513b")
	tint(academy.get_node("Beam"),BEAM)
	tint(academy.get_node("Street"),"807556")
	roof(Vector3(0,4,5),15.6,2.86)
	for s in [-1,1]:
		piece("box",Vector3(0.59*s,1.29,2.88),Vector3(1.14,2.6,0.16),"60291c")
		piece("box",Vector3(0.15*s,1.34,2.77),Vector3(0.075,0.26,0.08),"e4b362")
		light_at(Vector3(2.06*s,2.6,1.9),"ffb566",1.54,4.35)
	for x in range(-6,7):
		piece("box",Vector3(x,1.95,2.96),Vector3(0.12,3.9,0.16),BEAM)
		if abs(x)>=2:
			piece("box",Vector3(x,2.12,2.88),Vector3(0.83,1.38,0.08),"eda859",Vector3.ZERO,true)
			for j in [-1,0,1]:
				piece("box",Vector3(x+j*0.21,2.12,2.81),Vector3(0.048,1.4,0.08),BEAM)
	for i in 33:
		for j in [-1,0,1]:
			piece("box",Vector3(j,0.018,1.6-i*0.71),Vector3(0.968,0.048,0.68),["9a917a","8d8b75","a69b80"][rng.randi_range(0,2)])
	for s in [-1,1]:
		# Retain the original CSG collision volumes and camera boundaries.
		for j in 2:
			for prefix in ["Roof","House"]:
				market.get_node(prefix+str(s)+"_"+str(j)).layers = 0
			var house = HOUSE.instantiate()
			house.collision_layer = 0
			house.collision_mask = 0
			house.position = Vector3(9.7*s,0,-2-8*j)
			house.rotation.y = -s*PI/2
			house.scale = Vector3.ONE*0.91
			add_child(house)
		tint(market.get_node("Post"+str(s)),BEAM)
		tint(market.get_node("Stall"+str(s)),BEAM)
		tint(market.get_node("Wall"+str(s)),"423b31")
		for i in 48:
			piece("rod",Vector3(s*(3.52+0.31*i),1.56,-16.49),Vector3(0.33,3.13,0.33),"576742" if i%2 else "465c43")
		for h in [0.28,2.61,3.1]:
			piece("box",Vector3(s*10.8,h,-16.32),Vector3(15.1,0.18,0.21),BEAM)
		for h in [0.45,3.77,4.48]:
			piece("box",Vector3(s*3,h,-17),Vector3(1.15,0.16,1.57),TRIM)
		lantern(Vector3(s*2.26,3.72,-15.87))
		lantern(Vector3(s*2,3.04,2.44))
		stall(s,-10)
		for i in 36:
			var p := Vector3(s*rng.randf_range(5.42,6.72),0,rng.randf_range(-14.5,-0.3))
			if absf(p.z+2.0)>1.23 and absf(p.z+10.0)>1.23:
				piece("ball",p,Vector3(1.26,rng.randf_range(0.5,1.58),1.28),"406343")
	tint(market.get_node("Gate"),BEAM)
	roof(Vector3(0,5.13,-17),9.25,1.84)
	market.get_node("ShopTitle").position = Vector3(2.85,2.16,-10)

func stall(s: int, z: float) -> void:
	for j in [-1,1]:
		piece("rod",Vector3(s*3.13,1.5,z+j*1.86),Vector3(0.16,3,0.16),BEAM)
		lantern(Vector3(s*3.1,2.46,z+j*1.55))
	piece("box",Vector3(s*4,3.12,z),Vector3(2.94,0.13,4.53),"295452",Vector3(0,0,s*0.21))
	piece("box",Vector3(s*4,1.03,z),Vector3(2.17,0.13,4.18),TRIM)
	for i in 6:
		var jar := Vector3(s*3.55,1.31,z-1.36+i*0.56)
		piece("bell",jar,Vector3(0.42,0.44,0.42),"326458")
		piece("rod",jar+Vector3.UP*0.23,Vector3(0.25,0.09,0.25),"bc492b")
	for i in 14:
		piece("box",Vector3(3.005*s,0.53,z-1.88+0.289*i),Vector3(0.064,0.98,0.265),"804331" if i%2 else "96563a")
	for h in [0.13,0.9]:
		piece("box",Vector3(s*2.97,h,z),Vector3(0.09,0.095,4.06),TRIM)
	light_at(Vector3(s*2.5,2,z),"ffb05c",2.2,4.5)

func bamboo(x: float,z: float) -> void:
	var h := rng.randf_range(5,10)
	var c: String = ["255446","3c7655","346347"][rng.randi_range(0,2)]
	piece("rod",Vector3(x,h/2,z),Vector3(0.18,h,0.18),c)
	for i in 6:
		var y := h*(i+1)/7
		piece("rod",Vector3(x,y,z),Vector3(0.22,0.065,0.22),"86a265")
		if i>1:
			var a := rng.randf_range(0,TAU)
			var v := Vector3(cos(a),0,sin(a))
			for j in [-1,0,1]:
				piece("peak",Vector3(x,y,z)+v*0.43+Vector3.UP*j*0.12,Vector3(0.21,1.23,0.12),"509659",Vector3(0,-a,-1.31+j*0.38))

func forest(zone) -> void:
	for block in zone.get_children():
		if block is CSGBox3D:
			tint(block,"746a51" if block.size.y<0.1 else "314641")
			if block.size.y<.1:
				block.layers = 0
			if block.name.begins_with("EastRock"):
				block.layers = 0
				piece("crag",block.position,block.size*Vector3(1.18,1.3,1.17),"556357")
			if block.name.begins_with("Bamboo") or block.name in ["Divide","WestRidge","Bank1","Bank-1"]:
				block.layers = 0
	zone.get_node("WestLabel").text = "青矛竹林"
	for s in [-1,1]:
		for j in 36:
			var edge := -21.6-j*0.88
			var left_ridge: bool = s<0 and -41.5<edge and edge<-30.5
			var side_x := 9.53 if left_ridge else 12.3
			var height := rng.randf_range(1.4,3.2)
			var slope := Vector3(0.1,sin(j),-s*0.13)
			piece("crag",Vector3(side_x*s,0.55,edge),Vector3(1.4,height,1.97),"404f51",slope)
			bamboo(s*side_x,edge)
			if j in range(5,32):
				bamboo(s*4.78,edge)
				piece("crag",Vector3(s*4.04,0.58,edge),Vector3(2.11,height*0.85,2.04),"435959",slope)
		for i in 67:
			var z := rng.randf_range(-55,-21)
			bamboo(s*rng.randf_range(11.8,16.2),z)
			if z<-25 and z>-49:
				bamboo(s*rng.randf_range(2.8,4.93),z)
		for i in 112:
			var z := rng.randf_range(-54,-21)
			var x := rng.randf_range(10.98,12.3) if i%2 else rng.randf_range(4.8,5.62)
			var p := Vector3(s*x,0,z)
			piece("crag",p,Vector3(1.08,rng.randf_range(.39,1.8),1.6),"44574a",Vector3(.26,i,.12))
			for j in 4:
				piece("peak",p+Vector3(j*0.16,0.4,0),Vector3(0.16,1.26,0.15),"72a44c",Vector3(0,0,j*0.34-0.55))
		for i in 27:
			var p := Vector3(s*rng.randf_range(0,4.5),6.9,-25-i*0.88)
			piece("ball",p,Vector3(2.56,rng.randf_range(1.5,4),3.78),"294e42")
	for i in 430:
		var side := 1. if i%2 else -1.
		var edge := rng.randf_range(.88,2.93)*(-1. if i%3 else 1.)
		var p := Vector3(side*8.+edge,.054,rng.randf_range(-52.,-22.))
		piece("ball",p,Vector3(.085,.018,.39),["827c39","476337","646237"][i%3],Vector3(.04,i,.08))
		if absf(edge)>1.65:
			for k in 4:
				piece("peak",p+Vector3(.06*k,.2,.04),Vector3(.088,.56,.12),"417e4c",Vector3(.48*sin(i),i,k*.54-.78))
	for i in 3:
		light_at(Vector3(8.1,4.6,-26.-i*9.),"a2deb5",2.15,7.6)
		light_at(Vector3(-7.56,3.65,-27-i*10),"8ccaff",1.83,7.35)
	for i in 78:
		var p := Vector3(-8+(1 if i%2 else -1)*rng.randf_range(1,1.72),0.2,rng.randf_range(-53,-23))
		piece("rod",p,Vector3(0.026,0.4,0.026),"609447")
		piece("ball",p+Vector3.UP*0.2,Vector3(0.14,0.13,0.14),"eac666",Vector3.ZERO,true)

func grotto(zone) -> void:
	for obj in zone.get_children():
		if obj is CSGBox3D:
			tint(obj,"693939" if obj.name=="Relic" else "422f39")
	for s in [-1,1]:
		for i in 52:
			var x: float = s*rng.randf_range(2.8,17)
			piece("bell",Vector3(x,3.1,rng.randf_range(-57,-56.4)),Vector3(2.2,rng.randf_range(6.5,13),2.2),"37434a",Vector3(0,x,0.08*s))
		for i in 34:
			var p := Vector3(s*rng.randf_range(2.3,3.44),4.89,rng.randf_range(-71,-58))
			piece("peak",p,Vector3(1.12,rng.randf_range(1.2,3.9),1.12),"57313c",Vector3(PI,0,0))
		for i in 10:
			var root := Vector3(s*rng.randf_range(0.54,3.74),0,-69.28)
			for j in 8:
				var t := j*0.53+i
				var p := root+Vector3(s*0.36*sin(t),j*0.36,0.12*sin(i))
				piece("rod",p,Vector3(0.074,0.5,0.074),"623831",Vector3(0,0,-s*0.49*cos(t)))
		for i in 58:
			var z := rng.randf_range(-71,-57)
			var edge := 5.48 if z<-61.6 else 2.48
			var p := Vector3(s*(edge-rng.randf_range(0,0.45)),0,z)
			piece("ball",p,Vector3(1.41,rng.randf_range(0.75,2.7),1.82),"4d3942")
			piece("bell",p+Vector3(0.54*s,2.55,0),Vector3(1.28,5.34,1.42),"412436",Vector3(0,i,0.08*sin(i)))
		light_at(Vector3(1.95*s,1.96,-67.91),"ff5325",4.2,6)
	for i in 40:
		piece("box",Vector3(rng.randf_range(-5,5),2.22,-71.62),Vector3(1.4,5.96,1.35),"663338",Vector3(0,i,0.21*sin(i)))

