extends SceneTree
func _initialize():run.call_deferred()
func run():
	var folder=ProjectSettings.globalize_path("res://portraits/")
	DirAccess.make_dir_recursive_absolute(folder)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.position=Vector3(.2,1.64,1.92)
	cam.look_at(Vector3(0,1.56,0))
	cam.fov=22
	for i in 2:
		var light=DirectionalLight3D.new()
		root.add_child(light)
		light.rotation_degrees=Vector3(-24,33 if i==0 else -95,0)
		light.light_energy=2.5
	for i in 4:
		RenderingServer.set_default_clear_color(Color("255691") if i<2 else Color("842c43"))
		var actor=load("res://scripts/hd_actor.gd").new()
		root.add_child(actor)
		actor.prepare(i)
		actor.rotation.y=PI-.29
		actor.relax(.2)
		actor.advance(.1)
		for n in 5:await process_frame
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		image.resize(128,128,Image.INTERPOLATE_LANCZOS)
		image.save_png(folder+"p%d.png"%i)
		print("SAVED avatar ",i)
		actor.queue_free()
	quit()
