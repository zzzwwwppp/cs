extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.contest.cfg.kind=3
	g.contest.cfg.control=12
	g.skirmish(9,1)
	g.squad.quiet=true
	var mode=g.contest.mode
	var z=g.contest.state.zones[0]
	g.me.position=z.pos
	mode.tick(1.)
	g.players[-1].position=z.pos
	var progress=z.progress
	mode.tick(.5)
	if not z.blocked or progress!=z.progress:quit(1);return
	g.players[-1].position.z=-24
	for i in 35:mode.tick(.1)
	if z.owner!=0:quit(1);return
	print("PASS contested freeze + capture")
	g.squad.quiet=false
	for id in 5:
		g.switch_level(id)
		for n in 3800:
			await physics_frame
			if g.victor>=0:break
		print("ZONE ",id," ",g.score)
		if g.victor<0 or g.score.max()<12:quit(1);return
	g.leave()
	quit()
