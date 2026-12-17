extends SceneTree
func _initialize():run.call_deferred()
func run():
	var opts=OS.get_cmdline_user_args()
	var start=Time.get_ticks_usec()
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.options.speech=0
	g.options.voice=0
	g.squad.rng.seed=230
	g.skirmish(9,1)
	Engine.max_fps=0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 5:
		if not "all" in opts and not str(i) in opts:continue
		if i:
			start=Time.get_ticks_usec()
			g.switch_level(i)
		g.me.position=Vector3(0,.04,23.72)
		g.me.pitch=-.042
		await RenderingServer.frame_post_draw
		print("LOAD ",i," ms=",snappedf((Time.get_ticks_usec()-start)*.001,.1))
		for q in ([2,2,2] if "repeat" in opts else [2] if "high" in opts else [2,0]):
			g.arena.configure(q)
			if "no_shadow" in opts:g.arena.light.shadow_enabled=false
			if "no_local" in opts:
				for lamp in g.arena.climate.lamps:lamp.visible=false
			g.rematch(true)
			g.me.position=Vector3(0,.04,23.72)
			g.me.pitch=-.042
			if "interior" in opts and i==1:
				g.me.position=Vector3(-18,.04,14)
				g.me.rotation.y=0.
			for j in 240:await RenderingServer.frame_post_draw
			var times=[]
			var sum=0.
			var calls=0.
			var n=4000
			var last=Time.get_ticks_usec()
			for f in n:
				await RenderingServer.frame_post_draw
				var t=Time.get_ticks_usec()
				var delta=(t-last)*.001
				last=t
				sum+=delta
				times.append(delta)
				if delta>10. and (f==0 or times[f-1]<=10.) and "diagnose" in opts:
					print("SPIKE frame=",f," ms=",delta," process=",1000*Performance.get_monitor(Performance.TIME_PROCESS)," physics=",1000*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)," objects=",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				calls+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			var slow_frames=0
			var worst=0
			var consecutive=0
			for t in times:
				if t>10.:
					slow_frames+=1
					consecutive+=1
				else:consecutive=0
				worst=maxi(worst,consecutive)
			times.sort()
			print("LONG frames_over_10ms=",slow_frames," consecutive=",worst," max=",times[-1])
			var low=0.
			for j in range(3960,4000):low+=times[j]
			print("BENCH %d %d FPS %.1f low %.1f ms %.3f p95 %.3f p99 %.3f calls %.1f mem %.1f vram %.1f bots %d"%[i,q,n*1000./sum,40000./low,sum/n,times[3799],times[3959],calls/n,OS.get_static_memory_usage()/1048576.,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,g.players.size()-1])
			if g.victor>=0:quit(1);return
		g.arena.configure(2)
	g.leave()
	g.queue_free()
	for j in 12:await process_frame
	quit()
