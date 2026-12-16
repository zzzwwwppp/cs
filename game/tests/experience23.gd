extends SceneTree
var g
var folder=ProjectSettings.globalize_path("res://../preview/v23/")
var thumb=ProjectSettings.globalize_path("res://../.work/v23/")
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
		await shot("home")
		ui.do_action("settings")
		await shot("settings")
		g.prefs.tab=4
		await shot("keys")
		ui.open("host")
		await shot("create")
		ui.open("join")
		await shot("search")
		ui.open("robots")
		await shot("bots")
		g.room.host("夜班码头","")
		if g.active:
			g.squad.resize(9)
			g.room.event("vote",3)
			await shot("lobby")
			g.room.begin()
			for f in 18:await process_frame
			await shot("loading")
			g.leave()
	g.map_id=0
	g.squad.rng.seed=230
	g.skirmish(9,1)
	ui.open("play")
	g.me.position=Vector3(0,.03,25.5)
	g.me.pitch=-.055
	g.me.rotation.y=0.
	for i in 57:await process_frame
	await shot("match")
	if "menu" in opts:
		key(KEY_TAB,true)
		await shot("score")
		key(KEY_TAB,false)
		key(KEY_M,true)
		await shot("map")
		key(KEY_M,false)
		key(KEY_C,true)
		await shot("wheel")
		key(KEY_C,false)
		ui.do_action("say_0")
		key(KEY_Y,true)
		ui.game.comms.box.text="准备出发"
		await shot("chat")
		key(KEY_Y,false)
		ui.open("play")
		g.me.set_tool(2)
		g.aim_input(true)
		for i in 30:await process_frame
		await shot("scope")
		g.me.cancel_aim()
		ui.open("pause")
		await shot("pause")
		ui.open("play")
	if "result" in opts:
		for i in 9500:
			await physics_frame
			if g.victor>=0:break
		if g.victor>=0:
			for f in 60:await physics_frame
			await shot("victory")
			print("ROUND ",g.score)
	if "bench" in opts:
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
		var total=times.reduce(func(a,b):return a+b,0.)
		print("BENCH time_ms=",(last-start)/1000," page=",ui.page," score=",g.score)
		print("BENCH 9 bots q=",g.arena.quality," count=",times.size()," FPS=",snappedf(times.size()*1000./total,.1)," median_ms=",times[times.size()/2]," p95_ms=",times[3799]," p99_ms=",times[3959]," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," vram_mb=",round(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)," mem_start=",snappedf(memory,.1)," mem_end=",snappedf(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,.1)," peak=",snappedf(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)/1048576.,.1)," bot_us=",g.squad.measure_us/maxi(1,g.squad.steps))
	g.leave()
	g.queue_free()
	var until=Time.get_ticks_msec()+270
	while Time.get_ticks_msec()<until:await process_frame
	quit()
