extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.start_host(true)
	var bad=0
	var fx=g.effects
	var total=0
	for id in 5:
		g.arena.load_level(id)
		for child in g.arena.district.get_children():
			if child.has_meta("materials27"):
				var ids=child.get_meta("materials27")
				if ids.size()!=child.get_child_count():bad+=1
				total+=ids.size()
	for quality in 4:
		fx.quality=quality
		for j in 17:
			for i in 11:fx.Impact.emit(fx,Vector3.ZERO,Vector3(.6,.8,0),i)
		for i in 4:
			if fx.banks[i].size()>[12,48,24,5][i]*(quality+1):bad+=1
		for node in fx.banks[2]:
			if node.basis.y.normalized().dot(Vector3(.6,.8,0))<.99:bad+=1
		fx._process(4.)
		for child in fx.get_children():
			if child.visible:bad+=1
	g.leave()
	g.queue_free()
	for i in 6:await process_frame
	print("SURFACES ",total," solids, 11 effects x 4 qualities, normals, pool limits and expiry ERRORS ",bad)
	quit(int(bad>0 or total!=444))
