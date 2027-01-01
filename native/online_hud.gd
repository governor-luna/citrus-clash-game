extends Control
var online
var font=ThemeDB.fallback_font
var style:StyleBoxFlat
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	style=StyleBoxFlat.new()
	style.bg_color=Color(0.035,0.075,0.095,0.91)
	style.border_color=Color(0.4,0.7,0.67,0.35)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
func card(rect:Rect2):draw_style_box(style,rect)
func text_at(pos:Vector2,value:String,size_v:int=15,color:Color=Color.WHITE):
	draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_v,color)
func _draw():
	if online==null or not online.started or not online.actors.has(online.player_id) or online.game.inventory_ui.opened():return
	var screen=get_viewport_rect().size
	var actor=online.actors[online.player_id]
	var tier=clampi(int((actor.level-1)/2),0,4)
	var form=online.game.FORMS[tier]
	var color:Color=form.color
	card(Rect2(20,20,288,95))
	text_at(Vector2(35,42),"ROOM  "+online.room_code,14,Color("#a9bfbd"))
	text_at(Vector2(35,70),str(maxi(0,actor.hp))+" HP",23)
	text_at(Vector2(150,69),"LV "+str(actor.level)+"  /  "+str(actor.score)+" KOs",15,Color("#a9bfbd"))
	draw_rect(Rect2(35,86,255,6),Color("#384b4b"))
	draw_rect(Rect2(35,86,255*clampf(actor.hp/100.0,0,1),6),color)
	card(Rect2(screen.x-280,20,260,74))
	text_at(Vector2(screen.x-264,43),"TRANSFORMATION",12,Color("#a9bfbd"))
	text_at(Vector2(screen.x-264,69),form.name,21,color)
	var x=screen.x/2-361
	var y=screen.y-104
	var keys=["guard","frost","surge"]
	for i in range(3):
		var pos=Vector2(x+i*170,y)
		card(Rect2(pos,Vector2(160,80)))
		var ability=keys[i]
		var cd=float(actor.skills.get(ability,0))
		text_at(pos+Vector2(12,23),online.game.profile.binding_name(ability).to_upper(),18,color)
		text_at(pos+Vector2(12,46),form.skills[i],14)
		text_at(pos+Vector2(12,65),"READY" if cd<=0 else str(ceili(cd))+"s cooldown",12,Color("#a9bfbd"))
	var stats=online.Forge.DATA[online.selected_weapon]
	var weapon_pos=Vector2(x+510,y)
	card(Rect2(weapon_pos,Vector2(212,80)))
	text_at(weapon_pos+Vector2(12,22),stats.rarity,12,online.Forge.RARITY_COLORS[stats.rarity])
	text_at(weapon_pos+Vector2(12,45),stats.name,16)
	text_at(weapon_pos+Vector2(12,65),"Wheel / 1–5  •  "+online.game.profile.binding_name("inventory")+" arsenal",12,Color("#a9bfbd"))
	if online.nearest_weapon!="":
		card(Rect2(screen.x/2-230,y-50,460,40))
		text_at(Vector2(screen.x/2-214,y-24),online.nearest_weapon,14,color)
	for id in online.actors:
		if id==online.player_id:continue
		var a=online.actors[id]
		if not a.node.visible or (a.hp>=100 and a.target.distance_to(actor.target)>9):continue
		if online.camera.is_position_behind(a.node.position):continue
		var point=online.camera.unproject_position(a.node.position+Vector3.UP*2.6)
		if point.y<125 or point.y>y-25:continue
		card(Rect2(point-Vector2(34,7),Vector2(68,17)))
		draw_rect(Rect2(point-Vector2(28,0),Vector2(56,4)),Color("#3d4b4b"))
		draw_rect(Rect2(point-Vector2(28,0),Vector2(56*clampf(a.hp/100.0,0,1),4)),color)
