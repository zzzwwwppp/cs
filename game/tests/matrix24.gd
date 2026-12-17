extends SceneTree
var errors=0
var g
func _initialize():run.call_deferred()
func test(ok,desc):
	if not ok:print("FAIL ",desc);errors+=1
func frames(n):
	for i in n:await physics_frame
func loaded():
	# Fixed-fps headless runs can execute 200 simulated frames before disk I/O returns.
	# Wait for the room's actual resource acknowledgment and countdown.
	for i in 1200:
		await physics_frame
		if g.room.phase=="play" and g.contest.fighting():return
		if g.room.pending:OS.delay_msec(1)
	test(false,"room timeout "+g.room.phase+" "+str(g.room.pending))
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var c=g.contest
	for k in 6:
		c.cfg.kind=k
		c.cfg.buy=1
		c.cfg.control=50
		g.room.host("模式矩阵","")
		if not g.active:quit(1);return
		g.squad.resize(9)
		g.room.begin(k%5)
		await loaded()
		test(g.players.size()==10 and c.fighting() and c.cfg.kind==k and g.stage==1,"start "+str(k))
		var now=c.elapsed
		g.room.pause_match()
		await frames(6)
		test(g.contest.paused and c.elapsed==now,"pause")
		g.room.pause_match()
		for level in 5:
			g.switch_level(level)
			await frames(240)
			var moved=0
			for p in g.players.values():
				if p.uid<0 and absf(p.position.z)<22:moved+=1
			test(g.arena.level==level and moved>=2 and c.mode!=null,"nav "+str([k,level,moved]))
		print("MATRIX ",k," hosted + 5 maps, cumulative errors ",errors)
		g.leave()
		await frames(5)
	c.cfg.kind=1
	c.cfg.buy=1
	g.room.host("观战","")
	g.squad.resize(4)
	g.room.event("watch",0)
	g.room.begin()
	await loaded()
	test(c.watch.enabled() and not c.participant(g.me),"watch")
	g.room.wait_room()
	g.room.event("side",0)
	g.room.rename_me("试航")
	test(g.me.nick=="试航" and c.observers.is_empty(),"rename / join")
	g.room.begin(2)
	await loaded()
	for i in 6:
		g.room.event("mode",i)
		await loaded()
		test(c.cfg.kind==i and g.room.phase=="play" and c.fighting() and c.watch.camera==null,"vote "+str(i))
	g.room.event("map",4)
	await loaded()
	test(g.map_id==4,"vote map")
	g.room.event("restart")
	await loaded()
	test(g.stage>=10,"restart vote")
	print("SWITCH end stage ",g.stage)
	var base=get_node_count()
	var mem=OS.get_static_memory_usage()
	for i in 20:
		g.rematch(true)
		await frames(15)
		test(g.field.entries.is_empty() and g.players.size()==5 and c.state.phase=="live" and c.targets.marks.is_empty(),"restart "+str(i))
	print("RESTART nodes ",base," -> ",get_node_count()," memory ",mem," -> ",OS.get_static_memory_usage())
	test(get_node_count()<=base+5,"nodes")
	g.leave()
	g.queue_free()
	for i in 24:
		OS.delay_msec(10)
		await process_frame
	print("MATRIX ERRORS ",errors)
	quit(errors)
