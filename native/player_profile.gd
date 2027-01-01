extends RefCounted
var owned:Array=[0]
var slots:Array=[0,-1,-1,-1,-1]
var equipped=0
var mastery=1
var best=0
const DEFAULTS={"move_up":KEY_W,"move_down":KEY_S,"move_left":KEY_A,"move_right":KEY_D,"throw":-MOUSE_BUTTON_LEFT,"melee":-MOUSE_BUTTON_RIGHT,"dodge":KEY_SPACE,"guard":KEY_Q,"frost":KEY_E,"surge":KEY_R,"collect":KEY_F,"inventory":KEY_TAB}
var binds:Dictionary=DEFAULTS.duplicate()
var path="user://survival.cfg"
var last_error=OK
func load_profile(weapon_count:int):
	var config=ConfigFile.new()
	if config.load(path)!=OK:return
	mastery=maxi(1,int(config.get_value("progress","mastery",1)))
	best=maxi(0,int(config.get_value("score","best",0)))
	owned=[0]
	for id in config.get_value("inventory","owned",[0]):
		if id is int and id>=0 and id<weapon_count and not owned.has(id):owned.append(id)
	equipped=int(config.get_value("inventory","equipped",0))
	if not owned.has(equipped):equipped=0
	var loaded=config.get_value("inventory","slots",[0,-1,-1,-1,-1])
	slots=[0,-1,-1,-1,-1]
	if loaded is Array:
		for i in range(mini(5,loaded.size())):
			if owned.has(loaded[i]):slots[i]=loaded[i]
	for action in DEFAULTS:
		var code=int(config.get_value("controls",action,DEFAULTS[action]))
		if code!=0:binds[action]=code
func save_profile()->Error:
	var config=ConfigFile.new()
	config.set_value("progress","mastery",mastery)
	config.set_value("score","best",best)
	config.set_value("inventory","owned",owned)
	config.set_value("inventory","equipped",equipped)
	config.set_value("inventory","slots",slots)
	for action in binds:config.set_value("controls",action,binds[action])
	last_error=config.save(path+".tmp")
	if last_error!=OK:return last_error
	last_error=DirAccess.rename_absolute(path+".tmp",path)
	return last_error
func collect(id:int):
	if not owned.has(id):
		owned.append(id)
		var empty=slots.find(-1)
		if empty>=0:slots[empty]=id
	equipped=id
func apply_bindings():
	for action in binds:
		var name="cc_"+action
		if not InputMap.has_action(name):InputMap.add_action(name)
		InputMap.action_erase_events(name)
		var event:InputEvent
		if binds[action]<0:
			event=InputEventMouseButton.new()
			event.button_index=-binds[action]
		else:
			event=InputEventKey.new()
			event.physical_keycode=binds[action]
		InputMap.action_add_event(name,event)
func binding_name(action:String)->String:
	var code=binds[action]
	if code==-MOUSE_BUTTON_LEFT:return "Left click"
	if code==-MOUSE_BUTTON_RIGHT:return "Right click"
	if code<0:return "Mouse "+str(-code)
	return OS.get_keycode_string(code)
func rebind(action:String,code:int)->bool:
	if code==KEY_ESCAPE or code in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5] or code in [-MOUSE_BUTTON_WHEEL_UP,-MOUSE_BUTTON_WHEEL_DOWN]:return false
	if code==0:return false
	var old=binds[action]
	for other in binds:
		if other!=action and binds[other]==code:binds[other]=old
	binds[action]=code
	apply_bindings()
	return true
