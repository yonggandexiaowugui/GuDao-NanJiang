extends "res://scripts/replay_arena.gd"

var wolf: Node3D
var body: Node3D
var head: Node3D
var jaw: Node3D
var legs := []
var aura: OmniLight3D

func build_wolf() -> void:
	wolf = group(self)
	shape(wolf,Vector3.UP*0.061,Vector3(3.54,0.03,5.7),"080e22a1",true)
	body = group(wolf)
	shape(body,Vector3(0,1.73,-0.34),Vector3(2.48,2.18,4.12),"1d2a46",true)
	shape(body,Vector3(0,2,0.76),Vector3(2.84,2.75,2.42),"364560",true)
	shape(body,Vector3(0,1.82,-2.44),Vector3(0.75,0.75,2.56),"243951",true).rotation.x = -0.51
	head = group(body,Vector3(0,2.26,1.47))
	shape(head,Vector3.ZERO,Vector3(2.06,1.88,1.91),"42506a",true)
	shape(head,Vector3(0,-0.19,0.91),Vector3(1.04,0.65,1.48),"8f9eae",true)
	shape(head,Vector3(0,-0.14,1.52),Vector3(0.68,0.37,0.41),"141928",true)
	jaw = group(head,Vector3(0,-0.53,0.47))
	shape(jaw,Vector3(0,0,0.47),Vector3(0.87,0.29,1.21),"576984",true)
	for side in [-1,1]:
		for front in [-1,1]:
			var limb := group(body,Vector3(0.79*side,1.52,front*1.05))
			legs.append(limb)
			shape(limb,Vector3.DOWN*0.57,Vector3(0.61,1.41,0.64),"28364c")
			shape(limb,Vector3(0,-1.23,0.16),Vector3(0.76,0.5,1.05),"525e72",true)
			for toe in [-1,0,1]:
				shape(limb,Vector3(toe*0.19,-1.32,0.57),Vector3(0.1,0.16,0.32),"a8c0db",true)
		shape(head,Vector3(side*0.7,0.87,-0.13),Vector3(0.47,1.12,0.43),"243248").rotation.z = -side*0.3
		shape(head,Vector3(side*0.53,0.13,0.79),Vector3(0.39,0.13,0.15),"a9ffcf",true,true).rotation.z = side*0.32
		shape(head,Vector3(side*0.34,-0.5,1.23),Vector3(0.13,0.39,0.15),"eee6cd",true)
		for i in 5:
			var pos := Vector3(side*(1.08-i*0.085),2.53-i*0.13,0.89-i*0.55)
			shape(body,pos,Vector3(0.65,0.86,1.29),"536589",true).rotation.x = 0.57
			shape(body,pos+Vector3.UP*0.42,Vector3(0.12,0.1,0.84),"68cfff",false,true).rotation.x = 0.63
	aura = OmniLight3D.new()
	head.add_child(aura)
	aura.position = Vector3(0,0.1,1.87)
	aura.omni_range = 5
