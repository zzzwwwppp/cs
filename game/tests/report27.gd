extends SceneTree
var bad=0
func _initialize():run.call_deferred()
func check(v,msg):
	if not v:print("FAIL ",msg);bad+=1
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.skirmish(3,1)
	g.squad.quiet=true
	var p=g.me
	var q=g.players[-1]
	var c=g.contest
	var u=g.ui
	p.armor=50;p.helmet=25
	p.protection=0;q.protection=0
	c.stats.row(p).shots=2
	g.damage(p,q,10,0)
	g.damage(q,p,50,2)
	g.damage(q,p,50,0)
	for i in 5:await physics_frame
	var r=u.feedback.report
	check(r and r.taken==100 and r.given==25 and r.armor==50 and r.helmet==25 and r.received==2 and r.remaining==75 and r.regions[0]==120,"report")
	check(u.after_action.shown(u) and u.after_action.cursor,"cursor")
	var event=InputEventKey.new()
	event.pressed=true;event.keycode=KEY_ENTER
	u._input(event)
	check(c.watch.enabled() and u.feedback.spectating,"spectate")
	for i in 188:await physics_frame
	check(p.hp==100 and not u.feedback.report and not u.feedback.spectating and not c.watch.enabled(),"respawn")
	var s=c.stats
	var old=s.combat_totals(0)
	var fake={"damage":65,"record":3}
	s.merge_combat(fake,{"damage":6,"record":4})
	check(fake.record==4 and fake.damage==71 and fake.regions.size()==15,"old profile")
	c.finish(0)
	var now=s.combat_totals(0)
	check(now.hits==old.hits+1 and now.heads==old.heads+1 and now.damage==old.damage+25 and now.regions[0]==old.regions[0]+1 and not s.record(),"persist once")
	g.leave()
	u.open("profile")
	u.screen.show_combat()
	check(u.screen.analytics.visible,"profile panel")
	g.queue_free()
	for i in 10:await process_frame
	print("REPORT + CAREER ERRORS ",bad)
	quit(int(bad>0))
