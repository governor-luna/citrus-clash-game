extends Node3D
var age=0.0
var rings=[]
var orb:MeshInstance3D
static var torus_cache={}
static var material_cache={}
static var orb_mesh:SphereMesh
static var shader_cache={}
func build(color:Color,rarity:String):
	var count=3 if rarity=="MYTHICAL" else (2 if rarity in ["LEGENDARY","EPIC"] else 1)
	for i in range(count):
		var ring=MeshInstance3D.new()
		var torus=TorusMesh.new()
		torus.inner_radius=0.77+i*0.11
		torus.outer_radius=0.80+i*0.11
		torus.rings=28
		torus.ring_segments=5
		if not torus_cache.has(i):torus_cache[i]=torus
		ring.mesh=torus_cache[i]
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(color,0.55)
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode=BaseMaterial3D.BLEND_MODE_MIX
		if not material_cache.has(color):material_cache[color]=mat
		ring.material_override=material_cache[color]
		ring.rotation=Vector3(0.2+i*0.6,0,i*0.4)
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		rings.append(ring)
	if rarity in ["LEGENDARY","MYTHICAL"]:
		orb=MeshInstance3D.new()
		var mesh=SphereMesh.new()
		mesh.radius=1.1
		mesh.height=1.2
		mesh.radial_segments=24
		mesh.rings=12
		if orb_mesh==null:orb_mesh=mesh
		orb.mesh=orb_mesh
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://aura.gdshader")
		mat.set_shader_parameter("gold",color)
		if not shader_cache.has(color):shader_cache[color]=mat
		orb.material_override=shader_cache[color]
		orb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(orb)
	if rarity=="MYTHICAL":
		var flame=preload("res://energy_aura.gd").new()
		add_child(flame)
		flame.build()
		flame.set_tint(color)
		flame.position.y=-0.4
		flame.scale=Vector3(0.7,0.5,0.7)
		flame.get_node("Flames").amount=12
		flame.get_node("Flames").emitting=true
		flame.get_node("Sparks").amount=5
		flame.get_node("Sparks").emitting=true
func _process(dt):
	age+=dt
	for i in range(rings.size()):
		rings[i].rotation.y+=dt*(0.8+i*0.4)
		rings[i].rotation.z+=dt*0.3*(1 if i%2==0 else -1)
		rings[i].scale=Vector3.ONE*(1.0+sin(age*3.0+i)*0.06)
