extends SceneTree
var bad=0
func _initialize():run.call_deferred()
func check(ok,title):
	if not ok:bad+=1
	print("PASS " if ok else "FAIL ",title)
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var r=g.room
	g.squad.rng.seed=230
	r.host("航行","")
	if not g.active:quit(1);return
	g.squad.resize(9)
	var old=g.ui.overlay.saved.get_value("局域网","局数",0)
	r.begin(0)
	for i in 12000:
		await physics_frame
		if g.victor>=0:break
	check(g.ui.page=="end" and g.score.max()==30,"win "+str(g.score))
	check(g.ui.overlay.mvp.contains("MVP") and g.ui.overlay.saved.get_value("局域网","局数",0)==old+1,"MVP + record")
	for i in 760:await physics_frame
	check(g.ui.page=="room","auto return")
	r.begin(3)
	for i in 1200:
		await physics_frame
		if r.phase=="play" and g.stage==2:break
		if r.pending:OS.delay_msec(1)
	check(g.ui.page=="play" and g.map_id==3 and g.stage==2,"restart on pier")
	g.leave()
	g.queue_free()
	for i in 24:
		OS.delay_msec(10)
		await process_frame
	print("ROUND ERRORS ",bad)
	quit(bad)
