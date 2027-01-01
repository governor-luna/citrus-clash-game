extends CanvasLayer
const Forge=preload("res://weapons.gd")
var game
var overlay:Control
var list:ItemList
var info:Label
var selected=0
var equipped_button:Button
var slot_buttons=[]
var bind_buttons={}
var waiting=""
var notice:Label
var viewport:SubViewport
var display:Node3D
var prior_pause=false
func build(owner_game):
	game=owner_game
	layer=20
	overlay=Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var backdrop=ColorRect.new()
	backdrop.color=Color(0.04,0.09,0.12,0.93)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(backdrop)
	var panel=PanelContainer.new()
	panel.position=Vector2(150,70)
	panel.size=Vector2(1140,760)
	var style=StyleBoxFlat.new()
	style.bg_color=Color("#203840")
	style.set_corner_radius_all(18)
	style.content_margin_left=24
	style.content_margin_right=24
	style.content_margin_top=18
	style.content_margin_bottom=18
	panel.add_theme_stylebox_override("panel",style)
	overlay.add_child(panel)
	var column=VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	panel.add_child(column)
	var heading=Label.new()
	heading.text="YOUR ARSENAL   •   Collection & controls"
	heading.add_theme_font_size_override("font_size",27)
	column.add_child(heading)
	var tabs=TabContainer.new()
	tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(tabs)
	var inventory=HBoxContainer.new()
	inventory.name="Weapons"
	inventory.add_theme_constant_override("separation",24)
	tabs.add_child(inventory)
	list=ItemList.new()
	list.custom_minimum_size=Vector2(560,450)
	list.add_theme_font_size_override("font_size",17)
	inventory.add_child(list)
	list.item_selected.connect(select_row)
	list.item_activated.connect(func(_row):equip_selected())
	var right=VBoxContainer.new()
	right.custom_minimum_size.x=450
	inventory.add_child(right)
	var container=SubViewportContainer.new()
	container.custom_minimum_size=Vector2(450,280)
	container.stretch=true
	right.add_child(container)
	viewport=SubViewport.new()
	viewport.size=Vector2i(450,280)
	viewport.own_world_3d=true
	viewport.transparent_bg=false
	container.add_child(viewport)
	display=Node3D.new()
	viewport.add_child(display)
	var env_node=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#162831")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=0.5
	env_node.environment=env
	viewport.add_child(env_node)
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-50,-25,0)
	viewport.add_child(light)
	var camera=Camera3D.new()
	camera.fov=36
	camera.position=Vector3(2.5,3.8,5)
	viewport.add_child(camera)
	camera.look_at(Vector3(0,0.2,0))
	info=Label.new()
	info.add_theme_font_size_override("font_size",17)
	right.add_child(info)
	equipped_button=Button.new()
	equipped_button.text="Equip selected"
	equipped_button.pressed.connect(equip_selected)
	right.add_child(equipped_button)
	var controls=VBoxContainer.new()
	controls.name="Controls"
	tabs.add_child(controls)
	var hint=Label.new()
	hint.text="Click a binding, then press a key or mouse button. Conflicts swap automatically.\nEscape cancels. Number keys 1–5 and mouse wheel are reserved for weapon switching."
	controls.add_child(hint)
	var grid=GridContainer.new()
	grid.columns=4
	grid.add_theme_constant_override("h_separation",18)
	grid.add_theme_constant_override("v_separation",8)
	controls.add_child(grid)
	for action in game.profile.DEFAULTS:
		var label=Label.new()
		label.text=action.replace("_"," ").capitalize()
		label.custom_minimum_size.x=160
		grid.add_child(label)
		var button=Button.new()
		button.custom_minimum_size=Vector2(220,35)
		button.pressed.connect(func():waiting=action;notice.text="Press a key or mouse button for "+action)
		bind_buttons[action]=button
		grid.add_child(button)
	var reset=Button.new()
	reset.text="Restore comfortable defaults"
	reset.pressed.connect(func():game.profile.binds=game.profile.DEFAULTS.duplicate();game.profile.apply_bindings();game.save_progress();refresh())
	controls.add_child(reset)
	var forms=VBoxContainer.new()
	forms.name="Transformations"
	forms.add_theme_constant_override("separation",16)
	tabs.add_child(forms)
	var intro=Label.new()
	intro.text="All three skills are available immediately. Strength evolves your transformation.\nYour highest transformation is saved between runs; each skill keeps its cooldown."
	forms.add_child(intro)
	var details=[
		"Strength 1–2  •  Ward absorbs a hit / Chill wave slows / Rush grants speed + triple throw",
		"Strength 3–4  •  Solar ward adds magnet / Sun wave reaches farther / Solar rush lasts longer",
		"Strength 5–6  •  Storm ward lasts longer / Thunder pulse also damages / Storm rush adds frost",
		"Strength 7–8  •  Astral renewal heals / Astral pulse expands / Astral burst adds explosions",
		"Strength 9+  •  Zenith renewal heals / Nova pulse has maximum reach / Overdrive adds giant weapons"]
	for i in range(game.FORMS.size()):
		var name_label=Label.new()
		name_label.text=game.FORMS[i].name
		name_label.add_theme_font_size_override("font_size",21)
		name_label.add_theme_color_override("font_color",game.FORMS[i].color)
		forms.add_child(name_label)
		var detail=Label.new()
		detail.text=details[i]
		forms.add_child(detail)
	var slots_label=Label.new()
	slots_label.text="Select a weapon above, then click a slot to assign it. Use 1–5 in game."
	column.add_child(slots_label)
	var slot_row=HBoxContainer.new()
	column.add_child(slot_row)
	for i in range(5):
		var button=Button.new()
		button.custom_minimum_size=Vector2(205,46)
		button.pressed.connect(func():
			if game.profile.owned.has(selected):
				game.profile.slots[i]=selected
				game.save_progress()
				refresh())
		slot_buttons.append(button)
		slot_row.add_child(button)
	notice=Label.new()
	notice.text="Weapons, transformation mastery and controls save automatically. Wheel cycles your collection."
	column.add_child(notice)
	var close=Button.new()
	close.text="Close • Tab / Esc"
	close.pressed.connect(toggle)
	column.add_child(close)
	overlay.hide()
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func opened()->bool:return overlay.visible
func toggle():
	if overlay.visible:
		overlay.hide()
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		game.paused=prior_pause
		waiting=""
		game.fire_down=true
	else:
		prior_pause=game.paused
		game.paused=true
		selected=game.profile.equipped
		refresh()
		overlay.show()
		viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
func refresh():
	list.clear()
	var ids=range(Forge.DATA.size())
	var ranks={"BRONZE":0,"GOLD":1,"EPIC":2,"LEGENDARY":3,"MYTHICAL":4}
	ids.sort_custom(func(a,b):return ranks[Forge.DATA[a].rarity]<ranks[Forge.DATA[b].rarity] if Forge.DATA[a].rarity!=Forge.DATA[b].rarity else Forge.DATA[a].damage<Forge.DATA[b].damage)
	for id in ids:
		var data=Forge.DATA[id]
		var owned=game.profile.owned.has(id)
		var mark="  ✓" if id==game.profile.equipped else ""
		var row=list.add_item(("" if owned else "🔒 ")+data.name+"   "+data.rarity+mark)
		list.set_item_metadata(row,id)
		list.set_item_custom_fg_color(row,Forge.RARITY_COLORS[data.rarity] if owned else Color("#788a93"))
		if id==selected:list.select(row)
	for i in range(5):
		var id=game.profile.slots[i]
		slot_buttons[i].text="["+str(i+1)+"] "+(Forge.DATA[id].name if id>=0 else "Empty")
	for action in bind_buttons:bind_buttons[action].text=game.profile.binding_name(action)
	show_selected()
func select_row(row:int):
	selected=list.get_item_metadata(row)
	show_selected()
func show_selected():
	for child in display.get_children():
		display.remove_child(child)
		child.queue_free()
	display.add_child(Forge.pickup(selected))
	var data=Forge.DATA[selected]
	info.text=data.rarity+" • "+data.name+"\nDamage "+str(data.damage)+"   Speed "+str(data.speed)+"\nMinimum cooldown "+str(data.cooldown)+"s\n"+("Collected permanently" if game.profile.owned.has(selected) else "Explore the world to collect this weapon")
	equipped_button.disabled=not game.profile.owned.has(selected)
func equip_selected():
	if not game.profile.owned.has(selected):return
	game.switch_weapon(selected)
	refresh()
func handle(event:InputEvent)->bool:
	if waiting!="":
		get_viewport().set_input_as_handled()
		var code=0
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode==KEY_ESCAPE:
				waiting=""
				notice.text="Binding cancelled"
				return true
			code=event.physical_keycode
		elif event is InputEventMouseButton and event.pressed:code=-event.button_index
		if code!=0:
			if game.profile.rebind(waiting,code):
				game.save_progress()
				notice.text="Binding saved"
				waiting=""
				refresh()
			else:notice.text="That key is reserved. Choose another key."
			return true
		return true
	if overlay.visible:
		if (event.is_action_pressed("cc_inventory") or (event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE)):
			toggle()
		return true
	return false
