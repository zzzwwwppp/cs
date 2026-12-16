extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.contest.cfg.kind=2
	g.contest.cfg.personal=4
	g.skirmish(9,1)
	var p=g.me
	var same=g.players[-2]
	same.protection=0
	if not g.damage(p,same,125) or p.kills!=1 or g.score!=[0,0]:
		quit(1)
		return
	print("PASS same color rivals")
	var old=same.life
	for n in 200:await physics_frame
	if old==same.life or same.protection<=0:quit(1);return
	print("PASS respawn and shield")
	for i in 6000:
		await physics_frame
		if g.victor>=0:break
	var top=g.contest.ranked()[0]
	print("LEADER ",top.nick," ",top.kills)
	var ok=top.kills==4 and g.contest.state.winner==top.uid
	g.contest.cfg.limit=1
	g.rematch()
	for i in 70:await physics_frame
	if ok and g.victor>=0:print("PASS timed personal")
	else:quit(1);return
	g.leave()
	quit()
