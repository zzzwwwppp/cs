extends SceneTree

var game
var errors := 0
func _initialize() -> void: run.call_deferred()

func check(valid: bool, title: String) -> void:
	if not valid:
		errors+=1
		print("FAIL ",title)

func frames(n: int) -> void:
	for i in n: await physics_frame

func shot(title: String,card: int=-1) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("res://../preview/"+title+".png"))
	if card>=0:
		image.resize(640,360,Image.INTERPOLATE_LANCZOS)
		image.save_jpg(ProjectSettings.globalize_path("res://cards/%d.jpg"%card),.93)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://cards"))
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start_host(true)
	var a=game.arena
	var cards := [Vector3(9,6,20),Vector3(5,5.9,20),Vector3(-6,5.3,19),Vector3(-19,6,18),Vector3(2,5.7,18)]
	for i in 5:
		game.switch_level(i)
		game.mouse_grace=500
		game.ui.ttl=0
		await frames(6)
		check(a.level==i,"map id")
		for side in 2:
			for j in 5:
				var pos: Vector3=game.spawn_point(side,j)
				var hit=game.field.trace(pos+Vector3.UP*2,pos+Vector3.DOWN)
				check(hit and absf(hit.position.y)<.05,"spawn floor "+str(pos))
		for v in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			check(not game.field.trace(v*(21 if v.x else 26)+Vector3.UP,v*34+Vector3.UP).is_empty(),"boundary "+str(v))
		for target in a.targets:
			var t=game.field.trace(target.position+Vector3.UP*2,target.position+Vector3.DOWN*2)
			check(t and absf(t.position.y)<.15,"target "+str(target.position))
		var spot: Vector3=[Vector3(18.38,0,11.9),Vector3(8.28,0,10.55),Vector3(3.65,0,9.66),Vector3(-10,0,14.6),Vector3(4.1,0,11.71)][i]
		var p=game.me
		p.position=spot+Vector3.UP*.05
		p.velocity=Vector3.ZERO
		var key:=InputEventKey.new()
		key.keycode=KEY_W
		key.physical_keycode=KEY_W
		key.pressed=true
		Input.parse_input_event(key)
		await frames([83,84,94,85,118][i])
		key.pressed=false
		Input.parse_input_event(key)
		check(p.position.y>2,"walk ramp "+str(p.position))
		await frames(10)
		if i in [1,4]:
			p.position=Vector3(-11 if i==1 else 12,.05,17.7)
			key.pressed=true
			Input.parse_input_event(key)
			await frames(112)
			key.pressed=false
			Input.parse_input_event(key)
			check(p.position.y< -3,"tunnel "+str(p.position))
			await frames(8)
		p.position=Vector3(-3 if i==3 else 0,.05,21)
		p.velocity=Vector3.ZERO
		p.rotation.y=.22 if i in [1,4] else (-.086 if i==3 else 0.0)
		await frames(12)
		await shot("play-"+str(i))
		game.ui.hide()
		a.lens.current=true
		a.lens.position=cards[i]
		a.lens.fov=68
		a.lens.look_at(Vector3(0,2,0))
		await frames(4)
		await shot(a.LEVELS[i],i)
		game.ui.show()
		p.camera.current=true
		print(a.TITLES[i]," checked ",errors)
	game.leave()
	game.queue_free()
	await frames(4)
	print("MAP ERRORS ",errors)
	quit(errors)
