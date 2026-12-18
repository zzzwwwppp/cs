extends SceneTree
var game
var errors:=0
func _initialize() -> void: run.call_deferred()
func verify(ok: bool,title: String) -> void:
	if not ok: errors+=1
	print("PASS " if ok else "FAIL ",title)
func frames(n: int) -> void:
	for j in n: await physics_frame
func key(k: Key,down:=true) -> void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func wheel() -> void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_WHEEL_DOWN
	e.pressed=true
	game._unhandled_input(e)
func run() -> void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start_host(true)
	game.options.hold=0
	var p=game.me
	await frames(4)
	key(KEY_B)
	key(KEY_B,false)
	verify(game.ui.page=="shop","open B")
	game.ui.do_action("group3")
	game.ui.do_action("gear2")
	game.ui.do_action("buy")
	key(KEY_B)
	key(KEY_B,false)
	await frames(22)
	verify(p.slot==2 and game.ui.page=="play","equip and close")
	key(KEY_F)
	await frames(5)
	verify(p.inspect>0,"inspect")
	game.aim_input(true)
	verify(p.inspect==0 and p.zoom()==4,"cancel inspection")
	key(KEY_W)
	key(KEY_SHIFT)
	await frames(4)
	verify(p.aim==0 and p.camera.fov==p.base_fov,"sprint cleared")
	key(KEY_SHIFT,false)
	key(KEY_W,false)
	await frames(8)
	game.options.hold=1
	game.aim_input(true)
	wheel()
	verify(p.zoom()==8,"hold wheel")
	game.aim_input(false)
	wheel()
	verify(p.slot==3,"wheel pocket")
	key(KEY_Q)
	verify(p.slot==2,"previous")
	game.field.reset()
	key(KEY_G)
	verify(p.slot==3 and game.field.nearest(p)>0,"G drop")
	key(KEY_E)
	verify(p.slot==2 and game.field.nearest(p)<0,"E take")
	game.action(100+game.DB.SMOKE)
	key(KEY_4)
	verify(p.slot==game.DB.SMOKE,"throwable pocket")
	key(KEY_5)
	verify(p.slot==game.DB.SMOKE,"empty objective slot")
	key(KEY_1)
	game.aim_input(true)
	p.spawn(p.position,54,1)
	verify(p.slot==2 and p.aim==0,"free loadout respawn")
	for i in range(4):
		game.arena.configure(i)
		verify(game.arena.quality==i,"quality "+str(i))
	game.aim_input(true)
	game.leave()
	verify(p.aim==0 and p.camera.fov==p.base_fov and game.ui.page=="home","exit reset")
	await frames(2)
	game.start_host(true)
	game.economy=true
	game.me.cash=1000
	game.reward=800
	game.damage(game.me,game.arena.targets[0],100)
	verify(game.me.cash==1800,"elimination reward")
	print("CONTROLS ERRORS ",errors)
	quit(errors)
