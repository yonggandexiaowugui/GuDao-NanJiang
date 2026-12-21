extends "res://check_chapter.gd"

# Inspect the same resources as combat in a neutral light, with a temporary preview scene.
var lens := Camera3D.new()
var studio := Node3D.new()

func photo(tag: String, eye: Vector3, focus: Vector3) -> void:
	lens.position = eye
	lens.look_at(studio.global_position+focus)
	await process_frame
	await process_frame
	await shoot("beast-"+tag)

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	game = preload("res://scenes/preview.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	ui = game.controls
	game.tutorial = true
	game.enter(game.Step.LONE,true)
	game.set_physics_process(false)
	game.set_process(false)
	ui.hide()
	game.add_child(studio)
	studio.position = Vector3(780,0,0)
	studio.add_child(lens)
	lens.current = true
	lens.fov = 35.
	lens.far = 27.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1b2c36")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9ddea")
	env.ambient_light_energy = .65
	lens.environment = env
	var key_light := DirectionalLight3D.new()
	studio.add_child(key_light)
	key_light.rotation_degrees = Vector3(-38,142,0)
	key_light.light_color = Color("ffe4bd")
	key_light.light_energy = .48
	key_light.shadow_enabled = true
	key_light.directional_shadow_max_distance = 11.
	var floor_node = game.part(studio,Vector3.DOWN*.112,Vector3(36,.2,36),"253238")
	if OS.get_cmdline_user_args().has("--reel"):
		floor_node.material_override = preload("res://scripts/terrain_art.gd").stone(2,Color("2d4046"),Vector2(18.,18.))
		env.fog_enabled = true
		env.fog_density = .033
		env.fog_light_color = Color("223641")
		env.fog_sky_affect = 0.
		shots = false
	var wolf = game.wolves[0]
	wolf.reparent(studio,false)
	wolf.position = Vector3.ZERO
	wolf.rotation = Vector3.ZERO
	wolf.heading = Vector3.FORWARD
	wolf.travel = 2.85
	check(wolf.chest.skin!=null and wolf.player.has_animation("Gallop_Jump"),"Wolf rig missing")
	await photo("wolf",Vector3(2.66,1.55,-2.43),Vector3(0,.65,0))
	wolf.enter(wolf.Mode.CROUCH,wolf.WINDUP)
	game.hero.position = Vector3.FORWARD*2.85
	game.hero.hide()
	for i in 53:
		wolf.tick(1./60.)
	check(wolf.state==wolf.Mode.CROUCH and wolf.last_clip=="Attack","Windup pose missing")
	await photo("prepare",Vector3(2.75,1.31,-2.35),Vector3(0,.6,0))
	for i in 13:
		wolf.tick(1./60.)
	check(wolf.state==wolf.Mode.LEAP and wolf.last_clip=="Gallop_Jump","Leap pose missing")
	await photo("leap",wolf.position+Vector3(3.85,1.39,-1.36),wolf.position+Vector3(0,1.04,0))
	wolf.hide()
	var monkey := preload("res://scripts/stone_macaque.gd").new()
	var king := preload("res://scripts/stone_macaque.gd").new(true)
	studio.add_child(monkey)
	studio.add_child(king)
	king.position.x = -.57
	monkey.position.x = .67
	king.rotation.y = -.13
	monkey.rotation.y = .28
	check(monkey.skin.mesh==king.skin.mesh and monkey.bones!=king.bones,"Mesh or skeleton sharing")
	check(monkey.bones.get_bone_count()==13,"Macaque rig incomplete")
	var rest := monkey.bones.get_bone_pose_rotation(monkey.ids.TailEnd)
	monkey.pose(.24,0,.4,true)
	king.pose(.82,1,.41)
	check(not rest.is_equal_approx(monkey.bones.get_bone_pose_rotation(monkey.ids.TailEnd)),"Static tail")
	await photo("pair",Vector3(1.12,1.43,-3.57),Vector3(0,.91,0))
	king.pose(.26,2,.49)
	monkey.pose(.23,4,.1)
	await photo("dive",Vector3(2.59,1.79,-3.27),Vector3(0,.97,0))
	king.hide()
	monkey.hide()
	var shell := preload("res://scripts/centipede_shell.gd").new()
	studio.add_child(shell)
	var links: Array[Node3D] = []
	for i in 15:
		var link := Node3D.new()
		studio.add_child(link)
		link.position = Vector3(-.32*sin(i*.53),.31+.73*pow(1.-i/14.,5),i*.30-1.97)
		link.rotation.y = -.48*cos(i*.53)
		link.rotation.x = .43*pow(1.-i/14.,4)
		link.scale = Vector3.ONE*(1.2 if i==0 else 1.-i*.026)
		links.append(link)
	shell.build(links.size())
	shell.update_links(links,.3,.8,false,false)
	var prev := shell.legs.get_instance_transform(2)
	shell.update_links(links,.46,.8,false,false)
	check(shell.plates.instance_count==14 and shell.teeth.instance_count==30 and shell.get_child_count()==6,"Shell budget")
	if shots:
		check(not prev.is_equal_approx(shell.legs.get_instance_transform(2)),"Static legs")
	await photo("centipede",Vector3(3.45,3.06,-3.66),Vector3(0,.58,-.77))
	if OS.get_cmdline_user_args().has("--reel"):
		await reel(wolf,monkey,king,shell,links)
	game.queue_free()
	await process_frame
	print("PASS four creature rigs, shared mesh, lift, lunge and carapace")
	quit(1 if failed else 0)


func reel(wolf,monkey,king,shell,links) -> void:
	var caption := Label.new()
	caption.position = Vector2(56,50)
	caption.add_theme_font_size_override("font_size",36)
	caption.add_theme_color_override("font_color",Color("ffdfa3"))
	caption.add_theme_color_override("font_outline_color",Color("0f1c23"))
	caption.add_theme_constant_override("outline_size",5)
	game.add_child(caption)
	var note := Label.new()
	note.position = Vector2(56,108)
	note.add_theme_font_size_override("font_size",20)
	note.add_theme_color_override("font_color",Color("d7e5e3"))
	note.add_theme_constant_override("outline_size",4)
	game.add_child(note)
	var tick := 1./30.
	monkey.skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	king.skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for part in shell.get_children():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for frame in 360:
		var take := frame/120
		var t := (frame%120)*tick
		var focus := Vector3.ZERO
		var eye := Vector3.ZERO
		if frame%120==0:
			caption.text = ["野狼","玉眼石猴  ·  石猴王","锯齿金蜈"][take]
			note.text = ["低伏   /   扑击   /   受击","蓄力   /   头槌   /   退避","游走   /   抬首   /   绞磨"][take]
			wolf.visible = take==0
			king.visible = take==1
			monkey.visible = take==1
			shell.visible = take==2
		if take==0:
			wolf.rotation.y = 0.
			wolf.position = Vector3.ZERO
			wolf.body.rotation = Vector3.ZERO
			wolf.body.position = Vector3.ZERO
			wolf.velocity = Vector3.ZERO
			wolf.hit_flash = 0.
			if t<.94:
				wolf.state = wolf.Mode.STALK
				wolf.velocity = Vector3.FORWARD*2.15
				wolf.position.z = (.94-t)*1.55
			elif t<1.99:
				wolf.state = wolf.Mode.CROUCH
				wolf.remaining = 1.99-t
				wolf.body.position.z = .22*(t-.94)
			elif t<2.54:
				wolf.state = wolf.Mode.LEAP
				var k := (t-1.99)/.55
				wolf.remaining = (1.-k)*wolf.FLIGHT
				wolf.position.z=-2.35*k
				wolf.body.position.y=.42*sin(PI*k)
			else:
				wolf.position.z=-2.35
				wolf.state = wolf.Mode.RECOVER if t<3.16 else wolf.Mode.STUN
				wolf.remaining = 1.24-(t-2.54) if t<3.16 else 1.55-(t-3.16)
			wolf.pose_wolf(tick)
			focus=wolf.position+Vector3(0,.76+.25*sin(PI*clampf((t-1.99)/.55,0.,1.)),0)
			eye=focus+Vector3(3.63,.83,-2.78).rotated(Vector3.UP,.16-.11*t)
		elif take==1:
			var u := clampf((t-1.32)/.58,0.,1.)
			monkey.position=Vector3(.78,.91*sin(u*PI),.38-u*1.16)
			monkey.rotation.x = lerpf(-.13,.38,u)*(1.-smoothstep(1.9,2.42,t))
			if t<1.32:
				monkey.pose(t,1,(t-.44)/.88)
			elif t<1.9:
				monkey.pose(t,2,u)
			else:
				monkey.pose(t,3,(t-1.9)/.69)
			var k := clampf((t-2.45)/.52,0.,1.)
			king.rotation.y = -.29
			king.position.z = .45-k*1.08+.48*smoothstep(3.,3.57,t)
			king.position.y = .41*sin(PI*k)
			if t<2.45:
				king.pose(t,1,(t-1.64)/.81)
			elif t<2.97:
				king.pose(t,2,k)
			else:
				king.pose(t,5,(t-2.97)/.83,true)
			focus = Vector3(.0,.96,-.22)
			eye=focus+Vector3(1.94,.75,-4.94).rotated(Vector3.UP,(t-2.)*.126)
		else:
			var alert := smoothstep(.84,1.76,t)*(1.-smoothstep(2.38,2.79,t))
			var grip := smoothstep(2.43,3.44,t)
			for i in links.size():
				var link = links[i]
				var h := pow(1.-i/14.,4.)
				var angle: float = i*.35+.16
				var walk := Vector3(.37*sin(i*.53+t*3.),.31+alert*1.04*h,i*.3-1.64-.45*t)
				link.position = walk.lerp(Vector3(-.84*sin(angle),1.3-i*.058,-.84*cos(angle)-1.25),grip)
				link.rotation.y = lerp_angle(.5*cos(i*.53+t*3.),angle-PI/2,grip)
				link.rotation.x = alert*.53*h
			shell.update_links(links,t,alert,t>=2.43,false)
			focus=Vector3(0,.43+.29*alert+.43*grip,-.45-t*.37)
			eye=focus+Vector3(3.43,2.25,-3.1).rotated(Vector3.UP,.24-.11*t)*(1.14-.22*grip)
		lens.position=eye
		lens.look_at(studio.global_position+focus)
		await process_frame
