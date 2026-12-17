extends SceneTree
var g
var folder=ProjectSettings.globalize_path("res://../preview/v26/before/")
var thumb=ProjectSettings.globalize_path("res://../.work/before26/")
var opts=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()
func shot(label):
	for f in 4:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var full_name=label
	if img.save_jpg(folder+full_name+".jpg",.95)!=OK:quit(2)
	img.resize(840,int(840*img.get_height()/img.get_width()),Image.INTERPOLATE_LANCZOS)
	img.save_jpg(thumb+label+".jpg",.94)
	print("SAVED ",full_name)
func key(code,pressed):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func run():
	if FileAccess.file_exists(folder+"home.jpg"):quit(1);return
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.make_dir_recursive_absolute(thumb)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.nickname="领航员"
	g.ui.title_box.text=g.nickname
	g.options.speech=0
	g.options.voice=0
	var ui=g.ui
	for n in 7:await process_frame
	print("CHINESE ",g.sound.voices.size())
	if "menu" in opts:
		await shot("home")
		for name_ in ["join","robots","settings"]:
			ui.open(name_)
			await shot(name_)
		var c=g.contest
		c.cfg.kind=1
		ui.open("host")
		await shot("create")
		ui.do_action("configure")
		ui.setup.tab=1
		await shot("rules")
		ui.do_action("applyrules")
		g.room.host("潮汐俱乐部","")
		if not g.active:quit(2);return
		g.squad.resize(9)
		g.room.event("vote",3)
		await shot("lobby")
		g.room.begin(3)
		for f in 40:await physics_frame
		await shot("loading")
		g.leave()
		for kind in [0,1,2,3,4,5]:
			c.cfg.kind=kind
			g.map_id=[0,1,2,3,4,0][kind]
			g.squad.rng.seed=903
			g.skirmish(9,1)
			ui.open("play")
			g.me.pitch=-.04
			g.me.rotation.y=0.
			if kind==3:
				g.me.position=Vector3(.1,.1,6.)
				g.me.pitch=-.22
			if kind==4:
				g.me.position=Vector3(2.,.08,26.)
				g.me.pitch=-.08
				g.me.rotation.y=.27
			for i in 85:await physics_frame
			ui.ttl=0
			await shot(["team","classic","personal","domination","flags","rotation"][kind])
			if kind==1:
				g.action(104)
				ui.open("shop")
				ui.selection=4
				ui.ttl=0
				await shot("buy")
				ui.open("play")
				c.mode.tick(16.)
				var rival=g.players.values().filter(func(p):return p.team==1)[0]
				g.damage(rival,g.me,104)
				for f in 22:await process_frame
				await shot("spectate")
				c.watch.third=true
				for f in 32:await process_frame
				await shot("chase")
				for q in g.players.values():
					if q.team==0 and q.hp>0:g.damage(rival,q,101)
				key(KEY_TAB,true)
				await shot("score")
				key(KEY_TAB,false)
				await shot("round")
			if kind==2:
				g.contest.cfg.personal=2
				for n in 4000:
					await physics_frame
					if g.victor>=0:break
				for n in 50:await process_frame
				if g.victor>=0:await shot("result")
			g.leave()
			for j in 7:await process_frame
		c.stats.page=2
		ui.open("profile")
		await shot("profile")

	g.queue_free()
	for n in 5:await process_frame
	quit()
