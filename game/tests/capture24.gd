extends SceneTree
var g
var folder=ProjectSettings.globalize_path("res://../preview/v24/")
var thumb=ProjectSettings.globalize_path("res://../.work/v24/")
var opts=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()
func shot(label):
	for f in 4:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var full_name=label+"_"+str(img.get_width())+"x"+str(img.get_height())
	if img.save_png(folder+full_name+".png")!=OK:quit(2)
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
	if "bench" in opts:
		g.squad.rng.seed=230
		g.skirmish(9,1)
		ui.open("play")
		g.me.position=Vector3(0,.03,25.5)
		g.me.pitch=-.055
		for i in 57:await process_frame
		var times=[]
		var last=0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps=0
		var start=0
		var memory=0.
		for j in 4090:
			await RenderingServer.frame_post_draw
			var stamp=Time.get_ticks_usec()
			if j==89:
				start=stamp
				memory=Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.
			if j>=90:times.append((stamp-last)*.001)
			last=stamp
		times.sort()
		var total=0.
		for ms in times:total+=ms
		print("BENCH time_ms=",(last-start)/1000," page=",ui.page," score=",g.score)
		var low=0.
		for ms in times.slice(3960):low+=ms
		print("BENCH low FPS=",snappedf(40000./low,.1))
		print("BENCH 9 bots q=",g.arena.quality," count=",times.size()," FPS=",snappedf(times.size()*1000./total,.1)," median_ms=",times[times.size()/2]," p95_ms=",times[3799]," p99_ms=",times[3959]," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," vram_mb=",round(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)," mem_start=",snappedf(memory,.1)," mem_end=",snappedf(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,.1)," peak=",snappedf(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)/1048576.,.1)," bot_us=",g.squad.measure_us/maxi(1,g.squad.steps))
	g.leave()
	g.queue_free()
	var until=Time.get_ticks_msec()+270
	while Time.get_ticks_msec()<until:await process_frame
	quit.call_deferred()
