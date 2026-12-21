extends RefCounted

const MINERAL := preload("res://scripts/mineral.gdshader")
static var texture: ImageTexture
static var crag: ArrayMesh

static func grain() -> ImageTexture:
	if texture==null:
		var noise := FastNoiseLite.new()
		noise.seed = 36431
		noise.frequency = .032
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.fractal_octaves = 4
		var data := noise.get_seamless_image(256,256)
		data.generate_mipmaps()
		texture = ImageTexture.create_from_image(data)
	return texture

static func stone(kind: int, color: Color, extent := Vector2.ONE, batch := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = MINERAL
	mat.set_shader_parameter("grain",grain())
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("stone",color)
	mat.set_shader_parameter("extent",extent)
	mat.set_shader_parameter("batch",batch)
	return mat

static func finish(node: MeshInstance3D, kind := 0) -> void:
	node.material_override = stone(kind,node.material_override.albedo_color,Vector2(node.scale.x,node.scale.z)*.5)
	if kind==0:
		node.mesh = outcrop()

# A single split, sloping rock profile. Instances can be inverted for stalactites.
static func outcrop() -> ArrayMesh:
	if crag:
		return crag
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var bands := []
	for j in 6:
		var ring := PackedVector3Array()
		for i in 9:
			var a := i*TAU/9.+j*.067
			var r: float = [.5,.454,.417,.445,.342,.18][j]*(.95+.12*sin(i*7.54+j*.88))
			var h: float = [-.51,-.24,.085,.129,.39,.51][j]+.036*cos(i*2.+j*.63)
			ring.append(Vector3(r*cos(a)+.04*j-.09,h,r*sin(a)))
		bands.append(ring)
	for j in 5:
		for i in 9:
			var k := (i+1)%9
			for v in [bands[j][i],bands[j][k],bands[j+1][i],bands[j][k],bands[j+1][k],bands[j+1][i]]:
				tool.add_vertex(v)
	for i in 9:
		for v in [bands[5][i],bands[5][(i+1)%9],Vector3.UP*.54,bands[0][(i+1)%9],bands[0][i],Vector3.DOWN*.52]:
			tool.add_vertex(v)
	tool.generate_normals()
	crag = tool.commit()
	return crag
