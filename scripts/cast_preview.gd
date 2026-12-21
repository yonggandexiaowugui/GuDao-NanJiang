extends Node3D

# F6 in this scene for a visual inspection, entirely separate from the story save.
const ACTOR := preload("res://scripts/academy_actor.gd")
const ROLES := ["yuan","zheng","player","mo","chi","chen","elder","leader"]
const NAMES := ["古月方源","古月方正","同届学员","古月漠北","古月赤城","古月陈博","学堂家老","古月博"]
const CLIPS := ["Idle","Turn","Walk","Wade","Resist","Awakening","Run","Jab","Cross","Kick","Moon","Guard","Dodge","Hit","Listen"]
const TITLES := ["待机","回首","行走","涉水","花海受阻","开窍","奔跑","出拳","后手拳","踢击","月刃","格挡","闪避","受击","地听"]
var cast := []
var captions := []
var camera := Camera3D.new()
var index := -1
var action := 0
var time := 0.0
var dragging := false
var yaw := 0.0
var title: Label
var note: Label
var canvas := CanvasLayer.new()
var paused := false
var expression := -1
const MOODS := ["idle","resolute","startled","smile","strain","awaken","hurt","talk"]
const EMOTIONS := ["平静","凝神","惊讶","微笑","吃力","开窍","受伤","说话"]

func label_at(size_px: int, tint: String) -> Label:
	var node := Label.new()
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_color_override("font_color",Color(tint))
	node.add_theme_font_size_override("font_size",size_px)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(node)
	return node

func _ready() -> void:
	add_child(camera)
	add_child(canvas)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("111e28")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e5f4ff")
	env.ambient_light_energy = .8
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0,1.53,8)
	camera.look_at(Vector3.UP*.93)
	camera.current = true
	for i in 2:
		var light := DirectionalLight3D.new()
		add_child(light)
		light.rotation_degrees = Vector3(-33,-36 if i==0 else 150,0)
		light.light_color = Color("ffebcf" if i==0 else "9ad9fc")
		light.light_energy = 1.24 if i==0 else 1.7
	for i in ROLES.size():
		var actor := ACTOR.new(ROLES[i])
		add_child(actor)
		cast.append(actor)
		var nameplate := label_at(21,"f3e5bc")
		nameplate.text = NAMES[i]
		captions.append(nameplate)
	title = label_at(30,"f3d89a")
	note = label_at(19,"acccce")
	get_viewport().size_changed.connect(layout)
	layout()

func layout() -> void:
	var size := get_viewport().get_visible_rect().size
	camera.size = maxf(3.16,9.28*size.y/size.x) if index<0 else 3.05
	camera.position.y = 1.74 if expression>=0 else 1.53
	camera.rotation.x = 0. if expression>=0 else -.075
	if expression>=0:
		camera.size = .68
	title.size = Vector2(size.x,52)
	title.position = Vector2(0,19)
	title.text = "蛊道  ·  南疆     /     "+("青茅山群像" if index<0 else NAMES[index])+"     ·     "+(EMOTIONS[expression] if expression>=0 else TITLES[action])
	note.size = Vector2(size.x,37)
	note.position = Vector2(0,size.y-56)
	note.text = "←  →   切换人物       ↑  ↓   切换动作       Tab 表情       拖动旋转       空格暂停       Esc 全员"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if expression>=0 else HORIZONTAL_ALIGNMENT_CENTER
	note.horizontal_alignment = title.horizontal_alignment
	if expression>=0:
		title.position = Vector2(48,size.y*.31)
		title.size.x = size.x*.31
		title.text = NAMES[index]+"  ·  "+EMOTIONS[expression]
		note.position = title.position+Vector2(0,78)
		note.size = Vector2(size.x*.3,230)
		note.text = "←  →   切换人物\n↑  ↓   切换表情\n\n拖动旋转       空格暂停\nTab 返回动作    Esc 全员"
		note.add_theme_constant_override("line_spacing",10)
	for i in cast.size():
		var actor: Node3D = cast[i]
		actor.visible = index==-1 or index==i
		actor.position = Vector3((i-3.5)*1.14 if index<0 else (.16 if expression>=0 else 0.),0,0)
		var tag: Label = captions[i]
		tag.visible = index<0
		tag.size = Vector2(120,30)
		tag.position = camera.unproject_position(actor.position)+Vector2(-60,25)

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		dragging = e.pressed
	elif e is InputEventMouseMotion and dragging:
		yaw += e.relative.x*.011
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT: index = posmod(index-1 if index>=0 else -1,cast.size())
			KEY_RIGHT: index = posmod(index+1,cast.size())
			KEY_TAB:
				index = maxi(0,index)
				expression = 0 if expression<0 else -1
			KEY_UP,KEY_DOWN:
				var d := -1 if e.keycode==KEY_UP else 1
				if expression<0:
					action = posmod(action+d,CLIPS.size())
				else:
					expression = posmod(expression+d,MOODS.size())
			KEY_SPACE:
				paused = not paused
				return
			KEY_ESCAPE:
				expression = -1
				index = -1
				yaw = 0
			_: return
		time = 0
		layout()

func _process(dt: float) -> void:
	if not paused:
		time += dt
	for i in cast.size():
		var actor = cast[i]
		if actor.visible:
			actor.rotation.y = PI+yaw
			var clip: String = "Idle" if expression>=0 else CLIPS[action]
			var length: float = actor.animator.get_animation(clip).length
			actor.sample(clip,fposmod(time,length))
			if expression>=0:
				camera.position.y = actor.joint("Head").y+.03
				actor.emote(fposmod(time,2.8),MOODS[expression],MOODS[expression]=="talk")

