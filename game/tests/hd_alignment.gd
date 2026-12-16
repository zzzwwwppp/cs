extends SceneTree
func _initialize():run.call_deferred()
func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start_host(true)
	game.mouse_grace=1000
	for i in 25:await process_frame
	var p=game.me
	var at=game.ui.get_global_rect().get_center()
	print("VIEW ",root.get_visible_rect()," HUD ",at," CENTER ",p.camera.project_ray_normal(at)," FIXED ",p.camera.project_ray_normal(Vector2(640,360))," LOOK ",p.look_direction())
	var errors=0
	for i in 15:
		p.set_tool(i)
		for n in p.spec.optics:
			p.cycle_aim()
			for j in 14:await process_frame
			if p.zoom()!=n or p.camera.project_ray_normal(at).dot(p.look_direction())<.9999:errors+=1
	print("ALIGNMENT ERRORS ",errors)
	game.leave()
	game.queue_free()
	await create_timer(.24).timeout
	quit(errors)
