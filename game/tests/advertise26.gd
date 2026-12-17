extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.nickname="夜航"
	g.map_id=4
	g.contest.cfg.kind=3
	g.room.host("港区联合演练","星港")
	g.squad.resize(6)
	print("HOST_READY")
	var started=Time.get_ticks_msec()
	var seen=false
	while Time.get_ticks_msec()-started<150000:
		await process_frame
		if g.squad.human_count()>1:seen=true
		elif seen:break
	g.leave()
	g.queue_free()
	for i in 8:await process_frame
	quit(0 if seen else 1)
