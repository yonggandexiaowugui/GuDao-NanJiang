extends Node3D

const TERRAIN := preload("res://scripts/terrain_art.gd")
var meshes := {}
var batches := {}

func prepare_meshes() -> void:
	meshes.box = BoxMesh.new()
	meshes.slate = meshes.box
	meshes.timber = meshes.box
	meshes.crag = TERRAIN.outcrop()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1
	ball.radial_segments = 14
	ball.rings = 7
	meshes.ball = ball
	for shape in ["rod","peak","vase","roof","bell"]:
		var body := CylinderMesh.new()
		# Straight sides need no vertical subdivisions, even on the large batches.
		body.rings = 0
		body.radial_segments = 4 if shape=="roof" else 12
		body.height = 1
		body.top_radius = {"rod":0.5,"peak":0,"roof":0.22,"bell":0.24,"vase":0.5}[shape]
		body.bottom_radius = 0.29 if shape=="vase" else 0.5
		meshes[shape] = body

func specks(center: Vector3, half: Vector3, amount: int, color: String, diameter: float) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 6209
	var cloud := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = QuadMesh.new()
	batch.instance_count = amount
	for i in amount:
		var p := center+Vector3(random.randf_range(-1.,1.),random.randf_range(-1.,1.),random.randf_range(-1.,1.))*half
		var s := diameter*random.randf_range(.48,1.23)
		batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*s),p))
	var light := ShaderMaterial.new()
	light.shader = preload("res://scripts/mist_lights.gdshader")
	light.set_shader_parameter("glow",Color(color))
	cloud.multimesh = batch
	cloud.material_override = light
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.extra_cull_margin = 1.
	add_child(cloud)

func bake() -> void:
	for key in batches:
		var batch: Array = batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key.trim_suffix("*")]
		mm.instance_count = batch.size()
		for i in batch.size():
			mm.set_instance_transform(i,batch[i][0])
			mm.set_instance_color(i,batch[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		var mat := material("ffffff",key.ends_with("*"))
		mat.vertex_color_use_as_albedo = true
		var finishes := {"slate":3,"crag":0,"timber":5}
		node.material_override = TERRAIN.stone(finishes[key],Color.WHITE,Vector2.ONE,true) if finishes.has(key) else mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	batches.clear()

func material(color: String, bright: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	if bright:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if mat.albedo_color.a<1:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

func piece(shape: String, p: Vector3, dims: Vector3, color: String, turn := Vector3.ZERO, bright := false, parent: Node3D = null) -> void:
	var tr := Transform3D(Basis.from_euler(turn).scaled_local(dims),p)
	if not parent:
		var key := shape+("*" if bright else "")
		if not batches.has(key):
			batches[key] = []
		batches[key].append([tr,Color(color)])
		return
	var node := MeshInstance3D.new()
	node.mesh = meshes[shape]
	node.transform = tr
	node.material_override = material(color,bright)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

