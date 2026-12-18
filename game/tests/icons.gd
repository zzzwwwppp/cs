extends SceneTree
const Catalog = preload("res://scripts/catalog.gd")
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://icons"))
	var vp := SubViewport.new()
	vp.size = Vector2i(600,320)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	for i in 2:
		var lamp := DirectionalLight3D.new()
		vp.add_child(lamp)
		lamp.rotation_degrees = Vector3(-39,58,0) if i==0 else Vector3(29,-118,0)
		lamp.light_energy = 1.18 if i==0 else 0.79
	vp.size=Vector2i(1200,640)
	for item in Catalog.KIT:
		if not (item.firearm() or item.melee()):continue
		var model: Node3D = item.make_model("preview")
		vp.add_child(model)
		var box: AABB
		var first := true
		for piece in model.get_children():
			if piece.visible:
				var b: AABB = piece.transform*piece.get_aabb()
				box = b if first else box.merge(b)
				first = false
		var center := box.get_center()
		cam.size = maxf(box.size.z*0.62,box.size.y*1.16+box.size.x*.33)
		cam.position=center+Vector3(3,.39,.39)
		cam.size*=1.08
		cam.look_at(center)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := vp.get_texture().get_image()
		if image.save_png(ProjectSettings.globalize_path(item.icon))!=OK:quit(2);return
		model.queue_free()
	print("RENDERED ",Catalog.GUNS.size()+Catalog.KNIVES.size())
	quit()
