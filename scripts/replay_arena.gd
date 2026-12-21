extends Node3D

const FACING := Vector3.BACK
var game
var replay
var player: Node3D
var strides := []
var base_mesh := SphereMesh.new()
var mats := {}
var box_mesh := BoxMesh.new()

func group(parent: Node3D, p := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = p
	return node

func shape(parent: Node3D,p: Vector3,dims: Vector3,tint: String,round_shape := false,lit := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	parent.add_child(node)
	node.position = p
	node.scale = dims
	node.mesh = base_mesh if round_shape else box_mesh
	var id := tint+str(lit)
	if not mats.has(id):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		if lit:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if tint.length()==8:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mats[id] = mat
	node.material_override = mats[id]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

# Batch fixed scenery by mesh/material so distant trees add no per-tree draws.
func batch_scenery(root: Node3D) -> void:
	var batches := {}
	for node in root.get_children():
		var key := [node.mesh,node.material_override]
		if not batches.has(key):
			batches[key] = []
		batches[key].append(node.transform)
	for key in batches:
		var shapes: Array = batches[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = key[0]
		multi.instance_count = shapes.size()
		for i in shapes.size():
			multi.set_instance_transform(i,shapes[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = key[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.get_parent().add_child(node)
	root.free()

func actor(tint: String) -> Node3D:
	var root := group(self)
	shape(root,Vector3.UP*0.04,Vector3(1,0.024,0.74),"1723316b",true)
	for side in [-1,1]:
		var hip := group(root,Vector3(side*0.18,0.65,0))
		shape(hip,Vector3.DOWN*0.32,Vector3(0.25,0.64,0.28),"192636")
		if not player:
			strides.append(hip)
	shape(root,Vector3.UP*0.94,Vector3(0.72,0.91,0.53),tint)
	shape(root,Vector3.UP*0.88,Vector3(0.77,0.13,0.56),"cb8738")
	shape(root,Vector3.UP*1.64,Vector3(0.53,0.51,0.51),"1a1a27")
	shape(root,Vector3(0,1.59,-0.23),Vector3(0.4,0.29,0.14),"e5b17f")
	shape(root,Vector3(0,1.91,0.06),Vector3(0.22,0.23,0.22),"151724",true)
	return root

func screen(p: Vector3) -> Vector2:
	return game.camera.unproject_position(global_position+p)

# Project the two semicircles at the ends of the charge, or a single circle.
func zone(ui, a: Vector3, b: Vector3, radius: float, tint: Color) -> void:
	var points := PackedVector2Array()
	var axis := (b-a).normalized() if a!=b else FACING
	var side := Vector3(axis.z,0,-axis.x)
	for end in 2:
		for i in 25:
			var angle := PI*(float(i)/24+end)
			var offset := side*cos(angle)+axis*sin(angle)
			points.append(screen((b if end==0 else a)+offset*radius))
	points.append(points[0])
	ui.draw_colored_polygon(points,Color(tint,0.15))
	ui.draw_polyline(points,Color("302127a6"),6,true)
	ui.draw_polyline(points,tint,3,true)
