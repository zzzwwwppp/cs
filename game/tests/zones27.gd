extends SceneTree
var errors=0
var tests=0
func _initialize():run.call_deferred()
func check(b,item):
	tests+=1
	if not b:
		errors+=1
		if errors<9:print("FAIL ",item)
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.skirmish(1,1)
	g.squad.quiet=true
	for i in 5:await physics_frame
	var p=g.me
	var q=g.players[-1]
	p.pose(Vector3(0,0,22),0.,0.,false,0.)
	q.pose(Vector3(0,0,18),PI,0.,false,0.)
	var actor=p.Arena.Actor
	var bare=g.hitboxes.sample(p)
	check(bare and not p.rig.find_child("*Mesh*",true,false),"local bare")
	for j in 4:
		var model=actor.new()
		root.add_child(model)
		model.prepare(j)
		var proxy=actor.new()
		root.add_child(proxy)
		proxy.prepare(j,true)
		var a=g.hitboxes.ShapeSet.new()
		var b=g.hitboxes.ShapeSet.new()
		for motion in ["idle","walk","run","jump","air","duck","low_walk","turn","inspect"]:
			for m in [model,proxy]:
				m.head_angle=.51
				m.play(motion)
				for i in 12:m.advance(.024)
			a.update(q.global_transform,model.sk)
			b.update(q.global_transform,proxy.sk)
			for i in 15:
				check(a.frames[i].is_equal_approx(b.frames[i]),[j,motion,i,"rig"])
				var ok=false
				for dir in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD,Vector3.UP,Vector3.DOWN]:
					var at=a.frames[i].origin
					var r=a.nearest(at-dir*2.,dir,3.)
					if r.get("zone",-1)==i:ok=true;break
				check(ok,[j,motion,i,"ray"])
		print("MODEL ",j," 9 poses × 15 zones")
		model.free()
		proxy.free()
	var s=g.hitboxes.sample(q)
	var held=s.frames.duplicate()
	q.set_tool(11)
	check(held==g.hitboxes.sample(q).frames,"equipment mesh ignored")
	var start=p.eye()
	var ray=g.hitboxes.trace(g,p,start,start.direction_to(s.frames[0].origin),10.)
	check(ray.get("zone")==0 and ray.collider==q,"world ray head")
	var gap=g.hitboxes.trace(g,p,Vector3(.31,1.68,22),Vector3.FORWARD,6.)
	check(not gap.has("zone"),"movement capsule not a hit")
	var blocker=StaticBody3D.new()
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(2,3,.1)
	blocker.add_child(col)
	g.add_child(blocker)
	blocker.position=Vector3(0,1.5,20)
	await physics_frame
	check(g.hitboxes.trace(g,p,p.eye(),Vector3.FORWARD,8.).get("collider")==blocker,"occlusion")
	g.leave()
	g.queue_free()
	for j in 8:await process_frame
	print("ZONES CHECKS ",tests," ERRORS ",errors)
	quit(int(errors>0))
