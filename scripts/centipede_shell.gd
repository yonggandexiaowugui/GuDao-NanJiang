extends Node3D

# The encounter supplies each segment transform. All visible limbs, feelers
# and saw rows are instances of six small meshes, shared across all fifteen links.
var plates: MultiMesh
var legs: MultiMesh
var teeth: MultiMesh
var head: MultiMesh
var jaws: MultiMesh
var feelers: MultiMesh
var brood: MultiMesh
var tools := SurfaceTool.new()

func start_mesh() -> void:
	tools.begin(Mesh.PRIMITIVE_TRIANGLES)
	tools.set_smooth_group(-1)

func triangle(a: Vector3,b: Vector3,c: Vector3,paint: Color) -> void:
	tools.set_color(paint)
	tools.add_vertex(a)
	tools.add_vertex(b)
	tools.add_vertex(c)

# Sweep a varying elliptical cross section along a polyline.
func sweep(points: Array, radii: Array, colors: Array, n := 6, flat := 1.) -> void:
	var prev := PackedVector3Array()
	for i in points.size():
		var axis: Vector3 = (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var right := axis.cross(Vector3.UP if absf(axis.y)<.98 else Vector3.BACK).normalized()
		var up := right.cross(axis)
		var row := PackedVector3Array()
		for j in n:
			var a := TAU*j/n
			row.append(points[i]+(right*cos(a)+flat*up*sin(a))*radii[i])
		if i>0:
			for j in n:
				var k := (j+1)%n
				var paint := Color(colors[(i-1)%colors.size()])
				triangle(prev[j],row[j],row[k],paint)
				triangle(prev[j],row[k],prev[k],paint)
		prev = row

func batch(name_id: String, amount: int, metal := .48) -> MultiMesh:
	tools.generate_normals()
	tools.index()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tools.commit()
	tools.clear()
	mm.instance_count = amount
	var surface := MultiMeshInstance3D.new()
	surface.name = name_id
	surface.multimesh = mm
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var metalwork := StandardMaterial3D.new()
	metalwork.vertex_color_use_as_albedo = true
	metalwork.cull_mode = BaseMaterial3D.CULL_DISABLED
	metalwork.metallic = metal
	metalwork.roughness = .32
	surface.material_override = metalwork
	add_child(surface)
	return mm

func build(count: int) -> void:
	start_mesh()
	sweep([Vector3(0,0,-.24),Vector3(0,0,-.17),Vector3(0,0,-.10),Vector3(0,0,.1),Vector3(0,.014,.17),Vector3(0,0,.2),Vector3(0,0,.23)],
		[0.,.21,.32,.345,.323,.235,0.],["21131a","50280e","835019","ce8e2d","472212","371e17"],12,.58)
	sweep([Vector3(0,.14,-.16),Vector3(0,.195,-.015),Vector3(0,.203,.16),Vector3(0,.175,.22)],
		[0.,.069,.04,0.],["e8a738","ffdb68","814421"],5,.51)
	for side in [-1,1]:
		sweep([Vector3(.06*side,.184,-.05),Vector3(.203*side,.153,.053),Vector3(.3*side,.071,-.076)],
			[0.,.025,0.],["573126","f7aa38"],4)
	plates = batch("Scutes",count-1)
	start_mesh()
	sweep([Vector3(0,0,-.36),Vector3(0,0,-.26),Vector3(0,.014,-.08),Vector3(0,0,.12),Vector3(0,0,.24)],
		[0.,.24,.34,.293,0.],["512012","aa6725","7c4519","311a12"],12,.74)
	for side in [-1,1]:
		var eye := Vector3(.192*side,.126,-.22)
		sweep([eye+Vector3.BACK*.106,eye,eye+Vector3.FORWARD*.08],[0.,.106,0.],["2b1010","35110c"],8,.84)
		eye += Vector3(.02*side,.041,-.028)
		sweep([eye+Vector3.BACK*.068,eye,eye+Vector3.FORWARD*.082],[0.,.068,0.],["ff6821","ff3e10"],8)
		sweep([Vector3(0,.18,-.23),Vector3(.13*side,.24,-.055),Vector3(.27*side,.19,.18)],
			[0.,.045,0.],["ffdc75","df8b30"],6)
	head = batch("Crown",1,.29)
	start_mesh()
	sweep([Vector3.ZERO,Vector3(.107,.032,.029),Vector3(.23,-.015,.054),Vector3(.274,-.049,.073),Vector3(.319,-.212,.18),Vector3(.38,-.25,.258)],
		[.012,.056,.037,.049,.018,0.],["63331a","a34b16","ffb03d","7b3619","371817"],5)
	legs = batch("WalkingLegs",count*2,.22)
	start_mesh()
	for k in 3:
		var z := k*.099-.104
		sweep([Vector3(-.044,0,z),Vector3(.077,.018,z-.012),Vector3(.184,.035,z-.101)],
			[.034,.06,0.],["8193ab","e9f8ff"],4,.56)
	teeth = batch("SilverTeeth",count*2,.34)
	start_mesh()
	sweep([Vector3.ZERO,Vector3(.091,.025,-.073),Vector3(.119,.032,-.187),Vector3(.087,.046,-.288),Vector3(-.052,.056,-.39)],
		[.032,.091,.071,.045,0.],["683919","efa739","ffdf97","fff9e2"])
	jaws = batch("Mandibles",2,.24)
	start_mesh()
	sweep([Vector3.ZERO,Vector3(.086,.09,-.128),Vector3(.216,.177,-.209),Vector3(.394,.212,-.32),Vector3(.54,.17,-.52),Vector3(.572,.047,-.64)],
		[.028,.033,.024,.015,.013,0.],["662617","e19334","792e13","ef9728","ffe2a4"],5)
	feelers = batch("Antennae",2,.18)

func build_swarm(count: int) -> void:
	start_mesh()
	for i in 5:
		var origin := Vector3.BACK*.14*i
		sweep([origin+Vector3.FORWARD*.114,origin,origin+Vector3.BACK*.114],
			[0.,.117,0.],["ca5828","f4a446"] if i==0 else ["301821","672818"],6,.74)
		for s in [-1,1]:
			sweep([origin,origin+Vector3(s*.126,-.024,.04),origin+Vector3(s*.193,-.099,.1)],
				[.018,.025,0.],["ad582e","692810"],3)
	brood = batch("Swarm",count,.12)

func update_swarm(swarm: Array) -> void:
	var drawn := 0
	for s in swarm:
		if s.node.visible:
			brood.set_instance_transform(drawn,s.node.transform)
			drawn += 1
	brood.visible_instance_count = drawn

func update_links(body: Array[Node3D], clock: float, alert: float, grinding: bool, subdued: bool) -> void:
	var gait := 0. if subdued else 1.
	var bite := .5+.5*sin(clock*(29. if grinding else 6.))
	head.set_instance_transform(0,body[0].transform)
	for i in body.size():
		var link := body[i].transform
		if i>0:
			plates.set_instance_transform(i-1,link)
		for j in 2:
			var side := float(2*j-1)
			var beat := clock*17.-i*1.08+j*PI
			var leg := Basis(Vector3.UP,-side*(.38+.52*sin(beat)*gait))
			leg = leg.rotated(Vector3.BACK,side*(.32*maxf(0,cos(beat))*gait+.42*(1.-gait)))
			leg = leg.scaled_local(Vector3(side,1,1))
			legs.set_instance_transform(i*2+j,link*Transform3D(leg,Vector3(.225*side,-.052,.005)))
			var spin := fposmod(clock*(9. if grinding else 2.6)+i*.034,1.)-.5
			var rail := Basis.from_scale(Vector3(side,1.,1.))
			teeth.set_instance_transform(i*2+j,link*Transform3D(rail,Vector3(.293*side,.037,.098*spin*gait)))
			if i==0:
				var jaw := Basis(Vector3.UP,side*(.09-.47*alert-.21*bite*gait)).scaled_local(Vector3(side,1.,1.))
				jaws.set_instance_transform(j,link*Transform3D(jaw,Vector3(.135*side,-.056,-.209)))
				var sense := Basis.from_euler(Vector3(.31*sin(clock*4.)*gait,.31*sin(clock*6.+j)*gait,0.)).scaled_local(Vector3(side,1.,1.))
				feelers.set_instance_transform(j,link*Transform3D(sense,Vector3(.117*side,.107,-.24)))

