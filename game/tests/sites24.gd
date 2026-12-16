extends SceneTree
func _initialize():run.call_deferred()
func run():
	var bad=0
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	for id in 5:
		g.arena.load_level(id)
		for f in 8:await physics_frame
		var nav=g.get_world_3d().navigation_map
		var sites=load("res://rules/zone%d.tres"%id)
		var entries=[]
		var errors=0
		for point in sites.zones+sites.bases:
			var pos=NavigationServer3D.map_get_closest_point(nav,point)
			if pos.distance_to(point)>.55:errors+=1
			for sign_ in [-1,1]:
				var path=NavigationServer3D.map_get_path(nav,Vector3(0,0,24*sign_),pos,true)
				if path.is_empty() or path[-1].distance_to(pos)>.4:errors+=1
			entries.append(pos)
		print("SITES ",id," ",entries," errors ",errors)
		bad+=errors
	g.queue_free()
	await process_frame
	quit(bad)
