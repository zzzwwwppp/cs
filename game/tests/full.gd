extends SceneTree

# Endurance check with the real game timer. Does not assign health, ammo or points.
var game
var role: String
var sent=false
var prev := 0
var done := false

func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0]
	boot.call_deferred()

func boot() -> void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.nickname=role
	if role=="host":
		game.ui.do_action("host")
		game.ui.title_box.text=role
		game.ui.setup.bots=0
		game.ui.do_action("create")
		if game.active:
			print("HOST_READY")
	else:
		game.ui.do_action("join")
		game.ui.title_box.text=role
		game.ui.address_box.text="127.0.0.1"
		game.ui.do_action("enter")

func _physics_process(_dt: float) -> bool:
	if not game or done: return false
	if Time.get_ticks_msec()>200000:
		print("TIMEOUT ",role)
		quit(1)
		return false
	if not game.active: return false
	if game.room.phase=="room":
		if role=="client" and not sent:
			sent=true
			game.room.event("ready")
		if role=="host" and game.players.size()==2 and game.room.ready_list.values().count(true)==2:game.room.begin(0)
		return false
	if game.room.phase!="play":return false
	if game.stage==0:return false
	# Return both players to the center lane on each respawn.
	game.me.position.x = 0
	if role=="host" and game.players.size()==2:
		var target = game.players.values()[1]
		if target.hp>0 and target.protection<=0 and absf(target.position.x)<0.2:
			game.tap=true
	if prev!=game.score[0]:
		prev=game.score[0]
		print(role," ",prev," @ ",Time.get_ticks_msec())
	if game.ui.page=="end":
		var ok: bool = game.score==[30,0] and game.victor==0 and (game.me.kills==30 if role=="host" else game.me.deaths==30)
		if ok:
			print("ROUND_COMPLETE ",role)
			done = true
			create_timer(1.7 if role=="host" else 1.5).timeout.connect(quit)
		else:
			quit(1)
	return false
