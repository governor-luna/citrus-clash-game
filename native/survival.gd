extends Node3D
const Fighter=preload("res://survivor_character.gd")
const Forge=preload("res://weapons.gd")
const World=preload("res://endless_world.gd")
const POWERS=["SHIELD","HASTE","GIANT","FROST","BLAST","TRIPLE","MAGNET","HEAL"]
const TINTS=[Color("#70d9ed"),Color("#f1cf59"),Color("#c591ed"),Color("#abedee"),Color("#f38d4c"),Color("#e897c5"),Color("#89e4ac"),Color("#ed8d93")]
const ENEMY_CAP=10
const PICKUP_CAP=60
var world:Node3D
var camera:Camera3D
var cursor:MeshInstance3D
var player:Dictionary
var enemies:Array=[]
var shots:Array=[]
var pickups:Array=[]
var effects:Array=[]
var uid=0
var time=0.0
var score=0
var kills=0
var xp=0
var level=1
var best=0
var mastery=1
var profile=preload("res://player_profile.gd").new()
var inventory_ui
var online_mode
var combat_hud
var initial_population=false
var activation_violations=0
var fx_root:Node3D
var hotbar:Label
var weapon_loot=[]
var weapon_regions={}
var loot_clock=0.0
var equip_down=false
var skill_label:Label
var loot_label:Label
var running=false
var paused=false
var fire_down=false
var spawn_clock=0.5
var gift_clock=3.0
var crumb_clock=0.0
var move_dist=0.0
var spawn_sectors={}
var roster_seen={}
var menu:PanelContainer
var title:Label
var hud:Label
var powers_label:Label
var message:Label
var result:Label
var bar:ProgressBar
var character_choice:OptionButton
var benchmark=false
var bench_clock=0.0
var bench_frames=0
var max_enemies=0
var enemy_bag:Array=[]
var rival_kills=0
var strongest_rival=1
var population={}
var populated_chunks={}
var virtual_kills=0
var simulation_clock=0.0
var cursor_plane=Plane(Vector3.UP,0.9)
var camera_offset=Vector3(12,24,25)

func _ready():
	benchmark="--benchmark" in OS.get_cmdline_user_args()
	profile.load_profile(Forge.DATA.size())
	profile.apply_bindings()
	mastery=profile.mastery
	best=profile.best
	get_tree().auto_accept_quit=false
	world=World.new()
	add_child(world)
	world.stream(Vector3.ZERO)
	var we=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b9d6c4")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#d7e9dc")
	env.ambient_light_energy=0.35
	env.fog_enabled=true
	env.fog_light_color=Color("#b9d6c4")
	env.fog_density=0.003
	we.environment=env
	add_child(we)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-60,-30,0)
	sun.light_color=Color("#fff0d2")
	sun.light_energy=0.65
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=55
	add_child(sun)
	camera=Camera3D.new()
	camera.fov=47
	camera.far=140
	add_child(camera)
	camera.position=camera_offset
	camera.look_at(Vector3.ZERO)
	cursor=ring(Color("#f88943"),0.24)
	cursor.visible=false
	build_ui()
	fx_root=Node3D.new()
	add_child(fx_root)
	combat_hud=preload("res://combat_hud.gd").new()
	combat_hud.game=self
	var combat_layer=CanvasLayer.new()
	add_child(combat_layer)
	combat_layer.add_child(combat_hud)
	inventory_ui=preload("res://inventory_ui.gd").new()
	add_child(inventory_ui)
	inventory_ui.build(self)
	online_mode=preload("res://online_mode.gd").new()
	add_child(online_mode)
	online_mode.build(self)
	player=actor(0,Vector3(12,0,12),true)
	camera.position=player.pos+camera_offset
	camera.look_at(player.pos)
	if "--selftest" in OS.get_cmdline_user_args():call_deferred("selftest")
	elif "--defeat-preview" in OS.get_cmdline_user_args():
		defeat_preview()
	elif "--room-ui-preview" in OS.get_cmdline_user_args():
		room_ui_preview()
	elif "--online-visual-preview" in OS.get_cmdline_user_args():
		online_visual_preview()
	elif "--online-public-host-test" in OS.get_cmdline_user_args():
		online_pair_test(true)
	elif "--online-public-join-test" in OS.get_cmdline_user_args():
		online_pair_test(false)
	elif "--online-host-test" in OS.get_cmdline_user_args():
		online_pair_test(true)
	elif "--online-join-test" in OS.get_cmdline_user_args():
		online_pair_test(false)
	elif "--online-smoke" in OS.get_cmdline_user_args():
		online_smoke()
	elif "--combat-preview" in OS.get_cmdline_user_args():
		combat_preview()
	elif "--inventory-preview" in OS.get_cmdline_user_args():
		inventory_preview()
	elif "--weapon-preview" in OS.get_cmdline_user_args():
		weapon_preview()
	elif "--aura-preview" in OS.get_cmdline_user_args():
		aura_preview()
	elif "--showcase" in OS.get_cmdline_user_args():
		showcase()
	elif benchmark:
		start()
		player.hp=999
		refresh_population()
		for enemy in enemies:
			set_rival_level(enemy,1+enemy.kind%6)
			equip_weapon(enemy,enemy.kind%8)
		equip_weapon(player,7)
		for p in ["giant","frost","blast","triple"]:player.powers[p]=999.0

func material(c:Color,unlit=false):
	var m=StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=0.55
	if unlit:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
func ring(c:Color,r:float):
	var n=MeshInstance3D.new()
	var mesh=TorusMesh.new()
	mesh.inner_radius=r*0.8
	mesh.outer_radius=r
	mesh.rings=20
	mesh.ring_segments=5
	n.mesh=mesh
	n.material_override=material(c,true)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n
func label(text:String,size:int):
	var n=Label.new()
	n.text=text
	n.add_theme_font_size_override("font_size",size)
	n.add_theme_color_override("font_color",Color("#24493f"))
	return n
func build_ui():
	var layer=CanvasLayer.new()
	add_child(layer)
	title=label("CITRUS CLASH / WILDLANDS",28)
	title.position=Vector2(28,20)
	layer.add_child(title)
	hud=label("",23)
	hud.position=Vector2(28,60)
	layer.add_child(hud)
	bar=ProgressBar.new()
	bar.position=Vector2(28,101)
	bar.size=Vector2(340,12)
	bar.show_percentage=false
	layer.add_child(bar)
	powers_label=label("",18)
	powers_label.position=Vector2(28,810)
	layer.add_child(powers_label)
	hotbar=label("",16)
	hotbar.position=Vector2(28,713)
	layer.add_child(hotbar)
	skill_label=label("",17)
	skill_label.position=Vector2(28,755)
	layer.add_child(skill_label)
	loot_label=label("",19)
	loot_label.position=Vector2(490,806)
	layer.add_child(loot_label)
	message=label("ENDLESS WORLD • NO ROUNDS • SURVIVE & GROW",20)
	message.position=Vector2(28,850)
	layer.add_child(message)
	menu=PanelContainer.new()
	menu.position=Vector2(32,260)
	menu.custom_minimum_size=Vector2(470,350)
	var style=StyleBoxFlat.new()
	style.bg_color=Color("#fff9e9")
	style.set_corner_radius_all(20)
	style.content_margin_left=24
	style.content_margin_right=24
	style.content_margin_top=22
	style.content_margin_bottom=22
	menu.add_theme_stylebox_override("panel",style)
	layer.add_child(menu)
	var v=VBoxContainer.new()
	v.add_theme_constant_override("separation",14)
	menu.add_child(v)
	v.add_child(label("A bigger world. A wilder snack fight.",25))
	result=label("Roam freely. The world is already populated.\nCollect crumbs, grow stronger and beat your best.",18)
	v.add_child(result)
	v.add_child(label("WASD move • Mouse aim • Left click throw\nRight click melee • Space dodge • F collect\nQ / E / R skills • Tab inventory • Wheel / 1–5 switch",18))
	character_choice=OptionButton.new()
	for name in Fighter.NAMES:character_choice.add_item(name)
	v.add_child(character_choice)
	var arsenal_button=Button.new()
	arsenal_button.text="Inventory & controls"
	arsenal_button.pressed.connect(func():inventory_ui.toggle())
	v.add_child(arsenal_button)
	var online_button=Button.new()
	online_button.text="Online friends arena"
	online_button.pressed.connect(func():online_mode.open_online())
	v.add_child(online_button)
	var b=Button.new()
	b.text="Enter the wildlands"
	b.custom_minimum_size.y=44
	b.pressed.connect(start)
	v.add_child(b)
	v.add_child(label("Local survival vs bots • Best: "+str(best),16))

func actor(kind:int,pos:Vector3,is_player:bool)->Dictionary:
	var model=Fighter.new()
	model.build(kind)
	model.position=pos
	add_child(model)
	uid+=1
	var badge=Label3D.new()
	badge.name="LevelBadge"
	badge.position.y=2.8
	badge.font_size=22
	badge.visible=false
	badge.pixel_size=0.009
	badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	badge.text=Fighter.NAMES[kind]+" • Lv 1"
	model.add_child(badge)
	var aura=make_aura(model)
	var held=Node3D.new()
	held.name="HeldWeapon"
	held.position=Vector3(0.95,0.9,0)
	held.scale=Vector3.ONE*0.55
	held.add_child(Forge.armed(0))
	model.add_child(held)
	var marker=ring(Color("#f7d15b") if is_player else Color("#e76565"),0.9)
	marker.position=pos+Vector3.UP*0.08
	roster_seen[kind]=true
	return {"level":1,"earned":0,"target_id":0,"id":uid,"node":model,"aura":aura,"kind":kind,"pos":pos,"dir":Vector3(0,0,1),"weapon":0,"skills":{"guard":0.0,"frost":0.0,"surge":0.0},"hp":100 if is_player else 60,"inv":0.0,"dodge":0.0,"dash":0.0,"cool":0.0,"slash":0.0,"slow":0.0,"powers":{},"marker":marker,"think":0.0,"goal":pos,"sample":pos,"stuck":0.0,"sample_clock":0.0,"flank":1 if uid%2==0 else -1,"temper":uid%4,"state":"roam","reaction":0.35,"commit":0.0,"escape":0.0,"rest":0.0,"aim_error":0.0,"seen":-10.0,"ranged":true,"alive":true}

func start():
	for loot in weapon_loot:loot.node.queue_free()
	weapon_loot.clear()
	weapon_regions.clear()
	loot_clock=0
	equip_down=false
	population.clear()
	populated_chunks.clear()
	virtual_kills=0
	for a in enemies:dispose_actor(a)
	enemies.clear()
	if not player.is_empty():dispose_actor(player)
	for s in shots:
		s.node.queue_free()
		if s.has("ribbon"):s.ribbon.queue_free()
	shots.clear()
	for p in pickups:p.node.queue_free()
	pickups.clear()
	for fx in effects:fx.node.queue_free()
	effects.clear()
	time=0
	score=0
	kills=0
	xp=0
	level=1
	move_dist=0
	spawn_clock=0.7
	gift_clock=2
	fire_down=false
	paused=false
	running=true
	enemy_bag.clear()
	menu.hide()
	player=actor(character_choice.selected,Vector3(12,0,12),true)
	equip_weapon(player,profile.equipped)
	camera.position=player.pos+camera_offset
	camera.look_at(player.pos)
	world.stream(player.pos)
	initial_population=true
	refresh_population()
	initial_population=false
	for i in range(18):
		var a=randf()*TAU
		drop(player.pos+Vector3(cos(a),0,sin(a))*randf_range(3,16),-1)
	cursor.visible=true
	update_hud()
func dispose_actor(a):
	if is_instance_valid(a.node):a.node.queue_free()
	if is_instance_valid(a.marker):a.marker.queue_free()
func _input(event):
	if online_mode!=null and online_mode.visible:return
	if inventory_ui!=null and inventory_ui.handle(event):return
	if event.is_action_pressed("cc_inventory"):
		inventory_ui.toggle()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE and running:
			paused=not paused
			combat_hud.queue_redraw()
			message.text="PAUSED • ESC TO RESUME" if paused else "WILDLANDS"
		elif event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_5:
			var id=profile.slots[event.physical_keycode-KEY_1]
			if id>=0:switch_weapon(id)
	if event is InputEventMouseButton and event.pressed and running and not paused:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:cycle_weapon(-1)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:cycle_weapon(1)
func aim(screen:Vector2):
	var target=cursor_plane.intersects_ray(camera.project_ray_origin(screen),camera.project_ray_normal(screen))
	if target==null:return
	var direction=Vector3(target.x-player.pos.x,0,target.z-player.pos.z)
	if direction.length()>0.1:player.dir=direction.normalized()
	cursor.position=target
func _process(dt):
	if benchmark:
		bench_clock+=dt
		if not player.is_empty():player.hp=999
		bench_frames+=1
		if bench_clock>35:
			print("SURVIVAL_BENCH fps=",bench_frames/bench_clock," enemies_peak=",max_enemies," roster=",roster_seen.size()," sectors=",spawn_sectors.size()," world_updates=",world.generation," shots=",shots.size()," pickups=",pickups.size()," effects=",effects.size()," rival_KOs=",rival_kills," activation_violations=",activation_violations," strongest=",strongest_rival," residents=",population.size()," offscreen_KOs=",virtual_kills)
			get_viewport().get_texture().get_image().save_png("res://survival-preview.png")
			get_tree().quit()
	if not running or paused:return
	dt=min(dt,0.1)
	time+=dt
	var move=Vector3(Input.get_axis("cc_move_left","cc_move_right"),0,Input.get_axis("cc_move_up","cc_move_down"))
	var fire=Input.is_action_pressed("cc_throw")
	if benchmark:
		move=Vector3(cos(time*0.12),0,sin(time*0.12))
		fire=sin(time*4)>0
		if not enemies.is_empty():player.dir=(enemies[0].pos-player.pos).normalized()
	else:aim(get_viewport().get_mouse_position())
	tick_actor(player,dt)
	if Input.is_action_pressed("cc_dodge") and player.dodge<=0:
		player.dash=0.25
		player.inv=0.28
		player.dodge=1.1
		burst(player.pos,Color("#e0e9cc"),10)
	var old=player.pos
	move_actor(player,move,dt)
	move_dist+=old.distance_to(player.pos)
	world.stream(player.pos)
	camera.position=camera.position.lerp(player.pos+camera_offset,1-exp(-dt*10))
	camera.look_at(camera.position-camera_offset)
	if not benchmark:aim(get_viewport().get_mouse_position())
	if fire and not fire_down:shoot(player)
	fire_down=fire
	if Input.is_action_pressed("cc_melee"):slash(player)
	for e in enemies.duplicate():
		if not e.alive:continue
		if can_retire(e.pos):
			store_resident(e)
			enemies.erase(e)
			dispose_actor(e)
			continue
		tick_actor(e,dt)
		var steering=enemy_move(e,dt)
		move_actor(e,steering,dt)
		enemy_act(e,dt)
	spawn_clock-=dt
	if spawn_clock<=0:
		spawn_clock=0.8
		refresh_population()
	simulation_clock-=dt
	if simulation_clock<=0:
		simulation_clock=1.0
		simulate_residents()
	max_enemies=maxi(max_enemies,enemies.size())
	crumb_clock-=dt
	if crumb_clock<=0:
		crumb_clock=2.5
		for i in range(3):
			var angle=randf()*TAU
			drop(player.pos+Vector3(cos(angle),0,sin(angle))*randf_range(4,13),-1)
	gift_clock-=dt
	if gift_clock<=0:
		gift_clock=7
		var angle=randf()*TAU
		drop(player.pos+Vector3(cos(angle),0,sin(angle))*randf_range(4,11),randi()%POWERS.size())
	update_shots(dt)
	update_weapon_loot(dt)
	if Input.is_action_pressed("cc_guard"):cast_skill(player,"guard")
	if Input.is_action_pressed("cc_frost"):cast_skill(player,"frost")
	if Input.is_action_pressed("cc_surge"):cast_skill(player,"surge")
	update_pickups(dt)
	update_effects(dt)
	update_hud()

func tick_actor(a,dt):
	for key in ["inv","dodge","dash","cool","slash","slow"]:a[key]=max(0,a[key]-dt)
	for key in a.skills:a.skills[key]=max(0,a.skills[key]-dt)
	for key in a.powers.keys():
		a.powers[key]-=dt
		if a.powers[key]<=0:a.powers.erase(key)
	a.node.get_node("HeldWeapon").visible=not shots.any(func(shot):return shot.owner.id==a.id)
	a.node.get_node("LevelBadge").hide()
	a.aura.set_tint(FORMS[transformation(a)].color)
	a.aura.get_node("Shield").visible=a.powers.has("shield")
	a.aura.get_node("Shield").rotation.y+=dt*0.6
	a.marker.position=a.pos+Vector3.UP*0.08
	a.marker.scale=Vector3.ONE*(1.1+sin(time*6)*0.08 if a.powers.has("shield") else 1.0)
	a.marker.material_override.albedo_color=Color("#70d9ed") if a.powers.has("shield") else (Color("#f7d15b") if a.id==player.id else Color("#e76565"))
	a.aura.get_node("Flames").emitting=not a.powers.is_empty()
	a.aura.get_node("Halo").visible=not a.powers.is_empty()
	a.aura.get_node("Shell").visible=not a.powers.is_empty()
	a.aura.get_node("Sparks").emitting=not a.powers.is_empty()
	a.aura.get_node("Halo").scale=Vector3.ONE*(1.0+sin(time*8)*0.12)
	a.node.visible=true

func move_actor(a,move:Vector3,dt):
	move=move.limit_length(1)
	var speed=6.0 if a.id==player.id else (3.7+min(time/100,1.4)+(a.kind%3)*0.25+(a.level-1)*0.07)
	if a.powers.has("haste"):speed*=1.4
	if a.slow>0:speed*=0.5
	if a.dash>0:speed=17
	var next=a.pos+Vector3(move.x,0,0)*speed*dt
	if not world.blocked(next):a.pos=next
	next=a.pos+Vector3(0,0,move.z)*speed*dt
	if not world.blocked(next):a.pos=next
	a.node.position=a.pos
	a.node.rotation.y=atan2(a.dir.x,a.dir.z)
	a.node.motion(move.length()>0.1)

func enemy_move(e,dt)->Vector3:
	e.reaction=maxf(0,e.reaction-dt)
	e.commit=maxf(0,e.commit-dt)
	e.escape=maxf(0,e.escape-dt)
	e.think-=dt
	e.sample_clock+=dt
	if e.sample_clock>=0.8:
		e.stuck=e.stuck+1 if e.goal.length()>0.1 and e.pos.distance_to(e.sample)<0.28 else 0
		e.sample=e.pos
		e.sample_clock=0
		if e.stuck>=2:
			e.escape=1.4
			e.flank=-e.flank
			e.goal=Vector3(cos(e.id+time),0,sin(e.id+time))
			e.think=0
			e.stuck=0
	if e.think<=0:
		e.think=randf_range(0.22,0.48)
		var target=rival_target(e)
		var desired=e.goal
		var health=float(e.hp)/(60+18*(e.level-1))
		if not target.is_empty():
			e.seen=time
			var toward=(target.pos-e.pos).normalized()
			var distance=e.pos.distance_to(target.pos)
			e.aim_error=randf_range(-0.15,0.15)
			if health<(0.48 if e.temper==2 else 0.25):
				e.state="retreat"
				desired=-toward+Vector3(-toward.z,0,toward.x)*e.flank*0.4
			else:
				e.state="engage"
				var range_v=5.0 if e.temper==0 else 8.0
				desired=toward if distance>range_v+1.5 else (-toward if distance<range_v-2 else Vector3(-toward.z,0,toward.x)*e.flank*0.7)
		else:
			e.state="recover" if health<0.75 else "roam"
			if e.goal.length()<0.1 or randf()<0.12:
				var angle=randf()*TAU
				desired=Vector3(cos(angle),0,sin(angle))*0.6
			var loot_distance=100.0 if e.temper==1 else 49.0
			for loot in weapon_loot:
				var d=e.pos.distance_squared_to(loot.pos)
				if d<loot_distance and Forge.DATA[loot.weapon].damage>Forge.DATA[e.weapon].damage and world.clear_line(e.pos,loot.pos):
					loot_distance=d
					desired=(loot.pos-e.pos).normalized()
					e.state="loot"
			if e.state=="recover":desired*=0.35
		if e.escape>0:
			e.state="unstick"
			desired=e.goal.rotated(Vector3.UP,0.8*e.flank)
		var best_dir=Vector3.ZERO
		var best_score=-INF
		for angle in [0.0,0.5,-0.5,1.0,-1.0,1.6,-1.6,2.4,-2.4,PI]:
			var candidate=desired.normalized().rotated(Vector3.UP,angle)
			if not world.clear_line(e.pos,e.pos+candidate*2.0):continue
			var rating=candidate.dot(desired.normalized())-abs(angle)*0.07
			for other in enemies:
				if other.id!=e.id and other.pos.distance_to(e.pos+candidate)<1.6:rating-=1.0
			if rating>best_score:
				best_score=rating
				best_dir=candidate
		e.goal=best_dir*(0.35 if e.state=="recover" else 1.0)
	var target=current_target(e)
	if not target.is_empty():
		var desired_aim=(target.pos-e.pos).normalized().rotated(Vector3.UP,e.aim_error)
		e.dir=e.dir.lerp(desired_aim,minf(1,dt*5)).normalized()
	elif e.goal.length()>0.1:e.dir=e.dir.lerp(e.goal.normalized(),minf(1,dt*4)).normalized()
	if e.state=="recover" and time-e.seen>3:
		e.rest+=dt
		if e.rest>1:
			e.hp=mini(e.hp+3,60+18*(e.level-1))
			e.rest=0
	return e.goal

func shoot(a):
	if a.cool>0 or shots.size()>=48:return
	var recalled=false
	for s in shots:
		if s.owner.id==a.id:
			s.age=0.76
			s.hits.clear()
			recalled=true
	if recalled:return
	var stats=Forge.DATA[a.weapon]
	a.cool=stats.cooldown if a.id==player.id else stats.cooldown+randf_range(0.7,1.5)
	a.node.action("attack")
	for angle in ([-0.22,0.0,0.22] if a.powers.has("triple") else [0.0]):
		var direction=a.dir.rotated(Vector3.UP,angle)
		var node=Forge.armed(a.weapon)
		add_child(node)
		var giant=a.powers.has("giant")
		if giant:node.scale=Vector3.ONE*1.7
		node.position=a.pos+direction*0.85+Vector3.UP*0.9
		var ribbon=preload("res://weapon_ribbon.gd").new()
		add_child(ribbon)
		ribbon.build(stats.color,stats.rarity)
		shots.append({"ribbon":ribbon,"node":node,"owner":a,"weapon":a.weapon,"damage":stats.damage+2*(a.level-1),"speed":stats.speed,"vel":direction*stats.speed,"age":0.0,"hits":[],"giant":giant,"blast":a.powers.has("blast"),"frost":a.powers.has("frost"),"exploded":false,"trail":0.0})

func segment_distance(a:Vector3,b:Vector3,p:Vector3)->float:
	return Geometry2D.get_closest_point_to_segment(Vector2(p.x,p.z),Vector2(a.x,a.z),Vector2(b.x,b.z)).distance_to(Vector2(p.x,p.z))
func update_shots(dt):
	for s in shots.duplicate():
		if not s.owner.alive or not is_instance_valid(s.owner.node):
			remove_shot(s)
			continue
		var was=s.age
		s.age+=dt
		if was<=0.75 and s.age>0.75:s.hits.clear()
		var previous=s.node.position
		var target=s.owner.pos+Vector3.UP*0.9
		var catching=false
		if s.age>0.75:
			catching=previous.distance_to(target)<=s.speed*1.1*dt+0.2
			s.vel=(target-previous).normalized()*s.speed*1.1
		var next=target if catching else previous+s.vel*dt
		if s.age<0.75:
			var samples=maxi(1,ceili(previous.distance_to(next)/0.2))
			for i in range(1,samples+1):
				if world.blocked(previous.lerp(next,float(i)/samples)):
					next=previous.lerp(next,float(i-1)/samples)
					s.age=0.76
					s.hits.clear()
					if s.blast:blast(next,s.owner)
					break
		s.node.position=next
		s.node.rotation.y+=dt*24
		s.ribbon.advance(next,dt)
		var targets=enemies.duplicate()+[player]
		for a in targets:
			if not a.alive or a.id==s.owner.id:continue
			var d=segment_distance(previous,next,a.pos)
			if d<(1.3 if s.giant else 1.05) and not s.hits.has(a.id):
				if damage(a,s.owner,s.damage):
					s.hits.append(a.id)
					if s.blast and not s.exploded:
						blast(next,s.owner)
						s.exploded=true
			elif s.frost and d<2:a.slow=0.8
		if catching or s.age>4:remove_shot(s)
func remove_shot(s):
	s.node.queue_free()
	if s.has("ribbon"):s.ribbon.queue_free()
	shots.erase(s)
func damage(a,attacker,amount:int=12)->bool:
	if not a.alive or a.inv>0 or a.id==attacker.id:return false
	if a.powers.has("shield"):
		a.powers.erase("shield")
		a.inv=0.35
		floating(a.pos,"SHIELD BROKEN",Color("#77e2ec"))
		pulse(a.pos,Color("#77e2ec"),1.5)
		return true
	a.hp-=amount
	floating(a.pos,"-"+str(amount),Color("#ffd8a1"))
	a.inv=0.8 if a.id==player.id else 0.3
	a.node.action("hurt")
	burst(a.pos+Vector3.UP,Fighter.COLORS[a.kind],10)
	if a.hp<=0:
		a.alive=false
		defeat_effect(a,attacker)
		if a.has("resident_key") and population.has(a.resident_key):
			population[a.resident_key].active=false
			population[a.resident_key].respawn=time+60
		if a.id==player.id:
			if is_instance_valid(a.marker):a.marker.queue_free()
			running=false
			cursor.hide()
			menu.show()
			result.text="Survived %d:%02d • %d KOs • Score %d\nChoose a snack and try another run." % [int(time)/60,int(time)%60,kills,score]
			if not benchmark:
				best=maxi(best,score)
				save_progress()
		else:
			if attacker.id==player.id:
				kills+=1
				score+=100+25*(a.level-1)
				add_xp(4+a.level)
			elif attacker.alive:
				rival_kills+=1
				attacker.earned+=1
				set_rival_level(attacker,mini(10,attacker.level+1))
				floating(attacker.pos,"LEVEL "+str(attacker.level),Color("#ffb75c"))
			for i in range(3):drop(a.pos+Vector3(randf_range(-0.7,0.7),0,randf_range(-0.7,0.7)),-1)
			if randf()<0.3:drop(a.pos,randi()%POWERS.size())
			enemies.erase(a)
			floating(a.pos,"+"+str(100+25*(a.level-1)) if attacker.id==player.id else "KO",Color("#fff0ab"))
			if is_instance_valid(a.marker):a.marker.queue_free()
	return true
func slash(a):
	if a.slash>0:return
	a.slash=0.6
	a.node.action("attack")
	pulse(a.pos,Color("#ffe4a3"),2.0)
	for e in enemies.duplicate():
		if not e.alive:continue
		if e.pos.distance_to(a.pos)<2.2:damage(e,a)
	for s in shots:
		if s.owner.id!=a.id and s.node.position.distance_to(a.pos)<2.5:
			s.owner=a
			s.age=0
			s.hits.clear()
			s.vel=a.dir*20
func blast(pos:Vector3,a):
	power_effect(pos,Color("#ffa357"),2.6,"blast")
	burst(pos,Color("#ffb34e"),14)
	for target in enemies.duplicate()+[player]:
		if target.id!=a.id and target.pos.distance_to(Vector3(pos.x,0,pos.z))<2.5:damage(target,a,18)

func drop(pos:Vector3,kind:int):
	if pickups.size()>=PICKUP_CAP or world.blocked(pos):return
	var node=Node3D.new()
	node.position=pos+Vector3.UP*0.5
	add_child(node)
	var visual=MeshInstance3D.new()
	if kind<0:
		var ball=SphereMesh.new()
		ball.radius=0.13
		ball.height=0.26
		ball.radial_segments=8
		ball.rings=4
		visual.mesh=ball
	else:
		var gem=PrismMesh.new()
		gem.size=Vector3(0.6,0.7,0.6)
		visual.mesh=gem
		var caption=Label3D.new()
		caption.visible=false
		caption.text=POWERS[kind]
		caption.font_size=34
		caption.pixel_size=0.008
		caption.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		caption.position.y=0.8
		node.add_child(caption)
	visual.material_override=material(Color("#f5d47a") if kind<0 else TINTS[kind],true)
	node.add_child(visual)
	if kind>=0:
		visual.hide()
		node.add_child(Forge.power_icon(kind))
		var power_energy=preload("res://weapon_energy.gd").new()
		node.add_child(power_energy)
		power_energy.scale=Vector3.ONE*0.55
		power_energy.build(TINTS[kind],"EPIC")
	pickups.append({"node":node,"pos":pos,"kind":kind,"phase":randf()*TAU,"age":0.0})
func update_pickups(dt):
	for p in pickups.duplicate():
		p.age+=dt
		var distance=p.pos.distance_to(player.pos)
		if distance>45 or p.age>55:
			p.node.queue_free()
			pickups.erase(p)
			continue
		var magnet=7.0 if player.powers.has("magnet") else 2.0
		if distance<magnet:p.pos=p.pos.move_toward(player.pos,dt*9)
		p.node.position=p.pos+Vector3.UP*(0.55+sin(time*3+p.phase)*0.15)
		if p.kind>=0:p.node.rotation.y+=dt*1.8
		if p.pos.distance_to(player.pos)<0.8:
			if p.kind<0:
				score+=5
				add_xp(1)
			else:
				grant(p.kind)
				floating(player.pos,POWERS[p.kind],TINTS[p.kind])
				pulse(player.pos,TINTS[p.kind],1.5)
			p.node.queue_free()
			pickups.erase(p)
func grant(kind:int):
	if kind==7:player.hp=mini(player.hp+35,100)
	else:
		player.powers[POWERS[kind].to_lower()]=20.0 if kind!=0 else 60.0
		burst(player.pos+Vector3.UP,Color("#ffce48"),20)
		power_effect(player.pos,TINTS[kind],2.5,"surge")
func add_xp(amount:int):
	xp+=amount
	if xp>=level*8:
		xp-=level*8
		level+=1
		player.level=level
		player.node.get_node("LevelBadge").text=Fighter.NAMES[player.kind]+" • Lv "+str(level)
		score+=50
		player.node.scale=Vector3.ONE*(1+min((level-1)*0.025,0.25))
		player.hp=mini(100,player.hp+25)
		mastery=maxi(mastery,level)
		save_progress()
		floating(player.pos,"LEVEL "+str(level),Color("#f5db79"))
		pulse(player.pos,Color("#f5db79"),3)

func pulse(pos:Vector3,c:Color,size_v:float):
	if effects.size()>=24:return
	var n=ring(c,1)
	n.position=Vector3(pos.x,0.15,pos.z)
	effects.append({"node":n,"life":0.4,"total":0.4,"size":size_v,"type":"ring"})
func burst(pos:Vector3,c:Color,count:int):
	if effects.size()>=24:return
	var n=CPUParticles3D.new()
	n.position=pos
	n.amount=count
	n.lifetime=0.45
	n.one_shot=true
	n.explosiveness=1
	n.direction=Vector3.UP
	n.spread=90
	n.initial_velocity_min=2
	n.initial_velocity_max=5
	n.gravity=Vector3(0,-12,0)
	n.scale_amount_min=0.07
	n.scale_amount_max=0.16
	n.mesh=BoxMesh.new()
	n.material_override=material(c)
	add_child(n)
	n.emitting=true
	effects.append({"node":n,"life":0.6,"total":0.6,"size":1,"type":"particles"})
func floating(pos:Vector3,text:String,c:Color):
	if effects.size()>=24 or pos.distance_to(player.pos)>10 or text.length()>12:return
	var n=Label3D.new()
	n.position=pos+Vector3.UP*2.7
	n.text=text
	n.font_size=26
	n.pixel_size=0.007
	n.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	n.modulate=c
	add_child(n)
	effects.append({"node":n,"life":0.8,"total":0.8,"size":1,"type":"text"})
func update_effects(dt):
	for fx in effects.duplicate():
		fx.life-=dt
		if fx.type=="ring":
			fx.node.scale=Vector3.ONE*max(0.01,fx.size*(1-fx.life/fx.total))
		elif fx.type=="trail":
			fx.node.scale=Vector3.ONE*max(0.01,fx.life/fx.total)
		elif fx.type=="text":
			fx.node.position.y+=dt
			fx.node.modulate.a=fx.life/fx.total
		if fx.life<=0:
			fx.node.queue_free()
			effects.erase(fx)
func update_hud():
	if running:
		for old_label in [title,hud,bar,powers_label,hotbar,skill_label,loot_label,message]:old_label.hide()
		combat_hud.queue_redraw()
		return
	var health=str(maxi(0,player.hp))+" HP"
	hud.text="%s   LEVEL %d   SCORE %d   KOs %d   %d:%02d" % [health,level,score,kills,int(time)/60,int(time)%60]
	bar.max_value=level*8
	bar.value=xp
	for old_label in [title,hud,bar,powers_label,hotbar,skill_label,loot_label,message]:old_label.visible=not running
	combat_hud.queue_redraw()
	var active=[]
	for p in player.powers:active.append(p.to_upper()+" "+str(ceili(player.powers[p]))+"s")
	powers_label.text="   ".join(active)
	update_skill_hud()
	message.text="%d FPS  •  RIVALS %d/%d  •  EXPLORED %dm  •  BEST %d" % [Engine.get_frames_per_second(),enemies.size(),ENEMY_CAP,int(move_dist),best]

func selftest():
	seed(7)
	start()
	var initial=world.generation
	for point in [Vector3(1000,0,1000),Vector3(-1000,0,-1000),Vector3(12,0,12)]:
		world.stream(point)
		assert(world.get_child_count()<25,"World draw batches must remain bounded")
		assert(world.obstacles.size()<125,"World obstacles must remain bounded")
	assert(world.generation>=initial+2,"World must regenerate when traversed")
	refresh_population()
	assert(population.size()>=40,"Regions must already contain residents")
	var key=population.keys()[0]
	var home=population[key].home
	player.pos+=Vector3(4,0,4)
	refresh_population()
	assert(population[key].home==home,"Residents must be anchored to the map, not the player")
	assert(enemies.size()<=ENEMY_CAP,"Rendered population cap")
	var far=actor(4,player.pos+Vector3(70,0,0),false)
	assert(rival_target(far).is_empty(),"Distant player must not draw global aggro")
	dispose_actor(far)
	player.pos=Vector3(12,0,12)
	grant(1)
	grant(5)
	assert(player.powers.has("haste") and player.powers.has("triple"),"Powers must stack")
	tick_actor(player,0.016)
	assert(player.aura.get_node("Flames").emitting,"Active powers must animate flames")
	player.powers.clear()
	tick_actor(player,0.016)
	assert(not player.aura.get_node("Flames").emitting,"Expired powers must stop flames")
	grant(0)
	var hp=player.hp
	damage(player,{"id":-99,"level":1})
	assert(player.hp==hp and not player.powers.has("shield"),"Shield absorption")
	player.inv=0
	damage(player,{"id":-99,"level":1})
	assert(player.hp==hp-12,"Player hit must damage")
	grant(7)
	assert(player.hp==hp,"Healing")
	assert(segment_distance(Vector3(-3,0,0),Vector3(3,0,0),Vector3.ZERO)<0.01,"Swept hits")
	for i in range(100):drop(player.pos+Vector3(0,0,1),-1)
	assert(pickups.size()<=PICKUP_CAP,"Pickup cap")
	rival_tests()
	population_tests()
	gear_tests()
	inventory_tests()
	combat_tests()
	ai_behavior_tests()
	defeat_tests()
	print("SURVIVAL_TEST_PASS endless bounded world, 12 characters, map-anchored residents and local aggro, stacked powers, damage, healing, swept hits, pickup cap")
	get_tree().quit()




func showcase():
	world.hide()
	var stage=MeshInstance3D.new()
	var floor_mesh=BoxMesh.new()
	floor_mesh.size=Vector3(40,0.2,35)
	stage.mesh=floor_mesh
	stage.position.y=-0.1
	stage.material_override=material(Color("#bacfc1"))
	add_child(stage)
	player.node.hide()
	player.marker.hide()
	menu.hide()
	title.text="MEET THE WILDLANDS ROSTER"
	hud.text="12 original food fighters • animated walk, attack and hurt clips"
	powers_label.hide()
	message.hide()
	bar.hide()
	camera.position=Vector3(2,17,24)
	camera.look_at(Vector3(0,0,0))
	for i in range(12):
		var n=Fighter.new()
		n.build(i)
		n.position=Vector3((i%4-1.5)*4.5,0,(i/4-1)*5.0)
		n.rotation.y=0.12
		add_child(n)
		n.motion(true)
		var caption=Label3D.new()
		caption.text=Fighter.NAMES[i]
		caption.font_size=44
		caption.pixel_size=0.012
		caption.position=n.position+Vector3(0,2.9,0)
		caption.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		add_child(caption)
	await get_tree().create_timer(3).timeout
	get_viewport().get_texture().get_image().save_png("res://roster-preview.png")
	get_tree().quit()


func make_aura(model:Node3D)->Node3D:
	var root=preload("res://energy_aura.gd").new()
	model.add_child(root)
	root.build()
	return root

func rival_target(e)->Dictionary:
	var existing=current_target(e)
	if e.commit>0 and not existing.is_empty() and e.pos.distance_to(existing.pos)<17 and world.clear_line(e.pos,existing.pos):return existing
	var chosen:Dictionary={}
	var distance=INF
	for other in enemies+[player]:
		if other.id==e.id or not other.alive:continue
		var d=e.pos.distance_squared_to(other.pos)
		if d>196 or not world.clear_line(e.pos,other.pos):continue
		if other.id==e.target_id:d*=0.7
		if d<distance:
			chosen=other
			distance=d
	if not chosen.is_empty():
		if e.target_id!=chosen.id:e.reaction=randf_range(0.28,0.65)
		e.target_id=chosen.id
		e.commit=randf_range(1.2,2.4)
	else:e.target_id=0
	return chosen

func set_rival_level(e,tier:int):
	e.level=tier
	e.hp=60+18*(tier-1)
	e.node.scale=Vector3.ONE*(1+0.045*(tier-1))
	e.node.get_node("LevelBadge").text=Fighter.NAMES[e.kind]+" • Lv "+str(tier)
	e.node.get_node("LevelBadge").modulate=Color("#ffb06c") if tier>=5 else Color.WHITE
	if tier>=2:cast_skill(e,"guard")
	if tier>=3:e.powers["haste"]=6.0
	if tier>=4:
		e.ranged=true
		e.powers["giant"]=35.0
	if tier>=6:e.powers["triple"]=35.0
	if tier>=8:e.powers["blast"]=35.0
	strongest_rival=maxi(strongest_rival,tier)

func rival_tests():
	start()
	player.pos=Vector3(25,0,25)
	for e in enemies:dispose_actor(e)
	enemies.clear()
	var a=actor(4,Vector3(5,0,5),false)
	var b=actor(5,Vector3(6,0,5),false)
	enemies.append(a)
	enemies.append(b)
	assert(rival_target(a).id==b.id,"Rivals must target nearby rivals")
	var before=score
	damage(b,a,999)
	assert(not b.alive,"Rival attacks must eliminate rivals")
	assert(a.level==2,"Rival kill must level up winner")
	assert(score==before,"Rival kills must not award player score")
	assert(a.powers.has("shield"),"Stronger rival must gain powers")
	set_rival_level(a,5)
	assert(a.hp==132 and a.ranged,"Level five rival must be stronger")
	var kinds=[]
	for e in enemies:
		assert(not kinds.has(e.kind),"Active enemy designs must be unique")
		kinds.append(e.kind)
	print("RIVAL_TEST_PASS target selection, enemy-on-enemy damage, kill leveling, score ownership, stronger stats")


func aura_preview():
	world.hide()
	menu.hide()
	hud.hide()
	bar.hide()
	message.hide()
	powers_label.hide()
	title.text="GOLDEN SURGE • ANIMATED POWER AURA"
	player.pos=Vector3.ZERO
	player.node.position=Vector3.ZERO
	player.marker.position=Vector3(0,0.05,0)
	player.node.rotation.y=0.35
	player.powers["haste"]=20
	tick_actor(player,0.016)
	player.node.motion(false)
	var floor_node=MeshInstance3D.new()
	var mesh=BoxMesh.new()
	mesh.size=Vector3(60,0.1,60)
	floor_node.mesh=mesh
	floor_node.position.y=-0.1
	floor_node.material_override=material(Color("#233b41"))
	add_child(floor_node)
	camera.position=Vector3(3,3.2,6.5)
	camera.look_at(Vector3(0,1.2,0))
	await get_tree().create_timer(3).timeout
	get_viewport().get_texture().get_image().save_png("res://aura-preview.png")
	get_tree().quit()
func refresh_population():
	var center=Vector2i(floori(player.pos.x/24),floori(player.pos.z/24))
	for e in enemies:
		if e.has("resident_key") and population.has(e.resident_key):
			var record=population[e.resident_key]
			record.pos=e.pos
			record.level=e.level
			record.hp=e.hp
			record.weapon=e.weapon
			record.skills=e.skills.duplicate()
			record.powers=e.powers.duplicate()
	for x in range(center.x-2,center.x+3):
		for z in range(center.y-2,center.y+3):
			var chunk=Vector2i(x,z)
			if populated_chunks.has(chunk):continue
			populated_chunks[chunk]=true
			var rng=RandomNumberGenerator.new()
			rng.seed=hash(chunk)+937
			for i in range(2):
				var key=str(x)+":"+str(z)+":"+str(i)
				if population.has(key):continue
				var home=Vector3(x*24+6+i*12+rng.randf_range(-2,2),0,z*24+6+i*10+rng.randf_range(-2,2))
				var tier=rng.randi_range(1,4)
				population[key]={"pos":home,"home":home,"chunk":chunk,"kind":rng.randi_range(0,11),"level":tier,"weapon":rng.randi_range(0,5),"skills":{"guard":0.0,"frost":0.0,"surge":0.0},"hp":60+18*(tier-1),"active":false,"respawn":0.0,"wander":rng.randf()*TAU}
	for chunk in populated_chunks.keys():
		if abs(chunk.x-center.x)>3 or abs(chunk.y-center.y)>3:
			populated_chunks.erase(chunk)
			for key in population.keys():
				if population[key].chunk==chunk and not population[key].active and not in_camera_guard(population[key].pos):population.erase(key)
	var candidates=[]
	for key in population:
		var r=population[key]
		if r.active or r.respawn>time:continue
		if r.pos.distance_to(player.pos)<55 and not world.blocked(r.pos) and (initial_population or can_activate(r.pos)):candidates.append(key)
	candidates.sort_custom(func(a,b):return population[a].pos.distance_squared_to(player.pos)<population[b].pos.distance_squared_to(player.pos))
	for key in candidates:
		if enemies.size()>=ENEMY_CAP:break
		var r=population[key]
		var used=[player.kind]
		for e in enemies:used.append(e.kind)
		var kind=r.kind
		if used.has(kind):
			for alternative in range(12):
				if not used.has(alternative):
					kind=alternative
					break
		r.kind=kind
		if not initial_population and in_camera_guard(r.pos):
			activation_violations+=1
			continue
		var e=actor(kind,r.pos,false)
		e.resident_key=key
		var sector=posmod(floori((atan2(r.pos.z-player.pos.z,r.pos.x-player.pos.x)+PI/8.0)/(PI/4.0)),8)
		spawn_sectors[sector]=true
		e.cool=randf_range(0.7,2.0)
		set_rival_level(e,r.level)
		e.hp=maxi(1,r.hp)
		e.skills=r.get("skills",{"guard":0.0,"frost":0.0,"surge":0.0}).duplicate()
		e.powers=r.get("powers",e.powers).duplicate()
		equip_weapon(e,r.get("weapon",0))
		r.active=true
		enemies.append(e)

func store_resident(e):
	if not e.has("resident_key") or not population.has(e.resident_key):return
	var r=population[e.resident_key]
	r.pos=e.pos
	r.level=e.level
	r.hp=e.hp
	r.weapon=e.weapon
	r.skills=e.skills.duplicate()
	r.powers=e.powers.duplicate()
	r.active=false
	r.wander=atan2(e.dir.z,e.dir.x)

func simulate_residents():
	var virtual=[]
	for key in population:
		var r=population[key]
		if r.active:continue
		for skill in r.get("skills",{}):r.skills[skill]=max(0,r.skills[skill]-1)
		for power in r.get("powers",{}).keys():
			r.powers[power]-=1
			if r.powers[power]<=0:r.powers.erase(power)
		if r.respawn>time:continue
		if r.hp<=0:
			r.hp=60
			r.level=1
			r.pos=r.home
		virtual.append(key)
	for key in virtual:
		var r=population[key]
		var old_position:Vector3=r.pos
		if r.hp<=0:continue
		var nearest=""
		var dist=144.0
		for other in virtual:
			if other==key or population[other].hp<=0:continue
			var d=r.pos.distance_squared_to(population[other].pos)
			if d<dist:
				dist=d
				nearest=other
		if nearest!="":
			var target=population[nearest]
			if dist<2.25:
				target.hp-=Forge.DATA[r.get("weapon",0)].damage
				if target.hp<=0:
					target.respawn=time+60
					r.level=mini(10,r.level+1)
					r.hp=60+18*(r.level-1)
					virtual_kills+=1
			else:r.pos=r.pos.move_toward(target.pos,2.6)
		else:
			r.wander+=randf_range(-0.4,0.4)
			var direction=Vector3(cos(r.wander),0,sin(r.wander))
			if r.pos.distance_to(r.home)>9:direction=(r.home-r.pos).normalized()
			r.pos+=direction*1.1
		if in_camera_guard(r.pos) or world.blocked(r.pos):r.pos=old_position


func population_tests():
	population.clear()
	var home=Vector3(100,0,100)
	population["a"]={"pos":home,"home":home,"chunk":Vector2i(4,4),"kind":4,"level":1,"hp":1,"active":false,"respawn":0.0,"wander":0.0}
	population["b"]={"pos":home+Vector3.RIGHT,"home":home+Vector3.RIGHT,"chunk":Vector2i(4,4),"kind":5,"level":1,"hp":1,"active":false,"respawn":0.0,"wander":0.0}
	var before=score
	var count=virtual_kills
	simulate_residents()
	assert(virtual_kills>count,"Off-screen residents must fight independently")
	assert(population["a"].level==2,"Off-screen winner must grow stronger")
	assert(score==before,"Off-screen fights must not award player score")
	print("POPULATION_TEST_PASS map anchors, limited awareness, autonomous offscreen fights and leveling")

func equip_weapon(a,id:int):
	a.weapon=clampi(id,0,Forge.DATA.size()-1)
	var held=a.node.get_node("HeldWeapon")
	for child in held.get_children():
		held.remove_child(child)
		child.queue_free()
	held.add_child(Forge.armed(a.weapon))
	if a.has("resident_key") and population.has(a.resident_key):population[a.resident_key].weapon=a.weapon

func weapon_drop(pos:Vector3,id:int):
	if weapon_loot.size()>=8 or world.blocked(pos):return
	var n=Forge.pickup(id)
	n.position=pos+Vector3.UP*1.1
	add_child(n)
	weapon_loot.append({"node":n,"pos":pos,"weapon":id,"phase":randf()*TAU})

func update_weapon_loot(dt):
	loot_clock-=dt
	if loot_clock<=0:
		loot_clock=1.5
		var center=Vector2i(floori(player.pos.x/24),floori(player.pos.z/24))
		for x in range(center.x-1,center.x+2):
			for z in range(center.y-1,center.y+2):
				var chunk=Vector2i(x,z)
				if weapon_regions.has(chunk) or weapon_loot.size()>=8:continue
				weapon_regions[chunk]=true
				var rng=RandomNumberGenerator.new()
				rng.seed=hash(chunk)+1731
				var roll=rng.randf()
				var rarity="BRONZE"
				if roll>0.35:rarity="GOLD"
				if roll>0.65:rarity="EPIC"
				if roll>0.85:rarity="LEGENDARY"
				if roll>0.96:rarity="MYTHICAL"
				var choices=range(Forge.DATA.size()).filter(func(id):return Forge.DATA[id].rarity==rarity)
				var id=choices[rng.randi_range(0,choices.size()-1)]
				weapon_drop(Vector3(x*24+8,0,z*24+12),id)
		for chunk in weapon_regions.keys():
			if abs(chunk.x-center.x)>3 or abs(chunk.y-center.y)>3:weapon_regions.erase(chunk)
	var nearest=null
	var nearest_distance=2.4
	for loot in weapon_loot.duplicate():
		var d=loot.pos.distance_to(player.pos)
		if d>48:
			loot.node.queue_free()
			weapon_loot.erase(loot)
			continue
		loot.node.position=loot.pos+Vector3.UP*(1.1+sin(time*2.5+loot.phase)*0.18)
		loot.node.get_node("Weapon").rotation.y+=dt*0.8
		if d<nearest_distance:
			nearest=loot
			nearest_distance=d
		for e in enemies:
			if e.pos.distance_to(loot.pos)<1.2 and Forge.DATA[loot.weapon].damage>Forge.DATA[e.weapon].damage:
				equip_weapon(e,loot.weapon)
				floating(e.pos,Forge.DATA[loot.weapon].name,Forge.DATA[loot.weapon].color)
				loot.node.queue_free()
				weapon_loot.erase(loot)
				break
	if nearest!=null and weapon_loot.has(nearest):
		var stats=Forge.DATA[nearest.weapon]
		loot_label.text="["+profile.binding_name("collect")+"] "+("EQUIP OWNED " if profile.owned.has(nearest.weapon) else "COLLECT ")+stats.name+"\n"+str(stats.damage)+" DMG • "+stats.rarity
		if Input.is_action_pressed("cc_collect") and not equip_down:
			collect_weapon(nearest.weapon)
			pulse(player.pos,stats.color,2.1)
			floating(player.pos,stats.name,stats.color)
			nearest.node.queue_free()
			weapon_loot.erase(nearest)
	else:loot_label.text=""
	equip_down=Input.is_action_pressed("cc_collect")

func skill_rank(a)->int:
	return maxi(a.level,mastery) if a.id==player.id else a.level

func cast_skill(a,skill:String)->bool:
	if not a.alive or not a.skills.has(skill) or a.skills[skill]>0:return false
	var tier=transformation(a)
	var color=FORMS[tier].color
	match skill:
		"guard":
			if a.powers.has("shield"):return false
			a.powers["shield"]=5.0+tier
			a.skills[skill]=12.0-tier
			if tier>=1:a.powers["magnet"]=4.0+tier
			if tier>=3:a.hp=mini(a.hp+12,100 if a.id==player.id else 60+18*(a.level-1))
			power_effect(a.pos,color,1.8,"guard")
		"frost":
			a.skills[skill]=10.0
			for target in enemies+[player]:
				if target.id!=a.id and target.alive and target.pos.distance_to(a.pos)<4.5+tier:
					target.slow=1.5+tier*0.5
					if tier>=2:damage(target,a,8+tier*3)
			power_effect(a.pos,color,4.5+tier,"pulse")
		"surge":
			a.skills[skill]=18.0
			a.powers["haste"]=4.0+tier
			a.powers["triple"]=4.0+tier
			if tier>=2:a.powers["frost"]=4.0+tier
			if tier>=3:a.powers["blast"]=4.0+tier
			if tier>=4:a.powers["giant"]=4.0+tier
			power_effect(a.pos,color,3.0+tier*0.3,"surge")
	a.node.action("attack")
	return true

func save_progress():
	if benchmark or "--online-visual-preview" in OS.get_cmdline_user_args() or "--online-public-host-test" in OS.get_cmdline_user_args() or "--online-public-join-test" in OS.get_cmdline_user_args() or "--online-smoke" in OS.get_cmdline_user_args() or "--online-host-test" in OS.get_cmdline_user_args() or "--online-join-test" in OS.get_cmdline_user_args() or "--selftest" in OS.get_cmdline_user_args() or "--inventory-preview" in OS.get_cmdline_user_args() or "--combat-preview" in OS.get_cmdline_user_args() or "--defeat-preview" in OS.get_cmdline_user_args():return
	profile.mastery=mastery
	profile.best=best
	var error=profile.save_profile()
	if error!=OK and is_instance_valid(message):message.text="Save failed ("+str(error)+") • collection remains in memory"

func update_skill_hud():
	var stats=Forge.DATA[player.weapon]
	skill_label.text=FORMS[transformation(player)].name+" • "+stats.name
	hotbar.text="Tab • Arsenal / controls"

func gear_tests():
	start()
	var saved=mastery
	mastery=1
	assert(cast_skill(player,"guard"),"Base form must have Guard immediately")
	assert(cast_skill(player,"frost"),"Base form must have Pulse immediately")
	assert(cast_skill(player,"surge"),"Base form must have Surge immediately")
	player.skills.surge=0
	assert(not cast_skill(player,"guard"),"Cooldown must prevent skill spam")
	player.powers.clear()
	player.skills.guard=0
	assert(cast_skill(player,"guard"),"Unlocked skill must be reusable")
	player.level=6
	assert(cast_skill(player,"surge"),"Higher transformation can cast surge")
	assert(player.powers.has("triple"),"Surge must grant triple projectiles")
	mastery=6
	player.level=1
	assert(skill_rank(player)==6,"Saved skill mastery must remain unlocked across runs")
	equip_weapon(player,7)
	assert(player.weapon==7 and player.node.get_node("HeldWeapon").get_child_count()==1,"Equipment must replace held model")
	var target=actor(4,player.pos+Vector3(4,0,0),false)
	target.hp=150
	target.inv=0
	damage(target,player,Forge.DATA[7].damage)
	assert(target.hp==88,"Mythical damage must use weapon stats")
	dispose_actor(target)
	assert(Forge.DATA[5].damage>Forge.DATA[4].damage and Forge.DATA[5].speed<Forge.DATA[4].speed,"Heavy damage must trade off speed")
	for i in range(Forge.DATA.size()):
		var model=Forge.model(i)
		assert(model.get_child_count()>0,"Every weapon needs rendered geometry")
		model.queue_free()
	mastery=saved
	print("GEAR_TEST_PASS immediate skills, cooldowns, reactivation, equipment, health-scaled damage, sixteen rendered designs")

func weapon_trail(pos:Vector3,color:Color):
	if effects.size()>=24:return
	var n=MeshInstance3D.new()
	var shape=SphereMesh.new()
	shape.radius=0.13
	shape.height=0.26
	shape.radial_segments=8
	shape.rings=4
	n.mesh=shape
	n.material_override=material(color,true)
	n.position=pos
	add_child(n)
	effects.append({"node":n,"life":0.3,"total":0.3,"size":1,"type":"trail"})

func weapon_preview():
	world.hide()
	menu.hide()
	hud.hide()
	bar.hide()
	message.hide()
	powers_label.hide()
	skill_label.hide()
	loot_label.hide()
	player.node.hide()
	player.marker.hide()
	title.text="THE RETURNING ARSENAL • 16 COLLECTIBLE WEAPONS"
	var floor_node=MeshInstance3D.new()
	var mesh=BoxMesh.new()
	mesh.size=Vector3(55,0.1,40)
	floor_node.mesh=mesh
	floor_node.position.y=-0.1
	floor_node.material_override=material(Color("#233444"))
	add_child(floor_node)
	for i in range(8):
		var loot=Forge.pickup(i)
		loot.position=Vector3((i%4-1.5)*5,1.0,(i/4-0.5)*7)
		loot.scale=Vector3.ONE*1.3
		add_child(loot)
	camera.position=Vector3(3,15,21)
	camera.look_at(Vector3(0,0.6,0))
	await get_tree().create_timer(3).timeout
	get_viewport().get_texture().get_image().save_png("res://weapons-preview.png")
	get_tree().quit()

func collect_weapon(id:int):
	profile.collect(id)
	equip_weapon(player,id)
	save_progress()

func switch_weapon(id:int):
	if online_mode!=null and online_mode.visible and online_mode.started:
		if profile.owned.has(id):
			profile.equipped=id
			online_mode.selected_weapon=id
			online_mode.slots=profile.slots.duplicate()
			save_progress()
		return
	if not profile.owned.has(id) or player.is_empty():return
	profile.equipped=id
	equip_weapon(player,id)
	save_progress()

func cycle_weapon(direction:int):
	if profile.owned.size()<2:return
	var index=profile.owned.find(player.weapon)
	index=posmod(index+direction,profile.owned.size())
	switch_weapon(profile.owned[index])

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		save_progress()
		get_tree().quit()

func inventory_tests():
	var test_profile=preload("res://player_profile.gd").new()
	test_profile.path="user://inventory-regression.cfg"
	test_profile.collect(2)
	test_profile.collect(15)
	test_profile.collect(2)
	test_profile.mastery=8
	test_profile.slots=[15,2,0,-1,-1]
	assert(test_profile.owned==[0,2,15],"Collection must retain unique weapons")
	assert(test_profile.rebind("collect",KEY_G),"Controls must be rebindable")
	assert(test_profile.rebind("guard",KEY_E),"Binding conflicts must swap")
	assert(test_profile.binds.frost==KEY_Q,"Conflict must preserve other action")
	assert(test_profile.save_profile()==OK,"Inventory save must succeed")
	test_profile.collect(14)
	assert(test_profile.save_profile()==OK,"Atomic replacement save must succeed")
	var loaded=preload("res://player_profile.gd").new()
	loaded.path=test_profile.path
	loaded.load_profile(Forge.DATA.size())
	assert(loaded.owned==test_profile.owned,"Collected weapons must survive reload")
	assert(loaded.equipped==14 and loaded.mastery==8,"Equipment and skills must survive reload")
	assert(loaded.slots==test_profile.slots,"Quick slots must survive reload")
	assert(loaded.binds.collect==KEY_G,"Bindings must survive reload")
	assert(not loaded.rebind("throw",KEY_ESCAPE),"Escape must remain accessible")
	profile.apply_bindings()
	var file_path=ProjectSettings.globalize_path(test_profile.path)
	DirAccess.remove_absolute(file_path)
	var ranks=[]
	for data in Forge.DATA:
		if not ranks.has(data.rarity):ranks.append(data.rarity)
	assert(Forge.DATA.size()==16 and ranks.size()==5,"Sixteen weapons in five rarities")
	print("INVENTORY_TEST_PASS deduplication, collection save/reload, mastery, selected weapon, quick slots, keybinding swap/persistence, 16 weapons/5 rarities")

func inventory_preview():
	profile.owned=range(Forge.DATA.size())
	profile.slots=[0,2,13,14,15]
	profile.equipped=15
	inventory_ui.toggle()
	inventory_ui.selected=15
	inventory_ui.refresh()
	await get_tree().create_timer(3).timeout
	get_viewport().get_texture().get_image().save_png("res://inventory-preview.png")
	get_tree().quit()

const FORMS=[
	{"name":"AWAKENED","color":Color("#66e2d9"),"skills":["Ward","Chill wave","Rush"]},
	{"name":"SOLAR","color":Color("#ffcb58"),"skills":["Solar ward","Sun wave","Solar rush"]},
	{"name":"STORM","color":Color("#72b8ff"),"skills":["Storm ward","Thunder pulse","Storm rush"]},
	{"name":"ASTRAL","color":Color("#d797ff"),"skills":["Astral renewal","Astral pulse","Astral burst"]},
	{"name":"ZENITH","color":Color("#ff91bb"),"skills":["Zenith renewal","Nova pulse","Zenith overdrive"]}]
func transformation(a)->int:
	return clampi(int((skill_rank(a)-1)/2),0,4)
func current_target(e)->Dictionary:
	for other in enemies+[player]:
		if other.id==e.target_id and other.alive:return other
	return {}
func enemy_act(e,_dt):
	if e.reaction>0:return
	var target=current_target(e)
	if target.is_empty():return
	var distance=e.pos.distance_to(target.pos)
	if distance>17:return # Visibility is sampled at the bounded perception interval.
	if e.dodge<=0:
		for shot in shots:
			if shot.owner.id==e.id:continue
			var offset=e.pos-shot.node.position
			if offset.length()<4.5 and shot.vel.normalized().dot(offset.normalized())>0.72:
				e.goal=Vector3(-shot.vel.z,0,shot.vel.x).normalized()*e.flank
				e.dash=0.14
				e.dodge=randf_range(2.0,3.5)
				e.think=0.22
				cast_skill(e,"guard")
				break
	if e.state=="retreat":
		cast_skill(e,"guard")
		if distance<4:cast_skill(e,"frost")
	elif distance<8 and e.cool<0.3:
		if e.hp>30:cast_skill(e,"surge")
		if distance<5:cast_skill(e,"frost")
	if distance<1.6 and e.slash<=0:slash(e)
	elif e.cool<=0 and distance<14 and e.dir.dot((target.pos-e.pos).normalized())>0.90:shoot(e)
func in_camera_guard(pos:Vector3)->bool:
	if camera.is_position_behind(pos+Vector3.UP):return false
	var rect=get_viewport().get_visible_rect().grow(135)
	return rect.has_point(camera.unproject_position(pos+Vector3.UP)) or rect.has_point(camera.unproject_position(pos+Vector3.UP*3))
func can_activate(pos:Vector3)->bool:
	return not in_camera_guard(pos)
func can_retire(pos:Vector3)->bool:
	return pos.distance_to(player.pos)>42 and not in_camera_guard(pos)
func power_effect(pos:Vector3,color:Color,size_v:float,kind:String):
	if fx_root.get_child_count()>=16:return
	var effect=preload("res://combat_fx.gd").new()
	fx_root.add_child(effect)
	effect.position=pos
	effect.build(color,size_v,kind)
func combat_tests():
	start()
	assert(in_camera_guard(player.pos),"Player position is visible")
	assert(not can_activate(player.pos),"No on-screen materialization")
	assert(not can_retire(player.pos),"No on-screen retirement")
	assert(can_activate(player.pos+Vector3(100,0,100)),"Offscreen activation allowed")
	for i in range(30):
		refresh_population()
		simulate_residents()
	assert(activation_violations==0,"All streamed activations must be outside expanded view")
	var previous=mastery
	mastery=1
	player.level=1
	for ability in ["guard","frost","surge"]:
		player.powers.clear()
		player.skills[ability]=0
		assert(cast_skill(player,ability),"All base skills are usable")
		assert(not cast_skill(player,ability),"Cooldown prevents repeats")
	mastery=9
	assert(transformation(player)==4,"Legacy mastery selects saved transformation")
	player.skills.surge=0
	cast_skill(player,"surge")
	assert(player.powers.has("giant") and player.powers.has("blast"),"Zenith variants apply")
	mastery=previous
	print("COMBAT_TEST_PASS offscreen admission/retirement, bounded population, immediate skills, cooldowns, saved transformation migration")
func combat_preview():
	start()
	mastery=9
	equip_weapon(player,15)
	player.hp=999
	cast_skill(player,"guard")
	cast_skill(player,"surge")
	await get_tree().create_timer(1.2).timeout
	cast_skill(player,"frost")
	shoot(player)
	await get_tree().create_timer(0.25).timeout
	get_viewport().get_texture().get_image().save_png("res://combat-preview.png")
	get_tree().quit()

func ai_behavior_tests():
	start()
	var obstacles=world.obstacles.duplicate()
	world.obstacles.clear()
	for actor_v in enemies:dispose_actor(actor_v)
	enemies.clear()
	var a=actor(4,Vector3(80,0,80),false)
	var b=actor(5,Vector3(84,0,80),false)
	enemies.assign([a,b])
	a.hp=10
	a.think=0
	enemy_move(a,0.5)
	assert(a.state=="retreat" and a.goal.dot(b.pos-a.pos)<0,"Wounded rival retreats from threat")
	assert(a.target_id==b.id,"Nearby rival is preferred over distant player")
	var before=shots.size()
	a.reaction=0.4
	enemy_act(a,0.01)
	assert(shots.size()==before,"Reaction delay prevents instantaneous shooting")
	a.hp=60
	b.pos=Vector3(140,0,140)
	a.commit=0
	a.think=0
	weapon_drop(a.pos+Vector3.RIGHT*2,15)
	enemy_move(a,0.5)
	assert(a.state=="loot","Rival deliberately pursues a visible weapon upgrade")
	a.stuck=1
	a.sample=a.pos
	a.sample_clock=0.79
	a.goal=Vector3.RIGHT
	enemy_move(a,0.1)
	assert(a.escape>0 and a.state=="unstick","Stalled rival commits to an escape direction")
	var trail=preload("res://weapon_ribbon.gd").new()
	add_child(trail)
	trail.build(Color.CYAN,"MYTHICAL")
	for i in range(200):trail.advance(Vector3(i*0.15,1,0),0.016)
	assert(trail.points.size()<=27,"Projectile ribbon history is bounded")
	trail.queue_free()
	equip_weapon(a,15)
	assert(a.node.get_node("HeldWeapon").get_child(0).get_child_count()==2,"Held weapon retains rendered aura")
	world.obstacles=obstacles
	print("AI_BEHAVIOR_TEST_PASS fair targeting, wounded retreat, reaction time, upgrade looting, stuck escape, bounded ribbons, held auras")

func defeat_effect(a,attacker):
	if fx_root.get_child_count()>=16:
		var oldest=fx_root.get_child(0)
		fx_root.remove_child(oldest)
		oldest.queue_free()
	var effect=preload("res://defeat_fx.gd").new()
	fx_root.add_child(effect)
	effect.position=a.pos
	var direction=(a.pos-attacker.get("pos",a.pos-Vector3.FORWARD)).normalized()
	effect.build(Fighter.COLORS[a.kind],FORMS[transformation(a)].color,direction,transformation(a))
	effect.take_body(a.node)
func defeat_tests():
	start()
	var victim=actor(5,player.pos+Vector3(3,0,0),false)
	victim.hp=1
	enemies.append(victim)
	var before=kills
	damage(victim,player,99)
	assert(not victim.alive and not enemies.has(victim),"Defeat removes combatant immediately")
	assert(kills==before+1,"Defeat awards score once")
	assert(victim.node.get_parent().get_script()==preload("res://defeat_fx.gd"),"Body transfers to collapse effect")
	var effect=victim.node.get_parent()
	assert(effect.shards.multimesh.instance_count<=28,"Defeat debris is bounded")
	assert(not damage(victim,player,99),"Defeated combatant cannot award another kill")
	print("DEFEAT_TEST_PASS immediate elimination, single reward, body collapse, instanced debris cap")
func defeat_preview():
	start()
	player.inv=99
	camera_offset=Vector3(5,12,14)
	await get_tree().create_timer(1.2).timeout
	var victim=actor(5,player.pos+Vector3(2.8,0,0),false)
	enemies.append(victim)
	victim.hp=1
	damage(victim,player,99)
	await get_tree().create_timer(0.45).timeout
	get_viewport().get_texture().get_image().save_png("res://defeat-preview.png")
	get_tree().quit()

func online_smoke():
	online_mode.open_online()
	online_mode.connect_room("create")
	await get_tree().create_timer(3).timeout
	if online_mode.started and online_mode.actors.has(online_mode.player_id):
		print("ONLINE_CLIENT_PASS room connected and server snapshot rendered")
		get_tree().quit(0)
	else:
		print("ONLINE_CLIENT_FAIL ",online_mode.status.text)
		get_tree().quit(1)

func online_pair_test(host:bool):
	online_mode.open_online()
	var path="user://online-test-room.txt"
	if host:
		online_mode.connect_room("create")
		for attempt in range(80):
			if online_mode.started:break
			await get_tree().create_timer(0.25).timeout
		if not online_mode.started:
			print("ONLINE_PAIR_FAIL host connection ",online_mode.status.text)
			get_tree().quit(1)
			return
		var file=FileAccess.open(path,FileAccess.WRITE)
		file.store_string(online_mode.room_code)
		file.close()
	else:
		for attempt in range(80):
			if FileAccess.file_exists(path):break
			await get_tree().create_timer(0.25).timeout
		if not FileAccess.file_exists(path):
			print("ONLINE_PAIR_FAIL missing room")
			get_tree().quit(1)
			return
		online_mode.room.text=FileAccess.get_file_as_string(path)
		online_mode.connect_room("join")
	for attempt in range(80):
		if online_mode.started and online_mode.actors.size()>=12:break
		await get_tree().create_timer(0.25).timeout
	if online_mode.started and online_mode.actors.size()>=12:
		if host:
			var saved_owned=profile.owned.duplicate()
			var saved_slots=profile.slots.duplicate()
			var saved_equipped=profile.equipped
			profile.owned=[0,2]
			profile.slots=[0,2,-1,-1,-1]
			game_inventory_test_online()
			profile.owned=saved_owned
			profile.slots=saved_slots
			profile.equipped=saved_equipped
		print("ONLINE_PAIR_PASS ","host" if host else "guest")
		await get_tree().create_timer(3).timeout
		if host:DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		get_tree().quit(0)
	else:
		print("ONLINE_PAIR_FAIL actors=",online_mode.actors.size()," status=",online_mode.status.text)
		get_tree().quit(1)

func online_visual_preview():
	online_mode.open_online()
	online_mode.connect_room("create")
	await get_tree().create_timer(6).timeout
	if online_mode.started:
		get_viewport().get_texture().get_image().save_png("res://online-preview.png")
		print("ONLINE_PREVIEW_PASS")
		get_tree().quit(0)
	else:
		print("ONLINE_PREVIEW_FAIL ",online_mode.status.text)
		get_tree().quit(1)

func game_inventory_test_online():
	inventory_ui.toggle()
	assert(inventory_ui.opened(),"Online inventory opens")
	inventory_ui.selected=2
	inventory_ui.equip_selected()
	assert(online_mode.selected_weapon==2 and profile.equipped==2,"Online inventory equips selected weapon")
	assert(online_mode.started and online_mode.connected,"Match remains connected with inventory open")
	inventory_ui.toggle()
	assert(not inventory_ui.opened(),"Online inventory closes")
	print("ONLINE_INVENTORY_PASS open, equip, match connection, close")

func room_ui_preview():
	online_mode.open_online()
	await get_tree().create_timer(1).timeout
	get_viewport().get_texture().get_image().save_png("res://room-ui-preview.png")
	get_tree().quit()
