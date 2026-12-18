extends SceneTree
var errors=0
func _initialize():run.call_deferred()
func verify(ok,name):
	if not ok:errors+=1
	print("PASS " if ok else "FAIL ",name)
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var c=g.contest
	c.cfg.kind=1
	g.skirmish(9,1)
	g.squad.quiet=true
	var p=g.me
	var s=c.state
	var mode=c.mode
	verify(p.cash==800 and s.phase=="buy" and s.time==15. and not c.fighting(),"freeze")
	g.action(104)
	verify(p.cash==70 and p.slot==4,"buy")
	g.action(40)
	verify(p.cash==800 and p.slot==3,"refund")
	g.action(100)
	verify(p.cash==800,"insufficient")
	mode.tick(15.1)
	verify(s.phase=="live" and s.time==120.,"live")
	verify(mode.decide()==-1,"equal")
	var red=[]
	var blue=[]
	for q in g.players.values():
		if q.team==p.team:red.append(q)
		else:blue.append(q)
	verify(not g.damage(p,red[1],20),"team damage off")
	g.damage(blue[0],p,110)
	for i in 205:await physics_frame
	verify(p.hp==0 and c.watch.target!=0 and g.players[c.watch.target].team==p.team,"team-only after 3s")
	var first=c.watch.target
	c.watch.cycle(1)
	verify(first!=c.watch.target,"cycle")
	c.watch.third=true
	var second=c.watch.target
	g.damage(blue[0],g.players[second],110)
	for i in 4:await process_frame
	verify(c.watch.target!=second and c.watch.third,"follow living")
	verify(mode.decide()==1,"survivors")
	for q in red:
		if q.hp>0:g.damage(blue[0],q,110)
	verify(s.phase=="break" and g.score==[0,1] and s.time==5. and p.cash==2300 and blue[0].cash>3800,"round payout")
	mode.tick(5.1)
	verify(g.players.values().all(func(q):return q.spec.firearm()),"bots ready after rebuy")
	verify(s.round==2 and p.hp==100 and p.camera.current and c.watch.camera==null and p.aim==0,"restored")
	mode.tick(16.)
	blue[0].hp=99
	verify(mode.decide()==0,"health tiebreak")
	mode.tick(121.)
	verify(g.score==[1,1],"timeout")
	for i in range(3,25):
		mode.tick(6.)
		if i==13:
			verify(s.phase=="half" and s.swapped,"half")
			mode.tick(4.)
			verify(p.position.z<0 and p.cash==800,"swap economy")
		mode.tick(16.)
		mode.resolve(i%2)
	verify(s.overtime and g.score==[12,12],"overtime")
	for n in 2:
		mode.tick(6.)
		mode.tick(16.)
		mode.resolve(1)
		if n==0:verify(g.victor<0,"need margin")
	mode.tick(6.)
	verify(g.victor==1 and g.score==[12,14],"final")
	g.leave()
	g.start_host(true)
	g.buy_left=0
	g.me.hp=0
	g._tick_status(g.me,.1)
	g.action(100+g.DB.K45)
	verify(g.me.slot==g.DB.K45 and not g.economy,"free rebuy on respawn")
	g.leave()
	g.queue_free()
	for n in 5:await process_frame
	print("CLASSIC ERRORS ",errors)
	quit(errors)
