extends SceneTree
const Actor=preload("res://scripts/hd_actor.gd")
const DB=preload("res://scripts/catalog.gd")
var folder=ProjectSettings.globalize_path("res://../preview/hd/")
var small=ProjectSettings.globalize_path("res://../.work/hd/")
var errors=0
func _initialize():run.call_deferred()
func save_frame(label):
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png(folder+label+".png")
	img.resize(768,432,Image.INTERPOLATE_LANCZOS)
	img.save_jpg(small+label+".jpg",.93)
func run():
	var single=OS.get_cmdline_user_args().has("aspect")
	if OS.get_cmdline_user_args().has("qhd"):
		root.borderless=true
		root.position=Vector2i.ZERO
		root.size=Vector2i(2560,1440)
		for i in 8:await process_frame
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for j in 9:await process_frame
	var res=root.get_texture().get_image().get_size()
	var size_tag="%dx%d"%[res.x,res.y]
	print("VIEW ",size_tag,root.get_visible_rect()," ",game.ui.get_global_rect())
	if (game.ui.get_global_rect().get_center()-root.get_visible_rect().get_center()).length()>1.:
		print("FAIL UI CENTER")
		errors+=1
	await save_frame("lobby"+size_tag)
	game.start_host(true)
	game.mouse_grace=1000
	game.ui.ttl=0
	game.ui.open("play")
	for j in 48:await process_frame
	if game.me.camera.project_ray_normal(game.ui.get_global_rect().get_center()).dot(game.me.look_direction())<.9999:
		print("FAIL RAY ",size_tag)
		errors+=1
	await save_frame("first"+size_tag)
	if single:
		game.me.set_tool(2)
		game.me.cycle_aim()
		for j in 38:await process_frame
		await save_frame("lens"+size_tag)
		if (game.ui.lens.get_global_rect().size-root.get_visible_rect().size).length()>1.:
			print("FAIL MASK EXTENT")
			errors+=1
	else:
		game.active=false
		game.me.hands.hide()
		game.arena.mode(false,false)
		game.ui.hide()
		var cam=game.arena.lens
		cam.current=true
		cam.position=Vector3(0,2.83,27.25)
		cam.look_at(Vector3(0,1.09,20.8))
		cam.fov=43
		var actors=[]
		for i in 10:
			var model=Actor.new()
			game.add_child(model)
			model.prepare(i%4)
			model.position=Vector3((i%5-2)*1.53+(i/5-.5)*.72,.02,22.-(i/5)*2.17)
			model.rotation.y=PI+.16*sin(i)
			model.prop=DB.item(i).make_model("third")
			model.add_child(model.prop)
			model.play(["walk","run","idle","low_walk","inspect"][i%5])
			model.advance(.06*i)
			actors.append(model)
		var times=[]
		var last=0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps=0
		for j in 450:
			for model in actors:model.advance(.016)
			await RenderingServer.frame_post_draw
			if j==61:await save_frame("ten")
			var stamp=Time.get_ticks_usec()
			if j>=90:times.append((stamp-last)*.001)
			last=stamp
		times.sort()
		var total=times.reduce(func(a,b):return a+b,0.)
		print("BENCH ",size_tag," count=",times.size()," FPS=",snappedf(times.size()*1000./total,.1)," median_ms=",times[180]," p95_ms=",times[341]," p99_ms=",times[356]," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," vram_mb=",round(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.))
	game.leave()
	game.queue_free()
	await create_timer(.31).timeout
	print("STAGE ERRORS ",errors)
	quit(errors)
