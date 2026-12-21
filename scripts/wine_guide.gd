extends Node3D

# The moving guide and the fixed trail follow the same route.
var glow: MeshInstance3D
var path := Curve3D.new()
var progress := 0.0

var halo: MeshInstance3D

func setup(level, points: Array) -> void:
	path.add_point(Vector3(0,0,-10))
	for p in points:
		path.add_point(p)
	path.add_point(Vector3(0,0,-63))
	glow = MeshInstance3D.new()
	var pearl := SphereMesh.new()
	pearl.radius = 0.18
	pearl.height = 0.36
	glow.mesh = pearl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("fcffff")
	glow.material_override = mat
	add_child(glow)
	halo = MeshInstance3D.new()
	halo.mesh = pearl
	halo.material_override = mat.duplicate()
	halo.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.material_override.albedo_color = Color("acfff343")
	add_child(halo)
	# A late checkpoint starts the guide beside the player, not back at the inn.
	progress = minf(path.get_baked_length(),path.get_closest_offset(level.hero.position)+2.9)
	follow(level.hero.position,level.elapsed,0.0)

func follow(hero: Vector3, time: float, dt: float) -> void:
	var end := path.get_baked_length()
	var next := minf(end,path.get_closest_offset(hero)+2.9)
	progress = move_toward(progress,next,dt*7.5)
	var p := path.sample_baked(progress)
	var direction := path.sample_baked(minf(end,progress+0.15))-p
	if direction.length()>0.01:
		rotation.y = atan2(-direction.x,-direction.z)
	halo.scale = Vector3.ONE*(1.65+0.23*sin(time*5))
	var side := Vector3(direction.z,0,-direction.x).normalized()
	position = p + side*(0.54+0.07*sin(time*2.3)) + Vector3.UP*(1.5+sin(time*4)*0.10)

