extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.start_host(true)
	var p=g.me
	var bad=0
	for i in 15:
		p.set_tool(i)
		var rounds=p.ammo[i]
		p.inspect=.78
		p.animate(.1)
		g.predict_input(p)
		if p.inspect or p.ammo[i]!=rounds or p.recoil!=1 or g.damage_rules.last:bad+=1
		p.animate(.016)
		if p.inspect_mix<=0. or p.kick<.1:bad+=1
		g.aim_input(true)
		for j in 30:p.animate(.02)
		if p.kick>.01 or p.inspect_mix>.001:bad+=1
	g.leave()
	g.queue_free()
	for i in 6:await process_frame
	print("INPUT 15 prediction, interruption and return ERRORS ",bad)
	quit(int(bad>0))
