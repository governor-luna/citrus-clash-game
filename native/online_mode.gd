extends Node3D
const Fighter=preload("res://survivor_character.gd")
const Forge=preload("res://weapons.gd")
var socket=WebSocketPeer.new()
var status:Label
var url:LineEdit
var room:LineEdit
var player_id=""
var room_code=""
var request=""
var connected=false
var started=false
var camera:Camera3D
var actors={}
var missiles={}
var ribbons={}
var pickups={}
var selected_weapon=0
var slots:Array=[]
var nearest_weapon=""
var screen:CanvasLayer
var panel:PanelContainer
var room_overlay:Control
var info:Label
var hud:Control
var clock=0.0
var game
var chosen=0
func build(owner_game):
	game=owner_game
	visible=false
	screen=CanvasLayer.new()
	screen.layer=30
	add_child(screen)
	room_overlay=Control.new()
	room_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(room_overlay)
	var backdrop=ColorRect.new()
	backdrop.color=Color(0.02,0.06,0.07,0.72)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter=Control.MOUSE_FILTER_STOP
	room_overlay.add_child(backdrop)
	panel=PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left=-400
	panel.offset_right=400
	panel.offset_top=-340
	panel.offset_bottom=340
	var panel_style=StyleBoxFlat.new()
	panel_style.bg_color=Color("#18333a")
	panel_style.border_color=Color("#41615d")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(20)
	panel_style.content_margin_left=40
	panel_style.content_margin_right=40
	panel_style.content_margin_top=30
	panel_style.content_margin_bottom=30
	panel.add_theme_stylebox_override("panel",panel_style)
	room_overlay.add_child(panel)
	var col=VBoxContainer.new()
	col.add_theme_constant_override("separation",12)
	panel.add_child(col)
	var eyebrow=Label.new()
	eyebrow.text="CITRUS CLASH  /  PLAY WITH FRIENDS"
	eyebrow.add_theme_color_override("font_color",Color("#83cdb8"))
	eyebrow.add_theme_font_size_override("font_size",14)
	col.add_child(eyebrow)
	var title=Label.new()
	title.text="Online rooms"
	title.add_theme_color_override("font_color",Color("#f4fbf4"))
	title.add_theme_font_size_override("font_size",34)
	col.add_child(title)
	var description=Label.new()
	description.text="Create a room and share the code, or join a friend."
	description.add_theme_color_override("font_color",Color("#c1d4cf"))
	description.add_theme_font_size_override("font_size",17)
	col.add_child(description)
	var divider=HSeparator.new()
	col.add_child(divider)
	var code_label=Label.new()
	code_label.text="ROOM CODE"
	code_label.add_theme_color_override("font_color",Color("#b7d2c8"))
	code_label.add_theme_font_size_override("font_size",14)
	col.add_child(code_label)
	room=LineEdit.new()
	room.placeholder_text="Enter your friend's six-character code"
	room.max_length=6
	room.custom_minimum_size.y=52
	style_entry(room)
	col.add_child(room)
	var actions=HBoxContainer.new()
	actions.add_theme_constant_override("separation",12)
	col.add_child(actions)
	var join_button=Button.new()
	join_button.text="Join room"
	join_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	join_button.custom_minimum_size.y=52
	style_button(join_button,true)
	join_button.pressed.connect(func():connect_room("join"))
	actions.add_child(join_button)
	var create=Button.new()
	create.text="Create a new room"
	create.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	create.custom_minimum_size.y=52
	style_button(create,false)
	create.pressed.connect(func():connect_room("create"))
	actions.add_child(create)
	var server_label=Label.new()
	server_label.text="SERVER ADDRESS"
	server_label.add_theme_color_override("font_color",Color("#b7d2c8"))
	server_label.add_theme_font_size_override("font_size",14)
	col.add_child(server_label)
	url=LineEdit.new()
	url.placeholder_text="wss://your-server.onrender.com"
	url.text="wss://citrus-clash-online.onrender.com"
	if "--online-visual-preview" in OS.get_cmdline_user_args() or "--online-smoke" in OS.get_cmdline_user_args() or "--online-host-test" in OS.get_cmdline_user_args() or "--online-join-test" in OS.get_cmdline_user_args():url.text="ws://127.0.0.1:3000"
	url.custom_minimum_size.y=46
	style_entry(url)
	col.add_child(url)
	status=Label.new()
	status.text="Free server • May take a minute to wake after inactivity"
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y=36
	status.add_theme_color_override("font_color",Color("#a9c5bc"))
	status.add_theme_font_size_override("font_size",15)
	col.add_child(status)
	var spacer=Control.new()
	spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var close=Button.new()
	close.text="←  Back to main menu"
	close.custom_minimum_size.y=46
	style_button(close,false)
	close.pressed.connect(close_online)
	col.add_child(close)
	info=Label.new()
	info.position=Vector2(20,20)
	var info_style=StyleBoxFlat.new()
	info_style.bg_color=Color(0.035,0.075,0.095,0.88)
	info_style.set_corner_radius_all(12)
	info_style.content_margin_left=14
	info_style.content_margin_right=14
	info_style.content_margin_top=10
	info_style.content_margin_bottom=10
	info.add_theme_stylebox_override("normal",info_style)
	info.add_theme_font_size_override("font_size",21)
	info.add_theme_color_override("font_color",Color("#edf7ef"))
	screen.add_child(info)
	info.hide()
	hud=preload("res://online_hud.gd").new()
	hud.online=self
	screen.add_child(hud)
	screen.hide()
func open_online():
	chosen=game.character_choice.selected
	selected_weapon=game.profile.equipped
	slots=game.profile.slots.duplicate()
	visible=true
	screen.show()
	room_overlay.show()
	game.menu.hide()
	game.inventory_ui.layer=40
func connect_room(mode:String):
	if mode=="join" and room.text.strip_edges().length()!=6:
		status.text="Enter the six-character room code."
		return
	if socket.get_ready_state()==WebSocketPeer.STATE_OPEN:socket.close()
	socket=WebSocketPeer.new()
	request=mode
	connected=false
	var result=socket.connect_to_url(url.text.strip_edges())
	status.text="Connecting… a sleeping free server can take a minute."
	if result!=OK:status.text="Unable to start connection: "+str(result)
func close_online():
	if socket.get_ready_state()==WebSocketPeer.STATE_OPEN:socket.send_text(JSON.stringify({"type":"leave"}))
	socket.close()
	for a in actors.values():a.node.queue_free()
	for a in missiles.values():a.queue_free()
	for a in pickups.values():a.queue_free()
	pickups.clear()
	actors.clear()
	missiles.clear()
	for trail in ribbons.values():trail.queue_free()
	ribbons.clear()
	started=false
	connected=false
	player_id=""
	visible=false
	screen.hide()
	game.menu.show()
	game.world.set_online_layout(false)
	game.world.stream(game.player.pos)
	if game.inventory_ui.opened():game.inventory_ui.toggle()
	for item in [game.title,game.hud,game.bar,game.message,game.powers_label,game.hotbar,game.skill_label,game.loot_label]:item.show()
	game.player.node.show()
	game.player.marker.show()
	game.camera.current=true
	if is_instance_valid(camera):camera.queue_free()
func start_arena():
	started=true
	room_overlay.hide()
	game.player.node.hide()
	game.player.marker.hide()
	for item in [game.title,game.hud,game.bar,game.message,game.powers_label,game.hotbar,game.skill_label,game.loot_label]:item.hide()
	game.world.set_online_layout(true)
	game.world.stream(Vector3(12,0,12))
	camera=Camera3D.new()
	camera.fov=47
	camera.far=140
	add_child(camera)
	camera.position=Vector3(24,24,37)
	camera.look_at(Vector3(12,0,12))
	camera.current=true
func _process(dt):
	if not visible:return
	socket.poll()
	var state=socket.get_ready_state()
	if state==WebSocketPeer.STATE_OPEN:
		if not connected:
			connected=true
			socket.send_text(JSON.stringify({"type":request,"protocol":2,"room":room.text.strip_edges().to_upper(),"character":chosen,"owned":game.profile.owned,"weapon":selected_weapon,"mastery":game.mastery}))
		while socket.get_available_packet_count()>0:
			var message=JSON.parse_string(socket.get_packet().get_string_from_utf8())
			if message is Dictionary:handle_message(message)
	elif state==WebSocketPeer.STATE_CLOSED and request!="":
		connected=false
		request=""
		started=false
		room_overlay.show()
		status.text="Disconnected. Rejoin with the room code if it still exists."
	if not started or not connected:return
	clock+=dt
	if clock>=0.05:
		clock=0
		var inventory_open=game.inventory_ui.opened()
		var x=0.0 if inventory_open else Input.get_axis("cc_move_left","cc_move_right")
		var z=0.0 if inventory_open else Input.get_axis("cc_move_up","cc_move_down")
		var angle=0.0
		if actors.has(player_id):
			var pos:Vector3=actors[player_id].node.position
			var hit=Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(get_viewport().get_mouse_position()),camera.project_ray_normal(get_viewport().get_mouse_position()))
			if hit!=null:angle=atan2(hit.x-pos.x,hit.z-pos.z)
		socket.send_text(JSON.stringify({"type":"input","x":x,"z":z,"angle":angle,"fire":not inventory_open and Input.is_action_pressed("cc_throw"),"melee":not inventory_open and Input.is_action_pressed("cc_melee"),"dodge":not inventory_open and Input.is_action_pressed("cc_dodge"),"collect":not inventory_open and Input.is_action_pressed("cc_collect"),"guard":not inventory_open and Input.is_action_pressed("cc_guard"),"frost":not inventory_open and Input.is_action_pressed("cc_frost"),"surge":not inventory_open and Input.is_action_pressed("cc_surge"),"weapon":selected_weapon}))
	for a in actors.values():
		a.node.position=a.node.position.lerp(a.target,1-exp(-dt*12))
		a.node.rotation.y=lerp_angle(a.node.rotation.y,a.angle,1-exp(-dt*12))
	for id in missiles:
		missiles[id].rotation.y+=dt*20
		if ribbons.has(id):ribbons[id].advance(missiles[id].position,dt)
	if actors.has(player_id):
		var self_actor=actors[player_id]
		camera.position=camera.position.lerp(self_actor.node.position+Vector3(12,24,25),1-exp(-dt*8))
		camera.look_at(camera.position-Vector3(12,24,25))
		game.world.stream(self_actor.node.position)
		hud.queue_redraw()
func _input(event):
	if not visible:return
	if game.inventory_ui.handle(event):
		slots=game.profile.slots.duplicate()
		return
	if started and event.is_action_pressed("cc_inventory"):
		game.inventory_ui.toggle()
		get_viewport().set_input_as_handled()
		return
	if visible and started and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_5:
		var id=slots[event.physical_keycode-KEY_1]
		if id>=0:equip_online(id)
		get_viewport().set_input_as_handled()
	if visible and started and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var index=game.profile.owned.find(selected_weapon)
		var direction=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
		equip_online(game.profile.owned[posmod(index+direction,game.profile.owned.size())])
		get_viewport().set_input_as_handled()
	if visible and started and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		close_online()
		get_viewport().set_input_as_handled()
func equip_online(id:int):
	if not game.profile.owned.has(id):return
	selected_weapon=id
	game.profile.equipped=id
	game.save_progress()
func handle_message(m:Dictionary):
	match m.get("type",""):
		"joined":
			player_id=m.id
			room_code=m.room
			start_arena()
		"error":
			status.text=str(m.get("message","Connection error"))
			request=""
			connected=false
			socket.close()
		"collected":
			var weapon=int(m.weapon)
			if weapon>=0 and weapon<Forge.DATA.size():
				game.profile.collect(weapon)
				selected_weapon=weapon
				slots=game.profile.slots.duplicate()
				game.save_progress()
		"melee":
			if actors.has(m.id):
				actors[m.id].node.action("attack")
				game.power_effect(actors[m.id].node.position,Color("#ffe4a3"),2.0,"pulse")
		"dodge":
			if actors.has(m.id):game.burst(actors[m.id].node.position,Color("#e0e9cc"),8)
		"skill":
			if actors.has(m.id):game.power_effect(actors[m.id].node.position,game.FORMS[clampi(int(m.tier),0,4)].color,2.8,str(m.skill))
		"ko":
			if actors.has(m.victim):
				var a=actors[m.victim]
				game.power_effect(a.node.position,Color("#ffcf69"),2.5,"surge")
		"snapshot":apply_snapshot(m)
func apply_snapshot(m:Dictionary):
	var present={}
	for p in m.get("players",[]):
		var id=str(p.id)
		present[id]=true
		if not actors.has(id):
			var model=Fighter.new()
			model.build(clampi(int(p.character),0,11))
			add_child(model)
			model.position=Vector3(p.x,0,p.z)
			var held=Forge.armed(clampi(int(p.weapon),0,15))
			held.name="OnlineHeld"
			held.position=Vector3(.9,.9,0)
			held.scale=Vector3.ONE*.55
			model.add_child(held)
			var aura=preload("res://energy_aura.gd").new()
			aura.name="OnlineAura"
			model.add_child(aura)
			aura.build()
			actors[id]={"node":model,"target":model.position,"angle":0.0,"hp":100,"score":0,"weapon":int(p.weapon),"level":1,"skills":{}}
		var a=actors[id]
		a.target=Vector3(p.x,0,p.z)
		a.angle=float(p.angle)
		if a.weapon!=int(p.weapon):
			a.weapon=clampi(int(p.weapon),0,15)
			var held=a.node.get_node("OnlineHeld")
			a.node.remove_child(held)
			held.queue_free()
			var new_held=Forge.armed(a.weapon)
			new_held.name="OnlineHeld"
			new_held.position=Vector3(.9,.9,0)
			new_held.scale=Vector3.ONE*.55
			a.node.add_child(new_held)
		if id==player_id and int(p.level)>game.mastery:
			game.mastery=int(p.level)
			game.save_progress()
		a.level=int(p.level)
		a.skills=p.skills
		var aura=a.node.get_node("OnlineAura")
		aura.set_tint(game.FORMS[clampi(int((int(p.level)-1)/2),0,4)].color)
		var powered=not p.powers.is_empty()
		aura.get_node("Flames").emitting=powered
		aura.get_node("Sparks").emitting=powered
		aura.get_node("Halo").visible=powered
		aura.get_node("Shell").visible=powered
		aura.get_node("Shield").visible=p.powers.has("shield")
		a.hp=int(p.hp)
		a.score=int(p.score)
		a.node.visible=float(p.dead)<=0
		a.node.motion(a.node.position.distance_to(a.target)>.08)
	for id in actors.keys():
		if not present.has(id):
			actors[id].node.queue_free()
			actors.erase(id)
	var active={}
	for s in m.get("shots",[]):
		var id=str(s.id)
		active[id]=true
		if not missiles.has(id):
			var node=Forge.armed(clampi(int(s.weapon),0,15))
			add_child(node)
			missiles[id]=node
			var trail=preload("res://weapon_ribbon.gd").new()
			add_child(trail)
			trail.build(Forge.DATA[clampi(int(s.weapon),0,15)].color,Forge.DATA[clampi(int(s.weapon),0,15)].rarity)
			ribbons[id]=trail
		missiles[id].position=Vector3(s.x,.9,s.z)
	for id in missiles.keys():
		if not active.has(id):
			missiles[id].queue_free()
			missiles.erase(id)
			if ribbons.has(id):
				ribbons[id].queue_free()
				ribbons.erase(id)

	var active_pickups={}
	nearest_weapon=""
	for item in m.get("pickups",[]):
		var id=str(item.id)
		active_pickups[id]=true
		if not pickups.has(id):
			var node:Node3D
			if item.type=="weapon":node=Forge.pickup(clampi(int(item.kind),0,15))
			else:node=Forge.power_icon(clampi(int(item.kind),0,7))
			add_child(node)
			node.position=Vector3(item.x,1.1,item.z)
			pickups[id]=node
		pickups[id].rotation.y+=0.05
		if item.type=="weapon" and actors.has(player_id) and actors[player_id].target.distance_to(Vector3(item.x,0,item.z))<2.5:
			nearest_weapon=game.profile.binding_name("collect")+" • Collect "+Forge.DATA[int(item.kind)].name+"  /  "+Forge.DATA[int(item.kind)].rarity
	for id in pickups.keys():
		if not active_pickups.has(id):
			pickups[id].queue_free()
			pickups.erase(id)

func style_entry(field:LineEdit):
	var normal=StyleBoxFlat.new()
	normal.bg_color=Color("#10272d")
	normal.border_color=Color("#547970")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(9)
	normal.content_margin_left=14
	normal.content_margin_right=14
	field.add_theme_stylebox_override("normal",normal)
	var focus=normal.duplicate()
	focus.border_color=Color("#9fe3ba")
	focus.set_border_width_all(2)
	field.add_theme_stylebox_override("focus",focus)
	field.add_theme_color_override("font_color",Color("#f4fbf4"))
	field.add_theme_color_override("font_placeholder_color",Color("#8fa9a4"))
	field.add_theme_font_size_override("font_size",17)
func style_button(button:Button,primary:bool):
	var normal=StyleBoxFlat.new()
	normal.bg_color=Color("#b4e895") if primary else Color("#294b4d")
	normal.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal",normal)
	var hover=normal.duplicate()
	hover.bg_color=normal.bg_color.lightened(0.12)
	button.add_theme_stylebox_override("hover",hover)
	var pressed=normal.duplicate()
	pressed.bg_color=normal.bg_color.darkened(0.12)
	button.add_theme_stylebox_override("pressed",pressed)
	var focus=StyleBoxFlat.new()
	focus.bg_color=Color.TRANSPARENT
	focus.border_color=Color("#e4f8b9")
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(9)
	button.add_theme_stylebox_override("focus",focus)
	var text_color=Color("#16392e") if primary else Color("#eef8ef")
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:button.add_theme_color_override(key,text_color)
	button.add_theme_font_size_override("font_size",17)
