extends SceneTree
var bad=0
func _initialize():run.call_deferred()
func check(v,msg):
	if not v:print("FAIL ",msg);bad+=1
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.start_host(true)
	var p=g.me
	var t=g.arena.targets[0]
	var a=g.training
	for i in 6:await physics_frame
	a.key(g,KEY_F7)
	check(t.armor==50 and t.helmet==25,"equip")
	var head=g.hitboxes.sample(t).frames[0].origin
	p.pitch=asin(p.eye().direction_to(head).y)
	g._fire(p)
	var last=g.ui.feedback.last
	check(last.zone==0 and last.absorbed==25 and last.loss==38 and g.contest.stats.row(p).hits==1,"practice")
	a.key(g,KEY_F6)
	a.key(g,KEY_F8)
	for i in 16:await physics_frame
	check(t.position.distance_to(t.origin)>.1 and g.hitboxes.debug_nodes.size()==5,"motion and debug")
	a.key(g,KEY_F5)
	check(not g.ui.feedback.last and not g.contest.stats.row(p).shots and t.hp==100,"reset")
	g.leave()
	g.skirmish(2,1)
	check(not a.key(g,KEY_F8) and not g.hitboxes.show_regions,"debug forbidden")
	g.leave()
	g.queue_free()
	for i in 6:await process_frame
	print("TRAINING ERRORS ",bad)
	quit(int(bad>0))
