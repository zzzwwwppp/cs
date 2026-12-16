extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.contest.cfg.kind=1
	g.contest.cfg.need=1
	g.skirmish(3,2)
	var c=g.contest
	var mode=c.mode
	var before=c.stats.profiles.get(1,{}).get("plays",0)
	mode.tick(16)
	var helper=g.players[-2]
	var first=g.players[-1]
	g.damage(helper,first,40)
	g.damage(g.me,first,80)
	g.damage(g.me,g.players[-3],120)
	mode.tick(6)
	if c.stats.row(helper).assists!=1 or c.stats.row(g.me).damage!=160 or c.stats.row(g.me).mvps!=1:quit(1);return
	print("PASS one assist + capped damage + round MVP")
	g.finish()
	if c.stats.profiles[1].plays!=before+1:quit(1);return
	print("PASS settlement once")
	g.rematch()
	c.members.erase(1)
	c.finish(0)
	if c.stats.profiles[1].plays!=before+1:quit(1);return
	print("PASS nonparticipant excluded")
	g.leave()
	quit()
