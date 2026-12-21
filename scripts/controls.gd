extends Control

var stick := Vector2.ZERO
var move_id := -1
var look_id := -1
var yaw := 0.0
var pitch := 0.46
var distance := 6.5

func center() -> Vector2:
	return Vector2(150, size.y - 145)

func _draw() -> void:
	var c := center()
	draw_circle(c, 90, Color("091e2666"))
	draw_arc(c, 90, 0, TAU, 64, Color("dec38da0"), 2, true)
	draw_circle(c + stick * 62, 34, Color("e5c185bf"))
	draw_rect(Rect2(44, 32, 290, 64), Color("081612c0"))
	draw_rect(Rect2(44, 32, 5, 64), Color("c44d37"))
	draw_string(ThemeDB.fallback_font, Vector2(66, 74), "南疆  ·  竹林演武场", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("ffe6ae"))

func rotate_view(delta: Vector2) -> void:
	yaw -= delta.x * 0.005
	pitch = clampf(pitch + delta.y * 0.004, 0.18, 1.1)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < size.x * 0.45 and move_id < 0:
				move_id = event.index
				stick = ((event.position - center()) / 62).limit_length()
			elif look_id < 0:
				look_id = event.index
		elif event.index == move_id:
			move_id = -1
			stick = Vector2.ZERO
		elif event.index == look_id:
			look_id = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == move_id:
			stick = ((event.position - center()) / 62).limit_length()
			queue_redraw()
		elif event.index == look_id:
			rotate_view(event.relative)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		rotate_view(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(4, distance - 0.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(9, distance + 0.5)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		move_id = -1
		look_id = -1
		stick = Vector2.ZERO
		queue_redraw()

func movement() -> Vector2:
	var keys := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	return (keys + stick + Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
