extends SceneTree
var bad=0
var count=0
func _initialize():run.call_deferred()
func check(v,msg):
	count+=1
	if not v:print("FAIL ",msg);bad+=1
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.skirmish(2,1)
	g.squad.quiet=true
	var p=g.me
	var q=g.players[-1]
	var c=g.contest
	var d=g.damage_rules
	var values=[50,20,22,16,16,15,15,13,13,17,17,14,14,12,12]
	for i in 15:
		q.hp=100;q.protection=0
		var e=d.resolve(g,p,q,20,i,q.eye(),0)
		check(e.loss==values[i] and e.zone==i and e.loss==100-q.hp and e.item==0 and e.attacker==1 and e.victim==q.uid,["zone",i,e])
	d.reset()
	q.hp=100;q.armor=50;q.helmet=25
	g.damage(p,q,25,1)
	check(q.hp==100 and q.armor==25 and q.helmet==25 and g.ui.combat.amount==25,"absorbed not zero")
	g.damage(p,q,10,0)
	check(q.helmet==5 and q.armor==25 and q.hp==95,"helmet only")
	g.damage(p,q,10,11)
	check(q.hp==88 and q.armor==25 and q.helmet==5,"shin")
	g.damage(p,q,10,0)
	check(d.last.helmet_break and not d.last.armor_break and q.hp==68,"helmet break")
	g.damage(p,q,25,2)
	check(d.last.armor_break and not d.last.helmet_break and q.hp==65,"armor break and 27.5")
	q.helmet=25;q.armor=50
	g.damage(p,q,13,-1,q.eye(),15)
	check(q.hp==52 and q.helmet==25 and q.armor==50 and d.last.kind=="area" and d.last.item==15,"area rule")
	q.protection=1.
	check(not g.damage(p,q,20,0) and q.hp==52 and q.helmet==25,"protected")
	q.protection=0.
	var ally=g.players[-2]
	ally.protection=0
	check(not g.damage(p,ally,10,0) and ally.hp==100,"friendly off")
	c.cfg.friendly=true
	check(g.damage(p,ally,10,0) and ally.hp==75 and c.stats.row(p).hits==5,"friendly excluded from accuracy")
	c.cfg.friendly=false
	q.armor=0;q.helmet=0
	g.damage(p,q,200,0)
	var last=d.last

	check(q.hp==0 and last.loss==52 and last.report.taken==100 and last.report.received==7 and last.report.helmet==25 and last.report.armor==50 and c.stats.row(p).damage==100 and c.stats.row(p).head_kos==1,"capped hit and report")
	check(not g.damage(p,q,200,0) and p.kills==1 and c.stats.row(p).damage==100 and q.deaths==1,"no duplicate")
	for j in 30:g.combat_event(last)
	check(d.received==last.seq and not d.accept(last,g.stage) and not d.accept(last,g.stage+1),"event dedup")
	for quality in 4:
		g.arena.configure(quality)
		q.hp=100
		check(d.resolve(g,p,q,25,0,q.eye(),0).loss==63,"quality "+str(quality))
	g.leave()
	g.start_host(true)
	p=g.me
	var t=g.arena.targets[0]
	var dummy=d.resolve(g,p,t,25,0,t.position,0)
	check(dummy.loss==63 and t.hp==37,"shared practice rule")
	g.leave()
	g.queue_free()
	for i in 12:await process_frame
	print("DAMAGE CHECKS ",count," ERRORS ",bad)
	quit(int(bad>0))
