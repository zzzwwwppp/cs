extends SceneTree
var g
func _initialize():run.call_deferred()
func measure(label,n,fn):
	for i in 15:fn.call(i)
	var start=Time.get_ticks_usec()
	for i in n:fn.call(i)
	print("BENCH ",label," n=",n," mean_us=%.3f"%((Time.get_ticks_usec()-start)/float(n)))
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.options.speech=0
	g.options.voice=0
	Engine.max_fps=0
	g.contest.cfg.kind=0
	g.squad.rng.seed=342
	g.skirmish(9,1)
	g.squad.quiet=true
	var p=g.me
	var q=g.players[-1]
	for i in 75:await process_frame
	print("BENCH size=",root.size," adapter=",RenderingServer.get_video_adapter_name()," quality=",g.options.quality," players=",g.players.size())
	var a=q.rig
	var pt=q.position+Vector3(0,1.4,0)
	var start=pt+Vector3(0,0,3)
	var set_=g.hitboxes.sample(q)
	measure("sample_15",8000,func(i):g.hitboxes.sample(q))
	measure("nearest_15",8000,func(i):set_.nearest(start,Vector3.FORWARD,15.))
	measure("trace_10_players",2500,func(i):g.hitboxes.trace(g,p,p.eye(),p.eye().direction_to(pt),80.))
	measure("animation_idle",1200,func(i):a.advance(.016))
	var event={"zone":0,"loss":63,"absorbed":0,"side":1}
	measure("animation_with_layer",1200,func(i):
		if i%16==0:a.react(event)
		a.advance(.016))
	var fx=g.effects
	measure("pool_burst",900,func(i):fx.Impact.emit(fx,pt,Vector3.UP,i%11))
	measure("pool_update",200,func(i):fx._process(.0001))
	var pools=[]
	for b in fx.banks:pools.append(b.size())
	print("BENCH pool nodes ",pools)
	fx.reset()
	var audio_time=0
	for j in 48:
		await process_frame
		var stamp=Time.get_ticks_usec()
		g.sound.play("body"+str(j%3),-36.)
		audio_time+=Time.get_ticks_usec()-stamp
	print("BENCH audio_play n=48 mean_us=%.3f"%(audio_time/48.))
	await create_timer(.35).timeout
	for source in g.sound.pool:source.stop()
	print("BENCH audio pool ",g.sound.pool.size(),"+",g.sound.spatial.size())
	for i in 60:await process_frame
	g.squad.quiet=false
	var times=[]
	var before=OS.get_static_memory_usage()
	var time=Time.get_ticks_usec()
	var last=time
	for i in 480:
		await process_frame
		var now=Time.get_ticks_usec()
		times.append((now-last)*.001)
		last=now
	times.sort()
	print("BENCH gameplay 480 frames mean_fps=%.2f p95_ms=%.2f static_MiB=%.2f to %.2f"%[480000000./(last-time),times[455],before/1048576.,OS.get_static_memory_usage()/1048576.])
	g.leave()
	for source in g.sound.spatial+g.sound.pool:source.stop()
	await create_timer(.45).timeout
	g.queue_free()
	for i in 20:await process_frame
	print("BENCH completed")
	quit()
