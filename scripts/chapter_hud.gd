extends "res://scripts/controls.gd"

const INK := Color("0c1c26eb")
const GOLD := Color("ffdc95")
const TEAL := Color("81e2d3")
const WHITE := Color("f4f5ee")
const FAINT := Color("bdd1cf")
const KEYS := {KEY_J:"attack",KEY_K:"guard",KEY_SPACE:"dodge",KEY_E:"use",KEY_B:"bag",KEY_ESCAPE:"bag",KEY_F:"camera",KEY_Q:"alternate"}
const LABEL := {"attack":"催蛊","guard":"格挡","dodge":"闪避","bag":"行囊","camera":"回正"}
const SHORTCUT := {"attack":"J","guard":"K","dodge":"空格","bag":"B","use":"E","alternate":"Q"}

@onready var game = get_parent().get_parent()
var location := Vector3.ZERO
var status := ""
var name_field := LineEdit.new()
var page := ""
var title := ""
var body := ""
var choices := []
var hovered := -1
var touch := OS.has_feature("mobile")

func _ready() -> void:
	add_child(name_field)
	name_field.max_length = 8
	name_field.text = "阿青"
	name_field.placeholder_text = "输入名字"
	name_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_field.add_theme_font_size_override("font_size",24)
	name_field.add_theme_color_override("font_color",WHITE)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("0c1e29")
	bg.border_color = Color("638682")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(5)
	name_field.add_theme_stylebox_override("normal",bg)
	name_field.add_theme_stylebox_override("focus",bg)
	name_field.hide()
	resized.connect(place_field)
	place_field()

func place_field() -> void:
	name_field.size = Vector2(340,51)
	name_field.position = size/2+Vector2(-170,-13)

func close_menu() -> void:
	name_field.release_focus()
	name_field.hide()
	page = ""
	hovered = -1
	stick = Vector2.ZERO
	move_id = -1
	look_id = -1
	queue_redraw()

func menu(id: String, heading: String, description: String, items: Array) -> void:
	close_menu()
	page = id
	title = heading
	body = description
	choices = items
	name_field.visible = id=="create"
	queue_redraw()

func option_rect(i: int) -> Rect2:
	if page in ["opened","refine","inspect"]:
		return Rect2(size/2+Vector2(-210,155),Vector2(420,66)) if choices.size()==1 else Rect2(size/2+Vector2(-393+i*268,155),Vector2(250,66))
	if page=="preview":
		return Rect2(size.x/2-370+(i%2)*380,size.y/2-47+floori(i/2.0)*46,360,42)
	if choices.size()==4 and page in ["journey","preview_gear"]:
		return Rect2(size.x/2-370+(i%2)*378,size.y/2+39+floori(i/2.0)*68,362,60)
	if choices.size()==3:
		return Rect2(size.x/2-361+246*i,size.y/2+78,230,80)
	var center_x := size.x*0.5 + (0.0 if choices.size()==1 else (i-0.5)*379)
	if page=="create":
		return Rect2(center_x-180,size.y/2+56,360,112)
	var full: bool = page=="shop" and choices.size()>1 or (page=="journey" and choices[0].contains("\n"))
	return Rect2(center_x-180,size.y/2+(34 if full else 76),360,133 if full else 82)

func action_buttons() -> Dictionary:
	var p := size-Vector2(139,131)
	if game.cave:
		if game.cave.fight:
			return game.cave.fight.buttons(p)
		return {"use":[p,64]} if game.cave.near() and game.cave.listening<=0 else {}
	var result := {"attack":[p,67],"guard":[p+Vector2(-143,34),52],"dodge":[p+Vector2(26,-142),53]}
	result.alternate = [p+Vector2(-268,36),48]
	if game.defense_only():
		return {"guard":[p,69],"dodge":[p+Vector2(-151,15),62]}
	if game.ceremony or (game.journey and game.journey.area>=4) or (not game.journey and game.route<0 and game.stage in [3,5,7]):
		result.clear()
	if game.interact!="":
		result.use = [p+Vector2(-111,-103),55]
	return result

func map_rect() -> Rect2:
	if in_pack():
		return Rect2(size.x-179,88,153,50)
	return Rect2(size.x-179,24,153,232)

func bag_rect() -> Rect2:
	return Rect2(size.x-179,25 if in_pack() or (game.cave and game.cave.fight) else 265,153,49)

func motion_rect() -> Rect2:
	return Rect2(size.x*.5-288.,size.y*.5+239.,276.,66.)

func detail_rect() -> Rect2:
	return Rect2(size.x*.5+12.,size.y*.5+239.,276.,66.)

func can_toggle_motion() -> bool:
	return page in ["bag","preview_bag","cave_pause"] or page.ends_with("_pause")

func click(pos: Vector2) -> bool:
	if page!="":
		if can_toggle_motion() and detail_rect().has_point(pos):
			game.contact.simple_fx = not game.contact.simple_fx
			queue_redraw()
			return true
		if can_toggle_motion() and motion_rect().has_point(pos):
			game.contact.reduce_motion = not game.contact.reduce_motion
			queue_redraw()
			return true
		for i in choices.size():
			if option_rect(i).has_point(pos):
				game.choose(i)
				return true
		return not name_field.visible or not name_field.get_rect().has_point(pos)
	if game.ceremony:
		for i in 2:
			if Rect2(size.x-173,24+65*i,147,54).has_point(pos):
				game.action("camera" if i==0 else "bag")
				return true
	if not game.ceremony and not game.cave and map_rect().has_point(pos):
		game.action("camera")
		return true
	if not game.ceremony and bag_rect().has_point(pos):
		game.action("bag")
		return true
	var buttons := action_buttons()
	for key in buttons:
		var spec = buttons[key]
		if pos.distance_to(spec[0])<=spec[1]+6:
			game.action(key)
			return true
	return false

func _input(event: InputEvent) -> void:
	if game.film:
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE: game.film.finish()
				KEY_SPACE,KEY_ENTER,KEY_E: game.film.advance()
				KEY_P,KEY_B: game.film.set_paused(not game.film.paused)
		elif game.film.lane and not game.film.paused and (event is InputEventScreenTouch or event is InputEventScreenDrag):
			touch = true
			if event is InputEventScreenTouch and event.pressed and event.position.x>=size.x*.45:
				game.film.press(event.position)
			elif event.index==move_id or (event is InputEventScreenTouch and event.pressed and move_id<0):
				super._input(event)
		elif event is InputEventScreenTouch and event.pressed:
			touch = true
			game.film.press(event.position)
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and event.device!=-1:
			game.film.press(event.position)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_M and page.is_empty():
			game.contact.reduce_motion = not game.contact.reduce_motion
			game.hint("镜头动效已关闭" if game.contact.reduce_motion else "镜头动效已开启")
			return
		if name_field.has_focus():
			if event.keycode in [KEY_ENTER,KEY_ESCAPE]:
				name_field.release_focus()
			return
		if page!="":
			if page=="inspect" and event.keycode in [KEY_ESCAPE,KEY_B]:
				game.choose(0)
			elif event.keycode==KEY_0 and page=="preview" and choices.size()==10:
				game.choose(9)
			elif event.keycode>=KEY_1 and event.keycode<KEY_1+mini(9,choices.size()):
				game.choose(event.keycode-KEY_1)
			elif event.keycode in [KEY_ESCAPE,KEY_B] and page in ["bag","preview_bag"]:
				close_menu()
			elif event.keycode==KEY_ENTER and choices.size()==1:
				game.choose(0)
			return
		if KEYS.has(event.keycode):
			game.action(KEYS[event.keycode])
			get_viewport().set_input_as_handled()
			return
	if event is InputEventScreenTouch and event.pressed:
		touch = true
		if click(event.position):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and event.device!=-1:
		if click(event.position):
			get_viewport().set_input_as_handled()
			return
	if page!="":
		if event is InputEventMouseMotion:
			hovered = -1
			for i in choices.size():
				if option_rect(i).has_point(event.position):
					hovered = i
			queue_redraw()
		return
	super._input(event)

func label(s: String, pos: Vector2, px: int, tint := WHITE, centered := false) -> void:
	var f := ThemeDB.fallback_font
	if centered:
		pos.x -= f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*0.5
	draw_string(f,pos.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func panel(r: Rect2, color := INK, edge := Color("87bcb84a")) -> void:
	draw_rect(r,color)
	draw_rect(r,edge,false,1.0)

func meter(pos: Vector2, width: float, ratio: float, color: Color) -> void:
	draw_rect(Rect2(pos,Vector2(width,8)),Color("08161d"))
	draw_rect(Rect2(pos,Vector2(width*clampf(ratio,0,1),8)),color)

func draw_page() -> void:
	if page in ["opened","refine","inspect"]:
		draw_aperture()
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("03121c87"))
	var c := size/2
	var frame := Rect2(c-Vector2(414,222),Vector2(828,444))
	panel(frame,Color("112633fc"),Color("b09d70"))
	draw_rect(Rect2(frame.position,Vector2(828,4)),GOLD)
	var ribbon := "蛊 道  ·  南 疆     /     第 一 卷    魔 性 不 改"
	if page=="story":
		ribbon = game.journey.scene_heading()
	elif page in ["river_intro","preview_river"] or (game.journey and game.journey.area==5):
		ribbon = "蛊 道  ·  南 疆     /     第 二 卷    魔 子 出 山"
	label(ribbon,c+Vector2(0,-174),18,GOLD,true)
	label(title,c+Vector2(0,-111),39,WHITE,true)
	var lines := body.split("\n")
	for i in lines.size():
		label(lines[i],c+Vector2(0,-63+i*34),20,FAINT,true)
	for i in choices.size():
		var rect := option_rect(i)
		var selected := i==hovered or hovered==-1 and i==0
		var tint := GOLD if selected else TEAL
		panel(rect,Color("33403d") if selected else Color("183b44"),tint)
		var parts: PackedStringArray = choices[i].split("\n")
		for j in parts.size():
			var offset := float(j-(parts.size()-1)*0.5)*34
			label(parts[j],rect.get_center()+Vector2(0,offset+8),24 if j==0 else 19,tint if j==0 else WHITE,true)
		if not touch:
			label(str((i+1)%10),rect.position+Vector2(10,22),15,tint)
	if can_toggle_motion():
		panel(detail_rect(),Color("102730ed"),TEAL)
		label("战斗特效    "+("精简" if game.contact.simple_fx else "完整"),detail_rect().get_center()+Vector2(0,8),23,TEAL,true)
		panel(motion_rect(),Color("102730ed"),TEAL)
		label("镜头动效    "+("关" if game.contact.reduce_motion else "开"),motion_rect().get_center()+Vector2(0,8),23,TEAL,true)
	if not touch:
		label("点选  /  数字键选择",c+Vector2(0,203),16,FAINT,true)

func map_point(p: Vector3) -> Vector2:
	if game.journey:
		return Vector2(size.x-102,198)+Vector2((p.x-game.journey.BASE.x)*2.78,p.z*2.68)
	return Vector2(size.x-102,205)+Vector2(p.x*3.9,p.z*2.37)

func draw_map() -> void:
	panel(map_rect())
	if game.journey:
		var trip = game.journey
		var origin: Vector3 = trip.BASE
		draw_line(map_point(origin),map_point(origin+Vector3.FORWARD*56),Color("537478"),6)
		for route in trip.zone.paths:
			draw_line(map_point(origin+route[0]),map_point(origin+route[1]),Color("629391"),3,true)
		for spot in trip.points.values():
			draw_circle(map_point(spot.global_position),4,TEAL)
		if trip.area==4 and trip.zone.props.veil.visible:
			var q := map_point(origin+Vector3.FORWARD*41)
			draw_line(q-Vector2(40,0),q+Vector2(40,0),Color("ec6262"),3)
		if trip.area==5:
			for rock in trip.zone.rocks:
				draw_circle(map_point(origin+rock),4,Color("f89765"))
	for s in ([] if game.journey else [-1,1]):
		var road := PackedVector2Array()
		for p in [Vector3.ZERO,Vector3(0,0,-22),Vector3(8*s,0,-22),Vector3(8*s,0,-54),Vector3(0,0,-54),Vector3(0,0,-67)]:
			road.append(map_point(p))
		draw_polyline(road,Color("629391") if s!=game.route else Color("d9ac67"),4,true)
	draw_circle(map_point(game.goal),7,GOLD)
	for wolf in game.wolves:
		draw_circle(map_point(wolf.position),4,Color("ff674b"))
	var dot := map_point(location)
	draw_line(dot,dot+Vector2.UP.rotated(-game.movement_yaw())*14,WHITE,3)
	draw_circle(dot,5,WHITE)
	label("回正视角" if touch else "回正视角  F",Vector2(size.x-102,241),17,FAINT,true)
	panel(bag_rect())
	label("行囊" if touch else "行囊   B",bag_rect().get_center()+Vector2(0,7),20,GOLD,true)

# Project the combat radius into the floor plane, even at the edges of a wide screen.
func landing_ring(at: Vector3, radius: float, tint: Color, fill := 0., progress := 1.) -> void:
	var rim := PackedVector2Array()
	for i in 32:
		rim.append(game.camera.unproject_position(at+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/32.)*radius))
	if fill>0:
		draw_colored_polygon(rim,Color(tint,fill))
	rim.append(rim[0])
	if progress<1.:
		draw_polyline(rim,Color(tint,.3),1.5,true)
		rim.resize(clampi(1+ceili(32.*progress),2,33))
	draw_polyline(rim,tint,2.5,true)

func draw_response() -> void:
	if game.feedback!="闪避" or game.feedback_left<=0 or game.camera.is_position_behind(game.feedback_origin):
		return
	var u: float = 1.-game.feedback_left/.36
	var p: Vector2 = game.camera.unproject_position(game.feedback_origin+Vector3.UP)
	var tint: Color = {"弹反":GOLD,"闪避":TEAL,"受击":Color("fa7656"),"格挡":WHITE}[game.feedback]
	tint.a = 1.-u
	for i in 8:
		var ray := Vector2.RIGHT.rotated(i*PI/4)
		draw_line(p+ray*(24.+u*57.),p+ray*(38.+u*57.),tint,3,true)

func draw_world_hints() -> void:
	draw_response()
	for wolf in game.wolves:
		var pt: Vector3 = wolf.position+Vector3.UP*(2.8 if wolf.chief else 1.58)
		var hidden: bool = game.camera.is_position_behind(pt)
		var p: Vector2 = Vector2.ZERO if hidden else game.camera.unproject_position(pt)
		if hidden or not Rect2(Vector2.ZERO,size).has_point(p):
			if wolf.warning.visible or wolf.blast>0:
				var rel: Vector3 = (wolf.position-game.hero.position).rotated(Vector3.UP,-game.movement_yaw())
				var ray := Vector2(rel.x,rel.z).normalized()
				var mark := size*.5+ray*minf(size.y*.27,228.)
				var tip := mark+ray*52.
				var edge := ray.orthogonal()*11.
				var color := Color("ff7654") if wolf.tell() in ["弹反！","闪避！"] else GOLD
				draw_colored_polygon(PackedVector2Array([tip+ray*21.,tip+edge,tip-edge]),color)
				panel(Rect2(mark-Vector2(48,21),Vector2(96,42)))
				label(wolf.tell(),mark+Vector2(0,7),21,color,true)
			continue
		p.y = clampf(p.y,80,size.y-78)
		p.x = clampf(p.x,76,size.x-76)
		var danger: bool = wolf.tell() in ["弹反！","闪避！"]
		if game.contact.simple_fx and not danger and not wolf.warning.visible and wolf.blast<=0:
			meter(p-Vector2(40,6),80,float(wolf.hp)/wolf.max_hp,Color("f08b66"))
			continue
		var box := Rect2(p-Vector2(58,45),Vector2(116,48))
		var cue_mark := Color("ff744b") if danger else GOLD
		panel(box,Color("651f19ed") if danger else INK,cue_mark if wolf.warning.visible else Color("87bcb84a"))
		var title_text: String = wolf.tell()
		if wolf.warning.visible and not danger and wolf.remaining<=wolf.LOCK_LEAD:
			title_text = "锁定"
		label(title_text,p+Vector2(0,-16),21,GOLD if danger else WHITE,true)
		meter(p+Vector2(-49,-10),98,float(wolf.hp)/wolf.max_hp,Color("f08b66"))
		if wolf.warning.visible:
			var half: float = 58.*wolf.warning_fraction()
			draw_rect(Rect2(p.x-half,p.y-46,2.*half,5),cue_mark)
	if game.wolves.is_empty() and game.beacon.visible:
		var d: Vector3 = game.goal-location
		var delta := wrapf(atan2(-d.x,-d.z)-yaw,-PI,PI)
		if absf(delta)>0.83 and d.length()>1.5:
			var mark := Vector2(size.x/2+(-1 if delta>0 else 1)*364,size.y*0.45)
			draw_circle(mark,29,INK)
			label("‹" if delta>0 else "›",mark+Vector2(0,13),44,GOLD,true)

func draw_stick() -> void:
	var c := center()
	draw_circle(c,81,Color("091e265c"))
	draw_arc(c,81,0,TAU,64,Color("e8f6fe99"),2,true)
	draw_circle(c+movement()*54,30,Color("c8e2ddc2"))

func draw_controls() -> void:
	draw_stick()
	var buttons := action_buttons()
	var cue := ""
	if not game.cave:
		for wolf in game.wolves:
			if wolf.tell()=="闪避！":
				cue = "dodge"
				break
			if wolf.tell()=="弹反！":
				cue = "guard"
	var timers := {"guard":game.guard_cd/0.86,"dodge":game.dodge_cd/0.91,"attack":game.strike_cd/(.46 if game.strike_clip=="Moon" else .32)}
	if game.cave and game.cave.fight:
		var f = game.cave.fight
		if f.has_method("cue_button"):
			cue = f.cue_button()
		var stone: bool = f.get_script()==preload("res://scripts/stone_fight.gd")
		var recovery := .36 if stone and f.strike_clip!="Moon" else .46
		timers = {"attack":f.attack_cd/recovery,"guard":f.guard/(1.05 if stone else .22),"dodge":f.dodge/.85}
	timers.alternate = timers.attack
	for key in buttons:
		var point: Vector2 = buttons[key][0]
		var r: float = buttons[key][1]
		var accent := GOLD if key in ["attack","use"] else TEAL
		var ratio: float = timers.get(key,0.0)
		draw_circle(point,r,Color("623d26ed") if key=="use" else Color("0d2533d9"))
		draw_arc(point,r,0,TAU,64,Color("65858a"),2,true)
		if ratio<1:
			draw_arc(point,r,-PI/2,TAU*(1-ratio)-PI/2,64,accent,3,true)
		var action_name: String = game.interact if key=="use" else LABEL.get(key,"")
		if game.cave:
			action_name = game.cave.PATH[game.cave.point][2]
		if key in ["attack","alternate"]:
			var melee: bool = game.fists_first if key=="attack" else not game.fists_first
			action_name = "拳脚" if melee else "月刃"
		if game.cave and game.cave.fight:
			action_name = game.cave.fight.caption(key)
		if key==cue and ratio<=0:
			accent = GOLD
			if not game.cave:
				action_name = "弹反" if key=="guard" else "闪避"
			draw_arc(point,r+7,0,TAU,48,Color("ff844d"),5,true)
		if key==game.pending:
			draw_arc(point,r+4,0,TAU,48,TEAL,3,true)
		label(action_name,point+Vector2(0,8 if touch else 3),24,accent if ratio<=0 else FAINT,true)
		if not touch:
			label(SHORTCUT[key],point+Vector2(0,27),16,FAINT,true)

func draw_journey() -> void:
	var trip = game.journey
	panel(Rect2(26,171,399,43))
	label(trip.details,Vector2(47,199),18,TEAL)
	if trip.task=="cultivate":
		var c := size/2
		draw_circle(c,138,Color("092335b8"))
		draw_arc(c,85,0,TAU,80,WHITE,3,true)
		var ready: bool = absf(trip.pulse()-0.5)<0.165
		draw_arc(c,46+78*trip.pulse(),0,TAU,80,TEAL if ready else GOLD,6,true)
		label("聚元" if ready else "凝神",c+Vector2(0,8),24,WHITE,true)

func draw_pack() -> void:
	var chief = game.wolves[0]
	var cx := size.x*0.5
	var count: int = game.wolves.size()-1
	var action := "锁定中  ·  集火豪电狼" if game.journey.lock_chief else "可锁定首领，击败它驱散狼群"
	var tint := TEAL
	var timer := 0.0
	var p: Vector2
	for wolf in game.wolves:
		var cue: String = wolf.tell()
		if wolf.blast>0:
			var charge := "连发" if wolf.volley_left==2 else "电流"
			action = charge+"  ·  "+("立即闪避" if wolf.blast<=wolf.ALERT else "横移离开电光")
			tint = Color("ff967c") if wolf.blast<=wolf.ALERT else Color("99eaff")
			timer = wolf.blast/wolf.shot_time
		elif wolf.volley_left>0:
			action = "还有一道电流，继续横移"
			tint = GOLD
		elif wolf.warning.visible:
			action = ("豪电狼冲撞" if wolf.chief else "侧翼扑击")+"  ·  "+("现在弹反！" if wolf.parry_cue() else "准备格挡")
			tint = Color("ff967c") if wolf.parry_cue() else GOLD
			timer = wolf.remaining/wolf.WINDUP
		elif wolf.chief and cue in ["破绽","喘息"]:
			action = "露出破绽，趁机反击"
		if game.camera.is_position_behind(wolf.position):
			continue
		p = game.camera.unproject_position(wolf.position+Vector3.UP*(2.4 if wolf.chief else 1.6))
		if not wolf.chief:
			panel(Rect2(p-Vector2(42,14),Vector2(84,15)))
			meter(p-Vector2(38,11),76,float(wolf.hp)/wolf.max_hp,Color("f09477"))
		if wolf.warning.visible:
			var half: float = 44.*wolf.warning_fraction()
			draw_rect(Rect2(p.x-half,p.y-18,half*2,4),tint)
			label("!",p+Vector2(0,-22),29,tint,true)
		if wolf==game.journey.marked and not wolf.warning.visible:
			var tip := p+Vector2.UP*(6 if wolf.chief else 16)
			draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-10,-13),tip+Vector2(10,-13)]),GOLD)
	panel(Rect2(24,22,277,110))
	label("气血   %d" % game.hp,Vector2(44,55),19,WHITE)
	label("真元   %d" % game.essence,Vector2(169,55),19,WHITE)
	meter(Vector2(44,69),107,game.hp/100.0,Color("ee9579"))
	meter(Vector2(169,69),108,game.essence/game.capacity,TEAL)
	label("狼潮演练    /    侧翼电狼  %d" % count,Vector2(44,110),18,FAINT)
	panel(Rect2(cx-235,22,470,116))
	label("百狼王   ·   豪电狼",Vector2(cx-214,54),22,GOLD)
	label("二阶段" if chief.rapid else "一阶段",Vector2(cx+143,54),18,FAINT)
	meter(Vector2(cx-214,69),428,float(chief.hp)/chief.max_hp,Color("e9785b"))
	draw_rect(Rect2(cx-1,66,2,14),GOLD)
	label(action,Vector2(cx,113),23,tint,true)
	if timer>0:
		meter(Vector2(cx-214,127),428,timer,tint)
	panel(map_rect())
	label("回正视角" if touch else "回正视角  F",map_rect().get_center()+Vector2(0,7),18,WHITE,true)
	panel(bag_rect())
	label("暂停" if touch else "暂停  B",bag_rect().get_center()+Vector2(0,7),20,GOLD,true)
	if not game.save_ok:
		label("存档失败，请检查存储空间",Vector2(34,164),19,Color("ff765c"))

func in_pack() -> bool:
	return game.journey and game.journey.task=="chief" and not game.wolves.is_empty()

func _draw() -> void:
	if not is_instance_valid(game):
		return
	if game.film:
		game.film.draw_hud(self)
		return
	if page!="":
		draw_page()
		return
	game.contact.draw(self,game.camera)
	if game.cave:
		game.cave.draw_hud(self)
		return
	if game.ceremony:
		draw_ceremony()
		return
	if game.main=="":
		return
	if game.damage_cd>0.3 and not game.contact.simple_fx:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.96,0.16,0.09,0.55*(game.damage_cd-0.3)))
	if in_pack():
		draw_response()
		draw_pack()
		draw_controls()
		if game.message_time>0:
			panel(Rect2(size.x/2-237,size.y-97,426,50))
			label(game.message,Vector2(size.x/2-24,size.y-64),19,GOLD,true)
		return
	draw_world_hints()
	if game.manual_aim:
		var reach: float = game.GU[game.moon_id()].reach
		var ray: Vector2 = game.practice_ray(reach)
		var pos: Vector3 = game.hero.position+Vector3.UP*1.22
		var dir := Vector3.FORWARD.rotated(Vector3.UP,yaw)
		var p: Vector2 = game.camera.unproject_position(pos+dir*ray.x)
		var tint := GOLD if ray.y>0 else WHITE
		draw_arc(p,15,0,TAU,36,tint,2,true)
		draw_circle(p,3,tint)
		panel(Rect2(size.x/2-165,25,330,45))
		label("手动瞄准    /    草人 %.1f 米" % game.hero.position.distance_to(game.target.position),Vector2(size.x/2,56),20,tint,true)
	panel(Rect2(26,24,399,147))
	draw_rect(Rect2(26,24,4,147),GOLD)
	var heading: String = game.journey.current_label() if game.journey else ("自由对练" if game.route>0 and game.stage in [3,4,5,6] else "春雨开窍")+"    /    "+game.NODES[game.stage]
	label(heading,Vector2(48,60),20,GOLD)
	if game.journey:
		draw_journey()
	label(game.objective,Vector2(48,96),23)
	label("气血 %d" % game.hp,Vector2(48,126),16,FAINT)
	label("真元 %d / %d" % [game.essence,game.capacity],Vector2(232,126),16,FAINT)
	meter(Vector2(48,140),162,game.hp/100.0,Color("ee9579"))
	meter(Vector2(232,140),162,game.essence/game.capacity,TEAL)
	draw_map()
	draw_controls()
	if game.message_time>0:
		panel(Rect2(size.x/2-235,size.y-101,402,53))
		label(game.message,Vector2(size.x/2-34,size.y-67),20,GOLD,true)
	elif game.stage==game.Step.TRAIN:
		var help := "左侧摇杆移动    右侧拖动转向" if touch else "WASD 移动    按住鼠标右键转向"
		panel(Rect2(size.x/2-202,size.y-95,404,49))
		label(help,Vector2(size.x/2,size.y-63),19,WHITE,true)
	if not game.save_ok:
		label("存档失败，请检查存储空间",Vector2(42,202),20,Color("ff583b"))

func draw_ceremony() -> void:
	var intro = game.ceremony
	panel(Rect2(26,24,414,128))
	draw_rect(Rect2(26,24,4,128),GOLD)
	label("学堂蛊室   /   第 8 节" if intro.room else "开窍大典   /   学员 "+game.player_name,Vector2(47,59),20,GOLD)
	label(game.objective,Vector2(47,95),23)
	if intro.room:
		label("乙等资质    ·    青铜元海  六成四",Vector2(47,131),18,TEAL)
	else:
		meter(Vector2(48,121),226,float(intro.steps)/intro.STEPS,TEAL)
		label("花海  %02d 步" % intro.steps,Vector2(300,132),19,TEAL)
	for i in 2:
		var r := Rect2(size.x-173,24+65*i,147,54)
		panel(r)
		var caption := "回正视角" if i==0 else "行囊"
		label(caption+("" if touch else ("   F" if i==0 else "   B")),r.get_center()+Vector2(0,7),19,GOLD,true)
	if not game.save_ok:
		label("存档失败，请检查存储空间",Vector2(42,188),20,Color("ff765c"))
	draw_controls()
	draw_world_hints()
	var tip := "左侧摇杆移动    右侧拖动转向" if touch else "WASD 移动    按住鼠标右键转向"
	if not intro.room and intro.steps>0:
		tip = "希望蛊汇入体内    ·    越往深处，压力越大"
	panel(Rect2(size.x/2-225,size.y-96,450,52))
	label(tip,Vector2(size.x/2,size.y-63),19,WHITE,true)

func draw_sea(p: Vector2, ratio: float, t: float) -> void:
	draw_circle(p,103,Color("0a202b"))
	for i in 64:
		var a := i*TAU/64
		var v := Vector2(cos(a),sin(a))
		draw_line(p+v*106,p+v*(113 if i%8==0 else 109),Color("658886"),1.5,true)
	for layer in 3:
		var bottom := PackedVector2Array()
		var rim := PackedVector2Array()
		for i in 101:
			var x := (i-50.0)/50
			var extent := sqrt(maxf(0,1-x*x))
			var y := clampf(1-2*ratio+sin(7*x+t*1.7+layer*2)*0.045+0.035*layer,-extent,extent)
			if y<extent and ratio>0:
				rim.append(p+Vector2(x,y)*98)
				bottom.append(p+Vector2(x,extent)*98)
		if rim.size()>1:
			bottom.reverse()
			draw_colored_polygon(rim+bottom,[Color("3c9483"),Color("26786e"),Color("17554f")][layer])
			draw_polyline(rim,Color("91dfbd"),1.6,true)
	draw_arc(p,100,0,TAU,120,Color("e3fff7"),2.3,true)
	draw_arc(p,103,t,t+1.35,50,Color("feffd9"),2,true)

func draw_moon(p: Vector2, progress: float) -> void:
	for i in 4:
		draw_circle(p,108-i*11,Color("65caff08"))
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 101:
		var a := (i/50.0-1)*1.53
		var x := sin(a)*102
		outer.append(p+Vector2(x,cos(a)*102-46).rotated(-0.38))
		inner.append(p+Vector2(x,cos(a)*54-46).rotated(-0.38))
	for i in 100:
		var green := minf(i+0.5,99.5-i)<progress*50
		var edge := Color("8ff7c3") if green else Color("95deff")
		var base := Color("21836d") if green else Color("316db6")
		draw_polygon(PackedVector2Array([outer[i],outer[i+1],inner[i+1],inner[i]]),PackedColorArray([base,base,edge,edge]))
	draw_polyline(outer,Color("dbfbff"),1.8,true)
	draw_polyline(inner,Color("dbfbff"),1.8,true)

func draw_aperture() -> void:
	var c := size/2
	var intro = game.ceremony
	var refining := page=="refine"
	var t := Time.get_ticks_msec()*0.001
	var remaining: float = intro.flow/0.7 if refining else 0
	var sea: float = lerpf(game.essence,intro.old_sea,remaining) if refining else game.essence
	var ratio: float = lerpf(intro.work,intro.old_work,remaining)/intro.NEED if refining else 0
	draw_rect(Rect2(Vector2.ZERO,size),Color("03131bc4"))
	panel(Rect2(c-Vector2(450,266),Vector2(900,532)),Color("0c202afc"),Color("ad9b70"))
	draw_line(c+Vector2(-448,-265),c+Vector2(448,-265),GOLD,3)
	label("第 10 节    /    回家潜修     ·     时间压缩演练" if refining else "第 5–7 节    /    同届学员演练",c+Vector2(0,-219),18,GOLD,true)
	label(("本命蛊炼成" if ratio>=1 else "炼化月光蛊") if refining else ("开窍成功" if page=="opened" else "内视空窍"),c+Vector2(0,-164),36,WHITE,true)
	var left := c+Vector2(-207,-31)
	draw_sea(left,sea/100,t)
	label("青铜元海   %d / %d" % [roundi(sea),game.capacity],left+Vector2(0,140),20,TEAL,true)
	if refining:
		var right := c+Vector2(207,-31)
		draw_moon(right,ratio)
		label("月光蛊   %d%%" % roundi(ratio*100),right+Vector2(0,140),20,TEAL,true)
		label("元石  ×  %d" % intro.stones,c+Vector2(0,-52),21,GOLD,true)
		label("留三块作食料费",c+Vector2(0,-21),16,FAINT,true)
		meter(c+Vector2(-74,6),148,ratio,TEAL)
		var tip: String = intro.note
		if tip=="":
			tip = "将青铜真元灌入月光蛊。调息省元石，汲取元石能减少进度损失。" if sea>0 else "真元已尽，请先调息或汲取元石。"
		if ratio>=1:
			tip = "月光蛊已炼为本命蛊，催发一次月刃消耗一成真元。"
		label(tip,c+Vector2(0,139),18,FAINT,true)
	else:
		var x := c.x-23
		label(game.player_name+"    ·    一转初阶",Vector2(x,c.y-89),24,GOLD)
		label("花海三十二步    ·    乙等资质",Vector2(x,c.y-45),22,WHITE)
		label("希望蛊凝成光膜，撑起球形空窍。",Vector2(x,c.y-4),19,FAINT)
		label("青铜元海最多占空窍的六成四。",Vector2(x,c.y+31),19,FAINT)
		label("步数、资质和初始元石为试玩设定。",Vector2(x,c.y+89),17,TEAL)
	for i in choices.size():
		var r := option_rect(i)
		var muted: bool = remaining>0 or (choices.size()==3 and (i==0 and sea==0 or i>0 and sea>=game.capacity or i==2 and intro.stones<=3))
		var ink := Color("749091") if muted else (GOLD if i==hovered or i==0 else TEAL)
		panel(r,Color("142e36") if muted else Color("20414a"),ink)
		label(choices[i],r.get_center()+Vector2(0,8),22,ink,true)
		if not touch:
			label(str(i+1),r.position+Vector2(10,21),15,ink)
	if not game.save_ok:
		label("存档失败，请检查存储空间",c+Vector2(0,249),18,Color("ff8065"),true)

