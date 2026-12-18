extends SceneTree
var errors=0
func check(ok,title):
	print("PASS " if ok else "FAIL ",title)
	if not ok:errors+=1
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.start_host(true)
	var p=g.me
	var cfg=ConfigFile.new()
	g.prefs.assigning=KEY_E
	g.prefs.capture(KEY_Q)
	g.prefs.save(cfg)
	var alt=load("res://scripts/preferences.gd").new()
	alt.init(cfg)
	check(alt.binds[KEY_Q]==KEY_E and alt.translate(KEY_Q)==KEY_E,"swapped + persisted")
	g.options.fov=110
	g.apply_camera()
	check(p.camera.fov==110 and not Input.use_accumulated_input,"110 and raw")
	p.duck=true
	p.animate(.02)
	check(p.camera.position.y<1.56 and p.camera.position.y>1.05,"duck blend")
	p.duck=false
	g.mouse_grace=0
	p.set_tool(2)
	g.options.hold=0
	g.aim_input(true)
	p.animate(1.)
	g.options.z4=50
	var event=InputEventMouseMotion.new()
	event.screen_relative=Vector2(10,0)
	g._unhandled_input(event)
	var turn=p.rotation.y
	g.options.z4=100
	g._unhandled_input(event)
	check(absf(p.rotation.y-3*turn)<.00001 and turn<0,"4x coefficients")
	for i in 100:
		p.set_tool(g.DB.GUNS[i%g.DB.GUNS.size()])
		g.aim_input(true)
		p.animate(.0167)
		g.aim_input(true)
		p.animate(.0167)
		p.cancel_aim()
		if p.camera.fov!=110:errors+=1
		await process_frame
	print("100 cycles ERRORS ",errors)
	g.leave()
	await process_frame
	quit(errors)
