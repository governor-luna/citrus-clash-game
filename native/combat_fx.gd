extends Node3D
var age=0.0
var duration=0.8
var radius=3.0
var pieces=[]
static var sphere:SphereMesh
static var torus:TorusMesh
func build(color:Color,size_v:float,kind:String):
	radius=size_v
	if sphere==null:
		sphere=SphereMesh.new()
		sphere.radius=1.0
		sphere.height=2.0
		sphere.radial_segments=24
		sphere.rings=12
		torus=TorusMesh.new()
		torus.inner_radius=0.96
		torus.outer_radius=1.0
		torus.rings=40
		torus.ring_segments=6
	for i in range(3):
		var node=MeshInstance3D.new()
		node.mesh=torus if i<2 else sphere
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://aura.gdshader")
		mat.set_shader_parameter("gold",color)
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position.y=0.16 if i<2 else 0.7
		if i==1:node.rotation.x=0.35
		add_child(node)
		pieces.append(node)
	if kind=="surge":duration=1.15
func _process(dt):
	age+=dt
	var t=clampf(age/duration,0,1)
	for i in range(pieces.size()):
		var s=maxf(0.01,radius*(1-pow(1-t,3)))
		pieces[i].scale=Vector3(s,0.3+s*0.18,s) if i==2 else Vector3.ONE*s*(1.0-i*0.18)
		pieces[i].rotation.y+=dt*(1+i)
		pieces[i].material_override.set_shader_parameter("opacity",1.0-t)
	if age>=duration:queue_free()
