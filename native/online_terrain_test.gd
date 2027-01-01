extends SceneTree
func _init():
	var world=preload("res://endless_world.gd").new()
	root.add_child(world)
	world.set_online_layout(true)
	for cell in [Vector2i(0,0),Vector2i(-3,2),Vector2i(17,-11)]:
		world.stream(Vector3(cell.x*24+12,0,cell.y*24+12))
		var out=[]
		for pos in world.obstacles:
			if floori(pos.x/24)==cell.x and floori(pos.z/24)==cell.y:out.append([pos.x,pos.z])
		print("TERRAIN_TEST ",JSON.stringify({"x":cell.x,"z":cell.y,"trees":out}))
	quit()
