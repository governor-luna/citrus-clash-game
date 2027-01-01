extends Control
var game
var font=ThemeDB.fallback_font
var ink=Color("#ecf5f3")
var muted=Color("#a9bfbd")
var panel_style:StyleBoxFlat
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel_style=StyleBoxFlat.new()
	panel_style.bg_color=Color(0.035,0.075,0.095,0.9)
	panel_style.set_corner_radius_all(12)
	panel_style.border_color=Color(0.4,0.7,0.67,0.3)
	panel_style.set_border_width_all(1)
func text_at(p:Vector2,text:String,size_v:int=16,c:Color=Color.WHITE):
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_v,c)
func card(rect:Rect2):draw_style_box(panel_style,rect)
func meter(rect:Rect2,value:float,color:Color):
	draw_rect(rect,Color(0.2,0.28,0.3,0.8))
	draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(value,0,1),rect.size.y)),color)
func _draw():
	if game==null or not game.running or game.player.is_empty():return
	var screen=get_viewport_rect().size
	var p=game.player
	var form=game.FORMS[game.transformation(p)]
	var accent:Color=form.color
	card(Rect2(20,18,300,102))
	text_at(Vector2(36,42),"WILDLANDS",14,muted)
	text_at(Vector2(36,69),str(maxi(0,p.hp))+" HP",23,ink)
	text_at(Vector2(156,67),"Lv "+str(game.level)+"   /   "+str(game.kills)+" KOs",16,muted)
	meter(Rect2(36,81,268,7),p.hp/100.0,accent)
	meter(Rect2(36,99,268,4),float(game.xp)/(game.level*8),Color("#ffcf69"))
	card(Rect2(screen.x-274,18,254,80))
	text_at(Vector2(screen.x-258,42),"TRANSFORMATION  /  "+str(game.transformation(p)+1),12,muted)
	text_at(Vector2(screen.x-258,70),form.name,23,accent)
	var x=screen.x/2-361
	var y=screen.y-108
	var actions=["guard","frost","surge"]
	for i in range(3):
		var pos=Vector2(x+i*170,y)
		card(Rect2(pos,Vector2(160,82)))
		var ability=actions[i]
		var cooldown:float=p.skills[ability]
		text_at(pos+Vector2(12,24),game.profile.binding_name(ability).to_upper(),18,accent)
		text_at(pos+Vector2(12,47),form.skills[i],15,ink)
		text_at(pos+Vector2(12,66),"READY" if cooldown<=0 else str(ceili(cooldown))+"s cooldown",12,muted)
		meter(Rect2(pos+Vector2(12,73),Vector2(136,3)),1-cooldown/(18.0 if i==2 else (12.0 if i==0 else 10.0)),accent)
	var stats=game.Forge.DATA[p.weapon]
	var wpos=Vector2(x+510,y)
	card(Rect2(wpos,Vector2(212,82)))
	text_at(wpos+Vector2(12,22),stats.rarity,12,game.Forge.RARITY_COLORS[stats.rarity])
	text_at(wpos+Vector2(12,46),stats.name,17,ink)
	text_at(wpos+Vector2(12,66),"Wheel / 1–5  •  "+game.profile.binding_name("inventory")+" arsenal",12,muted)
	if game.loot_label.text!="":
		card(Rect2(screen.x/2-215,y-62,430,52))
		var lines=game.loot_label.text.split("\n")
		text_at(Vector2(screen.x/2-199,y-40),lines[0],15,ink)
		if lines.size()>1:text_at(Vector2(screen.x/2-199,y-20),lines[1],12,accent)
	var power_text=[]
	for power in p.powers:power_text.append(power.capitalize()+" "+str(ceili(p.powers[power]))+"s")
	if not power_text.is_empty():
		var value="  /  ".join(power_text)
		card(Rect2(20,130,mini(700,font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+28),30))
		text_at(Vector2(34,151),value,13,accent)
	for e in game.enemies:
		if not e.alive or game.camera.is_position_behind(e.pos):continue
		var max_hp=60+18*(e.level-1)
		if e.hp>=max_hp and e.pos.distance_to(p.pos)>9:continue
		var point=game.camera.unproject_position(e.pos+Vector3.UP*2.4)
		if point.y<170 or point.y>y-72:continue
		card(Rect2(point-Vector2(36,8),Vector2(72,21)))
		meter(Rect2(point-Vector2(29,0),Vector2(58,4)),float(e.hp)/max_hp,game.FORMS[game.transformation(e)].color)
		if point.distance_to(get_viewport().get_mouse_position())<80:
			text_at(point+Vector2(-30,-14),game.Fighter.NAMES[e.kind]+" · "+str(e.level),12,Color("#16342d"))
	if game.paused:
		card(Rect2(screen.x/2-112,screen.y/2-25,224,50))
		text_at(Vector2(screen.x/2-90,screen.y/2+7),"PAUSED  /  Esc to resume",16,ink)
