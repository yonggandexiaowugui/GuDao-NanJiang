extends Node3D

# Phase inputs are normalized by the existing encounter clock. No autoplay or root motion.
const BASE := preload("res://assets/StoneMacaque.glb")
const COAT := preload("res://scripts/stone_coat.gdshader")
var bones: Skeleton3D
var ids := {}
var boss := false
var skin: MeshInstance3D
var coat := ShaderMaterial.new()

func _init(leader := false, dead := false) -> void:
	boss = leader
	var model := BASE.instantiate()
	add_child(model)
	model.rotation.y = PI
	bones = model.find_children("*","Skeleton3D",true,false)[0]
	skin = model.find_children("*","MeshInstance3D",true,false)[0]
	for i in bones.get_bone_count():
		ids[bones.get_bone_name(i)] = i
	coat.shader = COAT
	coat.set_shader_parameter("coat",skin.mesh.surface_get_material(0).albedo_texture)
	coat.set_shader_parameter("tint",Color("99978d" if dead else ("444149" if boss else "555860")))
	coat.set_shader_parameter("jade",Color("4a4b46" if dead else ("ff2411" if boss else "23ff86")))
	coat.set_shader_parameter("dead",1. if dead else 0.)
	skin.material_override = coat
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The king is bulkier. The two variants share the same skin and skeleton.
	scale = Vector3(2.08,1.77,1.84) if boss else Vector3(1.23,1.,1.07)
	pose(0.,0,0.)

func turn(id: String, angles: Vector3) -> void:
	bones.set_bone_pose_rotation(ids[id],Quaternion.from_euler(angles))

# 0 = prowl, 1 = brace, 2 = diving headbutt, 3 = settle, 4 = drop, 5 = retreat
func pose(t: float, phase: int, progress: float, moving := false) -> void:
	var u := clampf(progress,0.,1.)
	var coil := smoothstep(.02,.69,u)*(1.-.36*smoothstep(.88,1.,u)) if phase==1 else 0.
	var dive := sin(PI*u) if phase==2 else 0.
	var settle := 1.-smoothstep(.04,.93,u) if phase==3 else 0.
	var dropping := 1.-u if phase==4 else 0.
	var flinch := sin(u*PI) if phase==5 else 0.
	coat.set_shader_parameter("focus",maxf(coil,dive))
	var stride := sin(t*11.4) if moving else 0.
	var sway := sin(t*3.9)
	var chest := .035*sway+.42*coil+.12*settle-.18*flinch+.14*dive
	var crouch := .087*coil+.04*settle
	var hip: int = ids.Pelvis
	bones.set_bone_pose_position(hip,bones.get_bone_rest(hip).origin+Vector3.UP*(.034*absf(stride)-crouch))
	turn("Back",Vector3(chest,.11*stride,.05*stride+.18*flinch))
	turn("Skull",Vector3(-chest*.58+.12*dive-.1*coil,.05*sin(t*2.7),-.13*flinch))
	turn("TailBase",Vector3(.32*coil-.25*dive,.36*sin(t*4.7)+.44*dive,.27*dropping))
	turn("TailEnd",Vector3(.15*sin(t*6.),.47*sin(t*4.7-.82),-.36*dropping))
	for side in ["L","R"]:
		var sign_side := 1. if side=="L" else -1.
		var step := sign_side*stride
		var reach := .26*step+.46*coil-.28*dive+.31*dropping+.27*flinch
		turn("Shoulder"+side,Vector3(-reach,sign_side*.05*sway,-sign_side*(.04+.18*dropping+.17*dive+.15*flinch)))
		turn("Wrist"+side,Vector3(-.16*coil-.08*step-.12*settle-.23*flinch,0.,sign_side*(.12+.26*flinch)))
		turn("Haunch"+side,Vector3(.14*step-.09*coil+.15*dive,0.,sign_side*.06*coil))
		turn("Paw"+side,Vector3(-.11*step-.17*dive+.08*settle,0.,0.))

