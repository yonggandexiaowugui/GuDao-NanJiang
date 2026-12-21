extends Node

# Simulation time only. No global time scaling or extra hit detection.
const TINT := {"fist":Color("ffc476"),"finish":Color("ff9844"),"cut":Color("94eeff"),
	"guard":Color("9adedc"),"parry":Color("ffe299"),"hurt":Color("f67057")}
const FORCE := {"fist":.026,"finish":.066,"cut":.018,"guard":.025,"parry":.064,"hurt":.046}
var bursts := []
var kick := Vector2.ZERO
var age := 0.
var push := 0.
var impulse := 0.
var impact_time := 1.
var voices := []
var samples := {}
var slot := 0
var sound_gap := 0.
var reduce_motion := false
var simple_fx := false

func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 4:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3758
	for kind in TINT:
		var metal: bool = kind in ["guard","parry"]
		var sharp: bool = kind=="cut"
		var low: bool = kind in ["hurt","finish"]
		var n := 8520 if metal else 4760
		var pcm := PackedByteArray()
		pcm.resize(2*n)
		var bass := 0.
		for j in n:
			var t := j/22050.
			var noise := rng.randf_range(-1.,1.)
			bass = .69*bass+.31*noise
			var trans := noise*exp(-t*143.)*.39
			var weight := sin(TAU*(t*(58. if low else 89.)+1.45*(1.-exp(-60.*t))))
			var value := trans+(.66*weight+.51*bass)*exp(-t*(18. if low else 27.))
			if metal:
				var pitch := 1182. if kind=="parry" else 692.
				value = .56*value+.36*exp(-12.*t)*(sin(TAU*pitch*t)+.44*sin(TAU*pitch*1.58*t))
			elif sharp:
				value = .48*value+.48*(noise-bass)*exp(-t*24.)+.2*sin(TAU*(710.-920.*t)*t)*exp(-t*26.)
			value *= minf(1.,t*1400.)*minf(1.,(n-j)/330.)
			pcm.encode_s16(j*2,roundi(clampf(value,-1.,1.)*30000))
		var sample := AudioStreamWAV.new()
		sample.format = AudioStreamWAV.FORMAT_16_BITS
		sample.mix_rate = 22050
		sample.data = pcm
		samples[kind] = sample

# A combatant's mesh owns its transient highlight. Shared materials never change.
const RIM := preload("res://scripts/hit_rim.gdshader")
var spare_rims: Array[ShaderMaterial] = []

# Reuse the existing CC0 edge highlight for protective gu and attack cues.
static func highlight(color: Color, strength: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = RIM
	mat.set_shader_parameter("custom_color",color)
	mat.set_shader_parameter("flash",strength)
	return mat

static func shield(node: MeshInstance3D, tint: Color) -> void:
	var shell := SphereMesh.new()
	shell.radial_segments = 20
	shell.rings = 10
	shell.radius = .57
	shell.height = 2.14
	node.mesh = shell
	node.material_override = highlight(tint,.88)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func release_rim(fx: Dictionary) -> void:
	if fx.rim and is_instance_valid(fx.surface) and fx.surface.material_overlay==fx.rim:
		fx.surface.material_overlay = null
	if fx.rim:
		spare_rims.append(fx.rim)
		fx.rim = null

func clear(camera: Camera3D) -> void:
	for fx in bursts:
		release_rim(fx)
	bursts.clear()
	kick = Vector2.ZERO
	push = 0.
	impulse = 0.
	impact_time = 1.
	camera.h_offset = 0.
	camera.v_offset = 0.
	sound_gap = 0.
	for voice in voices:
		voice.stop()

func emit_at(at: Vector3, kind: String, side := 1., wait := 0., surface: MeshInstance3D = null) -> void:
	if bursts.size()>=8:
		release_rim(bursts.pop_front())
	bursts.append({"point":at,"kind":kind,"side":side,"age":-wait,"played":false,"surface":surface,"rim":null})

func tick(dt: float, camera: Camera3D, paused: bool) -> void:
	for voice in voices:
		if voice.stream_paused!=paused:
			voice.stream_paused = paused
	if reduce_motion:
		kick = Vector2.ZERO
		impulse = 0.
		push = 0.
		camera.h_offset = 0.
		camera.v_offset = 0.
	if paused:
		return
	sound_gap = maxf(0.,sound_gap-dt)
	for i in range(bursts.size()-1,-1,-1):
		var fx: Dictionary = bursts[i]
		fx.age += dt
		if fx.rim:
			if fx.age>=.11 or reduce_motion:
				release_rim(fx)
			else:
				fx.rim.set_shader_parameter("flash",1.-fx.age/.11)
		if fx.age>=.26:
			bursts.remove_at(i)
		elif fx.age>=0 and not fx.played:
			fx.played = true
			if not reduce_motion and fx.age<.11 and is_instance_valid(fx.surface) and not fx.surface.material_overlay:
				if spare_rims.is_empty():
					fx.rim = ShaderMaterial.new()
					fx.rim.shader = RIM
				else:
					fx.rim = spare_rims.pop_back()
				fx.rim.set_shader_parameter("custom_color",TINT[fx.kind])
				fx.rim.set_shader_parameter("flash",1.-fx.age/.11)
				fx.surface.material_overlay = fx.rim
			var force: float = FORCE[fx.kind]
			if not reduce_motion and fx.kind in ["finish","parry","hurt"]:
				impact_time = 0.
				impulse = -.12 if fx.kind=="hurt" else (.26 if fx.kind=="parry" else .18)
			if not reduce_motion and force>=kick.length()*.85:
				age = 0.
				kick = Vector2(.64*fx.side,.78)*force
			if not voices.is_empty() and (sound_gap<=0 or force>.04):
				var source: AudioStreamPlayer = voices[slot]
				source.stream = samples[fx.kind]
				source.pitch_scale = 1.+.038*(slot-2)
				source.volume_db = -10. if force>.04 else -12.
				source.play()
				slot = (slot+1)%voices.size()
				sound_gap = .064
	impact_time += dt
	push = impulse*smoothstep(0.,.045,impact_time)*(1.-smoothstep(.045,.25,impact_time))
	age += dt
	if age>.16 or reduce_motion:
		kick = Vector2.ZERO
	var decay := exp(-age*23.)
	camera.h_offset = kick.x*decay*sin(89.*age)
	camera.v_offset = kick.y*decay*sin(108.*age)

const FLARE := preload("res://assets/kenney/flare_01.png")
const STAR := preload("res://assets/kenney/star_01.png")

func draw(ui, camera: Camera3D) -> void:
	for fx in bursts:
		if fx.age<0 or camera.is_position_behind(fx.point):
			continue
		var p := camera.unproject_position(fx.point)
		var t: float = clampf(fx.age/.26,0.,1.)
		var u := 1.-pow(1.-t,3.)
		var tint: Color = TINT[fx.kind]
		var heavy: bool = fx.kind in ["parry","finish"]
		var r := (75. if heavy else 47.)*(.66 if simple_fx or reduce_motion else 1.)
		if t<.45 and not simple_fx:
			var extent := Vector2.ONE*r*(1.65 if heavy else 1.4)*(1.-t)
			ui.draw_texture_rect(FLARE,Rect2(p-extent,extent*2),false,Color(tint.lerp(Color.WHITE,.52),1.-t/.45))
		if fx.kind=="cut":
			var dir := Vector2(.97,.24*fx.side)
			ui.draw_line(p-dir*(1.-t)*53.,p+dir*(27.+u*61.),Color(tint,1.-t),4.*(1.-t)+.5,true)
		if heavy or fx.kind=="guard":
			ui.draw_arc(p,r*(.22+.67*u),.1,TAU-.1,40,Color(tint,.87*(1.-t)),3.6-2.7*t,true)
		if heavy and not reduce_motion and not simple_fx:
			# Short radial streaks for a deflection, directional spray for a kick.
			var center := -1.57 if fx.kind=="finish" else .22
			var fan := 2.25 if fx.kind=="finish" else TAU
			for i in 7:
				var ray := Vector2.RIGHT.rotated(center+fan*(i/7.-.5))
				var end := p+ray*(.39+u*(.78+.13*(i%3)))*r
				ui.draw_line(end-ray*(1.-t)*(17.+8.*(i%3)),end,Color(tint,1.-t),2.4-t,true)
		ui.draw_set_transform(p,.38*fx.side+t*.36,Vector2.ONE)
		var span := Vector2(1.,.76)*r*(.62+.69*u)
		ui.draw_texture_rect(STAR,Rect2(-span,span*2.),false,Color(tint.lerp(Color.WHITE,.44),1.-t))
		ui.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
