extends SceneTree

var game
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, step: String) -> void:
	print("PASS " if ok else "FAIL ",step)
	if not ok:
		errors+=1

func frames(n: int) -> void:
	for i in n: await physics_frame

func key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode=code
	ev.keycode=code
	ev.pressed=pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func click() -> void:
	for pressed in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.pressed=pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()

func run() -> void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.sound.volume=0
	await frames(3)
	game.ui.do_action("solo")
	await frames(8)
	var p=game.me
	check(p.hp==100 and p.camera.current and game.solo,"solo spawn")
	# V2.7: an eye-level shot reaches the head. This regression still checks four chest hits.
	p.pitch=asin(p.eye().direction_to(game.arena.targets[0].position+Vector3.UP*1.34).y)
	for i in 4:
		click()
		await frames(11)
	check(game.score==[1,0] and p.ammo[p.slot]==p.spec.capacity-4,"four taps defeat practice target")
	key(KEY_R,true)
	key(KEY_R,false)
	await frames(4)
	check(p.reload_left>0,"reload started")
	await frames(150)
	check(p.ammo[p.slot]==p.spec.capacity,"reload complete")
	for k in [KEY_2, KEY_3, KEY_1]:
		key(k,true)
		key(k,false)
		await frames(4)
		check(p.slot==p.pack[k-KEY_1],"switch "+str(k-KEY_1))
	key(KEY_W,true)
	await frames(60)
	check(p.position.z<19 and p.position.z>17,"walk")
	key(KEY_SHIFT,true)
	var z: float=p.position.z
	await frames(25)
	check(z-p.position.z>3.32,"sprint")
	key(KEY_W,false)
	key(KEY_SHIFT,false)
	key(KEY_SPACE,true)
	key(KEY_SPACE,false)
	await frames(16)
	check(p.position.y>0.85,"jump")
	await frames(55)
	key(KEY_CTRL,true)
	await frames(4)
	check(p.duck and p.collider.shape.height<1.3,"crouch")
	key(KEY_CTRL,false)
	check(game.arena.targets[0].visible,"training respawn")
	p.position=Vector3(18.25,.02,11.94)
	key(KEY_W,true)
	await frames(82)
	check(p.position.y>2.3 and p.position.z<5.2,"staircase and platform "+str(p.position))
	p.position=Vector3(5.6,.02,18.2)
	await frames(44)
	check(p.position.z>16.6,"cargo blocks movement")
	key(KEY_W,false)
	key(KEY_ESCAPE,true)
	key(KEY_ESCAPE,false)
	await frames(2)
	check(game.ui.page=="pause" and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"escape menu")
	game.ui.do_action("resume")
	game.leave()
	await frames(3)
	check(game.ui.page=="home" and game.players.is_empty(),"return to menu")
	game.join_room("hello")
	check(game.waiting==0,"invalid IP rejected")
	print("SOLO ERRORS ",errors)
	quit(errors)
