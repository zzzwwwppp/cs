extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	Engine.max_fps=0
	g.options.speech=0
	g.squad.rng.seed=342
	g.skirmish(9,1)
	for i in 280:await process_frame
	var times=[]
	var before=OS.get_static_memory_usage()
	var start=Time.get_ticks_usec()
	var last=start
	var cache=0
	for i in 1800:
		await process_frame
		var t=Time.get_ticks_usec()
		times.append(t-last)
		var size=g.DB.Spec.scenes.size()
		if size!=cache or t-last>=11500:
			print("FRAME ",i," us=",t-last," kit=",size," fields=",g.field.entries.size()," nodes=",get_node_count()," fx=",g.effects.banks.map(func(a):return a.size())," active=",g.players.values().map(func(p):return p.slot)," mem=",OS.get_static_memory_usage())
			cache=size
		last=t
	times.sort()
	var slow=0.
	for i in 18:slow+=times[-1-i]
	print("BENCH ",ProjectSettings.get_setting("application/config/version")," ",root.size," quality=",g.options.quality," peers=",g.players.size()," FPS=%.2f 1pc_low=%.2f static_MiB=%.2f->%.2f video_MiB=%.2f textures_MiB=%.2f"%[1800000000./(last-start),18000000./slow,before/1048576.,OS.get_static_memory_usage()/1048576.,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.])
	g.leave()
	Engine.max_fps=60
	for i in 32:await process_frame
	g.queue_free()
	for i in 10:await process_frame
	quit()
