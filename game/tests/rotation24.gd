extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var cfg=g.contest.cfg
	cfg.kind=5
	cfg.randomize=true
	cfg.per_level=2
	g.skirmish(9,1)
	g.squad.quiet=true
	var order=g.contest.state.order
	var p=g.me
	var enemy=g.players[-1]
	for q in g.players.values():
		if q.slot!=order[0]:quit(1);return
	g.action(100+order[1])
	for i in order.size()*2:
		if p.slot!=order[i/2]:quit(1);return
		g.contest.respawn(enemy,0.)
		g.damage(p,enemy,101)
	if g.contest.state.winner!=p.uid:quit(1);return
	print("PASS 9 levels x2 + locked shop + winner")
	cfg.kind=0
	g.rematch()
	if p.pack[2]!=p.knife or g.contest.state.has("order"):quit(1);return
	print("PASS restored inventory")
	g.leave()
	quit()
