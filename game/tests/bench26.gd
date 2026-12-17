extends SceneTree
var g
func _initialize():run.call_deferred()
func measure(page):
	g.ui.open(page)
	for i in 55:await process_frame
	var start=Time.get_ticks_usec()
	var last=start
	var times=[]
	for i in 300:
		await process_frame
		var now=Time.get_ticks_usec()
		times.append((now-last)/1000.)
		last=now
	times.sort()
	print("BENCH %s samples=%s avg_fps=%.2f frame_p95_ms=%.2f max_ms=%.2f memory_MiB=%.2f views=%s"%[page,times.size(),300000000./(last-start),times[284],times.back(),OS.get_static_memory_usage()/1048576.,g.ui.find_children("*","SubViewport",true,false).size()])
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.options.voice=0
	g.options.speech=0
	g.options.quality=2
	g.arena.configure(2)
	g.effects.quality=g.arena.quality
	Engine.max_fps=0
	print("BENCH size=",root.size," quality=",g.options.quality," adapter=",RenderingServer.get_video_adapter_name())
	for page in ["home","inventory","heroes","settings"]:await measure(page)
	g.contest.cfg.kind=0
	g.squad.rng.seed=342
	g.skirmish(9,1)
	await measure("play")
	g.leave()
	# Dummy audio mixes in real time even when the GPU renders several hundred frames per second.
	for p in g.sound.spatial+g.sound.pool:p.stop()
	await create_timer(.5).timeout
	g.queue_free()
	await create_timer(.35).timeout
	quit()
