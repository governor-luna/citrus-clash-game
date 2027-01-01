extends MeshInstance3D
# One bounded ribbon mesh per flying weapon; positions are world-space.
var points:Array[Vector3]=[]
var ages:Array[float]=[]
var tint=Color.WHITE
var width=0.18
var lifetime=0.32
func build(color:Color,rarity:String):
	tint=color
	width=0.28 if rarity=="MYTHICAL" else (0.21 if rarity=="LEGENDARY" else 0.12)
	lifetime=0.42 if rarity=="MYTHICAL" else 0.28
	mesh=ImmediateMesh.new()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_MIX
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	material_override=mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func advance(pos:Vector3,dt:float):
	for i in range(ages.size()):ages[i]+=dt
	while not ages.is_empty() and (ages[0]>lifetime or points.size()>26):
		ages.pop_front()
		points.pop_front()
	if points.is_empty() or points[-1].distance_to(pos)>0.07:
		points.append(pos)
		ages.append(0.0)
	mesh.clear_surfaces()
	if points.size()<2:return
	for core in [false,true]:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in range(points.size()):
			var tangent=points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]
			var side=tangent.cross(Vector3.UP).normalized()
			var strength=clampf(1.0-ages[i]/lifetime,0,1)
			var w=width*strength*(0.24 if core else 1.0)
			var c=tint.lerp(Color.WHITE,0.75) if core else tint
			c.a=strength*(0.95 if core else 0.65)
			mesh.surface_set_color(c)
			mesh.surface_add_vertex(points[i]-side*w)
			mesh.surface_set_color(c)
			mesh.surface_add_vertex(points[i]+side*w)
		mesh.surface_end()
