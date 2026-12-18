extends SceneTree
var g
var p
var movie="movie" in OS.get_cmdline_user_args()
var folder=ProjectSettings.globalize_path("res://../preview/v27/")
var thumb=ProjectSettings.globalize_path("res://../.work/v27/")
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func photo(label):
	if movie:return
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if img.save_jpg(folder+label+".jpg",.95)!=OK:quit(2)
	img.resize(800,450,Image.INTERPOLATE_LANCZOS)
	img.save_jpg(thumb+label+".jpg",.94)
	print("SAVED ",label)
func aim(dest,steps):
	var d=p.eye().direction_to(dest)
	var yaw=atan2(-d.x,-d.z)
	var tilt=asin(d.y)
	var from=p.rotation.y
	var pitch=p.pitch
	for i in steps:
		var a=smoothstep(0.,1.,float(i+1)/steps)
		p.rotation.y=lerp_angle(from,yaw,a)
		p.pitch=lerpf(pitch,tilt,a)
		await process_frame
func shot(t,zone,label):
	await aim(g.hitboxes.sample(t).frames[zone].origin,9 if movie else 3)
	await frames(2)
	g._fire(p)
	var e=g.damage_rules.last
	if e:print("IMPACT ",label," actual=",e.zone," hp=",e.loss," absorbed=",e.absorbed," KO=",e.kill)
	await frames(3 if movie else 5)
	g.ui.ttl=0
	await photo(label)
	await frames(21 if movie else 11)
func run():
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.make_dir_recursive_absolute(thumb)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	Engine.max_fps=0
	g.nickname="领航员"
	g.options.speech=0
	g.options.voice=0
	g.ui.state.numbers=1
	g.ui.state.network=0
	g.ui.state.fps=0
	g.contest.cfg.kind=0
	g.start_host(true)
	p=g.me
	p.pose(Vector3(0,.01,22),0.,-.13,false,0.)
	var a=g.arena.targets[0]
	var b=g.arena.targets[1]
	a.origin=Vector3(0,0,18.84)
	b.origin=Vector3(-2.45,0,17.85)
	g.training.key(g,KEY_F7)
	await frames(29)
	g.ui.ttl=0
	g.training.key(g,KEY_F8)
	await aim(a.origin+Vector3.UP*1.,14)
	await frames(18)
	await photo("zones")
	await frames(23)
	g.training.key(g,KEY_F8)
	await shot(a,1,"armor")
	await shot(a,2,"shatter")
	await shot(a,0,"helmet")
	await shot(a,0,"head")
	await shot(b,0,"helmet2")
	await shot(b,0,"combo")
	await frames(21)
	g.training.key(g,KEY_F7)
	await shot(a,9,"leg")
	await shot(a,0,"gold")
	await frames(18)
	g.training.key(g,KEY_F6)
	await frames(30)
	await photo("moving")
	for pair in [["metal",Vector3(4.25,1.26,15)],["wood",Vector3(-5.6,1.21,17)]]:
		await aim(pair[1],25 if movie else 6)
		var hit=g.field.trace(p.eye(),pair[1])
		if hit:print("SURFACE ",pair[0]," id=",g.effects.Impact.resolve(g,hit,p.look_direction()))
		g._fire(p)
		await frames(2 if movie else 4)
		await photo(pair[0])
		await frames(19)
	if not movie:
		g.training.key(g,KEY_F6)
		g.training.key(g,KEY_F5)
		g.ui.ttl=0
		p.set_tool(9)
		p.cycle_aim()
		g.ui.state.numbers=2
		await frames(40)
		await shot(a,0,"scope")
		g.ui.state.numbers=1
		g.ui.open("settings")
		g.ui.screen.switch(9)
		await frames(28)
		await photo("settings")
	g.leave()
	await frames(4)
	g.skirmish(3,1)
	g.squad.quiet=true
	p=g.me
	var q=g.players[-1]
	q.nick="海风"
	p.protection=0
	q.protection=0
	p.armor=50
	p.helmet=25
	p.pose(Vector3(0,.01,22),0.,-.1,false,0.)
	q.pose(Vector3(0,0,18),PI,0.,false,0.)
	g.ui.ttl=0
	await frames(30)
	await shot(q,1,"duel")
	g.damage(q,p,28,1,p.eye())
	await frames(11)
	g.damage(q,p,36,2,p.eye())
	await frames(12)
	g.damage(q,p,30,3,p.eye())
	await frames(10)
	g.damage(q,p,41,0,p.eye())
	await frames(12)
	await photo("report")
	await frames(64 if movie else 1)
	if not movie:
		g.squad.rng.seed=230
		g.squad.resize(9)
		g.squad.quiet=false
		for i in 13000:
			await physics_frame
			if g.victor>=0:break
		if g.victor<0 or g.score.max()!=30:
			quit(1)
			return
		print("RESULT capture ",g.score)
		await frames(95)
		await photo("end")
		g.leave()
		g.ui.open("profile")
		g.ui.screen.show_combat()
		await frames(21)
		await photo("profile")
	else:g.leave()
	g.queue_free()
	for i in 18:await process_frame
	quit()
