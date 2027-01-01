extends Node3D
const SIZE=24
var center=Vector2i(99999,99999)
var obstacles:Array=[]
var generation=0
var batches={}
var online_layout=false
func set_online_layout(value:bool):
	if online_layout!=value:
		online_layout=value
		center=Vector2i(99999,99999)
func online_coord(x:int,z:int,j:int,salt:int)->float:
	return float(posmod(x*73856093+z*19349663+j*83492791+salt,1000003))/1000003.0
func color_mat(c:Color):
	var m=StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=0.8
	return m
func stamp(kind:String,color:Color,pos:Vector3,size:Vector3):
	var key=kind+color.to_html()
	if not batches.has(key): batches[key]={"kind":kind,"color":color,"items":[]}
	batches[key].items.append(Transform3D(Basis.from_scale(size),pos))
func stream(pos:Vector3):
	var next=Vector2i(floori(pos.x/SIZE),floori(pos.z/SIZE))
	if next==center:return
	center=next
	generation+=1
	for child in get_children():
		remove_child(child)
		child.queue_free()
	obstacles.clear()
	batches.clear()
	for x in range(center.x-2,center.x+3):
		for z in range(center.y-2,center.y+3):
			var rng=RandomNumberGenerator.new()
			rng.seed=hash(Vector2i(x,z))
			var base=Vector3(x*SIZE,0,z*SIZE)
			var biome=posmod(floori(float(x)/3)+floori(float(z)/3),3)
			var floor_colors=[Color("#9fbc8c"),Color("#c6aec3"),Color("#c6b189")]
			var leaf_colors=[Color("#61916b"),Color("#b17b9e"),Color("#809c74")]
			stamp("box",floor_colors[biome],base+Vector3(12,-0.2,12),Vector3(24,0.4,24))
			# Connected, open paths run through every chunk.
			stamp("box",Color("#dfd0a6"),base+Vector3(12,0.015,12),Vector3(24,0.025,3))
			stamp("box",Color("#dfd0a6"),base+Vector3(12,0.015,12),Vector3(3,0.025,24))
			for j in range(5):
				var local=Vector3(rng.randf_range(2,22),0,rng.randf_range(2,22))
				if online_layout:local=Vector3(2+20*online_coord(x,z,j,1511),0,2+20*online_coord(x,z,j,704809))
				if abs(local.x-12)<3 or abs(local.z-12)<3:continue
				var p=base+local
				obstacles.append(p)
				stamp("box",Color("#947253"),p+Vector3.UP,Vector3(0.3,2,0.3))
				stamp("ball",leaf_colors[biome],p+Vector3(0,2.4,0),Vector3(2.1,2.5,2.1))
				stamp("ball",leaf_colors[biome].lightened(0.1),p+Vector3(0,3.4,0),Vector3(1.5,1.8,1.5))
			for j in range(7):
				var p=base+Vector3(rng.randf_range(1,23),0.1,rng.randf_range(1,23))
				stamp("ball",Color("#f2c975"),p,Vector3(0.23,0.2,0.23))
	for b in batches.values():
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		if b.kind=="box":mm.mesh=BoxMesh.new()
		else:
			var ball=SphereMesh.new()
			ball.radius=0.5
			ball.height=1
			ball.radial_segments=8
			ball.rings=4
			mm.mesh=ball
		mm.instance_count=b.items.size()
		for i in range(mm.instance_count):mm.set_instance_transform(i,b.items[i])
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=color_mat(b.color)
		add_child(node)
func blocked(p:Vector3)->bool:
	for o in obstacles:
		if abs(p.x-o.x)<1 and abs(p.z-o.z)<1 and p.distance_squared_to(o)<1:return true
	return false
func clear_line(a:Vector3,b:Vector3)->bool:
	var start=Vector2(a.x,a.z)
	var end=Vector2(b.x,b.z)
	for o in obstacles:
		if Geometry2D.get_closest_point_to_segment(Vector2(o.x,o.z),start,end).distance_squared_to(Vector2(o.x,o.z))<1.0:return false
	return true
