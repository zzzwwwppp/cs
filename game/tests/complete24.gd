extends SceneTree
# Run the six modes without altering scores, player positions or the match clock.
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var c=g.contest
	var bad=0
	for i in [1,2,3,4,5,0]:
		c.cfg.kind=i
		g.squad.rng.seed=8124
		g.skirmish(9,1)
		var armored=false
		var limit=200000 if i==1 else 60000
		for n in limit:
			await physics_frame
			if i==1 and not armored and n%120==0:
				for p in g.players.values():
					if p.uid<0 and p.armor>0 and p.spec.firearm():armored=true
			if g.victor>=0:break
		var score=c.ranked()[0].kills if c.personal() else g.score.max()
		var ok=score>=c.cfg.goal() and g.ui.page=="end" and g.players.size()==10 and (i!=1 or armored)
		print("PASS " if ok else "FAIL ",i," team=",g.score," leader=",c.ranked()[0].kills," time=",int(c.elapsed)," armored=",armored," rounds=",c.state.round)
		if not ok:bad+=1
		g.leave()
		for n in 6:await process_frame
	g.queue_free()
	for i in 15:await process_frame
	print("COMPLETE ERRORS ",bad)
	quit(bad)
