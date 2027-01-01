extends Node3D
const NAMES = ["Sunny", "Mochi", "Sprout", "Bramble"]
const COLORS = [Color("#efad36"),Color("#ee789a"),Color("#70b887"),Color("#807bd3")]
const OLD_OBSTACLES = [Vector4(-6,-4,3,2),Vector4(6,4,3,2),Vector4(-6,5,2,3),Vector4(6,-5,2,3),Vector4(0,0,3,3),Vector4(-11,0,1.8,3),Vector4(11,0,1.8,3),Vector4(0,8,4,1),Vector4(0,-8,4,1)]
const Arena = preload("res://arenas.gd")
const POWER_NAMES = ["SHIELD","HASTE","GIANT","FROST","BLAST","TRIPLE"]
const POWER_COLORS = [Color("#6ed9ef"),Color("#f2c34d"),Color("#bc8ee9"),Color("#9eeaf0"),Color("#f38a55"),Color("#ef88bb")]
var obstacles = []
var arena_index = 0
var arena_node: Node3D
var arena_choice: OptionButton
var nav = AStarGrid2D.new()
var path_requests = 0
var recoveries = 0
var explosions: Array = []
var actors: Array = []
var shots: Array = []
var pickups: Array = []
var scores = [0,0,0,0]
var running = false
var paused = false
var duo = false
var teams = false
var round_no = 0
var wait_time = 0.0
var ending = false
var elapsed = 0.0
var spawn_clock = 0.0
var timer = 0.0
var title: Label
var status: Label
var score_label: Label
var info: Label
var menu: PanelContainer
var mode: OptionButton
var hazard: MeshInstance3D
var templates: Array = []
var aim_marker: MeshInstance3D
var camera: Camera3D
var benchmark_time = 0.0
var benchmark_frames = 0
var benchmark = false
var frames = 0
var fps_sum = 0.0
var bench_section = -1
var section_frames = 0
var section_time = 0.0

func _ready():
	benchmark = "--benchmark" in OS.get_cmdline_user_args()
	for n in NAMES:
		templates.append(load("res://models/"+n+".glb"))
	
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#c5dfd1")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d1e6e6")
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world.environment = env
	add_child(world)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-30,0)
	sun.light_color = Color("#ffe7c2")
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80
	add_child(sun)
	camera = Camera3D.new()
	camera.position = Vector3(18,32,35)
	camera.fov = 39
	add_child(camera)
	camera.look_at(Vector3.ZERO)
	hazard = cube(Vector3(3,0.18,2),Color("#ed9355"),Vector3(0,0.4,5))
	build_ui()
	aim_marker=MeshInstance3D.new()
	var ring=TorusMesh.new()
	ring.inner_radius=0.16
	ring.outer_radius=0.23
	ring.rings=16
	ring.ring_segments=6
	aim_marker.mesh=ring
	var aim_mat=StandardMaterial3D.new()
	aim_mat.albedo_color=Color("#f07737")
	aim_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	aim_marker.material_override=aim_mat
	aim_marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aim_marker)
	new_round()
	status.text = "MEET THE SNACK PACK"
	if "--selftest" in OS.get_cmdline_user_args():
		call_deferred("selftest")
	elif benchmark:
		start_game(false)

func cube(size: Vector3,col: Color,pos: Vector3) -> MeshInstance3D:
	var node = MeshInstance3D.new()
	var shape = BoxMesh.new()
	shape.size = size
	node.mesh = shape
	var mat = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.65
	node.material_override = mat
	node.position = pos
	add_child(node)
	return node

func label_at(text: String,pos: Vector2,size: int) -> Label:
	var l = Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color("#24483f"))
	return l

func build_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	title = label_at("CITRUS CLASH.",Vector2(30,22),34)
	layer.add_child(title)
	score_label = label_at("",Vector2(470,30),23)
	layer.add_child(score_label)
	status = label_at("",Vector2(430,95),28)
	layer.add_child(status)
	info = label_at("",Vector2(28,835),18)
	layer.add_child(info)
	menu = PanelContainer.new()
	menu.position = Vector2(30,420)
	menu.custom_minimum_size = Vector2(390,280)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#fffaf0")
	style.set_corner_radius_all(16)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	menu.add_theme_stylebox_override("panel",style)
	layer.add_child(menu)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation",10)
	menu.add_child(v)
	var heading = label_at("Meet the snack pack.",Vector2.ZERO,26)
	v.add_child(heading)
	var desc = label_at("WASD move • MOUSE aim\nLEFT CLICK / SPACE throw / recall\nSHIFT dodge   E slash / deflect\nESC pause\nP2: arrows / Enter / slash / period",Vector2.ZERO,18)
	v.add_child(desc)
	mode = OptionButton.new()
	mode.add_item("Free for all")
	mode.add_item("Teams: Sunny + Sprout / Mochi + Bramble")
	v.add_child(mode)
	arena_choice=OptionButton.new()
	arena_choice.add_item("Arena tour • rotate every round")
	for arena_name in Arena.NAMES: arena_choice.add_item(arena_name)
	v.add_child(arena_choice)
	for two in [false,true]:
		var b = Button.new()
		b.text = "Play 2 players" if two else "Play solo"
		b.pressed.connect(func(): start_game(two))
		v.add_child(b)

func start_game(two: bool):
	duo = two
	teams = mode.selected == 1
	scores = [0,0,0,0]
	round_no = 0
	running = true
	paused = false
	menu.hide()
	new_round()

func new_round():
	build_arena(round_no%3 if arena_choice.selected==0 else arena_choice.selected-1)
	for effect in explosions: effect.node.queue_free()
	explosions.clear()
	for p in actors: p.node.queue_free()
	for s in shots: s.node.queue_free()
	for u in pickups: u.node.queue_free()
	actors.clear()
	shots.clear()
	pickups.clear()
	var spawns = [Vector3(-12,0,9),Vector3(12,0,-9),Vector3(-12,0,-9),Vector3(12,0,9)]
	for i in range(4):
		var n = templates[i].instantiate()
		n.position = spawns[i]
		add_child(n)
		var badge=Label3D.new()
		badge.name="Defense"
		badge.position.y=2.7
		badge.font_size=40
		badge.pixel_size=0.009
		badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		n.add_child(badge)
		actors.append({"node":n,"pos":spawns[i],"dir":Vector3.FORWARD,"alive":true,"cool":0.0,"dodge":0.0,"inv":0.0,"slash":0.0,"shield":false,"haste":false,"giant":false,"i":i,"fire_down":false,"frost":false,"blast":false,"triple":false,"slow":0.0,"plan":0.0,"path":[],"goal":spawns[i],"sample":spawns[i],"sample_time":0.0,"stuck":0.0,"escape":0.0,"flip":1 if i%2==0 else -1})
	if benchmark:
		for actor in actors:
			actor.triple=true
			actor.blast=true
			actor.frost=true
			actor.giant=true
	round_no += 1
	elapsed = 0
	spawn_clock = 1
	ending = false
	wait_time = 1.5
	status.text = "ROUND %d • GET READY" % round_no
	update_scores()

func update_scores():
	score_label.text = "   ".join(range(4).map(func(i): return NAMES[i]+"  "+str(scores[i])))

func blocked(pos: Vector3) -> bool:
	if abs(pos.x)>15.3 or abs(pos.z)>12.3: return true
	for o in obstacles:
		if abs(pos.x-o.x)<o.z/2+0.46 and abs(pos.z-o.y)<o.w/2+0.46: return true
	return false

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE and running:
		paused = not paused
		status.text = "PAUSED • ESC TO RESUME" if paused else ""

func _process(dt):
	timer += dt
	aim_marker.visible=running and not paused and actors.size()>0 and actors[0].alive
	frames += 1
	if benchmark:
		benchmark_time += dt
		benchmark_frames += 1
		var section=mini(2,int(benchmark_time/18))
		if section!=bench_section:
			if bench_section>=0:
				print("ARENA_BENCH ",Arena.NAMES[bench_section]," fps=",section_frames/max(section_time,0.001))
				get_viewport().get_texture().get_image().save_png("res://arena-"+str(bench_section)+".png")
			bench_section=section
			section_frames=0
			section_time=0
			arena_choice.selected=section+1
			new_round()
			# Exercise the most demanding stacked projectile combination.
			for p in actors:
				p.triple=true
				p.blast=true
				p.frost=true
				p.giant=true
		section_frames+=1
		section_time+=dt
		if not running:
			start_game(false)
		if benchmark_time > (12 if "--quick" in OS.get_cmdline_user_args() else 54):
			print("ARENA_BENCH ",Arena.NAMES[arena_index]," fps=",section_frames/max(section_time,0.001))
			print("BENCHMARK fps=",benchmark_frames/benchmark_time," paths=",path_requests," recoveries=",recoveries)
			get_viewport().get_texture().get_image().save_png("res://arena-2.png")
			get_tree().quit()
	if not running or paused:
		for p in actors:
			p.node.rotation.z = sin(timer*2+p.i)*0.025
		return
	if wait_time>0:
		wait_time-=dt
		if wait_time<=0:
			if ending: new_round()
			else: status.text=""
		return
	elapsed += dt
	hazard.position.x = sin(elapsed*(0.7 if arena_index!=2 else 1.0))*11
	hazard.position.z = -2 if arena_index==1 else 5
	hazard.material_override.albedo_color = Color("#ee6749") if sin(elapsed*2)>0.65 else Color("#f0c775")
	for p in actors:
		if not p.alive: continue
		p.cool-=dt
		p.dodge-=dt
		p.inv-=dt
		p.slash-=dt
		p.slow=max(0,p.slow-dt)
		var move = Vector3.ZERO
		var fire = false
		var dodge = false
		var melee = false
		var human = p.i==0 or (duo and p.i==1)
		if benchmark: human=false
		if human:
			var codes = [KEY_A,KEY_D,KEY_W,KEY_S,KEY_SPACE,KEY_SHIFT,KEY_E] if p.i==0 else [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_SLASH,KEY_PERIOD]
			move.x = float(Input.is_physical_key_pressed(codes[1]))-float(Input.is_physical_key_pressed(codes[0]))
			move.z = float(Input.is_physical_key_pressed(codes[3]))-float(Input.is_physical_key_pressed(codes[2]))
			fire = Input.is_physical_key_pressed(codes[4]) or (p.i==0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
			dodge = Input.is_physical_key_pressed(codes[5])
			melee = Input.is_physical_key_pressed(codes[6])
			if Input.get_connected_joypads().has(p.i):
				var stick = Vector2(Input.get_joy_axis(p.i,JOY_AXIS_LEFT_X),Input.get_joy_axis(p.i,JOY_AXIS_LEFT_Y))
				if stick.length()>0.2: move=Vector3(stick.x,0,stick.y)
				fire = fire or Input.is_joy_button_pressed(p.i,JOY_BUTTON_A)
				dodge = dodge or Input.is_joy_button_pressed(p.i,JOY_BUTTON_B)
				melee = melee or Input.is_joy_button_pressed(p.i,JOY_BUTTON_X)
		else:
			var action=think(p,dt)
			move=action.move
			fire=action.fire
			dodge=action.dodge
			melee=action.melee
		move=move.limit_length(1)
		if human:
			if p.i==0:
				aim_at_screen(p,get_viewport().get_mouse_position())
			elif move.length()>0.1:
				p.dir=move.normalized()
		if dodge and p.dodge<=0:
			p.inv=0.3
			p.dodge=1.5
		var speed=15.0 if p.inv>0 else (7.0 if p.haste else 5.3)
		if p.slow>0: speed*=0.5
		var next=p.pos+Vector3(move.x,0,0)*speed*dt
		if not blocked(next): p.pos=next
		next=p.pos+Vector3(0,0,move.z)*speed*dt
		if not blocked(next): p.pos=next
		if human and p.i==0: aim_at_screen(p,get_viewport().get_mouse_position())
		if fire and (not human or not p.fire_down): throw_shot(p)
		p.fire_down=fire
		if melee: slash(p)
		p.node.position=p.pos+Vector3(0,0.3 if p.inv>0 else abs(sin(timer*10))*move.length()*0.06,0)
		p.node.rotation.y=atan2(p.dir.x,p.dir.z)
		p.node.rotation.z=sin(timer*9)*move.length()*0.045
		var badge=p.node.get_node("Defense")
		badge.text="DODGE" if p.inv>0 else ("SHIELD" if p.shield else "")
		badge.modulate=Color("#82e4f5") if p.shield else Color("#fff3b5")
		if sin(elapsed*2)>0.65 and abs(p.pos.x-hazard.position.x)<1.6 and abs(p.pos.z-hazard.position.z)<1: hit(p,-1)
		if elapsed>45:
			var edge=max(3,15-(elapsed-45)*0.3)
			if abs(p.pos.x)>edge or abs(p.pos.z)>edge*0.8: hit(p,-1)
	update_effects(dt)
	update_shots(dt)
	update_pickups(dt)
	var alive=actors.filter(func(p):return p.alive)
	var won=alive.size()<=1
	if teams and alive.size()>0:
		won=alive.all(func(p):return p.i%2==alive[0].i%2)
	if won:
		if alive.size()>0:
			for i in range(4):
				if i==alive[0].i or (teams and i%2==alive[0].i%2): scores[i]+=1
			status.text=NAMES[alive[0].i]+" TAKES THE ROUND!"
		else: status.text="DOUBLE KNOCKOUT"
		update_scores()
		if scores.max()>=5:
			status.text=NAMES[scores.find(5)]+" WINS THE MATCH!"
			running=false
			menu.show()
		else:
			wait_time=2.2
			ending=true
	var owned=[]
	for power in POWER_NAMES:
		if actors[0][power.to_lower()]: owned.append(power)
	info.text="%s  •  %d FPS  •  ROUND %d  •  %s" % [Arena.NAMES[arena_index],Engine.get_frames_per_second(),round_no," + ".join(owned) if owned.size()>0 else "COLLECT POWER-UPS"]

func throw_shot(p):
	if p.cool>0: return
	var recalled=false
	for s in shots:
		if s.owner==p.i:
			s.age=0.7
			s.hit_ids.clear()
			recalled=true
	if recalled: return
	p.cool=0.4
	for angle in ([-0.22,0.0,0.22] if p.triple else [0.0]):
		spawn_shot(p,p.dir.rotated(Vector3.UP,angle))

func spawn_shot(p,direction):
	var n=Node3D.new()
	add_child(n)
	n.position=p.pos+direction*0.9+Vector3.UP*0.9
	var a=cube(Vector3(0.9,0.13,0.18),Color("#ffe2a5"),Vector3.ZERO)
	remove_child(a)
	n.add_child(a)
	a.position.x=0.25
	var b=cube(Vector3(0.18,0.13,0.9),Color("#ffe2a5"),Vector3.ZERO)
	remove_child(b)
	n.add_child(b)
	b.position.z=0.25
	if p.giant: n.scale=Vector3.ONE*1.8
	shots.append({"node":n,"vel":direction*15,"age":0.0,"owner":p.i,"hit_ids":[],"exploded":false})

func update_shots(dt):
	for s in shots.duplicate():
		var old_age=s.age
		s.age+=dt
		if old_age<=0.65 and s.age>0.65: s.hit_ids.clear()
		var owner=actors[s.owner]
		var target=owner.pos+Vector3.UP*0.9
		var catching=false
		if s.age>0.65:
			var distance=s.node.position.distance_to(target)
			if s.age>5:
				s.node.queue_free()
				shots.erase(s)
				continue
			s.vel=(target-s.node.position).normalized()*17
			catching=distance<=17*dt+0.2
		var previous=s.node.position
		var next=target if catching else previous+s.vel*dt
		# Sweep along the path, not just its final position. This also prevents
		# fast outbound shots from tunnelling through narrow arena obstacles.
		if s.age<0.65:
			var samples=maxi(1,ceili(previous.distance_to(next)/0.2))
			for step in range(1,samples+1):
				var point=previous.lerp(next,float(step)/samples)
				if blocked(point):
					next=previous.lerp(next,float(step-1)/samples)
					s.age=0.7
					s.hit_ids.clear()
					if owner.blast and not s.exploded:
						explode_at(next,s.owner)
						s.exploded=true
					break
		s.node.position=next
		s.node.rotation.y+=dt*22
		for p in actors:
			if not p.alive or p.i==s.owner: continue
			var closest=swept_distance(previous,next,p.pos)
			# Character body radius + the visible spinning boomerang reach.
			var radius=1.3 if owner.giant else 1.05
			if not s.hit_ids.has(p.i) and closest<=radius:
				var result=hit(p,s.owner)
				if result!="ignored":
					s.hit_ids.append(p.i)
					if owner.frost and result=="shield": p.slow=2.5
					if owner.blast and not s.exploded:
						explode_at(next,s.owner)
						s.exploded=true
			elif owner.frost and closest<2:
				if not teams or p.i%2!=s.owner%2: p.slow=max(p.slow,0.8)
		if catching:
			s.node.queue_free()
			shots.erase(s)

func swept_distance(a:Vector3,b:Vector3,point:Vector3) -> float:
	var start=Vector2(a.x,a.z)
	var finish=Vector2(b.x,b.z)
	return Geometry2D.get_closest_point_to_segment(Vector2(point.x,point.z),start,finish).distance_to(Vector2(point.x,point.z))

func hit(p,attacker) -> String:
	if not p.alive or p.inv>0: return "ignored"
	if teams and attacker>=0 and attacker%2==p.i%2: return "ignored"
	if p.shield:
		p.shield=false
		p.inv=0.35
		combat_text(p.pos,"SHIELD BROKEN",Color("#70deee"))
		return "shield"
	p.alive=false
	p.node.hide()
	combat_text(p.pos,"KO!",COLORS[p.i])
	return "ko"

func combat_text(pos:Vector3,text:String,color:Color):
	var label=Label3D.new()
	label.text=text
	label.font_size=56
	label.pixel_size=0.012
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate=color
	label.position=pos+Vector3.UP*2.5
	add_child(label)
	var tween=create_tween().set_parallel(true)
	tween.tween_property(label,"position:y",label.position.y+1,0.65)
	tween.tween_property(label,"modulate:a",0.0,0.65)
	tween.chain().tween_callback(label.queue_free)

func aim_at_screen(p,screen:Vector2):
	var origin=camera.project_ray_origin(screen)
	var ray=camera.project_ray_normal(screen)
	var target=Plane(Vector3.UP,0.9).intersects_ray(origin,ray)
	if target==null: return
	var delta=Vector3(target.x-p.pos.x,0,target.z-p.pos.z)
	if delta.length_squared()>0.01: p.dir=delta.normalized()
	aim_marker.position=target

func slash(p):
	if p.slash>0: return
	p.slash=0.65
	for q in actors:
		if q.i!=p.i and q.pos.distance_to(p.pos)<2: hit(q,p.i)
	for s in shots:
		if s.owner!=p.i and s.node.position.distance_to(p.pos)<2.7:
			s.owner=p.i
			s.hit_ids.clear()
			s.age=0
			s.vel=p.dir*17

func update_pickups(dt):
	spawn_clock-=dt
	if spawn_clock<=0 and pickups.size()<4:
		spawn_clock=4
		var pos=Vector3(randf_range(-13,13),0,randf_range(-10,10))
		if not blocked(pos):
			var kind=randi()%6
			var n=cube(Vector3(0.65,0.65,0.65),POWER_COLORS[kind],pos+Vector3.UP)
			var caption=Label3D.new()
			caption.text=POWER_NAMES[kind]
			caption.font_size=32
			caption.pixel_size=0.008
			caption.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			caption.position.y=0.9
			n.add_child(caption)
			pickups.append({"node":n,"kind":kind,"pos":pos})
	for u in pickups.duplicate():
		u.node.rotation+=Vector3(0.7,1.5,0.3)*dt
		u.node.position.y=1+sin(timer*3)*0.15
		for p in actors:
			if p.alive and p.pos.distance_to(u.pos)<1.1:
				match u.kind:
					0: p.shield=true
					1: p.haste=true
					2: p.giant=true
					3: p.frost=true
					4: p.blast=true
					5: p.triple=true
				u.node.queue_free()
				pickups.erase(u)
				break


func build_arena(which:int):
	arena_index=which
	if is_instance_valid(arena_node):
		remove_child(arena_node)
		arena_node.queue_free()
	arena_node=Arena.new()
	add_child(arena_node)
	arena_node.build(which)
	obstacles=Arena.LAYOUTS[which]
	nav.region=Rect2i(-15,-12,31,25)
	nav.cell_size=Vector2.ONE
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for x in range(-15,16):
		for z in range(-12,13):
			nav.set_point_solid(Vector2i(x,z),blocked(Vector3(x,0,z)))

func cell(pos:Vector3) -> Vector2i:
	var c=Vector2i(clampi(roundi(pos.x),-15,15),clampi(roundi(pos.z),-12,12))
	if not nav.is_point_solid(c): return c
	for r in range(1,5):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var q=c+Vector2i(x,y)
				if nav.is_in_boundsv(q) and not nav.is_point_solid(q): return q
	return Vector2i(-12,9)

func line_clear(a:Vector3,b:Vector3) -> bool:
	var distance=a.distance_to(b)
	var samples=maxi(1,ceili(distance/0.4))
	for i in range(1,samples+1):
		if blocked(a.lerp(b,float(i)/samples)): return false
	return true

func route(p,goal:Vector3):
	var c=cell(goal)
	var result=nav.get_id_path(cell(p.pos),c)
	p.path=[]
	for point in result:
		p.path.append(Vector3(point.x,0,point.y))
	p.goal=Vector3(c.x,0,c.y)
	p.plan=0.55+randf()*0.3
	path_requests+=1

func think(p,dt) -> Dictionary:
	var action={"move":Vector3.ZERO,"fire":false,"dodge":false,"melee":false}
	p.plan-=dt
	p.escape-=dt
	p.sample_time+=dt
	if p.sample_time>1.0:
		if p.pos.distance_to(p.sample)<0.45:
			p.stuck+=p.sample_time
		else: p.stuck=0
		p.sample=p.pos
		p.sample_time=0
	if p.stuck>1.5:
		p.flip=-p.flip
		p.escape=2.3
		p.stuck=0
		recoveries+=1
		for attempt in range(12):
			var candidate=p.pos+Vector3(randf_range(-5,5),0,randf_range(-5,5))
			if not blocked(candidate):
				route(p,candidate)
				break
	var best=null
	var distance=INF
	for q in actors:
		if q.i==p.i or not q.alive or (teams and q.i%2==p.i%2): continue
		var d=p.pos.distance_to(q.pos)
		if d<distance:
			best=q
			distance=d
	if best==null: return action
	p.dir=(best.pos-p.pos).normalized()
	var sight=line_clear(p.pos,best.pos)
	if p.plan<=0 and p.escape<=0:
		var goal=best.pos
		# Seek useful pickups nearby; do not circle an opponent indefinitely.
		var utility=INF
		for u in pickups:
			if p[POWER_NAMES[u.kind].to_lower()]: continue
			var d=p.pos.distance_to(u.pos)
			if d<7 and d<utility:
				goal=u.pos
				utility=d
		if utility==INF and sight and distance<7:
			var angle=timer*0.22+p.i*1.6
			goal=best.pos+Vector3(cos(angle),0,sin(angle))*4.5
			if distance<2.2: goal=p.pos-p.dir*3
		if elapsed>43: goal=Vector3.ZERO
		route(p,goal)
	while p.path.size()>0 and p.pos.distance_to(p.path[0])<0.35: p.path.pop_front()
	# Smooth only through collision-free segments, preserving A* corner clearance.
	while p.path.size()>1 and line_clear(p.pos,p.path[1]): p.path.pop_front()
	if p.path.size()>0: action.move=(p.path[0]-p.pos).normalized()
	elif distance>2.5 and sight: action.move=p.dir
	if sight and distance<12:
		action.fire=randf()<dt*1.3
		action.melee=distance<1.9
	# Separate nearby teammates and predict dangerous projectile approach.
	var separation=Vector3.ZERO
	for q in actors:
		if q.i!=p.i and q.alive:
			var delta=p.pos-q.pos
			if delta.length()>0.01 and delta.length()<1.5: separation+=delta.normalized()*0.6
	action.move=(action.move+separation).limit_length(1)
	for s in shots:
		if s.owner==p.i or (teams and s.owner%2==p.i%2): continue
		var toward=p.pos-s.node.position
		toward.y=0
		if toward.length()<3 and toward.dot(s.vel)>0:
			action.dodge=true
			var side=Vector3(-s.vel.z,0,s.vel.x).normalized()*p.flip
			if not blocked(p.pos+side): action.move=side
			elif not blocked(p.pos-side): action.move=-side
	if sin(elapsed*2)>0.2 and abs(p.pos.x-hazard.position.x)<2.2 and abs(p.pos.z-hazard.position.z)<1.8:
		var away=Vector3(0,0,signf(p.pos.z-hazard.position.z))
		if away.length()<0.1: away=Vector3.FORWARD
		if not blocked(p.pos+away):
			action.move=away
			action.dodge=true
	return action

func explode_at(pos:Vector3,owner:int):
	# A single short-lived mesh keeps stacked blasts inexpensive.
	var n=MeshInstance3D.new()
	var sphere=SphereMesh.new()
	sphere.radius=1
	sphere.height=2
	sphere.radial_segments=12
	sphere.rings=6
	n.mesh=sphere
	var material=StandardMaterial3D.new()
	material.albedo_color=Color(1,0.55,0.12,0.32)
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	n.material_override=material
	n.position=pos
	add_child(n)
	explosions.append({"node":n,"life":0.28})
	var center=pos
	center.y=0
	for p in actors:
		if p.i!=owner and p.pos.distance_to(center)<2.2: hit(p,owner)

func update_effects(dt):
	for effect in explosions.duplicate():
		effect.life-=dt
		effect.node.scale=Vector3.ONE*(2.2*(1-effect.life/0.28))
		if effect.life<=0:
			effect.node.queue_free()
			explosions.erase(effect)

func selftest():
	seed(42)
	var checks=0
	for a in range(3):
		arena_choice.selected=a+1
		start_game(false)
		# Every walkable grid cell must be reachable from a spawn.
		var origin=cell(Vector3(-12,0,9))
		for x in range(-15,16):
			for z in range(-12,13):
				var target=Vector2i(x,z)
				if not nav.is_point_solid(target):
					assert(nav.get_id_path(origin,target).size()>0,"Disconnected arena cell")
					checks+=1
		# Walk an A* route across the map using the same steering and collision.
		var p=actors[0]
		route(p,Vector3(12,0,-9))
		for tick in range(1800):
			while p.path.size()>0 and p.pos.distance_to(p.path[0])<0.2: p.path.pop_front()
			if p.path.is_empty(): break
			var delta=(p.path[0]-p.pos).normalized()*0.08
			var next=p.pos+Vector3(delta.x,0,0)
			if not blocked(next): p.pos=next
			next=p.pos+Vector3(0,0,delta.z)
			if not blocked(next): p.pos=next
		assert(p.pos.distance_to(Vector3(12,0,-9))<0.7,"Path follower failed")
		print("NAV_PASS ",Arena.NAMES[a])
	start_game(false)
	var p=actors[0]
	p.triple=true
	throw_shot(p)
	assert(shots.size()==3,"Triple throw")
	var q=actors[1]
	q.shield=true
	hit(q,0)
	assert(q.alive and not q.shield,"Shield must absorb one hit")
	q.inv=0
	hit(q,0)
	assert(not q.alive,"Unshielded hit must eliminate")
	q.alive=true
	q.inv=0
	q.pos=Vector3(0,0,0)
	explode_at(Vector3(1,0,0),0)
	assert(not q.alive,"Blast must hit within radius")
	actors[2].stuck=2.0
	think(actors[2],0.016)
	assert(actors[2].escape>0,"Stuck recovery must engage")
	hit_aim_tests()
	print("SELFTEST_PASS connected_cells=",checks," triple shield elimination blast recovery")
	get_tree().quit()


func hit_aim_tests():
	start_game(false)
	var p=actors[0]
	var q=actors[1]
	p.pos=Vector3(-4,0,10)
	q.pos=Vector3(0,0,10)
	actors[2].pos=Vector3(-12,0,-9)
	actors[3].pos=Vector3(12,0,-9)
	p.dir=Vector3.RIGHT
	# A long frame crosses the full target without ending inside its radius.
	spawn_shot(p,p.dir)
	update_shots(0.3)
	assert(not q.alive,"Swept projectile must eliminate crossed target")
	start_game(false)
	p=actors[0]
	q=actors[1]
	p.pos=Vector3(-4,0,10)
	q.pos=Vector3(0,0,10)
	p.dir=Vector3.RIGHT
	spawn_shot(p,p.dir)
	var shot=shots[0]
	shot.node.position=Vector3(-0.5,0.9,10)
	q.inv=0.15
	update_shots(0.01)
	assert(q.alive and not shot.hit_ids.has(q.i),"Dodge must not permanently consume a hit")
	q.inv=0
	update_shots(0.01)
	assert(not q.alive,"Same projectile must hit once dodge expires")
	start_game(false)
	p=actors[0]
	q=actors[1]
	p.pos=Vector3(-4,0,10)
	q.pos=Vector3(0,0,10)
	q.shield=true
	p.dir=Vector3.RIGHT
	spawn_shot(p,p.dir)
	update_shots(0.2)
	assert(q.alive and not q.shield,"Projectile must break shield visibly")
	q.inv=0
	for i in range(24): update_shots(0.05)
	assert(not q.alive,"Returning boomerang must hit after shield break")
	# Mouse screen-to-world projection is independent of movement direction.
	var target=Vector3(3,0.9,7)
	aim_at_screen(p,camera.unproject_position(target))
	var expected=Vector3(target.x-p.pos.x,0,target.z-p.pos.z).normalized()
	assert(p.dir.dot(expected)>0.999,"Mouse must aim at projected cursor position")
	p.pos+=Vector3(1,0,-1)
	aim_at_screen(p,camera.unproject_position(target))
	expected=Vector3(target.x-p.pos.x,0,target.z-p.pos.z).normalized()
	assert(p.dir.dot(expected)>0.999,"Movement must not override cursor aim")
	print("HIT_AIM_PASS swept hit, dodge expiry, shield return hit, cursor aim while moving")


