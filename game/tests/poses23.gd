extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.skirmish(1,0)
	g.squad.quiet=true
	var p=g.players[-1]
	var actor=p.render_model
	p.draw_time=0
	p.speed=5.
	for i in 8:
		var velocity=Vector3.FORWARD.rotated(Vector3.UP,-i*PI/4.)*5.
		for frame in 30:actor.step(p,.01667,velocity,0)
		print(i," > ",actor.sector,actor.action," ",actor.gait_mix)
		if actor.sector!=i or actor.gait_mix<.95:
			quit(1)
			return
	p.victory=true
	for frame in 25:actor.step(p,.01667,Vector3.ZERO,0)
	print("POSES eight + victory ",actor.celebrate)
	p.hp=0
	actor.step(p,.01667,Vector3.ZERO,0)
	print("DEATH ",actor.action)
	p.change_side(0)
	p.spawn(Vector3.ZERO,2,0)
	g.leave()
	await process_frame
	quit(0)
