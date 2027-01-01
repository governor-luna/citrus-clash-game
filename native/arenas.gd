extends Node3D
const NAMES = ["Picnic Park", "Sugar Courtyard", "Ember Kitchen"]
const LAYOUTS = [
	[Vector4(-6,-4,3,2),Vector4(6,4,3,2),Vector4(-6,5,2,3),Vector4(6,-5,2,3),Vector4(0,0,3,3),Vector4(-11,0,1.8,3),Vector4(11,0,1.8,3),Vector4(0,8,4,1),Vector4(0,-8,4,1)],
	[Vector4(-7,-4,2,6),Vector4(7,4,2,6),Vector4(-7,6,5,1.5),Vector4(7,-6,5,1.5),Vector4(0,0,4,2),Vector4(-1,7,2,2),Vector4(1,-7,2,2)],
	[Vector4(-8,0,2.5,7),Vector4(8,0,2.5,7),Vector4(0,-6,7,2),Vector4(0,6,7,2),Vector4(-2,0,1.5,2),Vector4(2,0,1.5,2)]
]
var batches = {}
var index = 0
func add_box(pos:Vector3,size:Vector3,color:Color):
	var key=color.to_html()
	if not batches.has(key): batches[key]={"color":color,"transforms":[]}
	batches[key].transforms.append(Transform3D(Basis.from_scale(size),pos))
func add_ball(pos:Vector3,size:Vector3,color:Color):
	var key=color.to_html()+"ball"
	if not batches.has(key): batches[key]={"color":color,"transforms":[],"ball":true}
	batches[key].transforms.append(Transform3D(Basis.from_scale(size),pos))
func build(which:int):
	index=which
	var palettes=[
		[Color("#e5d8ad"),Color("#70965d"),Color("#c99c72"),Color("#b4d3be")],
		[Color("#eedbea"),Color("#b58cbf"),Color("#c993a0"),Color("#b5c9e1")],
		[Color("#dbb887"),Color("#646f79"),Color("#aa7454"),Color("#96b1b5")]
	]
	var p=palettes[which]
	add_box(Vector3(0,-1.1,0),Vector3(100,0.3,100),p[3])
	add_box(Vector3(0,-0.5,0),Vector3(32,1,26),p[2])
	for x in range(-15,16,2):
		for z in range(-12,13,2):
			add_box(Vector3(x,0.13,z),Vector3(1.96,0.25,1.96),p[0].lightened(0.06 if (x+z)%4==0 else 0))
	for o in LAYOUTS[which]:
		add_box(Vector3(o.x,0.85,o.y),Vector3(o.z,1.2,o.w),p[1])
		add_box(Vector3(o.x,1.5,o.y),Vector3(o.z+0.15,0.15,o.w+0.15),p[0].lightened(0.12))
		if which==0:
			for a in [-0.6,0.0,0.6]: add_ball(Vector3(o.x+a,1.85,o.y),Vector3(0.85,0.75,0.85),p[1].lightened(0.12))
		elif which==1:
			add_box(Vector3(o.x,1.75,o.y),Vector3(o.z*0.7,0.3,o.w*0.7),Color("#f4e9dd"))
		else:
			for a in [-0.5,0.0,0.5]: add_box(Vector3(o.x+a,1.65,o.y),Vector3(0.1,0.05,o.w*0.7),Color("#343f49"))
	for side in [-1,1]:
		for z in range(-12,13,4):
			add_box(Vector3(side*18,0.7,z),Vector3(0.35,2,0.35),p[2])
			if which==0:
				add_ball(Vector3(side*18,2.1,z),Vector3(2.2,2.4,2.2),p[1])
				add_ball(Vector3(side*18,3.2,z),Vector3(1.4,1.5,1.4),p[1].lightened(0.1))
			elif which==1:
				add_ball(Vector3(side*18,2.3,z),Vector3(2,2,0.7),Color("#df8caa"))
				add_ball(Vector3(side*18,2.3,z+0.3),Vector3(1.2,1.2,0.25),Color("#f5dfc4"))
			else:
				add_box(Vector3(side*18,2.1,z),Vector3(0.8,0.8,0.8),Color("#e8b86d"))
				add_box(Vector3(side*18,2.65,z),Vector3(1.2,0.15,1.2),p[1])
		for x in range(-13,14,3):
			add_box(Vector3(x,0.65,side*14.5),Vector3(0.17,1.6,0.17),p[2])
			add_box(Vector3(x,1.1,side*14.5),Vector3(3,0.13,0.13),p[0])
	# Floor inlays show the hazard route and generous circulation lanes.
	for x in range(-12,13,2):
		add_box(Vector3(x,0.27,5 if which!=1 else -2),Vector3(0.35,0.02,0.08),Color("#d69a62"))
	for data in batches.values():
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		if data.get("ball",false):
			var ball=SphereMesh.new()
			ball.radius=0.5
			ball.height=1
			ball.radial_segments=8
			ball.rings=4
			mm.mesh=ball
		else: mm.mesh=BoxMesh.new()
		mm.instance_count=data.transforms.size()
		for i in range(mm.instance_count): mm.set_instance_transform(i,data.transforms[i])
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		var material=StandardMaterial3D.new()
		material.albedo_color=data.color
		material.roughness=0.72
		node.material_override=material
		add_child(node)
