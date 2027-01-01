extends Node3D
static var flame_texture:ImageTexture
func build():
	if flame_texture==null:
		var image=Image.create(96,192,false,Image.FORMAT_RGBA8)
		for y in range(192):
			var v=float(y)/191
			for x in range(96):
				var u=float(x)/95-0.5
				var bend=sin(v*8.0)*0.08*(1-v)
				var width=0.045+0.42*pow(v,0.7)
				var core=exp(-pow((u+bend)/width,2)*5.0)
				var fade=pow(max(0.0,sin(v*PI)),0.6)
				var heat=pow(core,2.5)
				image.set_pixel(x,y,Color(1.0,0.43+heat*0.52,0.035+heat*0.55,core*fade*0.72))
		flame_texture=ImageTexture.create_from_image(image)
	var flames=CPUParticles3D.new()
	flames.name="Flames"
	flames.position.y=0.45
	flames.amount=56
	flames.lifetime=0.75
	flames.preprocess=0.3
	flames.local_coords=true
	flames.emitting=false
	flames.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius=0.72
	flames.direction=Vector3.UP
	flames.spread=8
	flames.gravity=Vector3(0,0.7,0)
	flames.initial_velocity_min=1.5
	flames.initial_velocity_max=3.1
	flames.scale_amount_min=0.5
	flames.scale_amount_max=1.05
	var quad=QuadMesh.new()
	quad.size=Vector2(0.65,1.7)
	flames.mesh=quad
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=flame_texture
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test=false
	flames.material_override=mat
	var ramp=Gradient.new()
	ramp.colors=PackedColorArray([Color(1,1,1,0),Color(1,1,1,0.7),Color(1,0.8,0.4,0.45),Color(1,0.5,0.2,0)])
	ramp.offsets=PackedFloat32Array([0,0.15,0.65,1])
	flames.color_ramp=ramp
	flames.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flames)
	var shell=MeshInstance3D.new()
	shell.name="Shell"
	var sphere=SphereMesh.new()
	sphere.radius=1.05
	sphere.height=3.3
	sphere.radial_segments=32
	sphere.rings=20
	shell.mesh=sphere
	shell.position.y=1.4
	var sm=ShaderMaterial.new()
	sm.shader=preload("res://aura.gdshader")
	shell.material_override=sm
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.visible=false
	add_child(shell)
	var halo=MeshInstance3D.new()
	halo.name="Halo"
	var torus=TorusMesh.new()
	torus.inner_radius=0.9
	torus.outer_radius=0.94
	torus.rings=40
	torus.ring_segments=6
	halo.mesh=torus
	halo.position.y=0.12
	var hm=StandardMaterial3D.new()
	hm.albedo_color=Color("#ffcf66")
	hm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.material_override=hm
	halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.visible=false
	add_child(halo)
	var sparks=CPUParticles3D.new()
	sparks.name="Sparks"
	sparks.amount=14
	sparks.lifetime=0.9
	sparks.local_coords=true
	sparks.position.y=0.5
	sparks.emitting=false
	sparks.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius=0.85
	sparks.direction=Vector3.UP
	sparks.spread=20
	sparks.initial_velocity_min=2
	sparks.initial_velocity_max=4
	sparks.gravity=Vector3(0,0.3,0)
	sparks.scale_amount_min=0.025
	sparks.scale_amount_max=0.05
	sparks.mesh=SphereMesh.new()
	sparks.material_override=hm
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)
	var shield=MeshInstance3D.new()
	shield.name="Shield"
	var orb=SphereMesh.new()
	orb.radius=1.25
	orb.height=2.7
	orb.radial_segments=32
	orb.rings=16
	shield.mesh=orb
	shield.position.y=1.0
	var shield_mat=ShaderMaterial.new()
	shield_mat.shader=preload("res://aura.gdshader")
	shield_mat.set_shader_parameter("gold",Color("#77dfff"))
	shield.material_override=shield_mat
	shield.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield.visible=false
	add_child(shield)

var last_tint=Color.TRANSPARENT
func set_tint(color:Color):
	if color==last_tint:return
	last_tint=color
	get_node("Shell").material_override.set_shader_parameter("gold",color)
	get_node("Halo").material_override.albedo_color=color
	get_node("Flames").color=color
	if has_node("Shield"):get_node("Shield").material_override.set_shader_parameter("gold",color)
