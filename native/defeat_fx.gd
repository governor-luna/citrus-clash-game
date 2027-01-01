extends Node3D
# Cartoon food fragments: one instanced draw, bounded lifetime, no gore.
var age=0.0
var duration=1.3
var pieces=[]
var body:Node3D
var body_scale=Vector3.ONE
var tumble=Vector3.ZERO
var shards:MultiMeshInstance3D
var halo:MeshInstance3D
var halo_material:StandardMaterial3D
var flash:MeshInstance3D
var flash_material:StandardMaterial3D
var arc:MeshInstance3D
static var shard_mesh:PrismMesh
static var shard_material:StandardMaterial3D
static var ring_mesh:TorusMesh
func build(color:Color,energy:Color,direction:Vector3,tier:int):
	if shard_mesh==null:
		shard_mesh=PrismMesh.new()
		shard_mesh.size=Vector3(0.36,0.33,0.30)
		shard_material=StandardMaterial3D.new()
		shard_material.vertex_color_use_as_albedo=true
		shard_material.roughness=0.42
		ring_mesh=TorusMesh.new()
		ring_mesh.inner_radius=0.94
		ring_mesh.outer_radius=1.0
		ring_mesh.rings=48
		ring_mesh.ring_segments=6
	tumble=Vector3(direction.z,0,-direction.x)*2.2
	shards=MultiMeshInstance3D.new()
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=shard_mesh
	batch.instance_count=20+mini(tier,4)*2
	shards.multimesh=batch
	shards.material_override=shard_material
	shards.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shards)
	for i in range(batch.instance_count):
		var angle=TAU*i/batch.instance_count+randf_range(-0.12,0.12)
		var outward=Vector3(cos(angle),0,sin(angle))
		pieces.append({"pos":outward*0.2+Vector3.UP*0.7,"vel":outward*randf_range(2,4.5)+Vector3.UP*randf_range(2.5,5)+direction*1.3,"axis":Vector3(randf(),randf(),randf()).normalized(),"spin":randf_range(4,9),"scale":randf_range(0.6,1.4)})
		batch.set_instance_color(i,color.darkened(0.15).lerp(Color("#fff1c5"),randf_range(0.0,0.3)))
	halo=MeshInstance3D.new()
	halo.mesh=ring_mesh
	halo.position.y=0.15
	halo_material=StandardMaterial3D.new()
	halo_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_material.albedo_color=energy
	halo.material_override=halo_material
	halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	arc=MeshInstance3D.new()
	arc.mesh=ring_mesh
	arc.position.y=0.7
	arc.rotation.x=1.15
	arc.material_override=halo_material
	arc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(arc)
	flash=MeshInstance3D.new()
	var globe=SphereMesh.new()
	globe.radius=0.8
	globe.height=1.6
	globe.radial_segments=24
	globe.rings=12
	flash.mesh=globe
	flash.position.y=0.85
	flash_material=StandardMaterial3D.new()
	flash_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	flash_material.albedo_color=energy.lerp(Color.WHITE,0.55)
	flash.material_override=flash_material
	flash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flash)
	var sparks=CPUParticles3D.new()
	sparks.position.y=0.9
	sparks.amount=18
	sparks.one_shot=true
	sparks.explosiveness=1.0
	sparks.lifetime=0.55
	sparks.direction=Vector3.UP
	sparks.spread=85
	sparks.initial_velocity_min=2.5
	sparks.initial_velocity_max=6
	sparks.gravity=Vector3(0,-9,0)
	sparks.scale_amount_min=0.025
	sparks.scale_amount_max=0.055
	var spark_mesh=SphereMesh.new()
	spark_mesh.radial_segments=8
	spark_mesh.rings=4
	sparks.mesh=spark_mesh
	var glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=energy.lerp(Color.WHITE,0.3)
	sparks.material_override=glow
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)
	sparks.emitting=true
func take_body(model:Node3D):
	body=model
	body_scale=model.scale
	model.reparent(self,true)
	if model.anim!=null:model.anim.stop()
	model.set_process(false)
func _process(dt):
	age+=dt
	if is_instance_valid(body):
		var progress=clampf(age/0.28,0,1)
		body.position.y=sin(progress*PI)*0.3
		body.rotation+=tumble*dt
		body.scale=body_scale*Vector3(1.0+progress*0.35,1.0-progress*0.7,1.0+progress*0.35)*maxf(0.01,1-pow(progress,3))
		if progress>=1:body.queue_free()
	var fade=clampf((duration-age)/0.45,0,1)
	for i in range(pieces.size()):
		var p=pieces[i]
		p.vel.y-=10*dt
		p.pos+=p.vel*dt
		if p.pos.y<0.13:
			p.pos.y=0.13
			p.vel.y=absf(p.vel.y)*0.32
			p.vel.x*=0.68
			p.vel.z*=0.68
		var basis=Basis(p.axis,age*p.spin).scaled(Vector3.ONE*maxf(0.001,p.scale*fade))
		shards.multimesh.set_instance_transform(i,Transform3D(basis,p.pos))
	var ring_age=clampf(age/0.6,0,1)
	halo.scale=Vector3.ONE*maxf(0.01,3.2*(1-pow(1-ring_age,3)))
	halo_material.albedo_color.a=1.0-ring_age
	arc.scale=Vector3.ONE*maxf(0.01,2.0*(1-pow(1-ring_age,2)))
	arc.rotation.y+=dt*2
	var flash_time=clampf(age/0.32,0,1)
	flash.scale=Vector3.ONE*(0.2+flash_time*1.5)
	flash_material.albedo_color.a=pow(1-flash_time,2)*0.6
	if age>=duration:queue_free()
