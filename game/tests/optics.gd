extends SceneTree
var game
var errors := 0
func _initialize() -> void: run.call_deferred()
func check(valid: bool,msg: String) -> void:
	if not valid:
		print("FAIL ",msg)
		errors+=1
func frames(n: int) -> void:
	for i in n: await process_frame
func click(state:=true) -> void:
	var e:=InputEventMouseButton.new()
	e.pressed=state
	e.button_index=MOUSE_BUTTON_RIGHT
	game._unhandled_input(e)
func run() -> void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start_host(true)
	game.options.hold=0
	var p=game.me
	await frames(3)
	for i in game.DB.GUNS:
		p.set_tool(i)
		check(p.slot==i and p.gear!=null,"slot "+str(i))
		for n in p.spec.optics:
			click()
			await frames(70)
			check(p.zoom()==n and p.camera.fov<p.base_fov,p.spec.title+" zoom")
			var crosshair: Vector2=game.ui.get_global_transform()*Vector2(640,360)
			check(crosshair.distance_to(root.get_visible_rect().get_center())<.01,"HUD center")
			check(p.camera.project_ray_normal(crosshair).dot(p.look_direction())>.9999,"alignment")
		click()
		check(p.aim==0,"cycle")
		print(p.spec.title," ",p.spec.sight_text())
	p.set_tool(2)
	click()
	p.ammo[2]-=1
	game.action(30)
	check(p.reload_left>0 and p.aim==0 and p.camera.fov==p.base_fov,"reload")
	p.reload_left=0
	click()
	await frames(25)
	p.hp=0
	p.respawn=3
	p.alive(false)
	await frames(3)
	check(p.aim==0 and not game.ui.lens.visible and p.camera.fov==p.base_fov,"death")
	p.spawn(Vector3(0,0,24),18,0)
	p.set_tool(game.DB.S56)
	game.options.hold=1
	click()
	check(p.zoom()==2,"hold")
	click(false)
	check(p.zoom()==0,"release")
	click()
	p.set_tool(3)
	check(p.aim==0,"switch")
	print("OPTICS ERRORS ",errors)
	quit(errors)
