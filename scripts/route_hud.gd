extends "res://scripts/controls.gd"

var task := ""
var status := ""
var targets: Array[Vector3] = []
var location := Vector3.ZERO

func map_point(p: Vector3) -> Vector2:
	return Vector2(size.x-126+p.x*3.8,274+p.z*3.1)

func _draw() -> void:
	var c := center()
	draw_circle(c,84,Color("091e2644"))
	draw_arc(c,84,0,TAU,64,Color("e8f6feb0"),2,true)
	draw_circle(c+stick*56,32,Color("e5c185cf"))
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(36,28,464,102),Color("10252dec"))
	draw_rect(Rect2(36,28,5,102),Color("edb456"))
	draw_string(font,Vector2(57,68),"青茅山  /  路线测试     "+status,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("efd19a"))
	draw_string(font,Vector2(57,108),task,HORIZONTAL_ALIGNMENT_LEFT,-1,24)
	draw_rect(Rect2(size.x-214,28,176,280),Color("10252dd9"))
	for side in [-1,1]:
		var road := PackedVector2Array()
		for p in [Vector3.ZERO,Vector3(0,0,-22),Vector3(8*side,0,-22),Vector3(8*side,0,-54),Vector3(0,0,-54),Vector3(0,0,-67)]:
			road.append(map_point(p))
		draw_polyline(road,Color("80a6af"),5)
	for p in targets:
		draw_circle(map_point(p),8,Color("ffc24f"))
	var dot := map_point(location)
	draw_line(dot,dot+Vector2.UP.rotated(-yaw)*18,Color.WHITE,3)
	draw_circle(dot,6,Color.WHITE)
	draw_string(font,Vector2(size.x-205,344),"点击地图回正视角",HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("14252b"))
	draw_rect(Rect2(size.x-207,size.y-89,166,53),Color("10252de0"))
	draw_string(font,Vector2(size.x-185,size.y-55),"重新试走  R",HORIZONTAL_ALIGNMENT_LEFT,-1,21)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if Rect2(size.x-214,28,176,320).has_point(event.position):
			yaw = PI if get_parent().get_parent().stage == 3 else 0.0
		if Rect2(size.x-207,size.y-89,166,53).has_point(event.position):
			get_tree().call_deferred("reload_current_scene")
	super._input(event)

