extends "res://scripts/training.gd"

var stage := 0
var path_name := ""
var boom := 6.5
var goals := []
var beacons: Array[Node3D] = []
var elapsed := 0.0

func build_level() -> void:
	camera.environment.fog_density = 0.007
	for light in get_children():
		if light is DirectionalLight3D:
			light.light_energy = 0.32
	controls.pitch = 0.35
	goals = [[$Route/Market],[$Route/West,$Route/East],[$Route/Cave],[$Route/Home]]
	for marker in $Route.get_children():
		var light := part(marker,Vector3.UP*0.4,Vector3(2.2,0.4,2.2),"f2c45e",true)
		light.material_override.emission_enabled = true
		light.material_override.emission = Color("d09832")
		light.scale.y = 0.025
		light.position.y = 0.05
		beacons.append(light)
	update_goal()

func update_goal() -> void:
	controls.targets.clear()
	for beacon in beacons:
		beacon.visible = stage < goals.size() and beacon.get_parent() in goals[stage]
		if beacon.visible:
			controls.targets.append(beacon.global_position)
	controls.task = ["离开学堂，沿黄线到客栈","穿过寨门，任选一条林道","沿林道前行，进石缝寻找遗藏","结束回顾，返回学堂","回寨完成 · 重新试走可换另一条路"][stage]

func constrain_player() -> void:
	if stage == goals.size():
		return
	elapsed += get_physics_process_delta_time()
	for marker in goals[stage]:
		if hero.position.distance_to(marker.global_position) < 2.25:
			if stage == 1:
				path_name = "酒虫引路" if marker == $Route/West else "对练区"
			stage += 1
			update_goal()
			break

func update_view(dt: float) -> void:
	place_camera(dt,hero.position + Vector3.UP*1.25,controls.pitch)

func place_camera(dt: float, origin: Vector3, angle: float, distance_override := 0.0, orbit := 0.) -> void:
	var radius: float = distance_override if distance_override>0 else controls.distance
	var dir := Vector3.BACK.rotated(Vector3.RIGHT,-angle).rotated(Vector3.UP,controls.yaw+orbit)
	var ray := PhysicsRayQueryParameters3D.create(origin,origin+dir*radius,1,[hero.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var length: float = radius if hit.is_empty() else maxf(0.16,origin.distance_to(hit.position)-0.22)
	boom = minf(length,boom+dt*9)
	camera.position = origin+dir*boom
	camera.look_at(origin)
	hero.visible = boom > 0.85
	controls.location = hero.position
	controls.status = "%s   %.1f 秒" % [path_name,elapsed]
	controls.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		controls.yaw = PI if stage == 3 else 0.0
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()


