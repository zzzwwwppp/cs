extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.options.speech=0
	g.skirmish(9,1)
	var s=g.sound
	s.headless=false
	await physics_frame
	for i in 100:s.emit_at("wood",g.me.position+Vector3(1,0,0))
	print("SPATIAL ",s.spatial.size()," cursor=",s.index," tracks=",s.samples.size())
	print("BUSES ",AudioServer.get_bus_index("Interior")," ",AudioServer.get_bus_index("Muffled"))
	for i in 5:print(i," ",s.surface(i,Vector3.ZERO))
	for n in 140:await physics_frame
	g.leave()
	g.queue_free()
	for i in 20:
		OS.delay_msec(10)
		await process_frame
	quit(0)
