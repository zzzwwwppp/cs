extends SceneTree
const DB=preload("res://scripts/catalog.gd")
var g
var bad=0
func _initialize():run.call_deferred()
func sample(name):
	print("MEM ",name," nodes=",get_node_count()," objects=",Performance.get_monitor(Performance.OBJECT_COUNT)," static_MiB=",snappedf(OS.get_static_memory_usage()/1048576.,.01)," gpu_MiB=",snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.,.01))
func frames(n):
	for i in n:await process_frame
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	Engine.max_fps=0
	g.options.speech=0
	g.skirmish(9,1)
	g.squad.quiet=true
	var p=g.me
	var list=DB.GUNS+DB.KNIVES
	await frames(36)
	sample("start")
	for i in 500:
		var id=list[i%list.size()]
		p.pack[DB.item(id).pocket]=id
		if id in DB.KNIVES:p.knife=id
		g.action(id)
		g.aim_input(true)
		await process_frame
		if p.slot!=id or not p.gear or (p.aim>0)!=bool(p.spec.optics.size()):bad+=1
		if p.spec.optics.size()==2:
			g.aim_input(true)
			if p.zoom()!=8:bad+=1
		if i%100==99:sample("switch "+str(i+1))
	await frames(48)
	sample("settled")
	for i in 20:
		g.switch_level((i+1)%5)
		await frames(12)
		if g.map_id!=(i+1)%5 or g.players.size()!=10 or p.aim or p.camera.fov!=p.base_fov:bad+=1
		if i%5==4:sample("map "+str(i+1))
	for i in 20:
		g.rematch(true)
		await frames(12)
		if g.stage!=21+i or g.score!=[0,0] or g.players.size()!=10:bad+=1
	sample("restart 20")
	g.leave()
	await frames(60)
	sample("home")
	g.queue_free()
	await frames(30)
	print("STRESS ERRORS ",bad)
	quit(bad)
