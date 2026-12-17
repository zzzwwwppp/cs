extends SceneTree
var errors=0
var g
func check(ok,message):
	if not ok:errors+=1;print("FAIL ",message," map ",g.map_id)
func _initialize():run.call_deferred()
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.skirmish(1,1)
	g.squad.quiet=true
	for i in range(1,21):
		g.switch_level(i%5)
		for j in 6:await physics_frame
		var p=g.me
		var env=g.arena.climate
		check(env.gates.size()>0 and env.mask()==0,"door reset")
		for j in env.gates.size():
			var e=env.gates[j]
			var center=e.body.position
			var near=center+Vector3.BACK*.29
			var far=center-Vector3.BACK*.29
			var hit=g.field.trace(near,far)
			check(hit and hit.collider==e.body,"closed collision "+str(center))
			p.position=center+Vector3.BACK*1.37-Vector3.UP*1.42
			p.rotation.y=0.
			p.pitch=0.
			check(not env.operate(g,p,j,not e.glass),"wrong method")
			if e.glass:
				p.position+=center+Vector3.BACK*1.03-p.eye()
				p.cooldown=0.
				g._fire(p)
				check(e.open,"shot through pane "+str(center))
			else:
				g.field.add(3,p.eye()+Vector3.DOWN*.6,Vector3.ZERO,30,1,g.field.DROP,4)
				var loot=g.field.nearest(p)
				var choice=g.interaction.pick(g,p)
				check(loot>=0 and choice and choice[0]==41 and choice[1]==j,"door over loot")
				if choice:g.action(choice[0],choice[1])
				check(g.field.entries.has(loot),"E only opens door")
				if loot>=0:g.field.erase(loot)
				check(e.open,"open door")
			check(env.mask()==g.contest.state.portal and e.open,"replicate")
			await physics_frame
			hit=g.field.trace(near,far)
			check(not hit or hit.collider!=e.body,"released")
			if e.glass:
				check(not env.operate(g,p,j,true),"already broken")
			else:
				e.delay=0.
				p.position.z=center.z
				check(not env.operate(g,p,j),"cannot close on occupant")
				p.position.z+=1.37
				check(env.operate(g,p,j),"close")
		print("SWITCH ",i," MAP ",g.map_id," errors ",errors)
	g.leave()
	g.queue_free()
	await process_frame
	print("DOORS ERRORS ",errors)
	quit(int(errors!=0))
