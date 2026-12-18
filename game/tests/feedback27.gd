extends SceneTree
var bad=0
func _initialize():run.call_deferred()
func check(v,msg):
	if not v:print("FAIL ",msg);bad+=1
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.skirmish(1,1)
	g.squad.quiet=true
	var p=g.me
	var q=g.players[-1]
	q.protection=0
	var u=g.ui
	var a=g.sound.combat
	for key in a.CUES:
		for i in 3:
			check(g.sound.samples[key+str(i)].get_length()>.045,key)
	for i in 11:check(g.sound.samples["surface"+str(i)] is AudioStreamWAV,i)
	var f=u.feedback
	u.state.numbers=1
	q.armor=30
	g.damage(p,q,20,1)
	check(f.numbers[-1].hp==0 and f.numbers[-1].shield==20,"full guard")
	g.damage(p,q,20,1)
	var e=g.damage_rules.last
	g.combat_event(e)
	check(f.numbers[-1].hp==10 and f.numbers[-1].shield==30 and f.last.armor_break,"merge")
	f.tick(u,2)
	check(not f.numbers and not f.timer,"expire")
	p.pose(Vector3(0,.01,22),0.,0.,false,0.)
	await physics_frame
	await physics_frame
	var pos=Vector3(0,1.5,18)
	check(f.visible_at(g,pos) and not f.visible_at(g,Vector3(0,1.5,26)),"front and behind")
	check(not f.visible_at(g,Vector3(6,1.5,14)),"terrain hides floating numbers")
	g.field.entries[901]={"phase":1,"id":g.DB.SMOKE,"pos":pos}
	check(not f.visible_at(g,pos),"smoke occlusion")
	g.field.entries.erase(901)
	g.contest.cfg.kind=1
	check(not f.allowed(g),"competitive")
	g.contest.cfg.match_numbers=true
	check(f.allowed(g),"host opt-in")
	u.state.numbers=0
	check(not f.allowed(g),"local off")
	g.leave()
	g.queue_free()
	for i in 6:await process_frame
	print("FEEDBACK 38 streams + merge/decay/occlusion/permissions ERRORS ",bad)
	quit(int(bad>0))
