extends RefCounted
const DATA=[
	{"name":"Classic Crescent","damage":18,"speed":18.0,"cooldown":0.35,"rarity":"BRONZE","color":Color("#f4cf73")},
	{"name":"Orbit Baton","damage":23,"speed":16.0,"cooldown":0.55,"rarity":"GOLD","color":Color("#66d6d1")},
	{"name":"Returning Katana","damage":30,"speed":19.0,"cooldown":0.7,"rarity":"EPIC","color":Color("#79b8ff")},
	{"name":"Twin Cleavers","damage":35,"speed":14.0,"cooldown":0.95,"rarity":"EPIC","color":Color("#ef9a6d")},
	{"name":"Trident Kunai","damage":20,"speed":23.0,"cooldown":0.28,"rarity":"GOLD","color":Color("#86dc9d")},
	{"name":"Meteor Hammer","damage":42,"speed":12.0,"cooldown":1.25,"rarity":"EPIC","color":Color("#c79afa")},
	{"name":"Eclipse Reaper","damage":55,"speed":16.0,"cooldown":1.45,"rarity":"MYTHICAL","color":Color("#b278ff")},
	{"name":"Solar Seraph","damage":62,"speed":17.0,"cooldown":1.6,"rarity":"MYTHICAL","color":Color("#ffcd58")},
	{"name":"Copper Talon","damage":16,"speed":21.0,"cooldown":0.3,"rarity":"BRONZE","color":Color("#be885e")},
	{"name":"Bronze Horseshoe","damage":21,"speed":16.0,"cooldown":0.45,"rarity":"BRONZE","color":Color("#b97b47")},
	{"name":"Gilded Chakram","damage":26,"speed":20.0,"cooldown":0.55,"rarity":"GOLD","color":Color("#e7bf4f")},
	{"name":"Royal Twinblade","damage":29,"speed":18.0,"cooldown":0.65,"rarity":"GOLD","color":Color("#efd369")},
	{"name":"Frost Fang","damage":37,"speed":18.0,"cooldown":0.85,"rarity":"EPIC","color":Color("#9ddafa")},
	{"name":"Thunder Glaive","damage":46,"speed":19.0,"cooldown":1.0,"rarity":"LEGENDARY","color":Color("#ffae57")},
	{"name":"Phoenix Wing","damage":50,"speed":18.0,"cooldown":1.2,"rarity":"LEGENDARY","color":Color("#ff8558")},
	{"name":"Void Sovereign","damage":68,"speed":15.0,"cooldown":1.85,"rarity":"MYTHICAL","color":Color("#c47bff")}
]
const RARITY_COLORS={"BRONZE":Color("#c18b5b"),"GOLD":Color("#f0ce59"),"EPIC":Color("#b891f3"),"LEGENDARY":Color("#ff9d4d"),"MYTHICAL":Color("#f0a0e4")}
static var cached={}
static func metal(c:Color,glow=false)->StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.albedo_color=c
	m.metallic=0.7 if not glow else 0.0
	m.roughness=0.25
	if glow:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled=true
		m.emission=c
		m.emission_energy_multiplier=1.5
	return m
static func box(parent,pos,size,col,angle=0.0,glow=false):
	var n=MeshInstance3D.new()
	var mesh=BoxMesh.new()
	mesh.size=size
	n.mesh=mesh
	n.material_override=metal(col,glow)
	n.position=pos
	n.rotation.y=angle
	parent.add_child(n)
	return n
static func blade(parent,length,width,color,pos,angle):
	var shape=PrismMesh.new()
	shape.size=Vector3(width,0.13,length)
	var n=MeshInstance3D.new()
	n.mesh=shape
	n.material_override=metal(color)
	n.position=pos
	n.rotation.y=angle
	parent.add_child(n)
	return n
static func gem(parent,pos,c,size=0.18):
	var n=MeshInstance3D.new()
	var s=SphereMesh.new()
	s.radius=size
	s.height=size*2
	s.radial_segments=8
	s.rings=4
	n.mesh=s
	n.material_override=metal(c,true)
	n.position=pos
	parent.add_child(n)
static func model(id:int)->Node3D:
	if cached.has(id):return cached[id].instantiate()
	var root=Node3D.new()
	var c=DATA[id].color
	var silver=Color("#dbe7ec")
	var dark=Color("#30414e")
	match id:
		8:
			for sign_v in [-1,1]:
				blade(root,0.9,0.3,c,Vector3(sign_v*0.3,0,0),sign_v*0.8)
				box(root,Vector3(sign_v*0.2,0.04,0.1),Vector3(0.3,0.04,0.07),dark)
		9,10:
			var tor=TorusMesh.new()
			tor.inner_radius=0.48
			tor.outer_radius=0.65
			tor.rings=28
			tor.ring_segments=6
			var hoop=MeshInstance3D.new()
			hoop.mesh=tor
			hoop.material_override=metal(c)
			root.add_child(hoop)
			for i in range(3 if id==9 else 6):
				var a=i*TAU/(3 if id==9 else 6)
				blade(root,0.38,0.2,silver,Vector3(sin(a)*0.62,0,cos(a)*0.62),a)
		11,12,13:
			box(root,Vector3.ZERO,Vector3(0.16,0.15,1.0),dark)
			for sign_v in [-1,1]:
				blade(root,0.85,0.38 if id!=13 else 0.55,silver,Vector3(sign_v*0.3,0,sign_v*0.55),sign_v*0.6)
				box(root,Vector3(sign_v*0.3,0.09,sign_v*0.55),Vector3(0.06,0.03,0.65),c,sign_v*0.6,true)
			gem(root,Vector3(0,0.13,0),c,0.2)
		14:
			for sign_v in [-1,1]:
				for i in range(4):
					blade(root,0.8-i*0.1,0.24,c,Vector3(sign_v*(0.18+i*0.18),0,-i*0.16),sign_v*(0.5+i*0.18))
			gem(root,Vector3(0,0.14,0),Color("#ffe4a1"),0.24)
		15:
			for i in range(5):
				var a=i*TAU/5
				blade(root,0.95,0.3,silver,Vector3(sin(a)*0.65,0,cos(a)*0.65),a+0.4)
				gem(root,Vector3(sin(a)*0.32,0.12,cos(a)*0.32),c,0.08)
			gem(root,Vector3(0,0.17,0),c,0.28)
		0:
			box(root,Vector3(-0.25,0,0),Vector3(0.9,0.13,0.22),c,-0.5)
			box(root,Vector3(0.25,0,0),Vector3(0.9,0.13,0.22),c,0.5)
		1:
			for x in [-0.43,0.43]:
				box(root,Vector3(x,0,0),Vector3(0.85,0.17,0.2),dark,x)
				box(root,Vector3(x*1.6,0.01,0),Vector3(0.25,0.21,0.24),silver,x)
				box(root,Vector3(x,0.1,0),Vector3(0.65,0.03,0.045),c,x,true)
			gem(root,Vector3.ZERO,c,0.13)
		2:
			for sign_v in [-1,1]:
				blade(root,1.05,0.22,silver,Vector3(sign_v*0.45,0,-0.18),sign_v*1.05)
				box(root,Vector3(sign_v*0.15,0,0.3),Vector3(0.16,0.15,0.5),dark,sign_v*0.55)
				box(root,Vector3(sign_v*0.25,0.07,0.12),Vector3(0.45,0.08,0.12),Color("#d2b76b"),sign_v*0.4)
				box(root,Vector3(sign_v*0.45,0.09,-0.18),Vector3(0.5,0.02,0.035),c,sign_v*0.6,true)
		3:
			for sign_v in [-1,1]:
				box(root,Vector3(sign_v*0.3,0,0),Vector3(0.7,0.15,0.18),dark,sign_v*0.4)
				blade(root,0.7,0.75,silver,Vector3(sign_v*0.72,0,-0.12),sign_v*0.5)
				box(root,Vector3(sign_v*0.7,0.09,-0.1),Vector3(0.45,0.04,0.06),c,0,true)
		4:
			for i in range(3):
				var a=i*TAU/3
				blade(root,0.8,0.27,silver,Vector3(sin(a)*0.5,0,cos(a)*0.5),a)
			gem(root,Vector3(0,0.06,0),c)
		5:
			box(root,Vector3.ZERO,Vector3(1.2,0.15,0.18),dark)
			for sign_v in [-1,1]:
				box(root,Vector3(sign_v*0.65,0,0),Vector3(0.45,0.38,0.75),silver)
				box(root,Vector3(sign_v*0.65,0.2,0),Vector3(0.35,0.035,0.5),c,0,true)
		6,7:
			for sign_v in [-1,1]:
				for i in range(4):
					var a=(0.3+i*0.35)*sign_v
					var p=Vector3(sin(a),0,cos(a)-0.65)
					blade(root,0.55,0.3,Color("#55477d") if id==6 else silver,p,a+sign_v*0.8)
					box(root,p+Vector3.UP*0.1,Vector3(0.35,0.025,0.06),c,a,true)
				blade(root,0.65,0.4,silver,Vector3(sign_v*0.8,0,-0.65),sign_v*0.65)
			box(root,Vector3(0,0,0.2),Vector3(0.18,0.16,1),dark)
			gem(root,Vector3(0,0.16,0),c,0.25)
			for z in [-0.35,0.35]:gem(root,Vector3(0,0.12,z),c,0.1)
	for child in root.get_children():child.owner=root
	var packed=PackedScene.new()
	packed.pack(root)
	root.free()
	cached[id]=packed
	return packed.instantiate()

static func pickup(id:int)->Node3D:
	var root=Node3D.new()
	var weapon=model(id)
	weapon.name="Weapon"
	weapon.rotation.x=-0.3
	weapon.scale=Vector3.ONE*1.3
	root.add_child(weapon)
	var c=DATA[id].color
	for i in range(2 if DATA[id].rarity in ["LEGENDARY","MYTHICAL"] else 1):
		var halo=MeshInstance3D.new()
		var torus=TorusMesh.new()
		torus.inner_radius=0.85+i*0.23
		torus.outer_radius=0.9+i*0.23
		torus.rings=32
		torus.ring_segments=5
		halo.mesh=torus
		halo.material_override=metal(c,true)
		halo.position.y=-0.55+i*0.12
		if i==1:halo.rotation.x=0.55
		root.add_child(halo)
	if DATA[id].rarity=="MYTHICAL":
		var energy=preload("res://energy_aura.gd").new()
		root.add_child(energy)
		energy.build()
		energy.position.y=-0.65
		energy.scale=Vector3(1,0.65,1)
		energy.get_node("Flames").amount=24
		energy.get_node("Flames").emitting=true
		energy.get_node("Sparks").amount=8
		energy.get_node("Sparks").emitting=true
		energy.get_node("Shell").visible=true
		var sm=energy.get_node("Shell").material_override.duplicate()
		sm.set_shader_parameter("gold",c)
		energy.get_node("Shell").material_override=sm
	var label=Label3D.new()
	label.text=DATA[id].rarity+" • "+DATA[id].name+"\n"+str(DATA[id].damage)+" DMG"
	label.position.y=1.1
	label.font_size=34
	label.pixel_size=0.008
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate=RARITY_COLORS[DATA[id].rarity]
	label.visible=false
	root.add_child(label)
	return root

static func power_icon(kind:int)->Node3D:
	var root=Node3D.new()
	var colors=[Color("#70d9ed"),Color("#f1cf59"),Color("#c591ed"),Color("#abedee"),Color("#f38d4c"),Color("#e897c5"),Color("#89e4ac"),Color("#ed8d93")]
	var c=colors[kind]
	match kind:
		0:
			blade(root,0.65,0.6,c,Vector3.ZERO,0)
			gem(root,Vector3(0,0.15,0),Color.WHITE,0.12)
		1:
			for i in range(3):box(root,Vector3((i-1)*0.15,0,(i-1)*0.18),Vector3(0.3,0.13,0.25),c,0.6,true)
		2:
			for sign_v in [-1,1]:
				blade(root,0.6,0.25,c,Vector3(sign_v*0.2,0,0),sign_v*PI/2)
		3:
			for i in range(6):
				var a=i*TAU/6
				box(root,Vector3(sin(a)*0.17,0,cos(a)*0.17),Vector3(0.06,0.1,0.55),c,a,true)
		4:
			gem(root,Vector3.ZERO,c,0.35)
			for i in range(5):
				var a=i*TAU/5
				blade(root,0.35,0.15,c,Vector3(sin(a)*0.4,0,cos(a)*0.4),a)
		5:
			for i in range(3):blade(root,0.55,0.17,c,Vector3((i-1)*0.24,0,0),0)
		6:
			for x in [-0.23,0.23]:box(root,Vector3(x,0,0),Vector3(0.16,0.18,0.6),c,0,true)
			box(root,Vector3(0,0,0.26),Vector3(0.6,0.18,0.14),c,0,true)
		7:
			box(root,Vector3.ZERO,Vector3(0.6,0.16,0.18),c,0,true)
			box(root,Vector3.ZERO,Vector3(0.18,0.16,0.6),c,0,true)
	root.rotation.x=-0.45
	return root

static func armed(id:int)->Node3D:
	var root=Node3D.new()
	root.add_child(model(id))
	var energy=preload("res://weapon_energy.gd").new()
	root.add_child(energy)
	energy.build(DATA[id].color,DATA[id].rarity)
	return root
