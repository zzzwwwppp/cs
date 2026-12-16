extends SceneTree
var game
var errors=0
func _initialize():run.call_deferred()
func check(ok,desc):
	print("PASS " if ok else "FAIL ",desc)
	if not ok:errors+=1
func wait(n):
	for j in n:await physics_frame
func run():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.squad.rng.seed=230
	game.skirmish(9,1)
	var bots=game.squad
	check(game.players.size()==10 and bots.brains.size()==9,"roster 1+9")
	bots.quiet=true
	bots.route_test=true
	var p=game.players[-1]
	var b=bots.brains[-1]
	for id in 5:
		game.switch_level(id)
		await wait(5)
		var nav=b.agent.get_navigation_map()
		var path=NavigationServer3D.map_get_path(nav,Vector3(0,0,24),Vector3(0,0,-24),true)
		check(path.size()>1 and path[-1].distance_to(Vector3(0,0,-24))<1.2,"connected "+str(id))
		var start:Vector3=[Vector3(19.5,0,12),Vector3(8.3,0,11.7),Vector3(3.65,0,11),Vector3(-10,0,16),Vector3(4.1,0,12)][id]
		p.position=start+Vector3.UP*.06
		bots.walk_to(p,b,bots.HIGH[id])
		bots.quiet=false
		await wait(188)
		check(p.position.y>2.,"up "+str(id)+" "+str(p.position))
		bots.walk_to(p,b,start)
		await wait(190)
		check(p.position.y<.4 and p.position.distance_to(start)<1.8,"down "+str(id)+" "+str(p.position))
		if id in [1,4]:
			p.position=Vector3(-11 if id==1 else 12,.05,18.6)
			bots.walk_to(p,b,Vector3(p.position.x,-3.47,2))
			await wait(225)
			check(p.position.y< -3,"tunnel "+str(id)+" "+str(p.position))
		bots.quiet=true
	bots.route_test=false
	game.switch_level(0)
	bots.quiet=false
	bots.measure_us=0
	bots.steps=0
	var count=0
	var seen_death=false
	var first=game.next_life
	for j in 12000:
		await physics_frame
		if game.victor>=0:break
		if j%900==0: print("ROUND ",j,game.score)
		if game.next_life>first:seen_death=true
		count+=1
	check(seen_death,"respawn")
	check(game.victor>=0 and game.score.max()==30,"round "+str(game.score)+" frames "+str(count))
	print("BOT_US ",bots.measure_us/maxi(1,bots.steps)," recoveries ",bots.recoveries)
	game.rematch()
	await wait(8)
	check(game.victor==-1 and game.score==[0,0],"restart")
	game.leave()
	game.queue_free()
	await wait(4)
	print("BOT ERRORS ",errors)
	quit(errors)
