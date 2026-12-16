extends SceneTree
var bad=0
func _initialize():run.call_deferred()
func check(ok,title):
	print("PASS " if ok else "FAIL ",title)
	if not ok:bad+=1
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.contest.cfg.kind=4
	g.contest.cfg.flags=1
	g.skirmish(9,1)
	g.squad.quiet=true
	var mode=g.contest.mode
	var f=g.contest.state.flags[1]
	g.me.position=f.pos
	mode.tick(.1)
	check(f.carrier==1,"take")
	g.me.position=Vector3.ZERO
	g.damage(g.players[-1],g.me,130)
	check(not f.home and f.carrier==0 and f.left==15.,"drop")
	mode.tick(15.1)
	check(f.home,"timeout return")
	g.contest.respawn(g.me,0)
	g.me.position=f.pos
	mode.tick(.1)
	g.me.position=Vector3.ZERO
	mode.drop(g.me)
	g.me.position.z=10
	g.players[-1].position=f.pos
	mode.tick(.1)
	check(f.home,"manual return")
	g.squad.quiet=false
	for id in 5:
		g.switch_level(id)
		for n in 8800:
			await physics_frame
			if n%2000==1999:
				print("TRACE ",id," ",n," ",g.contest.state.flags," recoveries=",g.squad.recoveries," kills=",g.players.values().reduce(func(a,q):return a+q.kills,0))
			if g.victor>=0:break
		check(g.score.max()==1,"bots capture "+str(id)+" "+str(g.score))
	g.leave()
	print("FLAG ERRORS ",bad)
	quit(bad)
