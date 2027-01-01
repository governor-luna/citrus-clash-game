extends Node3D
const NAMES=["Sunny","Mochi","Sprout","Bramble","Patty","Crumbs","Glaze","Crunch","Button","Scoops","Sushi","Melon"]
const COLORS=[Color("#efad36"),Color("#ee789a"),Color("#70b887"),Color("#807bd3"),Color("#df9b54"),Color("#e9b976"),Color("#d778ab"),Color("#f18b43"),Color("#d75759"),Color("#afcced"),Color("#e8e4cc"),Color("#76b883")]
var anim:AnimationPlayer
var current=""

func part(parent,shape,color,pos,scale_v=Vector3.ONE):
	var n=MeshInstance3D.new()
	n.mesh=shape
	var m=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=0.55
	n.material_override=m
	n.position=pos
	n.scale=scale_v
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(n)
	return n
func ball(parent,color,pos,size):
	var shape=SphereMesh.new()
	shape.radius=0.5
	shape.height=1
	shape.radial_segments=12
	shape.rings=8
	return part(parent,shape,color,pos,size)
func box(parent,color,pos,size):
	return part(parent,BoxMesh.new(),color,pos,size)
func cylinder(parent,color,pos,radius,height,top=-1.0):
	var s=CylinderMesh.new()
	s.bottom_radius=radius
	s.top_radius=radius if top<0 else top
	s.height=height
	s.radial_segments=12
	return part(parent,s,color,pos)
func build(id:int):
	var body=Node3D.new()
	body.name="Body"
	add_child(body)
	if id<4:
		body.add_child(load("res://models/"+NAMES[id]+".glb").instantiate())
	else:
		var c=COLORS[id]
		match id:
			4:
				cylinder(body,Color("#9b623e"),Vector3(0,0.95,0),0.72,0.35)
				cylinder(body,Color("#6a9d50"),Vector3(0,1.17,0),0.79,0.1)
				box(body,Color("#f4c94f"),Vector3(0,1.28,0),Vector3(1.3,0.1,1.3))
				ball(body,c,Vector3(0,1.53,0),Vector3(1.6,0.8,1.4))
				for x in [-0.35,0.0,0.35]:ball(body,Color("#f9e6ad"),Vector3(x,1.9,0.1),Vector3(0.14,0.05,0.07))
			5:
				box(body,Color("#a87343"),Vector3(0,1.25,0),Vector3(1.5,1.5,0.55))
				box(body,Color("#f4d6a0"),Vector3(0,1.27,0.3),Vector3(1.22,1.2,0.08))
				ball(body,c,Vector3(0,1.9,0),Vector3(1.5,0.65,0.6))
			6:
				var tor=TorusMesh.new()
				tor.inner_radius=0.3
				tor.outer_radius=0.85
				tor.rings=20
				tor.ring_segments=8
				var donut=part(body,tor,c,Vector3(0,1.3,0))
				donut.rotation.x=PI/2
				for i in range(8):
					var a=i*TAU/8
					box(body,Color("#f5da83"),Vector3(cos(a)*0.6,1.3+sin(a)*0.6,0.28),Vector3(0.12,0.05,0.06)).rotation.z=a
			7:
				cylinder(body,c,Vector3(0,1.2,0),0.2,1.55,0.62)
				for i in range(3):
					var leaf=ball(body,Color("#5b9c62"),Vector3((i-1)*0.23,2.17,0),Vector3(0.22,0.7,0.25))
					leaf.rotation.z=(i-1)*0.4
			8:
				cylinder(body,Color("#f5dcb0"),Vector3(0,1.1,0),0.4,1.2)
				ball(body,c,Vector3(0,1.7,0),Vector3(1.8,0.8,1.5))
				for x in [-0.45,0.2,0.55]:ball(body,Color("#fff5da"),Vector3(x,1.99,0.15),Vector3(0.25,0.08,0.23))
			9:
				cylinder(body,Color("#c8965d"),Vector3(0,0.95,0),0.22,1.05,0.58)
				ball(body,c,Vector3(0,1.55,0),Vector3(1.35,1.1,1.2))
				ball(body,Color("#ee9bb6"),Vector3(0.15,2.15,0),Vector3(0.55,0.55,0.5))
			10:
				cylinder(body,Color("#304c43"),Vector3(0,1.25,0),0.7,1.1)
				cylinder(body,Color("#f1ebd6"),Vector3(0,1.83,0),0.62,0.1)
				box(body,Color("#e49479"),Vector3(0,1.93,0),Vector3(0.65,0.2,0.4))
			11:
				ball(body,c,Vector3(0,1.25,0),Vector3(1.55,1.5,1.3))
				box(body,Color("#ed8190"),Vector3(0,1.25,0.58),Vector3(1.1,1.05,0.09))
				for x in [-0.3,0.0,0.3]:ball(body,Color("#4b4146"),Vector3(x,1.5,0.66),Vector3(0.07,0.13,0.04))
		for side in [-1,1]:
			ball(body,Color("#fff9e6"),Vector3(side*0.27,1.47,0.63),Vector3(0.43,0.5,0.22))
			ball(body,Color("#293b42"),Vector3(side*0.27,1.47,0.75),Vector3(0.18,0.23,0.07))
			ball(body,Color.WHITE,Vector3(side*0.27+0.035,1.53,0.8),Vector3(0.06,0.07,0.025))
			var arm=Node3D.new()
			arm.name="ArmL" if side<0 else "ArmR"
			arm.position=Vector3(side*0.69,1.25,0)
			add_child(arm)
			ball(arm,c,Vector3(side*0.13,-0.2,0),Vector3(0.22,0.65,0.23))
			ball(arm,c,Vector3(side*0.17,-0.5,0),Vector3(0.28,0.28,0.28))
			var leg=Node3D.new()
			leg.name="LegL" if side<0 else "LegR"
			leg.position=Vector3(side*0.28,0.45,0)
			add_child(leg)
			ball(leg,Color("#3c5660"),Vector3(0,-0.18,0.1),Vector3(0.36,0.25,0.5))
		ball(body,Color("#683e42"),Vector3(0,1.12,0.67),Vector3(0.32,0.16,0.05))
	anim=AnimationPlayer.new()
	anim.name="AnimationPlayer"
	add_child(anim)
	var library=AnimationLibrary.new()
	for clip in ["idle","walk","attack","hurt"]:
		var a=Animation.new()
		a.length=0.5 if clip=="walk" else (1.4 if clip=="idle" else 0.26)
		a.loop_mode=Animation.LOOP_LINEAR if clip in ["idle","walk"] else Animation.LOOP_NONE
		var track=a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(track,NodePath("Body:position:y"))
		a.track_insert_key(track,0,0.0)
		a.track_insert_key(track,a.length/2,0.08 if clip=="walk" else 0.025)
		a.track_insert_key(track,a.length,0.0)
		track=a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(track,NodePath("Body:rotation:z"))
		a.track_insert_key(track,0,0.0)
		a.track_insert_key(track,a.length/2,0.28 if clip=="attack" else (-0.2 if clip=="hurt" else 0.035))
		a.track_insert_key(track,a.length,0.0)
		if id>=4:
			for limb in ["ArmL","ArmR","LegL","LegR"]:
				track=a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(track,NodePath(limb+":rotation:x"))
				var sign_v=1 if limb.ends_with("L") else -1
				var amplitude=0.65 if clip=="walk" else (1.2 if clip=="attack" else 0.05)
				a.track_insert_key(track,0,-amplitude*sign_v)
				a.track_insert_key(track,a.length/2,amplitude*sign_v)
				a.track_insert_key(track,a.length,-amplitude*sign_v)
		library.add_animation(clip,a)
	anim.add_animation_library("",library)
	anim.play("idle")
func motion(moving:bool):
	if anim.is_playing() and anim.current_animation in ["attack","hurt"]:return
	var clip="walk" if moving else "idle"
	if anim.current_animation!=clip:anim.play(clip,0.12)
func action(clip:String):
	anim.play(clip,0.05)
