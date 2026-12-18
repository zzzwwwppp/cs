extends SceneTree
var g
var start=0
var report=0
var changes=0
var last=0
var matches=0
var restarts=0
func _initialize():boot.call_deferred()
func boot():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.options.speech=0
	Engine.max_fps=60
	g.contest.cfg.kind=0
	g.contest.cfg.target=8
	g.contest.cfg.buy=3
	g.contest.cfg.need=3
	g.squad.rng.seed=8124
	g.skirmish(9,1)
	start=Time.get_ticks_msec()
	print("BEGIN 9 bots "+Time.get_datetime_string_from_system())
func _physics_process(dt):
	if not g or not start:return false
	var sec=(Time.get_ticks_msec()-start)/1000.
	if sec>=last and g.victor<0:
		last+=12
		g.ui.open("pause" if changes%2 else "play")
		changes+=1
	if sec>=report:
		print("SAMPLE ",int(sec)," matches=",matches," resets=",restarts," nodes=",get_node_count()," mem=",snappedf(OS.get_static_memory_usage()/1048576.,.1)," peak=",snappedf(OS.get_static_memory_peak_usage()/1048576.,.1)," score=",g.score," phase=",g.contest.state.phase," ai_us=",g.squad.measure_us/maxi(1,g.squad.steps))
		report+=60
	if g.victor>=0:
		matches+=1
		g.switch_level(matches%5)
		g.ui.open("play")
		restarts+=1
	if sec>=1802.:
		print("SOAK DONE changes=",changes," seconds=",sec," matches=",matches," players=",g.players.size()," peak=",OS.get_static_memory_peak_usage())
		quit(0 if g.players.size()==10 and matches and changes>=100 else 1)
	return false
